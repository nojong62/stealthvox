"use strict";

// 서버 세션 Callable·청소 스케줄러 (docs/billing_server_session_design.md §4).
// 계산은 billing_session.js가 한다. 여기는 인증·입력 검증·연결만 맡는다.
//
//   · 모두 App Check 강제(SDK 호출 전용). 옛 deductRemainingTime은 손대지 않는다.
//   · 시작만 차단 계정을 거절한다. 하트비트·정지·종료는 차단돼도 장부를 닫아야 하므로 통과.
//   · 시각은 서버 Date.now()만 쓴다. 앱이 보낸 시각은 받지도 않는다.

const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {readBlocked} = require("./block_check");
const session = require("./billing_session");

const REGION = "asia-northeast3";
const SESSION_ID = /^[a-f0-9]{24}$/;
const REQUEST_ID = /^[A-Za-z0-9_-]{8,120}$/;
const SWEEP_BATCH = 100;

function requireUid(request) {
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Authentication is required.");
  return uid;
}

function text(value, max) {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}

function requireSignal(request) {
  const data = request.data || {};
  const sessionId = text(data.sessionId, 40);
  if (!SESSION_ID.test(sessionId)) {
    throw new HttpsError("invalid-argument", "sessionId is invalid.");
  }
  const seq = data.seq;
  if (!Number.isInteger(seq) || seq < 1 || seq > 1e9) {
    throw new HttpsError("invalid-argument", "seq must be a positive integer.");
  }
  return {sessionId, seq};
}

function createBillingSessionFunctions({admin}) {
  const db = () => admin.firestore();
  const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();
  const opts = {region: REGION, enforceAppCheck: true};

  const signal = (fn) => onCall(opts, async (request) => {
    const uid = requireUid(request);
    const {sessionId, seq} = requireSignal(request);
    return fn({db: db(), uid, sessionId, seq, nowMs: Date.now(), serverTimestamp});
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
        deviceId: text(data.deviceId, 128),
        appVersion: text(data.appVersion, 32),
        nowMs: Date.now(),
        serverTimestamp,
      });
    }),
    billingHeartbeat: signal(session.heartbeat),
    pauseBillingSession: signal(session.pauseSession),
    resumeBillingSession: signal(session.resumeSession),
    endBillingSession: signal(session.endSession),

    // 신호가 끊긴 세션을 정리한다(앱이 다시 부르지 않는 경우의 안전망).
    sweepBillingSessions: onSchedule(
      {region: REGION, schedule: "every 5 minutes", timeoutSeconds: 120},
      async () => {
        const nowMs = Date.now();
        // 마감 여유(15초)와 정지 한도(30분) 중 큰 쪽보다 오래 지난 것만 후보로 본다.
        const cutoff = nowMs - session.LEASE_GRACE_MS;
        const snap = await db().collection(session.SESSIONS)
          .where("status", "in", ["active", "paused"])
          .where("leaseUntilMs", "<", cutoff)
          .limit(SWEEP_BATCH)
          .get();
        let expired = 0;
        for (const doc of snap.docs) {
          try {
            const r = await session.expireSession({
              db: db(), sessionId: doc.id, nowMs, serverTimestamp,
            });
            if (r.expired) expired += 1;
          } catch (error) {
            console.error("sweepBillingSessions failed", {id: doc.id, message: error.message});
          }
        }
        console.log("sweepBillingSessions", {candidates: snap.size, expired});
      },
    ),
  };
}

module.exports = {createBillingSessionFunctions};
