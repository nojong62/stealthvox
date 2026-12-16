const test = require("node:test");
const assert = require("node:assert/strict");
const {
  grantTasteTrial, hasTasteMarker, isAnonymousToken, recordMemberDevice,
} = require("../taste_trial");

// 트랜잭션까지 흉내 내는 아주 작은 가짜 Firestore.
function fakeDb(docs = {}) {
  const ref = (path) => ({path, get: async () => ({exists: docs[path] !== undefined, data: () => docs[path]})});
  return {
    docs,
    doc: ref,
    async get(r) {
      const value = docs[r.path];
      return {exists: value !== undefined, data: () => value};
    },
    async runTransaction(fn) {
      const writes = [];
      const tx = {
        get: async (r) => {
          const value = docs[r.path];
          return {exists: value !== undefined, data: () => value};
        },
        set: (r, data, opts) => writes.push({r, data, opts}),
      };
      const result = await fn(tx);
      for (const {r, data, opts} of writes) {
        docs[r.path] = opts && opts.merge ? {...(docs[r.path] || {}), ...data} : {...data};
      }
      return result;
    },
  };
}

const ts = () => "ts";
const KEY = "a".repeat(64);

test("a new phone gets one hour on the guest account, without the signup flag", async () => {
  const db = fakeDb({});
  const r = await grantTasteTrial({db, uid: "anon", deviceKey: KEY, serverTimestamp: ts});
  assert.deepEqual(r, {granted: true, resumed: false, remainingTime: 3600});
  assert.equal(db.docs["users/anon"].remainingTime, 3600);
  assert.equal(db.docs["users/anon"].taste_trial, true);
  assert.equal(db.docs["users/anon"].signup_bonus_given, undefined);
  assert.equal(db.docs[`signup_bonus_devices/${KEY}`].uid, "anon");
  assert.ok(db.docs["taste_trial_users/anon"]);
});

test("the same guest calling again only resumes the remaining time", async () => {
  const db = fakeDb({});
  await grantTasteTrial({db, uid: "anon", deviceKey: KEY, serverTimestamp: ts});
  db.docs["users/anon"].remainingTime = 1200;
  const r = await grantTasteTrial({db, uid: "anon", deviceKey: KEY, serverTimestamp: ts});
  assert.deepEqual(r, {granted: false, resumed: true, remainingTime: 1200});
});

test("a phone that already got the signup bonus or a taste gets nothing", async () => {
  const db = fakeDb({[`signup_bonus_devices/${KEY}`]: {uid: "member"}});
  const r = await grantTasteTrial({db, uid: "anon2", deviceKey: KEY, serverTimestamp: ts});
  assert.deepEqual(r, {granted: false, resumed: false, remainingTime: 0, reason: "device_used"});
  assert.equal(db.docs["users/anon2"], undefined);
  assert.equal(db.docs["taste_trial_users/anon2"], undefined);
});

test("guest token and marker helpers", async () => {
  assert.equal(isAnonymousToken({firebase: {sign_in_provider: "anonymous"}}), true);
  assert.equal(isAnonymousToken({firebase: {sign_in_provider: "google.com"}}), false);
  assert.equal(isAnonymousToken(undefined), false);
  const db = fakeDb({"taste_trial_users/t": {uid: "t"}});
  assert.equal(await hasTasteMarker(db, db, "t"), true);
  assert.equal(await hasTasteMarker(db, db, "x"), false);
  assert.equal(await hasTasteMarker(db, db, ""), false);
});

test("a member's phone is recorded so the taste no longer opens there", async () => {
  const db = fakeDb({"users/m": {signup_bonus_given: true, remainingTime: 50}});
  assert.deepEqual(await recordMemberDevice({db, uid: "m", deviceKey: KEY, serverTimestamp: ts}),
    {recorded: true});
  assert.equal(db.docs[`signup_bonus_devices/${KEY}`].grantedSeconds, 0);
  const r = await grantTasteTrial({db, uid: "anon", deviceKey: KEY, serverTimestamp: ts});
  assert.equal(r.reason, "device_used");
  assert.deepEqual(await recordMemberDevice({db, uid: "m", deviceKey: KEY, serverTimestamp: ts}),
    {recorded: false, reason: "already_recorded"});
});

test("recording never steals a new member's signup bonus", async () => {
  const db = fakeDb({"users/new": {}});
  assert.deepEqual(await recordMemberDevice({db, uid: "new", deviceKey: KEY, serverTimestamp: ts}),
    {recorded: false, reason: "bonus_not_settled"});
  assert.equal(db.docs[`signup_bonus_devices/${KEY}`], undefined);
});

test("the same phone carries the remaining time to a new guest account", async () => {
  const db = fakeDb();
  await grantTasteTrial({db, uid: "a", deviceKey: KEY, serverTimestamp: ts});
  db.docs["users/a"].remainingTime = 3000;
  const r = await grantTasteTrial({db, uid: "b", deviceKey: KEY, serverTimestamp: ts});
  assert.deepEqual(r, {granted: false, resumed: true, remainingTime: 3000});
  assert.equal(db.docs["users/a"].remainingTime, 0);
  assert.equal(db.docs["users/b"].remainingTime, 3000);
  assert.equal(db.docs[`signup_bonus_devices/${KEY}`].uid, "b");
});

test("time is never taken from an account that signed up", async () => {
  const db = fakeDb();
  await grantTasteTrial({db, uid: "a", deviceKey: KEY, serverTimestamp: ts});
  db.docs["users/a"].signup_bonus_given = true;
  const r = await grantTasteTrial({db, uid: "b", deviceKey: KEY, serverTimestamp: ts});
  assert.equal(r.reason, "device_used");
  assert.equal(db.docs["users/a"].remainingTime, 3600);
});
test("split grant is opt-in, resumes without topping up and moves both buckets", async () => {
  const db = fakeDb({});
  const args = {db, deviceKey: KEY, serverTimestamp: ts, splitEnabled: true, splitCapable: true};
  const first = await grantTasteTrial({...args, uid: "a"});
  assert.deepEqual(first.trialQuota, {version: 1, talk: 1800, study: 1800});
  db.docs["users/a"].tasteTrialQuota.talk = 0;
  db.docs["users/a"].remainingTime = 1800;
  const same = await grantTasteTrial({...args, uid: "a"});
  assert.equal(same.granted, false);
  assert.equal(same.trialQuota.talk, 0);
  const olderClient = await grantTasteTrial({...args, uid: "a", splitCapable: false});
  assert.equal(olderClient.reason, "update_required");
  const moved = await grantTasteTrial({...args, uid: "b"});
  assert.deepEqual(moved.trialQuota, {version: 1, talk: 0, study: 1800});
  assert.equal(db.docs["users/a"].remainingTime, 0);
  assert.equal(db.docs["users/a"].tasteTrialQuota.study, 0);
  assert.equal(db.docs["users/b"].remainingTime, 1800);
  assert.equal(db.docs[`signup_bonus_devices/${KEY}`].uid, "b");
});

test("enabling split keeps existing guest time shared on resume and account transfer", async () => {
  const db = fakeDb({});
  const args = {db, uid: "a", deviceKey: KEY, serverTimestamp: ts};
  await grantTasteTrial(args);
  db.docs["users/a"].remainingTime = 500;
  const resumed = await grantTasteTrial({...args, splitEnabled: true, splitCapable: true});
  assert.deepEqual(resumed, {granted: false, resumed: true, remainingTime: 500});
  assert.equal(db.docs["users/a"].tasteTrialQuota, undefined);
  const moved = await grantTasteTrial({...args, uid: "b", splitEnabled: true, splitCapable: true});
  assert.deepEqual(moved, {granted: false, resumed: true, remainingTime: 500});
  assert.equal(db.docs["users/b"].tasteTrialQuota, undefined);
  assert.equal(db.docs["users/a"].remainingTime, 0);
});
