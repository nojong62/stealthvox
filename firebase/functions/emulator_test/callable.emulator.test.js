// Callable 껍데기 검증: 로그인 필수, App Check 강제, 차단 계정, 설정 문서, 청소기.
// 계산 로직은 billing_session.test.js·billing_session.emulator.test.js가 맡는다.
const test = require("node:test");
const assert = require("node:assert/strict");
const http = require("node:http");
const express = require("express");
const admin = require("firebase-admin");
const { onCall } = require("firebase-functions/v2/https");
const { createBillingSessionFunctions, sanitizeConfig } = require("../billing_session_functions");

if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  throw new Error("run through emulators:exec with firestore and auth emulators");
}
if (admin.apps.length === 0) admin.initializeApp({ projectId: "demo-sv" });
const db = admin.firestore();
const make = () => createBillingSessionFunctions({ admin });

async function clearEmulator() {
  const res = await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-sv/databases/(default)/documents`,
    { method: "DELETE" });
  if (!res.ok) throw new Error(`emulator clear failed: ${res.status}`);
}
test.beforeEach(clearEmulator);

let counter = 0;
const uidOf = () => `call_user_${Date.now()}_${++counter}`;
const run = (fn, uid, data) => fn.run({ auth: uid ? { uid, token: {} } : undefined, data, rawRequest: {} });
const hex24 = () => require("node:crypto").randomBytes(12).toString("hex");

async function idToken() {
  const res = await fetch(
    `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake`,
    { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ returnSecureToken: true }) });
  const body = await res.json();
  return { token: body.idToken, uid: body.localId };
}

// v2 onCall 함수는 (req, res) 핸들러다. 진짜 HTTP로 호출해 App Check 강제를 확인한다.
async function callOverHttp(fn, data, bearer, appCheck) {
  const app = express();
  app.use(express.json());
  app.use(fn);
  const server = http.createServer(app);
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  try {
    const headers = { "Content-Type": "application/json" };
    if (bearer) headers.Authorization = `Bearer ${bearer}`;
    if (appCheck) headers["X-Firebase-AppCheck"] = appCheck;
    const res = await fetch(`http://127.0.0.1:${server.address().port}/`, {
      method: "POST", headers, body: JSON.stringify({ data }),
    });
    return { status: res.status, body: await res.json().catch(() => ({})) };
  } finally {
    await new Promise(resolve => server.close(resolve));
  }
}

test("every callable rejects a request without a login", async () => {
  const f = make();
  for (const name of ["startBillingSession", "billingHeartbeat", "pauseBillingSession",
    "resumeBillingSession", "rollBillingSegment", "endBillingSession"]) {
    await assert.rejects(
      () => run(f[name], null, { sessionId: hex24(), seq: 1, mode: "circle_talk" }),
      error => error.code === "unauthenticated",
      name,
    );
  }
});

test("signal callables validate session id and seq", async () => {
  const f = make();
  const uid = uidOf();
  for (const bad of [
    { sessionId: "nope", seq: 1 },
    { sessionId: hex24(), seq: 0 },
    { sessionId: hex24(), seq: 1.5 },
    { sessionId: hex24(), seq: "1" },
    { sessionId: hex24() },
  ]) {
    await assert.rejects(() => run(f.billingHeartbeat, uid, bad),
      error => error.code === "invalid-argument");
  }
  await assert.rejects(() => run(f.startBillingSession, uid, { mode: "circle_talk", requestId: "bad id!" }),
    error => error.code === "invalid-argument");
});

test("App Check is enforced: a logged-in call without a token is rejected", async () => {
  const f = make();
  const { token, uid } = await idToken();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  // 대조군: 같은 방식으로 호출하되 App Check를 강제하지 않는 함수는 핸들러까지 간다.
  const control = onCall({ region: "asia-northeast3", enforceAppCheck: false },
    async request => ({ reached: true, uid: request.auth && request.auth.uid }));
  const ok = await callOverHttp(control, {}, token);
  assert.equal(ok.status, 200, JSON.stringify(ok.body));
  assert.equal(ok.body.result.reached, true);
  assert.equal(ok.body.result.uid, uid);

  for (const name of ["startBillingSession", "billingHeartbeat", "pauseBillingSession",
    "resumeBillingSession", "rollBillingSegment", "endBillingSession"]) {
    const res = await callOverHttp(f[name], { mode: "circle_talk", sessionId: hex24(), seq: 1 }, token);
    assert.notEqual(res.status, 200, `${name} must not reach the handler without App Check`);
    assert.ok(res.status === 401 || res.status === 403, `${name}: ${res.status} ${JSON.stringify(res.body)}`);
  }
  // 로그인 없이 + App Check 헤더만 위조해도 거절
  const forged = await callOverHttp(f.startBillingSession, { mode: "circle_talk" }, token, "forged-token");
  assert.ok(forged.status === 401 || forged.status === 403);
  const balance = (await db.doc(`users/${uid}`).get()).data().remainingTime;
  assert.equal(balance, 600, "nothing was reserved");
});

test("start through the callable reserves and returns a resume token once", async () => {
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  const r = await run(f.startBillingSession, uid, { mode: "circle_talk", tier: "premium", requestId: "req_abcdef12" });
  assert.equal(r.ok, true);
  assert.ok(r.resumeToken && r.sessionId);
  assert.equal((await db.doc(`users/${uid}`).get()).data().remainingTime, 540);
  const again = await run(f.startBillingSession, uid, { mode: "circle_talk", mode2: 1 });
  assert.equal(again.reason, "session_active");
});

test("blocked account: start is denied, heartbeat closes with 'blocked'", async () => {
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  const started = await run(f.startBillingSession, uid, { mode: "circle_talk" });
  assert.equal(started.ok, true);
  await db.doc(`user_flags/${uid}`).set({ blocked: true });
  // 차단 캐시는 인스턴스 메모리라 새 인스턴스로 확인한다
  const fresh = make();
  const hb = await run(fresh.billingHeartbeat, uid, { sessionId: started.sessionId, seq: 1 });
  assert.equal(hb.endReason, "blocked");
  await assert.rejects(() => run(fresh.startBillingSession, uid, { mode: "circle_talk" }),
    error => error.code === "permission-denied");
});

test("config document overrides defaults and ignores bad values", async () => {
  assert.deepEqual(sanitizeConfig({ graceCooldownMs: 1000, graceMs: "x", reservePremium: 1, bogus: 5 }),
    { graceCooldownMs: 1000 });
  assert.deepEqual(sanitizeConfig(null), {});
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 20, lastGraceAtMs: Date.now() - 60 * 1000 });
  await db.doc("app_config/billing_session").set({ graceCooldownMs: 30 * 1000 });
  const r = await run(f.startBillingSession, uid, { mode: "circle_talk" });
  assert.ok(r.graceUntilMs, "30s cooldown from config let the grace open");
  const uid2 = uidOf();
  const strict = make(); // 설정이 없는 새 인스턴스 캐시는 아래에서 문서를 지운 뒤 읽는다
  await db.doc("app_config/billing_session").delete();
  await db.doc(`users/${uid2}`).set({ remainingTime: 20, lastGraceAtMs: Date.now() - 60 * 1000 });
  const r2 = await run(strict.startBillingSession, uid2, { mode: "circle_talk" });
  assert.equal(r2.graceUntilMs, null, "default 24h cooldown applies when no config document exists");
});

test("the scheduled sweeper function cleans a lost session and is safe to run twice", async () => {
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  const started = await run(f.startBillingSession, uid, { mode: "circle_talk" });
  // 마감을 과거로 돌려 놓는다(서버 시계를 바꿀 수 없으므로 문서 값을 조정)
  await db.doc(`billing_sessions/${started.sessionId}`).update({
    leaseUntilMs: Date.now() - 600000, deadlineMs: Date.now() - 500000,
    lastSettledAtMs: Date.now() - 660000,
  });
  await Promise.all([f.sweepBillingSessions.run({}), f.sweepBillingSessions.run({})]);
  const s = (await db.doc(`billing_sessions/${started.sessionId}`).get()).data();
  assert.equal(s.status, "expired");
  assert.equal((await db.doc(`users/${uid}`).get()).data().activeBillingSessionId, "");
  assert.equal((await db.doc(`users/${uid}`).get()).data().remainingTime, 540, "billed once");
});

test("end needs no seq, the other signals still do", async () => {
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  const started = await run(f.startBillingSession, uid, { mode: "circle_talk" });
  for (const name of ["billingHeartbeat", "pauseBillingSession", "resumeBillingSession", "rollBillingSegment"]) {
    await assert.rejects(() => run(f[name], uid, { sessionId: started.sessionId }),
      error => error.code === "invalid-argument", name);
  }
  const end = await run(f.endBillingSession, uid, { sessionId: started.sessionId });
  assert.equal(end.status, "ended");
  await assert.rejects(() => run(f.endBillingSession, uid, { sessionId: started.sessionId, seq: 0 }),
    error => error.code === "invalid-argument");
});

test("roomId and historyId pass through the callables; roll writes the usage log", async () => {
  const f = make();
  const uid = uidOf();
  await db.doc(`users/${uid}`).set({ remainingTime: 600 });
  const started = await run(f.startBillingSession, uid, { mode: "circle_talk" });
  assert.ok(started.reservedPremium > 0 && started.serverNowMs > 0);
  await run(f.billingHeartbeat, uid, { sessionId: started.sessionId, seq: 1, roomId: "room-A", historyId: "h-A" });
  let s = (await db.doc(`billing_sessions/${started.sessionId}`).get()).data();
  assert.equal(s.roomId, "room-A");
  assert.equal(s.historyId, "h-A");
  // 사용 시간이 생기도록 정산 기준 시각을 과거로 돌린다
  await db.doc(`billing_sessions/${started.sessionId}`).update({
    lastSettledAtMs: Date.now() - 20000, leaseUntilMs: Date.now() + 40000,
    deadlineMs: Date.now() + 55000,
  });
  const rolled = await run(f.rollBillingSegment, uid, { sessionId: started.sessionId, seq: 2 });
  assert.ok(rolled.segmentSecondsUsed >= 19, JSON.stringify(rolled));
  const logs = await db.collection(`users/${uid}/usage_logs`).get();
  assert.equal(logs.size, 1);
  assert.equal(logs.docs[0].data().room_id, "room-A");
  s = (await db.doc(`billing_sessions/${started.sessionId}`).get()).data();
  assert.equal(s.status, "active");
  // 길이 제한(128자)
  await run(f.billingHeartbeat, uid, { sessionId: started.sessionId, seq: 3, roomId: "x".repeat(300) });
  s = (await db.doc(`billing_sessions/${started.sessionId}`).get()).data();
  assert.equal(s.roomId.length, 128);
});
