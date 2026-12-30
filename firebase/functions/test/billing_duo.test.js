const test = require("node:test");
const assert = require("node:assert/strict");
const bs = require("../billing_session");
const duo = require("../billing_duo");

// billing_session.test.js의 가짜 DB와 같은 모양(트랜잭션 끝에 쓰기를 반영).
class FakeDb {
  constructor(docs = {}) {
    this.docs = new Map(Object.entries(docs).map(([k, v]) => [k, structuredClone(v)]));
  }
  doc(path) { return { path }; }
  async runTransaction(run) {
    const writes = [];
    const tx = {
      get: async ref => {
        const v = this.docs.get(ref.path);
        return { exists: v !== undefined, data: () => structuredClone(v) };
      },
      set: (ref, v) => writes.push(["set", ref.path, structuredClone(v)]),
      update: (ref, v) => writes.push(["update", ref.path, structuredClone(v)]),
    };
    const result = await run(tx);
    for (const [k, p, v] of writes) {
      this.docs.set(p, k === "set" ? v : { ...this.docs.get(p), ...v });
    }
    return result;
  }
}

// ── 판정표 전수(앱 duo_billing_policy.dart와 같은 기대값) ──────────────────
test("share table: member/non-member x host/guest x cover", () => {
  const f = (o) => duo.duoShareFor({
    callerIsHost: true, callerIsMember: true, hostIsMember: true, partnerIsMember: true,
    hostCoversPartner: false, ...o,
  }).share;
  assert.equal(f({ callerIsMember: false }), "none");
  assert.equal(f({ callerIsHost: false, callerIsMember: false, hostIsMember: true }), "none");
  assert.equal(f({}), "own"); // 회원↔회원
  assert.equal(f({ callerIsHost: false }), "own");
  assert.equal(f({ partnerIsMember: false }), "both"); // 호스트 회원, 게스트 비회원
  assert.equal(f({ callerIsHost: false, hostIsMember: false }), "both");
  assert.equal(f({ hostCoversPartner: true }), "both");
  assert.equal(f({ callerIsHost: false, hostCoversPartner: true }), "none");
  // 비회원이 낀 방에서는 대신 내기가 의미 없다(이미 회원이 양쪽을 낸다).
  assert.equal(f({ partnerIsMember: false, hostCoversPartner: true }), "both");
});

test("rate table matches duoBillingRateFor", () => {
  const r = (share, direct, tier) => duo.duoRateFor(share, { direct, tier });
  assert.equal(r("none", true, "premium"), null);
  assert.equal(r("own", true, "premium"), 0.5);
  assert.equal(r("own", false, "premium"), 1);
  assert.equal(r("own", false, "basic"), 0.5);
  assert.equal(r("both", true, "premium"), 1);
  assert.equal(r("both", false, "premium"), 2);
  assert.equal(r("both", false, "basic"), 1);
});

test("tier is forced basic when a non-member is in the room", () => {
  const f = { hostIsMember: true, partnerIsMember: false };
  assert.equal(duo.effectiveTier(f, "premium"), "basic");
  assert.equal(duo.effectiveTier({ ...f, partnerIsMember: true }, "premium"), "premium");
  assert.equal(duo.effectiveTier({ ...f, partnerIsMember: true }, "basic"), "basic");
});

// ── 세션 흐름 ────────────────────────────────────────────────────────────
const T0 = 1_800_000_000_000;
const sec = n => n * 1000;
const room = (over = {}) => ({
  hostUid: "h", partnerUid: "g", isPartnerJoined: true, mode: "interpreter", ...over,
});
const world = (roomOver = {}, extra = {}) => new FakeDb({
  "users/h": { remainingTime: 1000 }, "users/g": { remainingTime: 1000 },
  "real_members/h": { isRealMember: true }, "real_members/g": { isRealMember: true },
  "duo_sessions/r1": room(roomOver), ...extra,
});
const ctx = (db, uid, o = {}) => ({
  db, uid, serverTimestamp: () => "ts", callerIsMember: true, ...o,
});
const startDuo = (db, uid, o = {}) => bs.startSession({
  ...ctx(db, uid, o), sessionId: `s-${uid}`, requestId: `req-${uid}-1`, mode: "duo",
  tier: "premium", roomId: "r1", nowMs: T0, ...o,
});
const sig = (fn, db, uid, nowMs, seq, o = {}) =>
  fn({ ...ctx(db, uid, o), sessionId: `s-${uid}`, seq, nowMs });

test("member pair: each starts own session (interpreter premium rate 1)", async () => {
  const db = world();
  const h = await startDuo(db, "h");
  const g = await startDuo(db, "g");
  assert.equal(h.ok, true); assert.equal(h.rate, 1); assert.equal(h.share, "own");
  assert.equal(g.rate, 1);
  assert.equal(db.docs.get("users/h").remainingTime, 940);
});

test("direct room halves the own rate", async () => {
  const db = world({ resolvedMode: "direct" });
  assert.equal((await startDuo(db, "h")).rate, 0.5);
});

test("member host + non-member guest: host pays both on basic voice", async () => {
  const db = world({}, { "real_members/g": undefined });
  db.docs.delete("real_members/g");
  const h = await startDuo(db, "h");
  assert.equal(h.share, "both"); assert.equal(h.rate, 1); // basic 통역 양쪽 = 1
  const g = await startDuo(db, "g", { callerIsMember: false });
  assert.equal(g.ok, true); assert.equal(g.billable, false); assert.equal(g.share, "none");
  assert.equal(db.docs.get("users/g").activeBillingSessionId, undefined); // 세션·예약 없음
});

test("non-member host + non-member guest: nobody pays, no session", async () => {
  const db = world();
  db.docs.delete("real_members/h"); db.docs.delete("real_members/g");
  const r = await startDuo(db, "h", { callerIsMember: false });
  assert.equal(r.billable, false);
  assert.equal([...db.docs.keys()].some(k => k.startsWith("billing_sessions/")), false);
});

test("rejects strangers, missing room and a host still waiting", async () => {
  const db = world();
  db.docs.set("users/x", { remainingTime: 500 });
  assert.equal((await startDuo(db, "x")).reason, "not_participant");
  assert.equal((await startDuo(db, "h", { roomId: "nope" })).reason, "room_not_found");
  const w = world({ isPartnerJoined: false });
  assert.equal((await startDuo(w, "h")).reason, "not_joined");
});

test("guest cannot dodge paying by writing hostCoversPartner on the room", async () => {
  const db = world({ hostCoversPartner: true });
  const g = await startDuo(db, "g");
  assert.equal(g.share, "own");
});

test("cover approval: only the host, only when the guest is out of time", async () => {
  const db = world({}, { "users/g": { remainingTime: 0 } });
  const a = { db, roomId: "r1", nowMs: T0, callerIsMember: true };
  assert.equal((await duo.approveCover({ ...a, uid: "g" })).reason, "not_host");
  const w = world();
  assert.equal((await duo.approveCover({ ...a, db: w, uid: "h" })).reason, "partner_has_balance");
  assert.equal((await duo.approveCover({ ...a, uid: "h" })).ok, true);
  assert.equal(db.docs.get("duo_sessions/r1").hostCoversPartnerServer, true);
});

test("after cover: host pays both, guest's own session ends as covered on refresh", async () => {
  const db = world();
  await startDuo(db, "h");
  await startDuo(db, "g");
  db.docs.set("duo_sessions/r1", { ...db.docs.get("duo_sessions/r1"), hostCoversPartnerServer: true });
  const g = await sig(bs.refreshSession, db, "g", T0 + sec(20), 1);
  assert.equal(g.status, "ended"); assert.equal(g.endReason, "covered");
  const h = await sig(bs.refreshSession, db, "h", T0 + sec(20), 1);
  assert.equal(h.rate, 2); assert.equal(h.share, "both");
  // 20초는 옛 배율(1)로 기록, 이후는 새 배율
  const hb = await sig(bs.heartbeat, db, "h", T0 + sec(30), 2);
  assert.equal(db.docs.get("billing_sessions/s-h").chargedPremium, 20 + 20); // 20*1 + 10*2
  assert.equal(hb.ok, true);
});

test("partner leaves: refresh closes the session and refunds the reservation", async () => {
  const db = world();
  await startDuo(db, "h");
  db.docs.set("duo_sessions/r1", { ...db.docs.get("duo_sessions/r1"), isPartnerJoined: false });
  const r = await sig(bs.refreshSession, db, "h", T0 + sec(10), 1);
  assert.equal(r.status, "ended"); assert.equal(r.endReason, "partner_left");
  assert.equal(db.docs.get("users/h").remainingTime, 990); // 10초만 과금
});

test("heartbeat hints needsRefresh when the room changed", async () => {
  const db = world();
  await startDuo(db, "h");
  const ok = await sig(bs.heartbeat, db, "h", T0 + sec(10), 1);
  assert.equal(ok.needsRefresh, undefined);
  db.docs.set("duo_sessions/r1", { ...db.docs.get("duo_sessions/r1"), resolvedMode: "direct" });
  const hint = await sig(bs.heartbeat, db, "h", T0 + sec(20), 2);
  assert.equal(hint.needsRefresh, true);
  const r = await sig(bs.refreshSession, db, "h", T0 + sec(21), 3);
  assert.equal(r.rate, 0.5);
});

test("refresh on a non-duo session is refused", async () => {
  const db = new FakeDb({ "users/u1": { remainingTime: 500 } });
  await bs.startSession({
    db, uid: "u1", serverTimestamp: () => "ts", sessionId: "s1", requestId: "r1",
    mode: "circle_talk", tier: "premium", nowMs: T0,
  });
  const r = await bs.refreshSession({
    db, uid: "u1", serverTimestamp: () => "ts", sessionId: "s1", seq: 1, nowMs: T0 + 1000,
  });
  assert.equal(r.reason, "not_duo");
});

test("cover approval: guest in grace (lease over, stale reservation) counts as out of time", async () => {
  const mk = (leaseUntilMs) => world({}, {
    "users/g": { remainingTime: 0, activeBillingSessionId: "s9" },
    "billing_sessions/s9": { uid: "g", status: "active", reservedPremium: 45, leaseUntilMs },
  });
  const a = { roomId: "r1", nowMs: T0, callerIsMember: true, uid: "h" };
  // 임대가 아직 남음 → 소진 아님
  assert.equal((await duo.approveCover({ ...a, db: mk(T0 + 30000) })).reason, "partner_has_balance");
  // 임대가 끝남(유예 중) → 승인
  assert.equal((await duo.approveCover({ ...a, db: mk(T0 - 1000) })).ok, true);
});


test("private invite: reserved guest and away host cannot start billing", async () => {
  const db = world({isPartnerJoined:false, privateInviteWaiting:true, privatePendingGuestUid:"g"});
  assert.equal((await startDuo(db, "h")).reason, "not_joined");
  assert.equal((await startDuo(db, "g")).reason, "not_joined");
  assert.equal([...db.docs.keys()].some(k => k.startsWith("billing_sessions/")), false);
  db.docs.set("duo_sessions/r1", {...db.docs.get("duo_sessions/r1"), isPartnerJoined:true});
  assert.equal((await startDuo(db, "g")).reason, "not_joined");
  db.docs.set("duo_sessions/r1", {...db.docs.get("duo_sessions/r1"), privateInviteWaiting:false});
  assert.equal((await startDuo(db, "g")).ok, true);
});

test("private Duo billing requires the same admitted, confirmed and connected reservation on both sides", async () => {
  const room = {hostUid:"h",partnerUid:"g",isDuoEnabled:true,isPartnerJoined:true,
    privateHostOwner:"screen",privateHostReadyAt:1,privateReservationId:"lease",privatePendingGuestUid:"g",
    privateAdmissionId:"lease",privateConfirmed:"lease",privateConnected:"lease",mode:"direct"};
  for (const uid of ["h","g"]) {
    const resolve = change => {
      const db = new FakeDb({"duo_sessions/r":{...room,...change}});
      return db.runTransaction(tx => duo.resolveDuo({tx,db,uid,roomId:"r",callerIsMember:true}));
    };
    for (const change of [{isPartnerJoined:false},{isDuoEnabled:false},{privateInviteWaiting:true},
      {privateAdmissionId:"old"},{privateHostReadyAt:null},{privateReservationId:null},{privateConfirmed:null},{privateConnected:null},
      {privateConnected:"old"},{privatePendingGuestUid:"other"},{ended_at:1}]) {
      assert.equal((await resolve(change)).ok,false);
    }
    assert.equal((await resolve({})).ok,true);
  }
});
