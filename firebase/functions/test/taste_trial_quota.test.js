"use strict";

const { test } = require("node:test");
const assert = require("node:assert/strict");
const q = require("../taste_trial_quota");

test("fresh guest gets exactly 30 real seconds-times-60 in each bucket", () => {
  assert.deepEqual(q.initialQuota(), {version: 1, talk: 1800, study: 1800});
  assert.equal(q.quotaTotal(q.initialQuota()), 3600);
});

test("Duo, Circle and Scenario share talk; study routes share study", () => {
  for (const mode of ["duo", "circle_talk", "scenario_talk"]) {
    assert.equal(q.bucketForMode(mode), "talk");
  }
  for (const mode of ["history", "history_keepers", "history_list"]) {
    assert.equal(q.bucketForMode(mode), "study");
  }
  assert.equal(q.bucketForMode("unknown"), null);
  assert.equal(q.bucketForMode("__proto__"), null);
});

test("exhausting or refunding one allowance does not affect the other", () => {
  const first = q.balancePatch({tasteTrialQuota: q.initialQuota()}, "talk", 0);
  assert.deepEqual(first, {tasteTrialQuota: {version: 1, talk: 0, study: 1800}, remainingTime: 1800});
  const second = q.balancePatch(first, "study", 1500);
  const refund = q.balancePatch(second, "talk", 7);
  assert.deepEqual(refund, {tasteTrialQuota: {version: 1, talk: 7, study: 1500}, remainingTime: 1507});
});

test("migration and corrupt values cannot replenish or exceed a bucket", () => {
  assert.deepEqual(q.migrateQuota(2500), {version: 1, talk: 700, study: 1800});
  assert.deepEqual(q.migrateQuota(500), {version: 1, talk: 0, study: 500});
  assert.equal(q.quotaTotal(q.migrateQuota(0)), 0);
  assert.equal(q.quotaTotal(q.migrateQuota(9999)), 3600);
  assert.deepEqual(q.readQuota({version: 1, talk: -1, study: 9000}),
    {version: 1, talk: 0, study: 1800});
  assert.equal(q.readQuota({version: 999, talk: 100, study: 100}), null);
  assert.throws(() => q.withBalance(q.initialQuota(), "other", 10), /invalid trial bucket/);
});

test("existing member and old app balance path is unchanged", () => {
  assert.deepEqual(q.balancePatch({}, null, 5000), {remainingTime: 5000});
  assert.deepEqual(q.balancePatch({tasteTrialQuota: q.initialQuota()}, null, 5000),
    {remainingTime: 5000});
});
