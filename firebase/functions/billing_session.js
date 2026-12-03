"use strict";

// 서버 세션·예약·정산 (docs/billing_server_session_design.md §3~§6).
//
// 원칙: 얼마를 깎을지는 **서버 시계**가 정한다. 앱은 start/heartbeat/pause/
// resume/end를 요청하고 결과를 표시할 뿐이다. 잔액(users/{uid}.remainingTime)은
// 그대로 쓰고, 예약분은 잔액에서 먼저 빼 두었다가 정산 때 실제 사용분만 확정한다.
//
// 단위: 잔액·예약은 "프리미엄 기준 초". rate는 실제 1초가 깎는 프리미엄 초
// (HD 1, 기본 음성 0.5). 시간은 모두 서버 epoch ms.
//
// 이 모듈의 함수는 db를 주입받는 순수 로직이다(테스트에서 가짜 DB 사용).
// Callable 연결은 createBillingSessionFunctions가 맡는다.

const crypto = require("crypto");

// ── 시험 초기값(설계서 §8). 운영 로그를 보고 조정한다. ──────────────────
const RESERVE_PREMIUM = 60; // 한 번에 확보하는 예약(프리미엄 초)
const HEARTBEAT_SECONDS = 30; // 앱이 신호를 보내는 간격(안내용)
const LEASE_GRACE_MS = 15 * 1000; // 신호가 늦어도 봐주는 네트워크 여유
const FREE_LEASE_MS = 60 * 1000; // 무과금(rate 0) 세션의 임대 길이
const GRACE_MS = 180 * 1000; // 잔액 소진 후 무료 유예
const GRACE_COOLDOWN_MS = 24 * 60 * 60 * 1000; // 유예는 계정당 24시간에 1회
const MAX_ACTIVE_MS = 2 * 60 * 60 * 1000; // 한 세션의 최대 과금 시간
const PAUSE_MAX_MS = 30 * 60 * 1000; // 정지 상태로 둘 수 있는 최대 시간

const SESSIONS = "billing_sessions";

// 1단계에서 지원하는 모드. Duo는 부담 주체 판정이 필요해 D단계에서 연다.
const MODE_BASE_RATE = Object.freeze({
  circle_talk: 1,
  scenario_talk: 1,
  history: 1,
  history_keepers: 1,
});

function rateFor(mode, tier) {
  if (!Object.prototype.hasOwnProperty.call(MODE_BASE_RATE, mode)) return null;
  const base = MODE_BASE_RATE[mode];
  return tier === "basic" ? base * 0.5 : base;
}

function sessionRef(db, sessionId) {
  return db.doc(`${SESSIONS}/${sessionId}`);
}

function userRef(db, uid) {
  return db.doc(`users/${uid}`);
}

function newSessionId() {
  return crypto.randomBytes(12).toString("hex");
}

function balanceOf(userData) {
  const value = userData && userData.remainingTime;
  return typeof value === "number" && Number.isFinite(value) && value > 0
    ? Math.floor(value) : 0;
}

// ── 순수 계산 ──────────────────────────────────────────────────────────
function isLive(s) {
  return s && (s.status === "active" || s.status === "paused");
}

/** 신호 없이 이 시각을 넘기면 세션은 끊긴 것이다. */
function deadlineMs(s) {
  if (s.status === "paused") return s.pausedAtMs + PAUSE_MAX_MS;
  return Math.max(s.leaseUntilMs, s.graceUntilMs || 0) + LEASE_GRACE_MS;
}

/**
 * 서버 시각 uptoMs까지 정산한다(제자리 변경). 예약 구간(leaseUntil)을 넘는
 * 시간은 과금하지 않는다 — 그 시간은 유예(무료)이거나 신호 공백이다.
 */
function settle(s, uptoMs) {
  if (s.status !== "active") return { fromBalance: 0 };
  const end = Math.min(uptoMs, s.leaseUntilMs);
  const delta = Math.max(0, end - s.lastSettledAtMs);
  s.activeMs += delta;
  s.lastSettledAtMs = Math.max(s.lastSettledAtMs, uptoMs);
  if (s.rate <= 0) return { fromBalance: 0 };
  // 누적 방식이라 구간마다 올림 오차가 쌓이지 않는다(내림 = 고객 유리).
  const target = Math.floor((s.activeMs / 1000) * s.rate);
  const due = Math.max(0, target - s.chargedPremium);
  const pay = Math.min(due, s.reservedPremium);
  s.chargedPremium += pay;
  s.reservedPremium -= pay;
  return { fromBalance: due - pay };
}

function leaseFromReserved(s, baseMs) {
  if (s.rate <= 0) return baseMs + FREE_LEASE_MS;
  return baseMs + Math.floor((s.reservedPremium / s.rate) * 1000);
}

/**
 * 예약을 채운다. 부족분만 추가하므로 중복 예약이 없다.
 * @returns {{balance:number, filled:boolean}}
 */
function topUp(s, balance, nowMs) {
  if (s.rate <= 0) {
    s.leaseUntilMs = nowMs + FREE_LEASE_MS;
    return { balance, filled: true };
  }
  const need = Math.max(0, RESERVE_PREMIUM - s.reservedPremium);
  const take = Math.min(need, balance);
  s.reservedPremium += take;
  // 예약이 하나도 없으면 임대를 건드리지 않는다(유예의 기준 시각을 지킨다).
  if (s.reservedPremium > 0) s.leaseUntilMs = leaseFromReserved(s, nowMs);
  return { balance: balance - take, filled: take >= need };
}

function publicState(s, balance, nowMs) {
  const inGrace = s.status === "active" && nowMs > s.leaseUntilMs &&
    (s.graceUntilMs || 0) > nowMs;
  return {
    ok: true,
    sessionId: s.sessionId,
    status: inGrace ? "grace" : s.status,
    rate: s.rate,
    leaseUntilMs: s.leaseUntilMs,
    graceUntilMs: s.graceUntilMs || null,
    remainingTime: balance,
    endReason: s.endReason || null,
    heartbeatSeconds: HEARTBEAT_SECONDS,
  };
}

function refuse(reason, extra = {}) {
  return { ok: false, reason, ...extra };
}

/** 사용 기록 한 줄(사용분이 있을 때만). 정산 때마다가 아니라 닫을 때 쓴다. */
function writeUsage(tx, db, s, balanceAfter, serverTimestamp) {
  const used = s.chargedPremium - s.loggedPremium;
  if (used <= 0) return;
  s.logSeq += 1;
  const requestId = `session:${s.sessionId}:${s.logSeq}`;
  const id = crypto.createHash("sha256")
    .update(`${s.uid}:${requestId}`).digest("hex");
  tx.set(db.doc(`users/${s.uid}/usage_logs/${id}`), {
    created_at: serverTimestamp(),
    mode: s.mode,
    rate: s.rate,
    seconds_used: used,
    actual_seconds: Math.floor((s.activeMs - s.loggedActiveMs) / 1000),
    room_id: s.roomId || "",
    session_id: s.sessionId,
    request_id: requestId,
    before_seconds: balanceAfter + used,
    after_seconds: balanceAfter,
    kind: "session",
  });
  s.loggedPremium = s.chargedPremium;
  s.loggedActiveMs = s.activeMs;
}

/** 세션을 닫는다: 정산 → 미사용 예약 반환(정상 종료일 때만) → 기록 → 포인터 정리. */
function closeSession({ tx, db, s, balance, nowMs, reason, refund, serverTimestamp }) {
  const { fromBalance } = settle(s, nowMs);
  balance = Math.max(0, balance - fromBalance);
  if (refund && s.reservedPremium > 0) {
    balance += s.reservedPremium;
    s.reservedPremium = 0;
  }
  s.status = reason === "lease_expired" ? "expired" : "ended";
  s.endReason = reason;
  s.endedAtMs = nowMs;
  writeUsage(tx, db, s, balance, serverTimestamp);
  return balance;
}

// ── 시작 ───────────────────────────────────────────────────────────────
async function startSession({
  db, uid, sessionId, requestId, mode, tier, roomId, historyId,
  deviceId, appVersion, nowMs, serverTimestamp,
}) {
  const rate = rateFor(mode, tier === "basic" ? "basic" : "premium");
  if (rate === null) return refuse("unsupported_mode");
  const ref = userRef(db, uid);

  return db.runTransaction(async tx => {
    const userSnap = await tx.get(ref);
    if (!userSnap.exists) return refuse("no_user");
    const user = userSnap.data() || {};
    let balance = balanceOf(user);

    const prevId = user.activeBillingSessionId || "";
    if (prevId) {
      const prevSnap = await tx.get(sessionRef(db, prevId));
      if (prevSnap.exists) {
        const prev = prevSnap.data();
        // 같은 요청이 다시 왔다 = 응답을 잃은 재시도. 그대로 돌려준다.
        if (requestId && prev.startRequestId === requestId && isLive(prev)) {
          return publicState(prev, balance, nowMs);
        }
        if (isLive(prev)) {
          balance = closeSession({
            tx, db, s: prev, balance, nowMs, reason: "superseded",
            refund: true, serverTimestamp,
          });
          tx.set(sessionRef(db, prev.sessionId), prev);
        }
      }
    }

    if (balance < 1) {
      tx.update(ref, { remainingTime: balance, activeBillingSessionId: "" });
      return refuse("insufficient_balance", { remainingTime: balance });
    }

    const s = {
      sessionId, uid, mode, tier: tier === "basic" ? "basic" : "premium", rate,
      status: "active", startRequestId: requestId || "",
      startedAtMs: nowMs, lastSettledAtMs: nowMs, leaseUntilMs: nowMs,
      pausedAtMs: 0, graceUntilMs: 0,
      reservedPremium: 0, chargedPremium: 0, activeMs: 0,
      loggedPremium: 0, loggedActiveMs: 0, logSeq: 0,
      lastSeq: 0, lastResult: null,
      roomId: roomId || "", historyId: historyId || "",
      deviceId: deviceId || "", appVersion: appVersion || "",
      endReason: "",
    };
    const filled = topUp(s, balance, nowMs);
    balance = filled.balance;
    armGraceIfExhausted(s, filled.filled, user, nowMs, tx, ref);
    const state = publicState(s, balance, nowMs);
    s.lastResult = state;
    tx.set(sessionRef(db, sessionId), { ...s, createdAt: serverTimestamp() });
    tx.update(ref, { remainingTime: balance, activeBillingSessionId: sessionId });
    return state;
  });
}

/**
 * 잔액이 예약을 다 채우지 못했다 = 이 예약이 마지막이다. 유예 자격이 있으면
 * 예약이 끝나는 순간부터 180초를 무료로 준다(24시간에 1회).
 */
function armGraceIfExhausted(s, filled, user, nowMs, tx, userDocRef) {
  if (filled || s.rate <= 0 || s.graceUntilMs) return;
  const last = Number(user.lastGraceAtMs) || 0;
  if (nowMs - last < GRACE_COOLDOWN_MS) return;
  s.graceUntilMs = s.leaseUntilMs + GRACE_MS;
  s.prevLastGraceAtMs = last;
  tx.update(userDocRef, { lastGraceAtMs: nowMs });
  s.graceGranted = true;
}

// ── 공통: 기존 세션을 읽어 신호를 처리 ──────────────────────────────────
async function withSession({ db, uid, sessionId, seq, nowMs, serverTimestamp }, handler) {
  const ref = userRef(db, uid);
  return db.runTransaction(async tx => {
    const sSnap = await tx.get(sessionRef(db, sessionId));
    const uSnap = await tx.get(ref);
    if (!sSnap.exists || !uSnap.exists) return refuse("no_session");
    const s = sSnap.data();
    if (s.uid !== uid) return refuse("no_session");
    const user = uSnap.data() || {};
    let balance = balanceOf(user);

    // 같은 번호의 재전송은 이전 결과를 그대로 돌려준다(이중 정산 없음).
    if (Number.isInteger(seq) && seq <= s.lastSeq && s.lastResult) {
      return { ...s.lastResult, duplicate: true };
    }
    if (!isLive(s)) {
      return { ...publicState(s, balance, nowMs), ok: true, status: s.status };
    }

    // 신호 공백이 너무 길면 끊긴 세션이다: 예약 만료 시각까지만 과금(반환 없음).
    if (nowMs > deadlineMs(s)) {
      s.lastSettledAtMs = Math.min(s.lastSettledAtMs, s.leaseUntilMs);
      balance = closeSession({
        tx, db, s, balance, nowMs: s.leaseUntilMs, reason: "lease_expired",
        refund: false, serverTimestamp,
      });
      const state = { ...publicState(s, balance, nowMs), status: "expired" };
      s.lastSeq = Number.isInteger(seq) ? seq : s.lastSeq;
      s.lastResult = state;
      tx.set(sessionRef(db, sessionId), s);
      tx.update(ref, { remainingTime: balance, activeBillingSessionId: "" });
      return state;
    }

    const out = await handler({ tx, s, user, balance });
    if (out.sessionChanged !== false) {
      s.lastSeq = Number.isInteger(seq) ? seq : s.lastSeq;
      s.lastResult = out.state;
      tx.set(sessionRef(db, sessionId), s);
    }
    const update = { remainingTime: out.balance, ...(out.userPatch || {}) };
    if (out.clearPointer) update.activeBillingSessionId = "";
    tx.update(ref, update);
    return out.state;
  });
}

// ── 하트비트 ───────────────────────────────────────────────────────────
function heartbeat(args) {
  const { nowMs, serverTimestamp } = args;
  return withSession(args, async ({ tx, s, user, balance }) => {
    if (s.status !== "active") {
      return { state: { ...publicState(s, balance, nowMs), ok: false, reason: "paused" }, balance, sessionChanged: false };
    }
    const { fromBalance } = settle(s, nowMs);
    balance = Math.max(0, balance - fromBalance);

    if (s.activeMs >= MAX_ACTIVE_MS) {
      balance = closeSession({
        tx, db: args.db, s, balance, nowMs, reason: "max_duration",
        refund: true, serverTimestamp,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }

    // 예약이 끝났는데 유예도 끝났거나 자격이 없으면 종료.
    const reservationOver = s.reservedPremium <= 0 && s.rate > 0;
    if (reservationOver && balance < 1 && nowMs >= (s.graceUntilMs || 0)) {
      balance = closeSession({
        tx, db: args.db, s, balance, nowMs,
        reason: s.graceUntilMs ? "grace_end" : "balance",
        refund: true, serverTimestamp,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }

    const filled = topUp(s, balance, nowMs);
    balance = filled.balance;
    if (s.reservedPremium > 0 || s.rate <= 0) {
      // 새로 예약이 생겼다(충전 등) — 유예 예약은 필요 없다.
      if (filled.filled) s.graceUntilMs = 0;
    }
    armGraceIfExhausted(s, filled.filled, user, nowMs, tx, userRef(args.db, s.uid));
    return { state: publicState(s, balance, nowMs), balance };
  });
}

// ── 정지 ───────────────────────────────────────────────────────────────
function pauseSession(args) {
  const { nowMs, serverTimestamp } = args;
  return withSession(args, async ({ tx, s, balance }) => {
    if (s.status === "paused") {
      return { state: publicState(s, balance, nowMs), balance, sessionChanged: false };
    }
    const inGrace = nowMs > s.leaseUntilMs && (s.graceUntilMs || 0) > nowMs;
    if (inGrace) {
      // 유예 중 정지는 유예를 끝내는 것으로 본다(유예 반복 방지).
      balance = closeSession({
        tx, db: args.db, s, balance, nowMs, reason: "paused_in_grace",
        refund: true, serverTimestamp,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }
    // 서버가 요청을 받은 시각까지만 과금하고 남은 예약은 즉시 반환한다.
    const { fromBalance } = settle(s, nowMs);
    balance = Math.max(0, balance - fromBalance) + s.reservedPremium;
    s.reservedPremium = 0;
    s.status = "paused";
    s.pausedAtMs = nowMs;
    // 아직 쓰지 않은 유예는 돌려준다(정지 때문에 자격만 사라지지 않게).
    let userPatch;
    if (s.graceGranted && s.graceUntilMs) {
      userPatch = { lastGraceAtMs: s.prevLastGraceAtMs || 0 };
    }
    s.graceUntilMs = 0;
    s.graceGranted = false;
    writeUsage(tx, args.db, s, balance, serverTimestamp);
    return { state: publicState(s, balance, nowMs), balance, userPatch };
  });
}

// ── 재개 ───────────────────────────────────────────────────────────────
function resumeSession(args) {
  const { nowMs } = args;
  return withSession(args, async ({ tx, s, user, balance }) => {
    if (s.status === "active") {
      return { state: publicState(s, balance, nowMs), balance, sessionChanged: false };
    }
    if (s.rate > 0 && balance < 1) {
      return {
        state: { ...publicState(s, balance, nowMs), ok: false, reason: "insufficient_balance" },
        balance, sessionChanged: false,
      };
    }
    s.status = "active";
    s.lastSettledAtMs = nowMs;
    s.pausedAtMs = 0;
    const filled = topUp(s, balance, nowMs);
    balance = filled.balance;
    armGraceIfExhausted(s, filled.filled, user, nowMs, tx, userRef(args.db, s.uid));
    return { state: publicState(s, balance, nowMs), balance };
  });
}

// ── 종료 ───────────────────────────────────────────────────────────────
function endSession(args) {
  const { nowMs, serverTimestamp } = args;
  return withSession(args, async ({ tx, s, balance }) => {
    balance = closeSession({
      tx, db: args.db, s, balance, nowMs, reason: "normal",
      refund: true, serverTimestamp,
    });
    return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
  });
}

// ── 청소(스케줄러가 부른다): 신호가 끊긴 세션을 마저 정리 ───────────────
async function expireSession({ db, sessionId, nowMs, serverTimestamp }) {
  return db.runTransaction(async tx => {
    const sSnap = await tx.get(sessionRef(db, sessionId));
    if (!sSnap.exists) return { expired: false };
    const s = sSnap.data();
    if (!isLive(s) || nowMs <= deadlineMs(s)) return { expired: false };
    const ref = userRef(db, s.uid);
    const uSnap = await tx.get(ref);
    let balance = balanceOf(uSnap.exists ? uSnap.data() : null);
    if (s.status === "paused") {
      // 정지 중이던 세션은 이미 정산·반환이 끝났다. 닫기만 한다.
      s.status = "expired";
      s.endReason = "pause_timeout";
    } else {
      s.lastSettledAtMs = Math.min(s.lastSettledAtMs, s.leaseUntilMs);
      balance = closeSession({
        tx, db, s, balance, nowMs: s.leaseUntilMs, reason: "lease_expired",
        refund: false, serverTimestamp,
      });
    }
    tx.set(sessionRef(db, sessionId), s);
    if (uSnap.exists) {
      const user = uSnap.data() || {};
      const update = { remainingTime: balance };
      if (user.activeBillingSessionId === sessionId) update.activeBillingSessionId = "";
      tx.update(ref, update);
    }
    return { expired: true, uid: s.uid };
  });
}

module.exports = {
  FREE_LEASE_MS,
  GRACE_COOLDOWN_MS,
  GRACE_MS,
  HEARTBEAT_SECONDS,
  LEASE_GRACE_MS,
  MAX_ACTIVE_MS,
  MODE_BASE_RATE,
  PAUSE_MAX_MS,
  RESERVE_PREMIUM,
  SESSIONS,
  deadlineMs,
  endSession,
  expireSession,
  heartbeat,
  newSessionId,
  pauseSession,
  rateFor,
  resumeSession,
  settle,
  startSession,
};
