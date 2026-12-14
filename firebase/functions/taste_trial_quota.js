"use strict";

// Trial seconds are actual in-mode seconds, not paid/tier-adjusted credits.
// Keep each allowance independent: ending/reconnecting may refund only the
// bucket the session reserved from. Device ownership is handled by taste_trial.
const LIMIT_SECONDS = 30 * 60;
const VERSION = 1;
const FIELD = "tasteTrialQuota";
const MODE_BUCKET = Object.freeze({
  duo: "talk",
  circle_talk: "talk",
  scenario_talk: "talk",
  history: "study",
  history_keepers: "study",
  history_list: "study",
});

const cap = value => Number.isFinite(value)
  ? Math.max(0, Math.min(LIMIT_SECONDS, Math.floor(value))) : 0;

function bucketForMode(mode) {
  return Object.prototype.hasOwnProperty.call(MODE_BUCKET, mode)
    ? MODE_BUCKET[mode] : null;
}

function readQuota(value) {
  if (!value || value.version !== VERSION) return null;
  return { version: VERSION, talk: cap(value.talk), study: cap(value.study) };
}

function initialQuota() {
  return { version: VERSION, talk: LIMIT_SECONDS, study: LIMIT_SECONDS };
}

// Old shared balances cannot be attributed to a mode. On an explicit
// migration, reserve up to 30 minutes of what remains for study and put any
// excess in talk. Never reset or increase existing balances.
function migrateQuota(remainingSeconds) {
  const total = Number.isFinite(remainingSeconds)
    ? Math.max(0, Math.min(LIMIT_SECONDS * 2, Math.floor(remainingSeconds))) : 0;
  const study = Math.min(total, LIMIT_SECONDS);
  return { version: VERSION, talk: total - study, study };
}

function quotaTotal(quota) {
  return cap(quota.talk) + cap(quota.study);
}

function withBalance(quota, bucket, remainingSeconds) {
  if (bucket !== "talk" && bucket !== "study") throw new Error("invalid trial bucket");
  const current = readQuota(quota);
  if (!current) throw new Error("missing trial quota");
  return { ...current, [bucket]: cap(remainingSeconds) };
}

function balancePatch(user, bucket, selectedSeconds) {
  const quota = readQuota(user && user[FIELD]);
  if (!bucket || !quota) return { remainingTime: selectedSeconds };
  const next = withBalance(quota, bucket, selectedSeconds);
  return { [FIELD]: next, remainingTime: quotaTotal(next) };
}

module.exports = {
  LIMIT_SECONDS, VERSION, FIELD, bucketForMode, readQuota, initialQuota,
  migrateQuota, quotaTotal, withBalance, balancePatch,
};
