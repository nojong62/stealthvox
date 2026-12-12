const test = require("node:test");
const assert = require("node:assert/strict");
const { gzipSync } = require("node:zlib");
const admin = require("firebase-admin");
const {
  allowDuoOriginalVoice,
  uploadDuoOriginalVoice,
  deleteDuoOriginalVoiceForHistory,
  expireDuoOriginalVoice,
} = require("../duo_original_voice");
const { reportDuoPartner } = require("../duo_board");

const projectId = "demo-sv";
const bucket = `${projectId}.firebasestorage.app`;
const storageHost = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
if (!admin.apps.length) admin.initializeApp({ projectId, storageBucket: bucket });
const db = admin.firestore();
const auth = (uid, provider = "google.com") => ({
  auth: { uid, token: { firebase: { sign_in_provider: provider } } },
});
const clipId = "turn-one";
const pcm = gzipSync(Buffer.alloc(48000, 3));
const audio = pcm.toString("base64");

async function seed(roomId) {
  const host = `${roomId}-host`;
  const partner = `${roomId}-partner`;
  const hostHistory = db.doc(`users/${host}/chat_history/history`);
  const partnerHistory = db.doc(`users/${partner}/chat_history/history`);
  const room = db.collection("duo_sessions").doc(roomId);
  await Promise.all([
    room.set({
      hostUid: host, partnerUid: partner, hostIsMember: true, partnerIsMember: true,
      isPartnerJoined: true, resolvedMode: "interpreter",
    }),
    hostHistory.set({ duo_room_id: roomId }),
    partnerHistory.set({ duo_room_id: roomId }),
  ]);
  const allow = (uid, provider, noticeLocale = "ko") =>
    allowDuoOriginalVoice.run({
      roomId, historyId: "history", noticeLocale,
      acceptedNoticeVersion: "local-language-practice-v2",
    }, auth(uid, provider));
  const upload = (uid) =>
    uploadDuoOriginalVoice.run({ roomId, clipId, audio }, auth(uid));
  return { host, partner, hostHistory, partnerHistory, room, allow, upload };
}

test("only signed-in participants can consent and the first consent cannot upload", async () => {
  const pair = await seed("voice-consent");
  await assert.rejects(pair.allow("outsider"), { code: "failed-precondition" });
  await assert.rejects(pair.allow(pair.partner, "anonymous"), { code: "permission-denied" });
  await assert.rejects(allowDuoOriginalVoice.run(
    { roomId: pair.room.id, historyId: "history" }, auth(pair.host),
  ), { code: "invalid-argument" });
  await pair.allow(pair.host);
  await assert.rejects(pair.upload(pair.host), { code: "permission-denied" });
  const grant = db.collection("duo_original_voice").doc(pair.room.id);
  const firstAcceptance = (await grant.get()).get("hostConsent.acceptedAt");
  await pair.allow(pair.host, undefined, "en");
  await pair.allow(pair.partner, undefined, "en");
  const receipt = await grant.get();
  assert.ok(firstAcceptance instanceof admin.firestore.Timestamp);
  assert.ok(receipt.get("hostConsent.acceptedAt").isEqual(firstAcceptance));
  assert.equal(receipt.get("hostConsent.noticeLocale"), "ko");
  assert.equal(receipt.get("partnerConsent.noticeLocale"), "en");
  assert.equal(receipt.get("partnerConsent.localRetentionMonths"), 6);
  assert.ok(receipt.get("localPlaybackUntil") instanceof admin.firestore.Timestamp);
  assert.equal(receipt.get("partnerConsent.noExternalSharing"), true);
  await assert.rejects(pair.upload("outsider"), { code: "permission-denied" });
});

const encode = (data) => Buffer.from(JSON.stringify(data)).toString("base64url");
function jwt(uid) {
  return `${encode({ alg: "none", typ: "JWT" })}.${encode({
    sub: uid, user_id: uid, iss: `https://securetoken.google.com/${projectId}`,
    aud: projectId, iat: 1, exp: 4102444800, firebase: { sign_in_provider: "google.com" },
  })}.`;
}
function objectPath(roomId, side = "host") {
  return `duo_original_voice/${roomId}/${side}/${clipId}.pcm.gz`;
}
async function download(roomId, uid, side) {
  const name = encodeURIComponent(objectPath(roomId, side));
  return fetch(`http://${storageHost}/v0/b/${bucket}/o/${name}?alt=media`, {
    headers: { Authorization: `Firebase ${jwt(uid)}` },
  });
}

test("original voice stays private after hang-up and is denied immediately after a report", {
  skip: !storageHost,
}, async () => {
  const roomId = "voice-report";
  const pair = await seed(roomId);
  await pair.allow(pair.host);
  await pair.allow(pair.partner);
  await pair.upload(pair.host);
  await pair.upload(pair.partner);
  const [metadata] = await admin.storage().bucket(bucket).file(objectPath(roomId)).getMetadata();
  assert.equal(metadata.metadata?.firebaseStorageDownloadTokens, undefined);
  await pair.room.delete();
  const heard = await download(roomId, pair.partner);
  assert.equal(heard.status, 200, await heard.clone().text());
  assert.deepEqual(Buffer.from(await heard.arrayBuffer()), pcm);
  const heardByHost = await download(roomId, pair.host, "partner");
  assert.equal(heardByHost.status, 200);
  assert.equal((await download(roomId, pair.host)).status, 403);
  assert.equal((await download(roomId, "unrelated-user")).status, 403);
  await reportDuoPartner.run({ roomId }, auth(pair.partner));
  assert.equal((await download(roomId, pair.partner)).status, 403);
  assert.equal((await download(roomId, pair.host, "partner")).status, 403);
});

test("deleting a study room blocks downloads and removes the audio it received", {
  skip: !storageHost,
}, async () => {
  const roomId = "voice-delete";
  const pair = await seed(roomId);
  await pair.allow(pair.host);
  await pair.allow(pair.partner);
  await pair.upload(pair.host);
  const history = await pair.partnerHistory.get();
  await pair.partnerHistory.delete();
  assert.equal((await download(roomId, pair.partner)).status, 403);
  await deleteDuoOriginalVoiceForHistory.run(history, {
    params: { uid: pair.partner, historyId: pair.partnerHistory.id },
  });
  const [exists] = await admin.storage().bucket(bucket).file(objectPath(roomId)).exists();
  assert.equal(exists, false);
  await pair.partnerHistory.set({ duo_room_id: roomId });
  await assert.rejects(pair.upload(pair.host), { code: "permission-denied" });
});

test("30-day server expiry purges the audio and preserves both consent records", {
  skip: !storageHost,
}, async () => {
  const roomId = "voice-expiry";
  const pair = await seed(roomId);
  await pair.allow(pair.host);
  await pair.allow(pair.partner);
  await pair.upload(pair.host);
  const grant = db.collection("duo_original_voice").doc(roomId);
  const beforeExpiry = await grant.get();
  const downloadDeadline = beforeExpiry.get("serverAudioExpiresAt");
  const localDeadline = beforeExpiry.get("localPlaybackUntil");
  assert.equal(
    downloadDeadline.toMillis() - beforeExpiry.get("uploadUntil").toMillis(),
    (30 * 24 - 2) * 60 * 60 * 1000,
  );
  await grant.update({ expiresAt: admin.firestore.Timestamp.fromMillis(0) });
  assert.equal((await download(roomId, pair.partner)).status, 403);
  await expireDuoOriginalVoice.run({});
  const receipt = await grant.get();
  assert.equal(receipt.get("expiresAt"), undefined);
  assert.ok(receipt.get("audioPurgedAt") instanceof admin.firestore.Timestamp);
  assert.ok(receipt.get("serverAudioExpiresAt").isEqual(downloadDeadline));
  assert.ok(receipt.get("localPlaybackUntil").isEqual(localDeadline));
  assert.ok(receipt.get("hostConsent.acceptedAt") instanceof admin.firestore.Timestamp);
  assert.ok(receipt.get("partnerConsent.acceptedAt") instanceof admin.firestore.Timestamp);
  const [exists] = await admin.storage().bucket(bucket).file(objectPath(roomId)).exists();
  assert.equal(exists, false);
});

test("six calendar months clamp the deadline to the end of a shorter month", async () => {
  const pair = await seed("voice-calendar-deadline");
  await pair.allow(pair.host);
  const grant = db.collection("duo_original_voice").doc(pair.room.id);
  // Model a call whose first consent predates the new local deadline field.
  const start = Date.UTC(2025, 7, 31, 12, 30);
  await grant.update({
    serverAudioExpiresAt: admin.firestore.Timestamp.fromMillis(start + 30 * 86400000),
    localPlaybackUntil: admin.firestore.FieldValue.delete(),
  });
  await pair.allow(pair.partner);
  const receipt = await grant.get();
  assert.equal(
    receipt.get("localPlaybackUntil").toMillis(),
    Date.UTC(2026, 1, 28, 12, 30),
  );
});
