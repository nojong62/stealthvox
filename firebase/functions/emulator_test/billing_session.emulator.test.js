// 실제 Firestore 에뮬레이터에서 도는 통합 시험(가짜 DB로는 볼 수 없는 동시성).
// 실행: firebase emulators:exec --config firebase.test.json --project demo-sv --only firestore \
//        "node --test functions/emulator_test/*.test.js"   (firebase 폴더에서)
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("firebase-admin");
const bs = require("../billing_session");

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error("FIRESTORE_EMULATOR_HOST is not set; run through emulators:exec");
}
admin.initializeApp({ projectId: "demo-sv" });
const db = admin.firestore();
const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();

// 시험마다 에뮬레이터 데이터를 모두 비운다 — 앞 시험이 남긴 세션이 뒤 시험의
// 청소 개수·잔액에 섞이지 않게 한다.
async function clearEmulator() {
  const res = await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-sv/databases/(default)/documents`,
    { method: "DELETE" });
  if (!res.ok) throw new Error(`emulator clear failed: ${res.status}`);
}
test.beforeEach(clearEmulator);

const T0 = 1_800_000_000_000;
const sec = n => n * 1000;
let counter = 0;
const nextUid = () => `emu_user_${Date.now()}_${++counter}`;
const base = uid => ({ db, uid, serverTimestamp });

async function makeUser(uid, remainingTime, extra = {}) {
  await db.doc(`users/${uid}`).set({ remainingTime, ...extra });
}
const startFor = (uid, over = {}) => bs.startSession({
  ...base(uid), sessionId: over.sessionId || bs.newSessionId(), requestId: `req_${++counter}_xxxx`,
  mode: "circle_talk", tier: "premium", nowMs: T0, ...over,
});
const signal = (fn, uid, sessionId, seq, nowMs, over = {}) =>
  fn({ ...base(uid), sessionId, seq, nowMs, ...over });
const userOf = async uid => (await db.doc(`users/${uid}`).get()).data();
const sessionOf = async id => (await db.doc(`billing_sessions/${id}`).get()).data();

async function assertMoney(uid, sessionId, initial) {
  const user = await userOf(uid);
  const s = await sessionOf(sessionId);
  assert.equal(user.remainingTime + s.chargedPremium + s.reservedPremium, initial,
    `money not conserved: balance ${user.remainingTime} charged ${s.chargedPremium} reserved ${s.reservedPremium}`);
}

test("two devices start at the same moment: exactly one session wins", async () => {
  for (let round = 0; round < 5; round++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    const results = await Promise.all([
      startFor(uid, { sessionId: bs.newSessionId(), deviceId: "A" }),
      startFor(uid, { sessionId: bs.newSessionId(), deviceId: "B" }),
    ]);
    const winners = results.filter(r => r.ok);
    const losers = results.filter(r => !r.ok);
    assert.equal(winners.length, 1, `round ${round}: ${JSON.stringify(results)}`);
    assert.equal(losers[0].reason, "session_active");
    const user = await userOf(uid);
    assert.equal(user.remainingTime, 540, "reserved exactly once");
    assert.equal(user.activeBillingSessionId, winners[0].sessionId);
  }
});

test("heartbeat and end racing: money is conserved and the end wins", async () => {
  for (let round = 0; round < 10; round++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    const first = await startFor(uid);
    const [hb, end] = await Promise.all([
      signal(bs.heartbeat, uid, first.sessionId, 1, T0 + sec(30)),
      signal(bs.endSession, uid, first.sessionId, 2, T0 + sec(31)),
    ]);
    const s = await sessionOf(first.sessionId);
    assert.equal(s.status, "ended", `round ${round} hb=${hb.status} end=${end.status}`);
    const user = await userOf(uid);
    assert.equal(user.activeBillingSessionId, "");
    assert.equal(s.reservedPremium, 0);
    assert.equal(user.remainingTime + s.chargedPremium, 600);
  }
});

test("heartbeat racing the sweeper bills the lost lease once", async () => {
  for (let round = 0; round < 10; round++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    const first = await startFor(uid);
    const late = T0 + sec(300);
    const [hb, sweep] = await Promise.all([
      signal(bs.heartbeat, uid, first.sessionId, 1, late),
      bs.expireSession({ db, sessionId: first.sessionId, nowMs: late, serverTimestamp }),
    ]);
    const s = await sessionOf(first.sessionId);
    assert.equal(s.status, "expired", `round ${round} hb=${hb.status} sweep=${JSON.stringify(sweep)}`);
    const user = await userOf(uid);
    assert.equal(user.remainingTime, 540, "charged for the 60s lease exactly once");
    assert.equal(s.chargedPremium, 60);
    assert.equal(user.activeBillingSessionId, "");
    // 사용 기록도 한 번만
    const logs = await db.collection(`users/${uid}/usage_logs`).get();
    assert.equal(logs.size, 1);
  }
});

test("the same heartbeat sent many times at once is applied once", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  const results = await Promise.all(Array.from({ length: 6 }, () =>
    signal(bs.heartbeat, uid, first.sessionId, 1, T0 + sec(30))));
  assert.equal(results.filter(r => !r.duplicate).length, 1);
  const s = await sessionOf(first.sessionId);
  assert.equal(s.chargedPremium, 30);
  await assertMoney(uid, first.sessionId, 600);
});

test("the same end sent many times at once refunds once", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  await Promise.all(Array.from({ length: 6 }, (_, i) =>
    signal(bs.endSession, uid, first.sessionId, i + 1, T0 + sec(22))));
  const user = await userOf(uid);
  assert.equal(user.remainingTime, 578);
});

test("an end with a lower seq than a processed heartbeat still ends the session", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  await signal(bs.heartbeat, uid, first.sessionId, 6, T0 + sec(30));
  const end = await signal(bs.endSession, uid, first.sessionId, 5, T0 + sec(40));
  assert.equal(end.status, "ended");
  const late = await signal(bs.heartbeat, uid, first.sessionId, 7, T0 + sec(50));
  assert.equal(late.status, "ended");
  assert.equal((await userOf(uid)).remainingTime, 600 - 40);
});

test("pause and resume repeated many times keep the books exact", async () => {
  const uid = nextUid();
  await makeUser(uid, 1000);
  const first = await startFor(uid);
  let seq = 0;
  let now = T0;
  let activeSeconds = 0;
  for (let i = 0; i < 20; i++) {
    now += sec(10);
    activeSeconds += 10;
    await signal(bs.pauseSession, uid, first.sessionId, ++seq, now);
    now += sec(100); // 정지 중 시간은 과금되지 않는다
    await signal(bs.resumeSession, uid, first.sessionId, ++seq, now);
  }
  now += sec(5);
  activeSeconds += 5;
  await signal(bs.endSession, uid, first.sessionId, ++seq, now);
  const user = await userOf(uid);
  assert.equal(user.remainingTime, 1000 - activeSeconds);
  assert.equal((await sessionOf(first.sessionId)).reservedPremium, 0);
});

test("pause and resume racing keeps a consistent state", async () => {
  for (let round = 0; round < 10; round++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    const first = await startFor(uid);
    await signal(bs.heartbeat, uid, first.sessionId, 1, T0 + sec(10));
    await Promise.all([
      signal(bs.pauseSession, uid, first.sessionId, 2, T0 + sec(20)),
      signal(bs.resumeSession, uid, first.sessionId, 3, T0 + sec(21)),
    ]);
    const s = await sessionOf(first.sessionId);
    assert.ok(["active", "paused"].includes(s.status));
    await signal(bs.endSession, uid, first.sessionId, 4, T0 + sec(30));
    const user = await userOf(uid);
    const end = await sessionOf(first.sessionId);
    assert.equal(end.reservedPremium, 0);
    assert.equal(user.remainingTime + end.chargedPremium, 600);
  }
});

test("balance of 20s reserves 20s only; empty balance is refused", async () => {
  const low = nextUid();
  await makeUser(low, 20);
  const r = await startFor(low);
  assert.equal(r.ok, true);
  assert.equal((await sessionOf(r.sessionId)).reservedPremium, 20);
  assert.equal((await userOf(low)).remainingTime, 0);
  const empty = nextUid();
  await makeUser(empty, 0);
  assert.equal((await startFor(empty)).reason, "insufficient_balance");
});

test("blocked account cannot keep reserving through heartbeat or resume", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  const hb = await signal(bs.heartbeat, uid, first.sessionId, 1, T0 + sec(30), { blocked: true });
  assert.equal(hb.endReason, "blocked");
  assert.equal((await userOf(uid)).remainingTime, 570);
  const uid2 = nextUid();
  await makeUser(uid2, 600);
  const second = await startFor(uid2);
  await signal(bs.pauseSession, uid2, second.sessionId, 1, T0 + sec(10));
  const rs = await signal(bs.resumeSession, uid2, second.sessionId, 2, T0 + sec(20), { blocked: true });
  assert.equal(rs.reason, "blocked");
  const end = await signal(bs.endSession, uid2, second.sessionId, 3, T0 + sec(30), { blocked: true });
  assert.equal(end.status, "ended");
});

test("someone else's session id: cannot be controlled, pointer is ignored", async () => {
  const victim = nextUid();
  const attacker = nextUid();
  await makeUser(victim, 600);
  const v = await startFor(victim);
  await makeUser(attacker, 100, { activeBillingSessionId: v.sessionId });
  // 직접 제어 시도
  for (const fn of [bs.heartbeat, bs.pauseSession, bs.resumeSession, bs.endSession]) {
    const r = await signal(fn, attacker, v.sessionId, 1, T0 + sec(10));
    assert.equal(r.reason, "no_session");
  }
  // 포인터를 위조해 시작해도 남의 세션을 건드리지 않는다
  const own = await startFor(attacker);
  assert.equal(own.ok, true);
  const vs = await sessionOf(v.sessionId);
  assert.equal(vs.status, "active");
  assert.equal(vs.reservedPremium, 60);
  assert.equal((await userOf(attacker)).remainingTime, 40);
  assert.equal((await userOf(victim)).remainingTime, 540);
});

test("reconnect with the issued token re-attaches without a new reserve", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  const again = await startFor(uid, {
    sessionId: bs.newSessionId(), resumeSessionId: first.sessionId,
    resumeToken: first.resumeToken, nowMs: T0 + sec(5),
  });
  assert.equal(again.sessionId, first.sessionId);
  assert.equal((await userOf(uid)).remainingTime, 540);
  const blocked = await startFor(uid, { sessionId: bs.newSessionId(), nowMs: T0 + sec(6) });
  assert.equal(blocked.reason, "session_active");
});

test("sweeper: >100 healthy paused sessions never hide the truly due ones", async () => {
  const farFuture = T0 + sec(300);
  // 정지 중(마감은 정지 후 30분) 150개 — 아직 후보가 아니다
  const pausedUids = Array.from({ length: 150 }, () => nextUid());
  await Promise.all(pausedUids.map(async uid => {
    await makeUser(uid, 600);
    const s = await startFor(uid);
    await signal(bs.pauseSession, uid, s.sessionId, 1, T0 + sec(10));
  }));
  // 신호가 끊긴 진짜 만료 세션 5개
  const lost = [];
  for (let i = 0; i < 5; i++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    lost.push({ uid, session: await startFor(uid) });
  }
  const run = await bs.sweepDueSessions({ db, nowMs: farFuture, limit: 100, serverTimestamp });
  assert.equal(run.expired, 5, JSON.stringify(run));
  assert.equal(run.candidates, 5, "paused sessions must not be candidates");
  for (const { uid, session } of lost) {
    assert.equal((await sessionOf(session.sessionId)).status, "expired");
    assert.equal((await userOf(uid)).remainingTime, 540);
  }
  // 정지 세션은 그대로
  const one = await sessionOf((await userOf(pausedUids[0])).activeBillingSessionId);
  assert.equal(one.status, "paused");
});

test("sweeper makes progress when more than a batch is due", async () => {
  const uids = Array.from({ length: 130 }, () => nextUid());
  const sessions = [];
  await Promise.all(uids.map(async uid => {
    await makeUser(uid, 600);
    sessions.push(await startFor(uid));
  }));
  const now = T0 + sec(400);
  const first = await bs.sweepDueSessions({ db, nowMs: now, limit: 100, serverTimestamp });
  assert.equal(first.expired, 100, JSON.stringify(first));
  const second = await bs.sweepDueSessions({ db, nowMs: now, limit: 100, serverTimestamp });
  assert.equal(second.expired, 30, JSON.stringify(second));
  const left = await db.collection("billing_sessions")
    .where("deadlineMs", "<", now).limit(1).get();
  assert.equal(left.size, 0, "nothing left behind");
});

test("sweeper run twice at once never double-bills", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const s = await startFor(uid);
  const now = T0 + sec(300);
  await Promise.all([
    bs.sweepDueSessions({ db, nowMs: now, limit: 100, serverTimestamp }),
    bs.sweepDueSessions({ db, nowMs: now, limit: 100, serverTimestamp }),
  ]);
  assert.equal((await userOf(uid)).remainingTime, 540);
  assert.equal((await sessionOf(s.sessionId)).status, "expired");
});

test("starting over a paused session voids its token; it can never be resumed", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  await signal(bs.pauseSession, uid, first.sessionId, 1, T0 + sec(22));
  const second = await startFor(uid, { sessionId: bs.newSessionId(), nowMs: T0 + sec(30) });
  assert.equal(second.ok, true);
  const old = await sessionOf(first.sessionId);
  assert.equal(old.status, "ended");
  assert.equal(old.endReason, "superseded");
  assert.equal(old.resumeTokenHash, "");
  // 두 세션이 동시에 되살아나지 않는다
  const [resume, reconnect] = await Promise.all([
    signal(bs.resumeSession, uid, first.sessionId, 2, T0 + sec(40)),
    startFor(uid, {
      sessionId: bs.newSessionId(), resumeSessionId: first.sessionId,
      resumeToken: first.resumeToken, nowMs: T0 + sec(40),
    }),
  ]);
  assert.equal(resume.status, "ended");
  assert.equal(reconnect.reason, "session_active");
  assert.equal((await sessionOf(first.sessionId)).status, "ended");
  assert.equal((await userOf(uid)).activeBillingSessionId, second.sessionId);
});

test("grace eligibility is spent only when the grace really starts", async () => {
  const early = nextUid();
  await makeUser(early, 20);
  const a = await startFor(early);
  await signal(bs.endSession, early, a.sessionId, 1, T0 + sec(5));
  assert.equal((await userOf(early)).lastGraceAtMs, undefined);

  const used = nextUid();
  await makeUser(used, 20);
  const b = await startFor(used);
  const inGrace = await signal(bs.heartbeat, used, b.sessionId, 1, b.leaseUntilMs + sec(30));
  assert.equal(inGrace.status, "grace");
  assert.equal((await userOf(used)).lastGraceAtMs, b.leaseUntilMs);
  const over = await signal(bs.heartbeat, used, b.sessionId, 2, b.graceUntilMs + sec(1));
  assert.equal(over.endReason, "grace_end");
});

test("segment roll racing heartbeat and end keeps the books exact", async () => {
  for (let round = 0; round < 6; round++) {
    const uid = nextUid();
    await makeUser(uid, 600);
    const first = await startFor(uid, { roomId: "room-A" });
    await Promise.all([
      signal(bs.rollSegment, uid, first.sessionId, 1, T0 + sec(40)),
      signal(bs.heartbeat, uid, first.sessionId, 2, T0 + sec(41)),
    ]);
    await signal(bs.endSession, uid, first.sessionId, 3, T0 + sec(60));
    const user = await userOf(uid);
    const s = await sessionOf(first.sessionId);
    assert.equal(s.status, "ended");
    assert.equal(s.reservedPremium, 0);
    assert.equal(user.remainingTime + s.chargedPremium, 600, `round ${round}`);
    const logs = await db.collection(`users/${uid}/usage_logs`).get();
    const logged = logs.docs.reduce((sum, d) => sum + d.data().seconds_used, 0);
    assert.equal(logged, s.chargedPremium, "usage logs add up to exactly what was charged");
  }
});

test("a repeated segment roll in parallel logs once", async () => {
  const uid = nextUid();
  await makeUser(uid, 600);
  const first = await startFor(uid);
  await Promise.all(Array.from({ length: 5 }, () =>
    signal(bs.rollSegment, uid, first.sessionId, 1, T0 + sec(40))));
  const logs = await db.collection(`users/${uid}/usage_logs`).get();
  assert.equal(logs.size, 1);
});
