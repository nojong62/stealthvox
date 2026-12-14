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
  assert.equal((await start(db, { mode: "karaoke" })).reason, "unsupported_mode");
  assert.equal(db.user("u1").remainingTime, 600);
});

test("a live session blocks a second start from another device", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(10) });
  assert.equal(r.ok, false);
  assert.equal(r.reason, "session_active");
  assert.ok(r.retryAfterMs > 0);
  assert.equal(db.session("s2"), undefined);
  assert.equal(db.session("s1").status, "active");
  assert.equal(db.user("u1").remainingTime, 540);
});

test("reconnect needs the server-issued token, not just a device id", async () => {
  const db = dbWith(600);
  const first = await start(db, { deviceId: "dev-A" });
  assert.ok(first.resumeToken);
  // 같은 deviceId라도 표가 없으면 거절
  const noToken = await start(db, { sessionId: "s2", requestId: "r2", deviceId: "dev-A", nowMs: T0 + sec(5) });
  assert.equal(noToken.reason, "session_active");
  const wrong = await start(db, {
    sessionId: "s2", requestId: "r2", resumeSessionId: "s1", resumeToken: "forged",
    nowMs: T0 + sec(5),
  });
  assert.equal(wrong.reason, "session_active");
  // 올바른 표는 새 세션을 만들지 않고 기존 세션에 다시 붙고, 표는 새로 발급된다
  const ok = await start(db, {
    sessionId: "s3", requestId: "r3", resumeSessionId: "s1", resumeToken: first.resumeToken,
    nowMs: T0 + sec(8),
  });
  assert.equal(ok.ok, true);
  assert.equal(ok.sessionId, "s1");
  assert.equal(ok.reconnected, true);
  assert.notEqual(ok.resumeToken, first.resumeToken);
  assert.equal(db.session("s3"), undefined);
  assert.equal(db.user("u1").remainingTime, 540);
  // 옛 표는 더 이상 통하지 않는다
  const replay = await start(db, {
    sessionId: "s4", requestId: "r4", resumeSessionId: "s1", resumeToken: first.resumeToken,
    nowMs: T0 + sec(9),
  });
  assert.equal(replay.reason, "session_active");
});

test("the resume token is never stored in plain text", async () => {
  const db = dbWith(600);
  const first = await start(db);
  const stored = JSON.stringify(db.session("s1"));
  assert.ok(!stored.includes(first.resumeToken));
  assert.equal(db.session("s1").resumeTokenHash, bs.hashToken(first.resumeToken));
});

test("an expired session is settled first, then the new start is allowed", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(300) });
  assert.equal(r.ok, true);
  assert.equal(db.session("s1").status, "expired");
  assert.equal(db.session("s1").endReason, "lease_expired");
  assert.equal(db.user("u1").activeBillingSessionId, "s2");
  assert.equal(db.user("u1").remainingTime, 600 - 60 - 60); // 끊긴 세션 60 + 새 예약 60
});

test("a paused session does not block another start (no money is held)", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const r = await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(30) });
  assert.equal(r.ok, true);
  assert.equal(db.session("s1").endReason, "superseded");
  assert.equal(db.user("u1").remainingTime, 578 - 60);
});

test("a pointer to someone else's session is never acted on", async () => {
  const db = new FakeDb({
    "users/u1": { remainingTime: 100, activeBillingSessionId: "victim-session" },
    "users/u2": { remainingTime: 0 },
  });
  // u2의 살아 있는 세션(예약 60 보유)
  await bs.startSession({
    db, uid: "u2", sessionId: "victim-session", requestId: "rv", mode: "circle_talk",
    tier: "premium", nowMs: T0, serverTimestamp: () => "ts",
  }).catch(() => {});
  db.docs.set("users/u2", { remainingTime: 0 });
  db.docs.set("billing_sessions/victim-session", {
    sessionId: "victim-session", uid: "u2", mode: "circle_talk", status: "active", rate: 1,
    reservedPremium: 60, chargedPremium: 0, activeMs: 0, loggedPremium: 0, loggedActiveMs: 0,
    logSeq: 0, lastSeq: 0, startedAtMs: T0, lastSettledAtMs: T0, leaseUntilMs: T0 + sec(60),
    graceUntilMs: 0, deadlineMs: T0 + sec(75), resumeTokenHash: "x", endReason: "",
  });
  const r = await start(db);
  assert.equal(r.ok, true);
  assert.equal(db.session("victim-session").status, "active");
  assert.equal(db.session("victim-session").reservedPremium, 60);
  assert.equal(db.user("u1").remainingTime, 40); // 내 잔액에 남의 예약이 섞이지 않는다
  assert.equal(db.user("u2").remainingTime, 0);
});

test("same start request retried returns the live session with a fresh token", async () => {
  const db = dbWith(600);
  const first = await start(db);
  const again = await start(db, { sessionId: "other", nowMs: T0 + sec(1) });
  assert.equal(again.sessionId, "s1");
  assert.equal(again.reconnected, true);
  assert.notEqual(again.resumeToken, first.resumeToken);
  assert.equal(db.user("u1").remainingTime, 540);
});

test("grace: partial reservation opens 180s free time once", async () => {
  const db = dbWith(70);
  await start(db); // reserve 60, balance 10
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1); // settle 30, top up 10 only
  assert.equal(db.user("u1").remainingTime, 0);
  assert.ok(hb.graceUntilMs > hb.leaseUntilMs);
  assert.equal(db.user("u1").lastGraceAtMs, undefined, "eligibility is not spent when only armed");
  const inGrace = await call(bs.heartbeat, db, hb.leaseUntilMs + sec(60), 2);
  assert.equal(inGrace.status, "grace");
  assert.equal(db.user("u1").lastGraceAtMs, hb.leaseUntilMs, "spent when the grace actually starts");
  assert.equal(db.user("u1").remainingTime, 0);
  assert.equal(db.session("s1").chargedPremium, 70);
  const over = await call(bs.heartbeat, db, hb.graceUntilMs + sec(1), 3);
  assert.equal(over.status, "ended");
  assert.equal(over.endReason, "grace_end");
  assert.equal(db.user("u1").activeBillingSessionId, "");
});

test("grace cannot be repeated within the 60 minute cooldown", async () => {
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

test("pausing before the grace started leaves the eligibility untouched", async () => {
  const db = dbWith(70);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 1);
  await call(bs.pauseSession, db, T0 + sec(35), 2);
  assert.equal(db.user("u1").lastGraceAtMs, undefined);
  assert.equal(db.session("s1").graceUntilMs, 0);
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
  while (now < T0 + bs.DEFAULTS.maxActiveMs + sec(60)) {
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
  const r = await bs.expireSession({ ...base(db), sessionId: "s1", nowMs: T0 + bs.DEFAULTS.pauseMaxMs + sec(60) });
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

test("balance of 20s reserves only 20s, never more than the balance", async () => {
  const db = dbWith(20);
  const r = await start(db);
  assert.equal(r.ok, true);
  assert.equal(db.session("s1").reservedPremium, 20);
  assert.equal(r.leaseUntilMs, T0 + sec(20));
  assert.equal(db.user("u1").remainingTime, 0);
  assert.ok(db.session("s1").graceUntilMs > r.leaseUntilMs);
});

test("balance of 1s and 59s both start and never go negative", async () => {
  for (const balance of [1, 59]) {
    const db = dbWith(balance);
    const r = await start(db);
    assert.equal(r.ok, true, `balance ${balance}`);
    assert.equal(db.session("s1").reservedPremium, balance);
    assert.equal(db.user("u1").remainingTime, 0);
  }
});

test("a delayed end request still closes the session whatever its seq", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 6);
  const r = await call(bs.endSession, db, T0 + sec(40), 5); // 더 낮은 번호
  assert.equal(r.status, "ended");
  assert.equal(db.user("u1").activeBillingSessionId, "");
  assert.equal(db.user("u1").remainingTime, 600 - 40);
});

test("a late heartbeat cannot revive an ended session", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.endSession, db, T0 + sec(40), 1);
  const bal = db.user("u1").remainingTime;
  const r = await call(bs.heartbeat, db, T0 + sec(50), 9);
  assert.equal(r.status, "ended");
  assert.equal(db.session("s1").status, "ended");
  assert.equal(db.user("u1").remainingTime, bal);
});

test("a stale delayed pause after a resume is ignored", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(10), 1);
  await call(bs.resumeSession, db, T0 + sec(20), 2);
  const stale = await call(bs.pauseSession, db, T0 + sec(25), 1);
  assert.equal(stale.duplicate, true);
  assert.equal(db.session("s1").status, "active");
});

test("blocked account: heartbeat reserves nothing more, resume is refused", async () => {
  const db = dbWith(600);
  await start(db);
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1, { blocked: true });
  assert.equal(hb.status, "ended");
  assert.equal(hb.endReason, "blocked");
  assert.equal(db.user("u1").remainingTime, 570); // 30 used, rest refunded
  const db2 = dbWith(600);
  await start(db2);
  await call(bs.pauseSession, db2, T0 + sec(10), 1);
  const rs = await call(bs.resumeSession, db2, T0 + sec(20), 2, { blocked: true });
  assert.equal(rs.ok, false);
  assert.equal(rs.reason, "blocked");
  assert.equal(db2.session("s1").status, "paused");
  // 정지와 종료는 차단돼도 장부를 닫는다
  const end = await call(bs.endSession, db2, T0 + sec(30), 3, { blocked: true });
  assert.equal(end.status, "ended");
});

test("the grace cooldown comes from config; the default is 60 minutes", async () => {
  const lastGrace = T0 - sec(60);
  const strict = dbWith(20, { lastGraceAtMs: lastGrace });
  await start(strict);
  assert.equal(strict.session("s1").graceUntilMs, 0);
  const lenient = dbWith(20, { lastGraceAtMs: lastGrace });
  await bs.startSession({
    ...base(lenient), sessionId: "s1", requestId: "r1", mode: "circle_talk",
    tier: "premium", nowMs: T0, config: { graceCooldownMs: 30 * 1000 },
  });
  assert.ok(lenient.session("s1").graceUntilMs > 0);
});

test("every live session has a deadline; ended sessions have none", async () => {
  const db = dbWith(600);
  await start(db);
  assert.equal(db.session("s1").deadlineMs, T0 + sec(60) + bs.DEFAULTS.leaseGraceMs);
  await call(bs.pauseSession, db, T0 + sec(10), 1);
  assert.equal(db.session("s1").deadlineMs, T0 + sec(10) + bs.DEFAULTS.pauseMaxMs);
  await call(bs.endSession, db, T0 + sec(20), 2);
  assert.equal(db.session("s1").deadlineMs, null);
});

test("starting over a paused session voids its reconnect token and it can never resume", async () => {
  const db = dbWith(600);
  const first = await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const second = await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(30) });
  assert.equal(second.ok, true);
  assert.equal(db.session("s1").status, "ended");
  assert.equal(db.session("s1").endReason, "superseded");
  assert.equal(db.session("s1").resumeTokenHash, "");
  // 옛 세션은 재개도 하트비트도 되살릴 수 없다
  const resume = await call(bs.resumeSession, db, T0 + sec(40), 2);
  assert.equal(resume.status, "ended");
  assert.equal(db.session("s1").status, "ended");
  assert.equal(db.session("s2").status, "active");
  // 옛 표로 재연결해도 새 세션과 섞이지 않는다(옛 표는 더 이상 라이브 세션을 가리키지 않음)
  const reuse = await start(db, {
    sessionId: "s3", requestId: "r3", resumeSessionId: "s1",
    resumeToken: first.resumeToken, nowMs: T0 + sec(50),
  });
  assert.equal(reuse.reason, "session_active"); // 살아 있는 건 s2 하나뿐
  assert.equal(db.user("u1").activeBillingSessionId, "s2");
});

test("ending a 20s session early never spends the grace eligibility", async () => {
  const db = dbWith(20);
  await start(db); // 부분 예약 → 유예 준비만
  await call(bs.endSession, db, T0 + sec(5), 1);
  assert.equal(db.user("u1").lastGraceAtMs, undefined);
  // 곧바로 다시 충전해 시작하면 유예 자격이 그대로 있다
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 20 });
  await start(db, { sessionId: "s2", requestId: "r2", nowMs: T0 + sec(10) });
  assert.ok(db.session("s2").graceUntilMs > 0);
});

test("a top-up before the reservation ends cancels the grace without spending it", async () => {
  const db = dbWith(70);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 1); // 부분 예약 → 유예 준비
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 500 });
  const r = await call(bs.heartbeat, db, T0 + sec(40), 2); // 예약이 아직 남은 시점
  assert.equal(r.graceUntilMs, null);
  assert.equal(db.user("u1").lastGraceAtMs, undefined);
});

test("ending inside the grace spends the eligibility; the next grace waits 60 minutes", async () => {
  const db = dbWith(20);
  const r = await start(db);
  await call(bs.endSession, db, r.leaseUntilMs + sec(30), 1); // 유예 중 종료
  assert.equal(db.user("u1").lastGraceAtMs, r.leaseUntilMs);
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 20 });
  await start(db, { sessionId: "s2", requestId: "r2", nowMs: r.leaseUntilMs + sec(60) });
  assert.equal(db.session("s2").graceUntilMs, 0, "within 60 minutes: no grace");
  await call(bs.endSession, db, r.leaseUntilMs + sec(70), 1, { sessionId: "s2" });
  db.docs.set("users/u1", { ...db.user("u1"), remainingTime: 20 });
  const later = r.leaseUntilMs + 61 * 60 * 1000;
  await start(db, { sessionId: "s3", requestId: "r3", nowMs: later });
  assert.ok(db.session("s3").graceUntilMs > 0, "after 60 minutes: grace is available again");
});

// ── 앱 연동용 보완(응답 필드·세션 도중 방 id·구간 정산) ────────────────────
test("responses carry the reserved seconds and the server clock", async () => {
  const db = dbWith(600);
  const r = await start(db);
  assert.equal(r.reservedPremium, 60);
  assert.equal(r.serverNowMs, T0);
  assert.equal(r.remainingTime + r.reservedPremium, 600, "display balance is unchanged by the reservation");
  const hb = await call(bs.heartbeat, db, T0 + sec(30), 1);
  assert.equal(hb.serverNowMs, T0 + sec(30));
  assert.equal(hb.remainingTime + hb.reservedPremium, 570);
  const paused = await call(bs.pauseSession, db, T0 + sec(40), 2);
  assert.equal(paused.reservedPremium, 0);
  assert.equal(paused.remainingTime, 560);
});

test("room and history ids sent mid-session are used by the usage log of that segment", async () => {
  const db = dbWith(600);
  await start(db); // 방이 아직 없다
  await call(bs.heartbeat, db, T0 + sec(30), 1, { roomId: "room-A", historyId: "hist-A" });
  assert.equal(db.session("s1").roomId, "room-A");
  await call(bs.endSession, db, T0 + sec(50), 2);
  const [log] = db.logs("u1");
  assert.equal(log.room_id, "room-A");
  assert.equal(log.seconds_used, 50);
});

test("an id that is not sent stays unchanged; an empty string clears it", async () => {
  const db = dbWith(600);
  await start(db, { roomId: "room-A" });
  await call(bs.heartbeat, db, T0 + sec(10), 1);
  assert.equal(db.session("s1").roomId, "room-A");
  await call(bs.heartbeat, db, T0 + sec(20), 2, { roomId: "" });
  assert.equal(db.session("s1").roomId, "");
});

test("ids on a stale request are ignored", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.heartbeat, db, T0 + sec(30), 5, { roomId: "room-new" });
  await call(bs.heartbeat, db, T0 + sec(31), 3, { roomId: "room-stale" });
  assert.equal(db.session("s1").roomId, "room-new");
});

test("segment roll logs the old room, keeps the session and reservation", async () => {
  const db = dbWith(600);
  await start(db, { roomId: "room-A" });
  const r = await call(bs.rollSegment, db, T0 + sec(40), 1);
  assert.equal(r.status, "active");
  assert.equal(r.segmentSecondsUsed, 40);
  assert.equal(db.logs("u1").length, 1);
  assert.equal(db.logs("u1")[0].room_id, "room-A");
  assert.equal(db.session("s1").status, "active");
  assert.equal(db.session("s1").reservedPremium, 20, "60 reserved − 40 used, nothing refunded");
  // 새 방 id는 다음 신호에 실려 오고, 이어지는 구간은 새 방에 붙는다
  await call(bs.heartbeat, db, T0 + sec(45), 2, { roomId: "room-B" });
  await call(bs.endSession, db, T0 + sec(70), 3);
  const logs = db.logs("u1");
  assert.equal(logs.length, 2);
  assert.deepEqual(logs.map(l => [l.room_id, l.seconds_used]).sort(), [["room-A", 40], ["room-B", 30]]);
  assert.equal(db.user("u1").remainingTime, 600 - 70);
});

test("segment roll twice with the same seq logs once", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.rollSegment, db, T0 + sec(40), 1);
  const again = await call(bs.rollSegment, db, T0 + sec(41), 1);
  assert.equal(again.duplicate, true);
  assert.equal(db.logs("u1").length, 1);
});

test("segment roll on a paused or ended session does nothing and never errors", async () => {
  const db = dbWith(600);
  await start(db);
  await call(bs.pauseSession, db, T0 + sec(22), 1);
  const paused = await call(bs.rollSegment, db, T0 + sec(30), 2);
  assert.equal(paused.segmentSecondsUsed, 0);
  assert.equal(db.logs("u1").length, 1, "only the pause log");
  await call(bs.endSession, db, T0 + sec(40), 3);
  const ended = await call(bs.rollSegment, db, T0 + sec(50), 4);
  assert.equal(ended.status, "ended");
});

test("segment roll with no usage since the last log writes nothing", async () => {
  const db = dbWith(600);
  await start(db);
  const r = await call(bs.rollSegment, db, T0, 1);
  assert.equal(r.segmentSecondsUsed, 0);
  assert.equal(db.logs("u1").length, 0);
});

test("responses expose lastSeq so a reconnecting app can continue numbering", async () => {
  const db = dbWith(600);
  const first = await start(db);
  assert.equal(first.lastSeq, 0);
  await call(bs.heartbeat, db, T0 + sec(30), 7);
  const again = await start(db, {
    sessionId: "s2", requestId: "r2", resumeSessionId: "s1",
    resumeToken: first.resumeToken, nowMs: T0 + sec(35),
  });
  assert.equal(again.reconnected, true);
  assert.equal(again.lastSeq, 7);
  // 이어 매긴 번호는 받아들여지고, 옛 번호는 무시된다
  const ok = await call(bs.heartbeat, db, T0 + sec(40), 8);
  assert.notEqual(ok.duplicate, true);
  const stale = await call(bs.heartbeat, db, T0 + sec(41), 1);
  assert.equal(stale.duplicate, true);
});

test("usage logs keep the old meaning of session_id and the old mode names", async () => {
  const db = dbWith(600);
  await start(db, { mode: "history_keepers", historyId: "hist-1", roomId: "room-1" });
  await call(bs.endSession, db, T0 + sec(30), 1);
  const [log] = db.logs("u1");
  assert.equal(log.mode, "history_list");
  assert.equal(log.session_id, "hist-1");
  assert.equal(log.billing_session_id, "s1");
  assert.equal(log.room_id, "room-1");
  const db2 = dbWith(600);
  await start(db2); // 대화 기록 id가 없으면 과금 세션 id
  await call(bs.endSession, db2, T0 + sec(30), 1);
  assert.equal(db2.logs("u1")[0].session_id, "s1");
  assert.equal(db2.logs("u1")[0].mode, "circle_talk");
});
test("guest talk at basic tier stops at the real-time cap without consuming study", async () => {
  const db = dbWith(1830, {tasteTrialQuota: {version: 1, talk: 30, study: 1800}});
  const r = await start(db, {callerIsAnonymous: true, tier: "basic"});
  assert.equal(r.leaseUntilMs, T0 + sec(30));
  assert.equal(db.session("s1").rate, 1);
  assert.equal(db.session("s1").graceUntilMs, 0);
  const stop = await call(bs.heartbeat, db, T0 + sec(30), 1);
  assert.equal(stop.status, "ended");
  assert.equal(db.user("u1").remainingTime, 1800);
  assert.deepEqual(db.user("u1").tasteTrialQuota, {version: 1, talk: 0, study: 1800});
  const blocked = await start(db, {callerIsAnonymous: true, sessionId: "s2", requestId: "r2",
    nowMs: T0 + sec(31)});
  assert.equal(blocked.reason, "insufficient_balance");
  const study = await start(db, {callerIsAnonymous: true, mode: "history", sessionId: "s3",
    requestId: "r3", nowMs: T0 + sec(32)});
  assert.equal(study.ok, true);
  assert.equal(db.user("u1").tasteTrialQuota.talk, 0);
});

test("guest normal end returns unused study reservation only to study", async () => {
  const db = dbWith(2000, {tasteTrialQuota: {version: 1, talk: 200, study: 1800}});
  await start(db, {callerIsAnonymous: true, mode: "history", tier: "basic"});
  await call(bs.endSession, db, T0 + sec(20), 1);
  assert.deepEqual(db.user("u1").tasteTrialQuota, {version: 1, talk: 200, study: 1780});
  assert.equal(db.user("u1").remainingTime, 1980);
});

test("a signed-in member never uses leftover trial buckets or trial rate", async () => {
  const db = dbWith(5000, {tasteTrialQuota: {version: 1, talk: 0, study: 100}});
  await start(db, {callerIsAnonymous: false, mode: "history", tier: "basic"});
  assert.equal(db.session("s1").rate, 0.5);
  assert.equal(db.session("s1").trialBucket, undefined);
  assert.equal(db.user("u1").remainingTime, 4940);
  assert.equal(db.user("u1").tasteTrialQuota.study, 100);
});

test("a split-quota direct Duo call reserves real seconds, not half-rate member seconds", async () => {
  const db = dbWith(1810, {tasteTrialQuota: {version: 1, talk: 10, study: 1800}});
  db.docs.set("duo_sessions/duo-test-room", {
    hostUid: "u1", partnerUid: "u2", isPartnerJoined: true, mode: "direct",
  });
  db.docs.set("real_members/u2", {isRealMember: true});
  const args = {callerIsAnonymous: true, callerIsMember: true, mode: "duo", roomId: "duo-test-room"};
  const state = await start(db, args);
  assert.equal(state.leaseUntilMs, T0 + sec(10));
  assert.equal(db.session("s1").rate, 1);
  const refresh = await call(bs.refreshSession, db, T0 + sec(4), 1, {callerIsMember: true});
  assert.equal(refresh.rate, 1);
  const exhausted = await call(bs.heartbeat, db, T0 + sec(10), 2, {callerIsMember: true});
  assert.equal(exhausted.status, "ended");
  assert.equal(db.user("u1").tasteTrialQuota.study, 1800);
});
