const test = require("node:test");
const assert = require("node:assert/strict");
const bs = require("../billing_session");

class FakeRef {
  constructor(db, path) { this.db = db; this.path = path; }
}

class FakeDb {
  constructor(docs = {}) {
    this.docs = new Map(Object.entries(docs).map(([k, v]) => [k, structuredClone(v)]));
  }
  doc(path) { return new FakeRef(this, path); }
  async runTransaction(run) {
    // 실제 트랜잭션처럼 쓰기를 모았다가 끝에 반영한다(읽기는 시작 시점 값).
    const writes = [];
    const tx = {
      get: async ref => {
        const value = this.docs.get(ref.path);
        return { exists: value !== undefined, data: () => structuredClone(value) };
      },
      set: (ref, value) => writes.push(["set", ref.path, structuredClone(value)]),
      update: (ref, value) => writes.push(["update", ref.path, structuredClone(value)]),
    };
    const result = await run(tx);
    for (const [kind, path, value] of writes) {
      this.docs.set(path, kind === "set" ? value : { ...this.docs.get(path), ...value });
    }
    return result;
  }
  user(uid) { return this.docs.get(`users/${uid}`); }
  session(id) { return this.docs.get(`billing_sessions/${id}`); }
  logs(uid) {
    return [...this.docs.entries()]
      .filter(([k]) => k.startsWith(`users/${uid}/usage_logs/`)).map(([, v]) => v);
  }
}

const T0 = 1_800_000_000_000;
const sec = n => n * 1000;
const base = db => ({ db, uid: "u1", serverTimestamp: () => "ts" });

async function start(db, over = {}) {
  return bs.startSession({
    ...base(db), sessionId: "s1", requestId: "r1", mode: "circle_talk",
    tier: "premium", nowMs: T0, ...over,
  });
}
const call = (fn, db, nowMs, seq, over = {}) =>
  fn({ ...base(db), sessionId: "s1", seq, nowMs, ...over });

const dbWith = (remainingTime, extra = {}) =>
  new FakeDb({ "users/u1": { remainingTime, ...extra } });

test("start reserves 60 premium seconds and grants a 60s lease", async () => {
  const db = dbWith(600);
  const r = await start(db);
  assert.equal(r.ok, true);
  assert.equal(r.status, "active");
  assert.equal(r.leaseUntilMs, T0 + sec(60));
  assert.equal(db.user("u1").remainingTime, 540);
  assert.equal(db.user("u1").activeBillingSessionId, "s1");
});

test("heartbeat settles elapsed time and tops up only the shortfall", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.heartbeat, db, T0 + sec(30), 1);
  assert.equal(r.ok, true);
  assert.equal(db.session("s1").chargedPremium, 30);
  assert.equal(db.session("s1").reservedPremium, 60);
  assert.equal(db.user("u1").remainingTime, 510); // 600 - 30 used - 60 reserved
  assert.equal(r.leaseUntilMs, T0 + sec(30) + sec(60));
});

test("normal pause bills to the server receive time and refunds the rest", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.pauseSession, db, T0 + sec(22), 1);
  assert.equal(r.status, "paused");
  assert.equal(db.user("u1").remainingTime, 578); // 22 charged, 38 refunded
  assert.equal(db.session("s1").reservedPremium, 0);
  const logs = db.logs("u1");
  assert.equal(logs.length, 1);
  assert.equal(logs[0].seconds_used, 22);
});

test("resend of the same pause does not refund or charge twice", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const again = await call(bs.pauseSession, db, T0 + sec(40), 1);
  assert.equal(again.duplicate, true);
  assert.equal(db.user("u1").remainingTime, 578);
  assert.equal(db.logs("u1").length, 1);
});

test("resume re-reserves from the current balance", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const r = await call(bs.resumeSession, db, T0 + sec(100), 2);
  assert.equal(r.status, "active");
  assert.equal(db.user("u1").remainingTime, 518); // 578 - 60
  assert.equal(db.session("s1").lastSettledAtMs, T0 + sec(100));
});

test("pause time is not billed after the pause", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(20), 1);
  await call(bs.resumeSession, db, T0 + sec(500), 2);
  const r = await call(bs.endSession, db, T0 + sec(510), 3);
  assert.equal(r.status, "ended");
  assert.equal(db.user("u1").remainingTime, 600 - 20 - 10);
});

test("normal end refunds unused reservation; resend is harmless", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.endSession, db, T0 + sec(22), 1);
  assert.equal(r.status, "ended");
  assert.equal(db.user("u1").remainingTime, 578);
  assert.equal(db.user("u1").activeBillingSessionId, "");
  const again = await call(bs.endSession, db, T0 + sec(99), 2);
  assert.equal(again.status, "ended");
  assert.equal(db.user("u1").remainingTime, 578);
});

test("duplicate heartbeat seq returns the stored result without re-settling", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 1);
  const bal = db.user("u1").remainingTime;
  const again = await call(bs.heartbeat, db, T0 + sec(31), 1);
  assert.equal(again.duplicate, true);
  assert.equal(db.user("u1").remainingTime, bal);
});

test("lost signal: billed through the reserved lease, no refund", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.heartbeat, db, T0 + sec(200), 1);
  assert.equal(r.status, "expired");
  assert.equal(db.user("u1").remainingTime, 540); // 60 reserved all consumed
  assert.equal(db.user("u1").activeBillingSessionId, "");
  assert.equal(db.logs("u1")[0].seconds_used, 60);
});

test("a late-but-within-grace heartbeat keeps the session alive", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.heartbeat, db, T0 + sec(70), 1);
  assert.equal(r.status, "active");
});

test("basic tier consumes half the premium seconds", async () => {
  const db = dbWith(600);
  const r = await start(db, { tier: "basic" });
  assert.equal(r.rate, 0.5);
  assert.equal(r.leaseUntilMs, T0 + sec(120));
  await call(bs.endSession, db, T0 + sec(40), 1);
  assert.equal(db.user("u1").remainingTime, 580); // 40s * 0.5 = 20
});

test("no balance and unsupported modes are refused", async () => {
  const empty = dbWith(0);
  assert.equal((await start(empty)).reason, "insufficient_balance");
  const db = dbWith(600);
  assert.equal((await start(db, { mode: "duo" })).reason, "unsupported_mode");
  assert.equal(db.user("u1").remainingTime, 600);
});

test("a second start supersedes the first and refunds its reservation", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(10) });
  assert.equal(r.ok, true);
  assert.equal(db.session("s1").status, "ended");
  assert.equal(db.session("s1").endReason, "superseded");
  assert.equal(db.user("u1").activeBillingSessionId, "s2");
  assert.equal(db.user("u1").remainingTime, 600 - 10 - 60);
});

test("same start request retried returns the live session without a second reserve", async () => {
  const db = dbWith(600);
  await start(db);
  const again = await start(db, { sessionId: "other", nowMs: T0 + sec(1) });
  assert.equal(again.sessionId, "s1");
  assert.equal(db.user("u1").remainingTime, 540);
});

test("grace: partial reservation opens 180s free time once", async () => {
  const db = dbWith(70);
  await start(db); // reserve 60, balance 10
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1); // settle 30, top up 10 only
  assert.equal(db.user("u1").remainingTime, 0);
  assert.ok(hb.graceUntilMs > hb.leaseUntilMs);
  assert.equal(db.user("u1").lastGraceAtMs, T0 + sec(30));
  const inGrace = await call(bs.heartbeat, db, hb.leaseUntilMs + sec(60), 2);
  assert.equal(inGrace.status, "grace");
  assert.equal(db.user("u1").remainingTime, 0);
  assert.equal(db.session("s1").chargedPremium, 70);
  const over = await call(bs.heartbeat, db, hb.graceUntilMs + sec(1), 3);
  assert.equal(over.status, "ended");
  assert.equal(over.endReason, "grace_end");
  assert.equal(db.user("u1").activeBillingSessionId, "");
});

test("grace cannot be repeated within 24 hours", async () => {
  const db = dbWith(65, { lastGraceAtMs: T0 - sec(60) });
  await start(db); // reserve 60, balance 5
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1);
  assert.equal(hb.graceUntilMs, null);
  const over = await call(bs.heartbeat, db, hb.leaseUntilMs + sec(5), 2);
  assert.equal(over.status, "ended");
  assert.equal(over.endReason, "balance");
});

test("topping up during grace resumes normal billing", async () => {
  const db = dbWith(70);
  await start(db);
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1);
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 500 });
  const r = await call(bs.heartbeat, db, hb.leaseUntilMs + sec(20), 2);
  assert.equal(r.status, "active");
  assert.equal(r.graceUntilMs, null);
  assert.equal(db.user("u1").remainingTime, 440);
});

test("pausing before the grace was used gives the eligibility back", async () => {
  const db = dbWith(70);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 1);
  assert.equal(db.user("u1").lastGraceAtMs, T0 + sec(30));
  await call(bs.pauseSession, db, T0 + sec(35), 2);
  assert.equal(db.user("u1").lastGraceAtMs, 0);
});

test("resume is refused without balance", async () => {
  const db = dbWith(60);
  await start(db); // balance 0
  await call(bs.pauseSession, db, T0 + sec(10), 1); // refund 50 -> 50
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 0 });
  const r = await call(bs.resumeSession, db, T0 + sec(20), 2);
  assert.equal(r.ok, false);
  assert.equal(r.reason, "insufficient_balance");
});

test("a session is closed at the maximum active time", async () => {
  const db = dbWith(100000);
  await start(db);
  let now = T0;
  let seq = 0;
  let last;
  while (now < T0 + bs.MAX_ACTIVE_MS + sec(60)) {
    now += sec(30);
    last = await call(bs.heartbeat, db, now, ++seq);
    if (last.status !== "active") break;
  }
  assert.equal(last.endReason, "max_duration");
});

test("another account cannot touch the session", async () => {
  const db = new FakeDb({ "users/u1": { remainingTime: 600 }, "users/u2": { remainingTime: 600 } });
  await start(db);
  const r = await bs.endSession({ ...base(db), uid: "u2", sessionId: "s1", seq: 1, nowMs: T0 + sec(5) });
  assert.equal(r.reason, "no_session");
  assert.equal(db.user("u1").remainingTime, 540);
});

test("sweeper expires a session whose signal stopped", async () => {
  const db = dbWith(600);
  await start(db);
  const early = await bs.expireSession({ ...base(db), sessionId: "s1", nowMs: T0 + sec(30) });
  assert.equal(early.expired, false);
  const late = await bs.expireSession({ ...base(db), sessionId: "s1", nowMs: T0 + sec(500) });
  assert.equal(late.expired, true);
  assert.equal(db.session("s1").status, "expired");
  assert.equal(db.user("u1").remainingTime, 540);
  assert.equal(db.user("u1").activeBillingSessionId, "");
});

test("an expired paused session needs no money movement", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const r = await bs.expireSession({ ...base(db), sessionId: "s1", nowMs: T0 + bs.PAUSE_MAX_MS + sec(60) });
  assert.equal(r.expired, true);
  assert.equal(db.user("u1").remainingTime, 578);
});

test("total money is conserved across a messy sequence", async () => {
  const db = dbWith(1000);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 1);
  await call(bs.pauseSession, db, T0 + sec(50), 2);
  await call(bs.resumeSession, db, T0 + sec(300), 3);
  await call(bs.heartbeat, db, T0 + sec(330), 4);
  await call(bs.endSession, db, T0 + sec(345), 5);
  const charged = db.session("s1").chargedPremium;
  assert.equal(db.user("u1").remainingTime + charged, 1000);
  assert.equal(db.session("s1").reservedPremium, 0);
  assert.equal(charged, 50 + 45);
});
