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
// 이 모듈의 함수는 db를 주입받는 순수 로직이다(테스트에서 가짜 DB·에뮬레이터 사용).
// Callable 연결은 billing_session_functions.js가 맡는다.
//
// 요청 순서 규칙(seq):
//   · heartbeat·pause·resume은 세션당 단조 증가 seq를 보낸다. 마지막으로 처리한
//     번호 이하는 "재전송 또는 늦게 도착한 옛 요청"이라 상태를 바꾸지 않고
//     현재 상태만 돌려준다(이미 끝난 세션이 늦은 하트비트로 되살아나지 않는다).
//   · end는 seq를 보지 않는다. 종료는 마지막 동작이라 순서와 무관하게 처리되며
//     이미 끝났으면 같은 결과를 돌려준다.

const crypto = require("crypto");
const duo = require("./billing_duo");
const trialQuota = require("./taste_trial_quota");

// 정책이 확정되기 전의 시험값이다. 코드에 박아 두지 않고 설정(app_config/
// billing_session)으로 덮어쓸 수 있다(billing_session_functions.js loadConfig).
const DEFAULTS = Object.freeze({
  reservePremium: 60, // 한 번에 확보하는 예약(프리미엄 초)
  leaseGraceMs: 15 * 1000, // 신호가 늦어도 봐주는 네트워크 여유
  freeLeaseMs: 60 * 1000, // 무과금(rate 0) 세션의 임대 길이
  graceMs: 180 * 1000, // 잔액 소진 후 무료 유예 길이
  graceCooldownMs: 60 * 60 * 1000, // 유예 재사용 대기(2026-12-03 확정: 60분, 유예가 실제로 시작된 때부터)
  maxActiveMs: 2 * 60 * 60 * 1000, // 한 세션의 최대 과금 시간
  pauseMaxMs: 30 * 60 * 1000, // 정지 상태로 둘 수 있는 최대 시간
});
const HEARTBEAT_SECONDS = 30; // 앱이 신호를 보내는 간격(안내용)

const SESSIONS = "billing_sessions";

// 지원하는 모드. Duo는 부담 주체 판정이 필요해 D단계에서 연다.
// 사용 기록의 mode는 옛 앱 방식의 이름을 그대로 쓴다(기록을 읽는 화면·관리자 웹 호환).
const LOG_MODE = Object.freeze({ history_keepers: "history_list" });

const MODE_BASE_RATE = Object.freeze({
  circle_talk: 1,
  scenario_talk: 1,
  history: 1,
  history_keepers: 1,
});

function resolveConfig(override) {
  return { ...DEFAULTS, ...(override || {}) };
}

function rateFor(mode, tier) {
  if (!Object.prototype.hasOwnProperty.call(MODE_BASE_RATE, mode)) return null;
  const base = MODE_BASE_RATE[mode];
  return tier === "basic" ? base * 0.5 : base;
}

const sessionRef = (db, id) => db.doc(`${SESSIONS}/${id}`);
const userRef = (db, uid) => db.doc(`users/${uid}`);
const newSessionId = () => crypto.randomBytes(12).toString("hex");
const hashToken = token => crypto.createHash("sha256").update(String(token)).digest("hex");
const newResumeToken = () => crypto.randomBytes(24).toString("base64url");

function balanceOf(userData) {
  const value = userData && userData.remainingTime;
  return typeof value === "number" && Number.isFinite(value) && value > 0
    ? Math.floor(value) : 0;
}

function sessionBalance(user, bucket) {
  const quota = trialQuota.readQuota(user && user[trialQuota.FIELD]);
  return bucket && quota ? quota[bucket] : balanceOf(user);
}

const isLive = s => Boolean(s) && (s.status === "active" || s.status === "paused");

/** 신호 없이 이 시각을 넘기면 세션은 끊긴 것이다. 끝난 세션은 null(청소 대상 아님). */
function refreshDeadline(s, cfg) {
  if (s.status === "paused") {
    s.deadlineMs = s.pausedAtMs + cfg.pauseMaxMs;
  } else if (s.status === "active") {
    s.deadlineMs = Math.max(s.leaseUntilMs, s.graceUntilMs || 0) + cfg.leaseGraceMs;
  } else {
    s.deadlineMs = null;
  }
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
  // 배율이 바뀐 세션(Duo refresh)은 바뀐 시점의 누적값을 바닥으로 삼는다.
  const target = (s.baseCharged || 0) +
    Math.floor(((s.activeMs - (s.baseActiveMs || 0)) / 1000) * s.rate);
  const due = Math.max(0, target - s.chargedPremium);
  const pay = Math.min(due, s.reservedPremium);
  s.chargedPremium += pay;
  s.reservedPremium -= pay;
  return { fromBalance: due - pay };
}

/**
 * 예약을 채운다. 부족분만 추가하므로 중복 예약이 없고, 잔액보다 많이
 * 잡지 않는다(잔액 20초면 20초만 예약).
 */
function topUp(s, balance, nowMs, cfg) {
  if (s.rate <= 0) {
    s.leaseUntilMs = nowMs + cfg.freeLeaseMs;
    return { balance, filled: true };
  }
  const need = Math.max(0, cfg.reservePremium - s.reservedPremium);
  const take = Math.min(need, balance);
  s.reservedPremium += take;
  // 예약이 하나도 없으면 임대를 건드리지 않는다(유예의 기준 시각을 지킨다).
  if (s.reservedPremium > 0) {
    s.leaseUntilMs = nowMs + Math.floor((s.reservedPremium / s.rate) * 1000);
  }
  return { balance: balance - take, filled: take >= need };
}

/**
 * 잔액이 예약을 다 채우지 못했다 = 이 예약이 마지막이다. 유예 자격이 있으면
 * 예약이 끝나는 순간부터 graceMs를 무료로 줄 준비를 한다.
 *
 * 자격(users.lastGraceAtMs)은 여기서 쓰지 않는다. 유예가 **실제로 시작될 때**
 * (예약 구간이 끝난 뒤에도 사용자가 세션에 있을 때) markGraceStarted가 쓴다.
 * 그래서 5초 만에 종료하거나 충전으로 예약이 다시 찬 경우 자격이 사라지지 않는다.
 */
function armGraceIfExhausted({ s, filled, user, nowMs, cfg }) {
  if (s.trialBucket || filled || s.rate <= 0 || s.graceUntilMs) return;
  const last = Number(user.lastGraceAtMs) || 0;
  if (nowMs - last < cfg.graceCooldownMs) return;
  s.graceUntilMs = s.leaseUntilMs + cfg.graceMs;
  s.graceStarted = false;
}

/** 예약이 끝난 뒤에도 세션이 살아 있다 = 유예가 시작됐다. 자격을 이때 소진한다. */
function markGraceStarted(s, nowMs) {
  if (!s.graceUntilMs || s.graceStarted || s.status !== "active") return null;
  if (!(nowMs > s.leaseUntilMs)) return null;
  s.graceStarted = true;
  return { lastGraceAtMs: s.leaseUntilMs };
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
    // remainingTime은 예약을 뺀 잔액이다. 화면에 보일 잔여 시간은
    // remainingTime + reservedPremium(예약은 아직 쓰지 않은 내 시간).
    remainingTime: balance,
    reservedPremium: s.reservedPremium || 0,
    // 앱이 기기 시계가 아니라 (leaseUntilMs − serverNowMs)로 남은 임대를 계산한다.
    serverNowMs: nowMs,
    // 재연결한 앱이 이어서 번호를 매기도록(마지막 처리 번호 이하는 옛 요청으로 무시된다).
    lastSeq: s.lastSeq || 0,
    endReason: s.endReason || null,
    heartbeatSeconds: HEARTBEAT_SECONDS,
  };
}

const refuse = (reason, extra = {}) => ({ ok: false, reason, ...extra });

/** 사용 기록 한 줄(사용분이 있을 때만). 정산 때마다가 아니라 닫을 때 쓴다. */
function writeUsage(tx, db, s, balanceAfter, serverTimestamp) {
  const used = s.chargedPremium - s.loggedPremium;
  if (used <= 0) return 0;
  s.logSeq += 1;
  const requestId = `session:${s.sessionId}:${s.logSeq}`;
  const id = crypto.createHash("sha256")
    .update(`${s.uid}:${requestId}`).digest("hex");
  tx.set(db.doc(`users/${s.uid}/usage_logs/${id}`), {
    created_at: serverTimestamp(),
    mode: LOG_MODE[s.mode] || s.mode,
    rate: s.rate,
    seconds_used: used,
    actual_seconds: Math.floor((s.activeMs - s.loggedActiveMs) / 1000),
    room_id: s.roomId || "",
    // 옛 기록과 같은 뜻: 대화 기록(history) 문서 id. 없으면 과금 세션 id.
    session_id: s.historyId || s.sessionId,
    billing_session_id: s.sessionId,
    request_id: requestId,
    before_seconds: balanceAfter + used,
    after_seconds: balanceAfter,
    kind: "session",
  });
  s.loggedPremium = s.chargedPremium;
  s.loggedActiveMs = s.activeMs;
  return used;
}

/** 세션을 닫는다: 정산 → 미사용 예약 반환(정상 종료일 때만) → 기록. */
function closeSession({ tx, db, s, balance, nowMs, reason, refund, serverTimestamp, cfg }) {
  const { fromBalance } = settle(s, nowMs);
  balance = Math.max(0, balance - fromBalance);
  if (refund && s.reservedPremium > 0) {
    balance += s.reservedPremium;
    s.reservedPremium = 0;
  }
  s.status = reason === "lease_expired" ? "expired" : "ended";
  s.endReason = reason;
  s.endedAtMs = nowMs;
  s.resumeTokenHash = ""; // 끝난 세션의 재연결 표는 무효(되살릴 길이 없다)
  refreshDeadline(s, cfg);
  writeUsage(tx, db, s, balance, serverTimestamp);
  return balance;
}

/** 신호가 끊긴 세션: 예약 만료 시각까지만 과금하고 반환은 없다. */
function expireLost({ tx, db, s, balance, serverTimestamp, cfg }) {
  s.lastSettledAtMs = Math.min(s.lastSettledAtMs, s.leaseUntilMs);
  return closeSession({
    tx, db, s, balance, nowMs: s.leaseUntilMs, reason: "lease_expired",
    refund: false, serverTimestamp, cfg,
  });
}

// ── 시작 ───────────────────────────────────────────────────────────────
async function startSession({
  db, uid, sessionId, requestId, mode, tier, roomId, historyId, deviceId,
  appVersion, resumeSessionId, resumeToken, nowMs, serverTimestamp, config,
  callerIsMember, callerIsAnonymous,
}) {
  const cfg = resolveConfig(config);
  const isDuo = mode === "duo";
  let rate = isDuo ? 0 : rateFor(mode, tier === "basic" ? "basic" : "premium");
  if (rate === null) return refuse("unsupported_mode");
  const ref = userRef(db, uid);

  return db.runTransaction(async tx => {
    const userSnap = await tx.get(ref);
    if (!userSnap.exists) return refuse("no_user");
    let user = userSnap.data() || {};
    const split = callerIsAnonymous === true &&
      trialQuota.readQuota(user[trialQuota.FIELD]);
    const trialBucket = split ? trialQuota.bucketForMode(mode) : null;
    if (split && !trialBucket) return refuse("unsupported_mode");
    let balance = sessionBalance(user, trialBucket);

    const prevId = typeof user.activeBillingSessionId === "string"
      ? user.activeBillingSessionId : "";
    let prev = null;
    if (prevId) {
      const prevSnap = await tx.get(sessionRef(db, prevId));
      // 포인터가 남의 세션을 가리켜도 절대 건드리지 않는다(소유자 확인).
      if (prevSnap.exists && prevSnap.data().uid === uid) prev = prevSnap.data();
    }

    // Duo: 부담 주체·배율은 서버가 방과 장부를 읽어 정한다(읽기는 쓰기보다 먼저).
    let duoPlan = null;
    if (isDuo) {
      duoPlan = await duo.resolveDuo({
        tx, db, uid, roomId, callerIsMember, requestedTier: tier,
      });
      if (!duoPlan.ok) return refuse(duoPlan.reason);
      if (duoPlan.rate === null && !trialBucket) {
        // 내 몫이 없는 통화(무료·대신 내는 쪽이 따로 있음): 세션도 예약도 만들지 않는다.
        return {
          ok: true, billable: false, share: duoPlan.share, reason: duoPlan.reason,
          remainingTime: balance, serverNowMs: nowMs,
        };
      }
      rate = duoPlan.rate;
    }
    // Trial allowances count actual active seconds, irrespective of voice tier or payer.
    if (trialBucket) rate = 1;

    if (prev && isLive(prev)) {
      const expired = nowMs > prev.deadlineMs;
      if (!expired) {
        // 같은 기기가 앱을 다시 켠 경우: 서버가 발급한 재연결 표로만 이어 받는다.
        // (deviceId는 앱이 보내는 값이라 인증에 쓰지 않는다.)
        const tokenOk = resumeSessionId === prev.sessionId && resumeToken &&
          prev.resumeTokenHash === hashToken(resumeToken);
        const retry = requestId && prev.startRequestId === requestId;
        if (tokenOk || retry) {
          const token = newResumeToken(); // 이전 표는 폐기(복제 방지)
          prev.resumeTokenHash = hashToken(token);
          prev.reconnectedAtMs = nowMs;
          tx.set(sessionRef(db, prev.sessionId), prev);
          return { ...publicState(prev, sessionBalance(user, prev.trialBucket), nowMs), resumeToken: token, reconnected: true };
        }
        if (prev.status === "active") {
          return refuse("session_active", {
            retryAfterMs: Math.max(0, prev.deadlineMs - nowMs),
          });
        }
        // 정지 중인 세션은 정산·반환이 끝나 돈이 걸려 있지 않으므로 막지 않는다.
        balance = closeSession({
          tx, db, s: prev, balance: sessionBalance(user, prev.trialBucket), nowMs, reason: "superseded",
          refund: true, serverTimestamp, cfg,
        });
      } else {
        const oldBalance = sessionBalance(user, prev.trialBucket);
        balance = prev.status === "paused"
          ? closeSession({
            tx, db, s: prev, balance: oldBalance, nowMs, reason: "pause_timeout",
            refund: true, serverTimestamp, cfg,
          })
          : expireLost({ tx, db, s: prev, balance: oldBalance, serverTimestamp, cfg });
      }
      const priorPatch = trialQuota.balancePatch(user, prev.trialBucket, balance);
      tx.update(ref, priorPatch);
      user = { ...user, ...priorPatch };
      balance = sessionBalance(user, trialBucket);
      tx.set(sessionRef(db, prev.sessionId), prev);
    }

    if (balance < 1) {
      tx.update(ref, { ...trialQuota.balancePatch(user, trialBucket, balance), activeBillingSessionId: "" });
      return refuse("insufficient_balance", { remainingTime: balance });
    }

    const token = newResumeToken();
    const s = {
      sessionId, uid, mode, rate,
      ...(trialBucket ? { trialBucket } : {}),
      tier: (duoPlan ? duoPlan.tier : tier) === "basic" ? "basic" : "premium",
      share: duoPlan ? duoPlan.share : "",
      status: "active", startRequestId: requestId || "",
      resumeTokenHash: hashToken(token),
      startedAtMs: nowMs, lastSettledAtMs: nowMs, leaseUntilMs: nowMs,
      pausedAtMs: 0, graceUntilMs: 0, deadlineMs: null,
      reservedPremium: 0, chargedPremium: 0, activeMs: 0,
      loggedPremium: 0, loggedActiveMs: 0, logSeq: 0, lastSeq: 0,
      roomId: roomId || "", historyId: historyId || "",
      deviceId: deviceId || "", appVersion: appVersion || "",
      endReason: "",
    };
    const filled = topUp(s, balance, nowMs, cfg);
    balance = filled.balance;
    armGraceIfExhausted({ s, filled: filled.filled, user, nowMs, cfg });
    refreshDeadline(s, cfg);
    tx.set(sessionRef(db, sessionId), { ...s, createdAt: serverTimestamp() });
    tx.update(ref, { ...trialQuota.balancePatch(user, trialBucket, balance), activeBillingSessionId: sessionId });
    return {
      ...publicState(s, balance, nowMs), resumeToken: token,
      ...(duoPlan ? { billable: true, share: duoPlan.share } : {}),
    };
  });
}

/**
 * 세션 도중에 방·기록 id가 정해지는 앱 흐름(방 문서는 첫 저장 때 만들어진다)을
 * 받는다. 값이 오면(빈 문자열 포함) 그 값으로 바꾸고, 안 오면 그대로 둔다.
 * 사용 기록은 닫는 시점의 값을 쓰므로 "구간이 속한 방"이 기록된다.
 */
function applyContext(s, args) {
  let changed = false;
  for (const key of ["roomId", "historyId"]) {
    if (key === "roomId" && s.mode === "duo") continue; // Duo 방은 시작 때 정해져 바뀌지 않는다
    const value = args[key];
    if (typeof value === "string" && value !== (s[key] || "")) {
      s[key] = value;
      changed = true;
    }
  }
  return changed;
}

// ── 공통: 기존 세션을 읽어 신호를 처리 ──────────────────────────────────
async function withSession(args, kind, handler) {
  const { db, uid, sessionId, seq, nowMs, serverTimestamp } = args;
  const cfg = resolveConfig(args.config);
  const ref = userRef(db, uid);
  return db.runTransaction(async tx => {
    const sSnap = await tx.get(sessionRef(db, sessionId));
    const uSnap = await tx.get(ref);
    if (!sSnap.exists || !uSnap.exists) return refuse("no_session");
    const s = sSnap.data();
    if (s.uid !== uid) return refuse("no_session");
    const user = uSnap.data() || {};
    let balance = sessionBalance(user, s.trialBucket);

    if (!isLive(s)) return publicState(s, balance, nowMs);

    // 종료는 순서와 무관하다. 그 외는 마지막 처리 번호 이하면 옛 요청이다.
    const ordered = kind !== "end";
    if (ordered && Number.isInteger(seq) && seq <= s.lastSeq) {
      return { ...publicState(s, balance, nowMs), duplicate: true };
    }

    // 신호 공백이 너무 길면 끊긴 세션이다: 예약 만료 시각까지만 과금(반환 없음).
    if (nowMs > s.deadlineMs) {
      balance = s.status === "paused"
        ? closeSession({
          tx, db, s, balance, nowMs, reason: "pause_timeout",
          refund: true, serverTimestamp, cfg,
        })
        : expireLost({ tx, db, s, balance, serverTimestamp, cfg });
      if (ordered && Number.isInteger(seq)) s.lastSeq = seq;
      tx.set(sessionRef(db, sessionId), s);
      tx.update(ref, { ...trialQuota.balancePatch(user, s.trialBucket, balance), activeBillingSessionId: "" });
      return publicState(s, balance, nowMs);
    }

    const graceMark = markGraceStarted(s, nowMs);
    const contextChanged = applyContext(s, args);
    const out = await handler({ tx, s, user, balance, cfg });
    if (out.sessionChanged !== false || graceMark || contextChanged) {
      if (ordered && Number.isInteger(seq)) s.lastSeq = seq;
      refreshDeadline(s, cfg);
      tx.set(sessionRef(db, sessionId), s);
    }
    const update = { ...trialQuota.balancePatch(user, s.trialBucket, out.balance), ...(graceMark || {}), ...(out.userPatch || {}) };
    if (out.clearPointer) update.activeBillingSessionId = "";
    tx.update(ref, update);
    return out.state;
  });
}

// ── 하트비트 ───────────────────────────────────────────────────────────
function heartbeat(args) {
  const { nowMs, serverTimestamp, db, blocked } = args;
  return withSession(args, "heartbeat", async ({ tx, s, user, balance, cfg }) => {
    // Duo: 방이 바뀌어 몫·배율이 달라졌는지 본다(읽기는 쓰기보다 먼저). 앱이 변화를 놓쳤을 때의 안전망.
    let needsRefresh = false;
    if (s.mode === "duo" && s.status === "active") {
      const plan = await duo.resolveDuo({
        tx, db, uid: s.uid, roomId: s.roomId, callerIsMember: args.callerIsMember,
        requestedTier: s.tier,
      });
      needsRefresh = !plan.ok || (!s.trialBucket && plan.rate !== s.rate);
    }
    const withHint = state => (needsRefresh ? { ...state, needsRefresh: true } : state);
    if (s.status !== "active") {
      return {
        state: { ...publicState(s, balance, nowMs), ok: false, reason: "paused" },
        balance, sessionChanged: false,
      };
    }
    // 차단 계정은 새 예약을 받지 못한다. 지금까지의 사용을 정산하고 닫는다.
    if (blocked) {
      balance = closeSession({
        tx, db, s, balance, nowMs, reason: "blocked", refund: true, serverTimestamp, cfg,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }
    const { fromBalance } = settle(s, nowMs);
    balance = Math.max(0, balance - fromBalance);

    if (s.activeMs >= cfg.maxActiveMs) {
      balance = closeSession({
        tx, db, s, balance, nowMs, reason: "max_duration", refund: true, serverTimestamp, cfg,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }

    // 예약이 끝났는데 유예도 끝났거나 자격이 없으면 종료.
    if (s.rate > 0 && s.reservedPremium <= 0 && balance < 1 &&
        nowMs >= (s.graceUntilMs || 0)) {
      balance = closeSession({
        tx, db, s, balance, nowMs,
        reason: s.graceUntilMs ? "grace_end" : "balance",
        refund: true, serverTimestamp, cfg,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }

    const filled = topUp(s, balance, nowMs, cfg);
    balance = filled.balance;
    // 충전 등으로 예약이 다시 가득 찼다 — 유예 예약은 필요 없다.
    if (filled.filled) {
      s.graceUntilMs = 0;
      s.graceStarted = false;
    }
    armGraceIfExhausted({ s, filled: filled.filled, user, nowMs, cfg });
    return { state: withHint(publicState(s, balance, nowMs)), balance };
  });
}

// ── Duo 몫·배율 다시 맞추기 ────────────────────────────────────────────
/**
 * 통화 도중 상대 입장·이탈, 대신 내기 승인, 통화 방식 확정으로 내 몫이 달라질 때
 * 앱이 부른다. 몫이 사라지면 정산하고 닫고, 배율만 바뀌면 지금까지를 옛 배율로
 * 기록한 뒤 새 배율로 잇는다(예약은 그대로 두고 임대만 다시 계산).
 */
function refreshSession(args) {
  const { nowMs, serverTimestamp, db } = args;
  return withSession(args, "refresh", async ({ tx, s, balance, cfg }) => {
    if (s.mode !== "duo") {
      return {
        state: { ...publicState(s, balance, nowMs), ok: false, reason: "not_duo" },
        balance, sessionChanged: false,
      };
    }
    const plan = await duo.resolveDuo({
      tx, db, uid: s.uid, roomId: s.roomId, callerIsMember: args.callerIsMember,
      requestedTier: s.tier,
    });
    const gone = !plan.ok || (plan.rate === null && !s.trialBucket);
    if (gone) {
      balance = closeSession({
        tx, db, s, balance, nowMs, refund: true, serverTimestamp, cfg,
        reason: plan.ok ? plan.reason : "partner_left",
      });
      return {
        state: { ...publicState(s, balance, nowMs), share: plan.ok ? plan.share : "none" },
        balance, clearPointer: true,
      };
    }
    const share = { share: plan.share };
    if (s.trialBucket || plan.rate === s.rate) {
      if (s.share !== plan.share) {
        s.share = plan.share;
        return { state: { ...publicState(s, balance, nowMs), ...share }, balance };
      }
      return {
        state: { ...publicState(s, balance, nowMs), ...share }, balance, sessionChanged: false,
      };
    }
    if (s.status === "active") {
      const { fromBalance } = settle(s, nowMs);
      balance = Math.max(0, balance - fromBalance);
      writeUsage(tx, db, s, balance, serverTimestamp); // 옛 배율 구간을 먼저 기록
    }
    s.baseCharged = s.chargedPremium;
    s.baseActiveMs = s.activeMs;
    s.rate = plan.rate;
    s.share = plan.share;
    s.tier = plan.tier === "basic" ? "basic" : "premium";
    if (s.status === "active" && s.reservedPremium > 0) {
      s.leaseUntilMs = nowMs + Math.floor((s.reservedPremium / s.rate) * 1000);
    }
    return { state: { ...publicState(s, balance, nowMs), ...share }, balance };
  });
}

// ── 정지 ───────────────────────────────────────────────────────────────
function pauseSession(args) {
  const { nowMs, serverTimestamp, db } = args;
  return withSession(args, "pause", async ({ tx, s, balance, cfg }) => {
    if (s.status === "paused") {
      return { state: publicState(s, balance, nowMs), balance, sessionChanged: false };
    }
    const inGrace = nowMs > s.leaseUntilMs && (s.graceUntilMs || 0) > nowMs;
    if (inGrace) {
      // 유예 중 정지는 유예를 끝내는 것으로 본다(유예 반복 방지).
      balance = closeSession({
        tx, db, s, balance, nowMs, reason: "paused_in_grace",
        refund: true, serverTimestamp, cfg,
      });
      return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
    }
    // 서버가 요청을 받은 시각까지만 과금하고 남은 예약은 즉시 반환한다.
    const { fromBalance } = settle(s, nowMs);
    balance = Math.max(0, balance - fromBalance) + s.reservedPremium;
    s.reservedPremium = 0;
    s.status = "paused";
    s.pausedAtMs = nowMs;
    // 유예가 시작되기 전의 정지라면 자격은 그대로다(소진은 시작 때만 한다).
    s.graceUntilMs = 0;
    s.graceStarted = false;
    writeUsage(tx, db, s, balance, serverTimestamp);
    return { state: publicState(s, balance, nowMs), balance };
  });
}

// ── 재개 ───────────────────────────────────────────────────────────────
function resumeSession(args) {
  const { nowMs, db, blocked } = args;
  return withSession(args, "resume", async ({ tx, s, user, balance, cfg }) => {
    if (s.status === "active") {
      return { state: publicState(s, balance, nowMs), balance, sessionChanged: false };
    }
    if (blocked) {
      return {
        state: { ...publicState(s, balance, nowMs), ok: false, reason: "blocked" },
        balance, sessionChanged: false,
      };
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
    const filled = topUp(s, balance, nowMs, cfg);
    balance = filled.balance;
    armGraceIfExhausted({ s, filled: filled.filled, user, nowMs, cfg });
    return { state: publicState(s, balance, nowMs), balance };
  });
}

// ── 구간 정산(10분 롤오버) ─────────────────────────────────────────────
/**
 * 세션과 예약은 그대로 두고, 지금까지의 사용분을 정산해 사용 기록 한 줄(현재
 * 방 id)로 남긴다. 앱은 이게 성공한 뒤에야 새 방을 만든다 — 순서가 어긋나면
 * 직전 10분이 새 방 id로 붙는다. 같은 seq 재전송은 "이미 처리됨"으로 돌아온다.
 */
function rollSegment(args) {
  const { nowMs, serverTimestamp, db } = args;
  return withSession(args, "roll", async ({ tx, s, balance }) => {
    if (s.status !== "active") {
      // 정지 중이면 정지 때 이미 기록됐다. 할 일이 없다.
      return {
        state: { ...publicState(s, balance, nowMs), segmentSecondsUsed: 0 },
        balance, sessionChanged: false,
      };
    }
    const { fromBalance } = settle(s, nowMs);
    balance = Math.max(0, balance - fromBalance);
    const used = writeUsage(tx, db, s, balance, serverTimestamp);
    return { state: { ...publicState(s, balance, nowMs), segmentSecondsUsed: used }, balance };
  });
}

// ── 종료 ───────────────────────────────────────────────────────────────
function endSession(args) {
  const { nowMs, serverTimestamp, db } = args;
  return withSession(args, "end", async ({ tx, s, balance, cfg }) => {
    balance = closeSession({
      tx, db, s, balance, nowMs, reason: "normal", refund: true, serverTimestamp, cfg,
    });
    return { state: publicState(s, balance, nowMs), balance, clearPointer: true };
  });
}

// ── 청소(스케줄러가 부른다): 신호가 끊긴 세션을 마저 정리 ───────────────
async function expireSession({ db, sessionId, nowMs, serverTimestamp, config }) {
  const cfg = resolveConfig(config);
  return db.runTransaction(async tx => {
    const sSnap = await tx.get(sessionRef(db, sessionId));
    if (!sSnap.exists) return { expired: false };
    const s = sSnap.data();
    if (!isLive(s) || !(nowMs > s.deadlineMs)) return { expired: false };
    const ref = userRef(db, s.uid);
    const uSnap = await tx.get(ref);
    const user = uSnap.exists ? uSnap.data() : null;
    let balance = sessionBalance(user, s.trialBucket);
    balance = s.status === "paused"
      ? closeSession({
        tx, db, s, balance, nowMs, reason: "pause_timeout",
        refund: true, serverTimestamp, cfg,
      })
      : expireLost({ tx, db, s, balance, serverTimestamp, cfg });
    tx.set(sessionRef(db, sessionId), s);
    if (uSnap.exists) {
      const update = trialQuota.balancePatch(user, s.trialBucket, balance);
      if (uSnap.data().activeBillingSessionId === sessionId) update.activeBillingSessionId = "";
      tx.update(ref, update);
    }
    return { expired: true, uid: s.uid };
  });
}

/**
 * 마감이 지난 세션만 마감 순서대로 가져와 정리한다. 정지 중인 세션도 자기
 * 마감(정지 한도)이 지나야 후보가 되므로 정상 세션이 후보를 채워 정말 끊긴
 * 세션이 밀려나는 일이 없다.
 */
async function sweepDueSessions({ db, nowMs, limit, serverTimestamp, config }) {
  const snap = await db.collection(SESSIONS)
    .where("deadlineMs", "<", nowMs)
    .orderBy("deadlineMs")
    .limit(limit)
    .get();
  let expired = 0;
  for (const doc of snap.docs) {
    const r = await expireSession({ db, sessionId: doc.id, nowMs, serverTimestamp, config });
    if (r.expired) expired += 1;
  }
  return { candidates: snap.size, expired };
}

module.exports = {
  DEFAULTS,
  HEARTBEAT_SECONDS,
  MODE_BASE_RATE,
  SESSIONS,
  endSession,
  expireSession,
  hashToken,
  heartbeat,
  newSessionId,
  pauseSession,
  rateFor,
  refreshSession,
  resolveConfig,
  resumeSession,
  rollSegment,
  settle,
  startSession,
  sweepDueSessions,
};
