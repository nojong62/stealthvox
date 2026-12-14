"use strict";

// 서버 세션 Callable·청소 스케줄러 (docs/billing_server_session_design.md §4).
// 계산은 billing_session.js가 한다. 여기는 인증·입력 검증·연결만 맡는다.
//
//   · 모두 App Check 강제(SDK 호출 전용). 옛 deductRemainingTime은 손대지 않는다.
//   · 시작만 차단 계정을 거절한다. 하트비트·정지·종료는 차단돼도 장부를 닫아야 하므로 통과.
//   · 시각은 서버 Date.now()만 쓴다. 앱이 보낸 시각은 받지도 않는다.

const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {createBlockedCache, readBlocked} = require("./block_check");
const session = require("./billing_session");
const duo = require("./billing_duo");
const {effectiveSignInProvider, isRealMemberProvider} = require("./member_registry");

const {hasTasteMarker, isAnonymousToken} = require("./taste_trial");

// 호출자의 회원 여부는 로그인 토큰으로 안다(앱이 보낸 값은 받지 않는다).
// 맛보기 체험자(익명 + 서버의 맛보기 표시)도 Duo에서는 회원처럼 자기 몫을 낸다.
const callerIsMemberOf = async (request, db) => {
  const token = request.auth && request.auth.token;
  if (isRealMemberProvider(effectiveSignInProvider(token))) return true;
  if (!isAnonymousToken(token)) return false;
  return hasTasteMarker(db, db, request.auth.uid);
};

const REGION = "asia-northeast3";
const SESSION_ID = /^[a-f0-9]{24}$/;
const REQUEST_ID = /^[A-Za-z0-9_-]{8,120}$/;
const SWEEP_BATCH = 100;
const CONFIG_DOC = "app_config/billing_session";
const CONFIG_CACHE_MS = 60 * 1000;

// 정책 값(미확정 시험값 포함)은 코드에 박지 않고 설정 문서로 덮어쓴다. 값이
// 이상하면(숫자가 아니거나 범위 밖) 그 칸은 무시하고 기본값을 쓴다.
const CONFIG_LIMITS = Object.freeze({
  reservePremium: [10, 600],
  leaseGraceMs: [0, 120000],
  freeLeaseMs: [10000, 600000],
  graceMs: [0, 600000],
  graceCooldownMs: [0, 30 * 24 * 3600 * 1000],
  maxActiveMs: [60000, 12 * 3600 * 1000],
  pauseMaxMs: [60000, 24 * 3600 * 1000],
});

function sanitizeConfig(raw) {
  const out = {};
  if (!raw || typeof raw !== "object") return out;
  for (const [key, [min, max]] of Object.entries(CONFIG_LIMITS)) {
    const value = raw[key];
    if (typeof value === "number" && Number.isFinite(value) && value >= min && value <= max) {
      out[key] = Math.floor(value);
    }
  }
  return out;
}

function requireUid(request) {
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Authentication is required.");
  return uid;
}

function text(value, max) {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}

// 종료는 순서와 무관하게 항상 처리되므로 번호가 없어도 된다(있으면 검증만 한다).
function requireSignal(request, {seqOptional = false} = {}) {
  const data = request.data || {};
  const sessionId = text(data.sessionId, 40);
  if (!SESSION_ID.test(sessionId)) {
    throw new HttpsError("invalid-argument", "sessionId is invalid.");
  }
  const seq = data.seq;
  const missing = seq === undefined || seq === null;
  if (!(seqOptional && missing) &&
      (!Number.isInteger(seq) || seq < 1 || seq > 1e9)) {
    throw new HttpsError("invalid-argument", "seq must be a positive integer.");
  }
  return {sessionId, seq: missing ? undefined : seq};
}

// 방·기록 id는 보냈을 때만 바꾼다(안 보내면 undefined, 빈 문자열은 "비움").
function optionalContext(data) {
  const out = {};
  for (const key of ["roomId", "historyId"]) {
    if (data && typeof data[key] === "string") out[key] = text(data[key], 128);
  }
  return out;
}

function createBillingSessionFunctions({admin}) {
  const db = () => admin.firestore();
  const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();
  const opts = {region: REGION, enforceAppCheck: true};
  const isBlocked = createBlockedCache({
    onError: (err) => console.warn("billing block check failed", {message: err.message}),
  });

  let configCache = {value: {}, expiresAt: 0};
  const loadConfig = async () => {
    const now = Date.now();
    if (configCache.expiresAt > now) return configCache.value;
    let value = {};
    try {
      const snap = await db().doc(CONFIG_DOC).get();
      value = snap.exists ? sanitizeConfig(snap.data()) : {};
    } catch (error) {
      console.warn("billing config read failed", {message: error.message});
    }
    configCache = {value, expiresAt: now + CONFIG_CACHE_MS};
    return value;
  };

  // checkBlocked: 하트비트·재개만 차단 계정을 가려낸다. 정지·종료는 차단돼도 장부를 닫아야 한다.
  const signal = (fn, {checkBlocked = false, seqOptional = false} = {}) => onCall(opts, async (request) => {
    const uid = requireUid(request);
    const {sessionId, seq} = requireSignal(request, {seqOptional});
    return fn({
      db: db(), uid, sessionId, seq, nowMs: Date.now(), serverTimestamp,
      callerIsMember: await callerIsMemberOf(request, db()),
      ...optionalContext(request.data),
      config: await loadConfig(),
      blocked: checkBlocked ? await isBlocked(db(), uid) : false,
    });
  });

  return {
    startBillingSession: onCall(opts, async (request) => {
      const uid = requireUid(request);
      const data = request.data || {};
      if (await readBlocked(db(), uid)) {
        throw new HttpsError("permission-denied", "This account is restricted.");
      }
      const requestId = text(data.requestId, 120);
      if (requestId && !REQUEST_ID.test(requestId)) {
        throw new HttpsError("invalid-argument", "requestId is invalid.");
      }
      return session.startSession({
        db: db(), uid,
        sessionId: session.newSessionId(),
        requestId,
        mode: text(data.mode, 40),
        tier: text(data.tier, 12),
        roomId: text(data.roomId, 128),
        historyId: text(data.historyId, 128),
        callerIsMember: await callerIsMemberOf(request, db()),
        callerIsAnonymous: isAnonymousToken(request.auth.token),
        deviceId: text(data.deviceId, 128),
        appVersion: text(data.appVersion, 32),
        resumeSessionId: text(data.resumeSessionId, 40),
        resumeToken: text(data.resumeToken, 80),
        nowMs: Date.now(),
        serverTimestamp,
        config: await loadConfig(),
      });
    }),
    billingHeartbeat: signal(session.heartbeat, {checkBlocked: true}),
    pauseBillingSession: signal(session.pauseSession),
    resumeBillingSession: signal(session.resumeSession, {checkBlocked: true}),
    rollBillingSegment: signal(session.rollSegment),
    endBillingSession: signal(session.endSession, {seqOptional: true}),
    refreshBillingSession: signal(session.refreshSession, {checkBlocked: true}),

    // Duo: 호스트가 잔액이 소진된 회원 게스트의 몫까지 대신 내기로 승인한다.
    approveDuoCover: onCall(opts, async (request) => {
      const uid = requireUid(request);
      const roomId = text((request.data || {}).roomId, 128);
      return duo.approveCover({
        db: db(), uid, roomId, callerIsMember: await callerIsMemberOf(request, db()), nowMs: Date.now(),
      });
    }),

    // 신호가 끊긴 세션을 정리한다(앱이 다시 부르지 않는 경우의 안전망).
    sweepBillingSessions: onSchedule(
      {region: REGION, schedule: "every 5 minutes", timeoutSeconds: 120},
      async () => {
        const result = await session.sweepDueSessions({
          db: db(), nowMs: Date.now(), limit: SWEEP_BATCH, serverTimestamp,
          config: await loadConfig(),
        });
        console.log("sweepBillingSessions", result);
      },
    ),
  };
}

module.exports = {createBillingSessionFunctions, sanitizeConfig};
