// Firestore 보안 규칙 시험: 앱(로그인한 본인)이 결제·세션 장부 필드를 직접 못 쓰는지.
// 에뮬레이터 REST에 서명 없는 JWT로 접속한다(에뮬레이터만 허용하는 방식).
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("firebase-admin");

const HOST = process.env.FIRESTORE_EMULATOR_HOST;
if (!HOST) throw new Error("FIRESTORE_EMULATOR_HOST is not set; run through emulators:exec");
if (admin.apps.length === 0) admin.initializeApp({ projectId: "demo-sv" });
const db = admin.firestore();
const PROJECT = "demo-sv";

const b64 = obj => Buffer.from(JSON.stringify(obj)).toString("base64url");
const jwtFor = uid => `${b64({ alg: "none", typ: "JWT" })}.${b64({
  user_id: uid, sub: uid, iss: `https://securetoken.google.com/${PROJECT}`,
  aud: PROJECT, auth_time: 1, iat: 1, exp: 4102444800,
  firebase: { sign_in_provider: "anonymous", identities: {} },
})}.`;

const url = (path, mask = []) =>
  `http://${HOST}/v1/projects/${PROJECT}/databases/(default)/documents/${path}` +
  (mask.length ? "?" + mask.map(f => `updateMask.fieldPaths=${f}`).join("&") : "");

async function clientPatch(uid, path, fields, mask) {
  const res = await fetch(url(path, mask), {
    method: "PATCH",
    headers: { Authorization: `Bearer ${jwtFor(uid)}`, "Content-Type": "application/json" },
    body: JSON.stringify({ fields }),
  });
  return res.status;
}
async function clientGet(uid, path) {
  const res = await fetch(url(path), { headers: { Authorization: `Bearer ${jwtFor(uid)}` } });
  return res.status;
}

test("sanity: the client can update a harmless profile field", async () => {
  await db.doc("users/rules_u1").set({ remainingTime: 100, nickname: "a" });
  const status = await clientPatch("rules_u1", "users/rules_u1",
    { nickname: { stringValue: "b" } }, ["nickname"]);
  assert.equal(status, 200);
});

test("the client cannot change the balance or the session ledger fields", async () => {
  await db.doc("users/rules_u2").set({ remainingTime: 100, lastGraceAtMs: 5, activeBillingSessionId: "x" });
  const attempts = [
    ["remainingTime", { remainingTime: { integerValue: "99999" } }],
    ["activeBillingSessionId", { activeBillingSessionId: { stringValue: "" } }],
    ["lastGraceAtMs", { lastGraceAtMs: { integerValue: "0" } }],
  ];
  for (const [field, fields] of attempts) {
    const status = await clientPatch("rules_u2", "users/rules_u2", fields, [field]);
    assert.equal(status, 403, `${field} must be blocked`);
  }
  const after = (await db.doc("users/rules_u2").get()).data();
  assert.equal(after.remainingTime, 100);
  assert.equal(after.activeBillingSessionId, "x");
  assert.equal(after.lastGraceAtMs, 5);
});

test("the client cannot create its own user document with ledger fields", async () => {
  for (const [field, value] of [
    ["activeBillingSessionId", { stringValue: "s" }],
    ["lastGraceAtMs", { integerValue: "0" }],
    ["remainingTime", { integerValue: "5000" }],
  ]) {
    const status = await clientPatch("rules_new", "users/rules_new", { [field]: value }, []);
    assert.equal(status, 403, `${field} must be blocked on create`);
  }
});

test("another account cannot write the user document at all", async () => {
  await db.doc("users/rules_u3").set({ remainingTime: 100, nickname: "a" });
  const status = await clientPatch("rules_intruder", "users/rules_u3",
    { nickname: { stringValue: "hacked" } }, ["nickname"]);
  assert.equal(status, 403);
});

test("billing_sessions is unreadable and unwritable from the client", async () => {
  await db.doc("billing_sessions/rules_s1").set({ uid: "rules_u1", status: "active" });
  assert.equal(await clientGet("rules_u1", "billing_sessions/rules_s1"), 403);
  const status = await clientPatch("rules_u1", "billing_sessions/rules_s1",
    { status: { stringValue: "ended" } }, ["status"]);
  assert.equal(status, 403);
  const status2 = await clientPatch("rules_u1", "billing_sessions/rules_new",
    { uid: { stringValue: "rules_u1" } }, []);
  assert.equal(status2, 403);
});

test("duo room: clients cannot write billing-decision fields (create or update)", async () => {
  await db.doc("duo_sessions/rules_room").set({
    hostUid: "rules_h", partnerUid: "rules_g", isPartnerJoined: true, mode: "interpreter",
  });
  // 게스트·호스트 모두 서버 전용 칸을 못 쓴다.
  for (const uid of ["rules_h", "rules_g"]) {
    for (const [key, value] of [
      ["hostCoversPartnerServer", { booleanValue: true }],
      ["promoGuestRoom", { booleanValue: true }],
      ["hostCoversPartnerAtMs", { integerValue: "1" }],
      ["talkHostRoom", { booleanValue: true }],
      ["billPartner", { booleanValue: true }],
      ["callLimitSeconds", { integerValue: "1" }],
    ]) {
      const status = await clientPatch(uid, "duo_sessions/rules_room", { [key]: value }, [key]);
      assert.equal(status, 403, `${uid} wrote ${key}`);
    }
  }
  // 새 방을 만들면서 심는 것도 막힌다.
  const create = await clientPatch("rules_h2", "duo_sessions/rules_room2", {
    hostUid: { stringValue: "rules_h2" }, promoGuestRoom: { booleanValue: true },
  }, ["hostUid", "promoGuestRoom"]);
  assert.equal(create, 403);
  // 평소 쓰는 칸은 그대로 된다.
  const ok = await clientPatch("rules_g", "duo_sessions/rules_room",
    { hostCoversPartner: { booleanValue: true } }, ["hostCoversPartner"]);
  assert.equal(ok, 200);
});
