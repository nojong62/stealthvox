// Firestore 보안 규칙 시험: 앱(로그인한 본인)이 결제·세션 장부 필드를 직접 못 쓰는지.
// 에뮬레이터 REST에 서명 없는 JWT로 접속한다(에뮬레이터만 허용하는 방식).
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("firebase-admin");
const {duoWebBoard} = require("../duo_board");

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

test("web Duo keeps the selected pair through setup and only opens their shared room after both are ready", async () => {
  const host = "web_duo_host";
  const guest = "web_duo_guest";
  const outsider = "web_duo_outsider";
  const act = (uid, action, extra = {}) =>
    duoWebBoard.run({action, ...extra}, {auth: {uid, token: {firebase: {sign_in_provider: "google"}}}});
  const {matchId} = await act(host, "publish", {topic: "Talk about movies"});
  const matchPath = `duo_web_matches/${matchId}`;
  const match = db.doc(matchPath);
  const action = (uid, name, extra = {}) => act(uid, name, {matchId, ...extra});
  const invitation = (await act(guest, "list")).posts.find(post => post.id === matchId);
  assert.deepEqual(invitation, {id: matchId, topic: "Talk about movies"});
  await action(guest, "request");
  await assert.rejects(action(outsider, "request"), {code: "permission-denied"});
  await assert.rejects(action(guest, "accept"), {code: "failed-precondition"});
  await action(host, "accept");
  assert.equal(await clientGet(outsider, matchPath), 403);
  assert.equal(await clientGet(guest, matchPath), 200);
  assert.equal((await db.doc(`duo_web_slots/${guest}`).get()).get("matchId"), matchId);

  await action(guest, "ready", {language: "English"});
  assert.equal((await match.get()).get("roomId"), undefined);
  await Promise.all([
    action(host, "ready", {language: "Korean", voiceTier: "basic"}),
    action(guest, "ready", {language: "English"}),
  ]);
  const roomId = (await match.get()).get("roomId");
  assert.ok(roomId);
  const roomPath = `duo_sessions/${roomId}`;
  const room = db.doc(roomPath);
  assert.equal((await room.get()).get("partnerUid"), guest);
  assert.equal(await clientGet(outsider, roomPath), 403);
  const joinFields = uid => ({
    partnerUid: {stringValue: uid},
    isPartnerJoined: {booleanValue: true},
  });
  const joinMask = ["partnerUid", "isPartnerJoined"];
  assert.equal(await clientPatch(outsider, roomPath, joinFields(outsider), joinMask), 403);
  assert.equal(await clientPatch(guest, roomPath, joinFields(guest), joinMask), 200);
  assert.equal((await match.get()).get("roomId"), roomId);
});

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


test("private invite: waiting reservation is atomic and cannot activate billing seat before host returns", async () => {
  const path = "duo_sessions/private_invite_wait_test";
  const host = "private_h", guest = "private_g", outsider = "private_x";
  const now = Date.now();
  const until = new Date(now + 1800000).toISOString();
  const expiry = admin.firestore.Timestamp.fromMillis(now + 1800000);
  await db.doc(path).set({hostUid:host, isDuoEnabled:true, isPartnerJoined:false,
    mode:"direct", privateInviteWaiting:true, privateInviteExpiresAt:expiry});
  const join = uid => ({partnerUid:{stringValue:uid}, isPartnerJoined:{booleanValue:true}});
  const claim = uid => ({privatePendingGuestUid:{stringValue:uid}, privatePendingGuestUntil:{timestampValue:until}});
  const mask = ["privatePendingGuestUid","privatePendingGuestUntil"];
  const joinMask = ["partnerUid","isPartnerJoined"];
  assert.equal(await clientPatch(guest,path,join(guest),joinMask),403);
  assert.equal(await clientPatch(guest,path,{...claim(guest),privatePendingGuestUntil:{timestampValue:new Date(now+1801000).toISOString()}},mask),403);
  assert.equal(await clientPatch(guest,path,claim(guest),mask),200);
  assert.equal(await clientPatch(outsider,path,claim(outsider),mask),403);
  assert.equal(await clientPatch(guest,path,{...claim(guest),privatePendingGuestUntil:{timestampValue:new Date(now+1801000).toISOString()}},mask),403);
  assert.equal(await clientPatch(guest,path,{privateInviteWaiting:{booleanValue:false}},["privateInviteWaiting"]),403);
  assert.equal((await db.doc(path).get()).get("isPartnerJoined"),false);
  assert.equal(await clientPatch(host,path,{privateInviteWaiting:{booleanValue:false}},["privateInviteWaiting"]),200);
  assert.equal(await clientPatch(outsider,path,join(outsider),joinMask),403);
  assert.equal(await clientPatch(guest,path,join(guest),joinMask),200);
});
