"use strict";

const assert = require("node:assert/strict");
const {test} = require("node:test");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");
class HttpsError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
const call = (opts, handler) => Object.assign(handler, {opts});
function load(name, replacements) {
  const file = path.join(__dirname, "..", name + ".js");
  const module = {exports: {}};
  const mockRequire = key => {
    assert.ok(Object.hasOwn(replacements, key), key);
    return replacements[key];
  };
  vm.runInThisContext("(function (module, exports, require) {" + fs.readFileSync(file, "utf8") +
    "\n})", {filename: file})(module, module.exports, mockRequire);
  return module.exports;
}
const https = {HttpsError, onCall: call};
const {requireAdmin} = load("admin_ops", {"firebase-functions/v2/https": https,
  "./revenuecat_purchase": {SANDBOX_ALLOWLIST_PATH: "fixture"}});
const f = load("admin_taste_trials", {
  "firebase-functions/v2/https": https, "./admin_ops": {requireAdmin},
  "./signup_bonus": {DEVICE_COLLECTION: "signup_bonus_devices", SIGNUP_BONUS_SECONDS: 3600},
  "./taste_trial_quota": {FIELD: "tasteTrialQuota", LIMIT_SECONDS: 1800, VERSION: 1},
});
const date = {startDate:"2026-12-14", endDate:"2026-12-14"};
const at = {toMillis: () => Date.parse("2026-12-14T00:00:00Z")};
const g = (uid, source = "taste_trial") => ({uid, source, grantedAt:at, grantedSeconds:3600});
test("the actual project admin guard denies unauthenticated/non-admin requests before any data read", async () => {
  const fn = f.createAdminTasteTrials({firestore: () => assert.fail("non-admin read")});
  assert.equal(fn.opts.region, "asia-northeast3");
  await assert.rejects(fn({data:date}), {code:"unauthenticated"});
  await assert.rejects(fn({auth:{uid:"person",token:{admin:"true"}}, data:date}), {code:"permission-denied"});
  await assert.rejects(fn({auth:{uid:"person",token:{}}, data:date}), {code:"permission-denied"});
});
test("query boundaries follow KST (inclusive start, exclusive next day); validates 31 days", () => {
  assert.equal(f.rangeOf(date).start, Date.parse("2026-12-13T15:00:00Z"));
  assert.equal(f.rangeOf(date).end, Date.parse("2026-12-14T15:00:00Z"));
  assert.throws(() => f.rangeOf({startDate:"2026-02-30",endDate:"2026-03-03"}), {code:"invalid-argument"});
  assert.throws(() => f.rangeOf({startDate:"2026-11-12",endDate:"2026-12-14"}), {code:"invalid-argument"});
  assert.throws(() => f.rangeOf(null), {code:"invalid-argument"});
});
test("status never treats member purchases or active reservations as trial use", () => {
  for (const item of [f.summarizeTrial(g("member"), {remainingTime:10000}, true),
    f.summarizeTrial(g("joined"), {signup_bonus_given:true, remainingTime:10000}, false),
    f.summarizeTrial(g("active"), {activeBillingSessionId:"reservation",remainingTime:11}, false),
    f.summarizeTrial(g("gone"), null, false)]) {
    assert.equal(item.usedSeconds, null);
    assert.equal(item.remainingSeconds, null);
  }
});
test("shared records don't guess activity splits; split records display only known per-mode remaining", () => {
  const shared = f.summarizeTrial(g("shared"), {remainingTime:2711}, false);
  assert.equal(shared.usedSeconds, 889);
  assert.equal(shared.talkRemaining, null);
  const split = f.summarizeTrial(g("split"), {tasteTrialQuota:{version:1,talk:700,study:1600}}, false);
  assert.equal(split.usedSeconds, 1300);
  assert.equal(split.talkRemaining, 700);
  assert.equal(split.studyRemaining, 1600);
  assert.equal(f.summarizeTrial(g("bad"), {tasteTrialQuota:{version:1,talk:700}}, false).status, "unavailable");
});
test("auth-ed report bounds reads, filters member grants, follows current owner, and returns no IDs", async () => {
  const range = [], reads = [];
  const grants = [g("memberOnly", "signup_bonus"), g("movedOwner"), g("memberTrial"), ...Array.from({length:498}, () => g("regular", "member_login"))];
  const chain = {
    where(...values) {range.push(values); return this;},
    orderBy(...values) {assert.deepEqual(values, ["grantedAt", "desc"]); return this;},
    limit(n) {assert.equal(n, 501); return this;},
    select(...fields) {assert.deepEqual(fields, ["source", "uid", "grantedAt", "grantedSeconds"]); return this;},
    async get() {return {docs:grants.map(data => ({data: () => data}))};},
  };
  const db = {
    collection(name) {assert.equal(name,"signup_bonus_devices");return chain;},
    doc(p) {return p;},
    async getAll(...p) {
      const mask = p.pop();
      assert.ok(mask.fieldMask.length);
      reads.push(...p);
      return p.map(value => {
        const [coll, id] = value.split("/");
        return {id, exists:coll === "users" || id === "memberTrial", data: () =>
          ({remainingTime:1200, email:"must-not-return@example.invalid"})};
      });
    },
  };
  const result = await f.tasteTrialsHandler({firestore:() => db})({auth:{uid:"admin",token:{admin:true}}, data:date});
  assert.deepEqual(range.map(x => x[1]), [">=", "<"]);
  assert.deepEqual(reads, ["users/movedOwner","users/memberTrial","real_members/movedOwner","real_members/memberTrial"]);
  assert.equal(result.truncated, true);
  assert.deepEqual(result.rows.map(r => r.status), ["shared", "member"]);
  assert.equal(result.rows[0].remainingSeconds, 1200);
  assert.doesNotMatch(JSON.stringify(result), /movedOwner|memberTrial|email|uid/);
});
