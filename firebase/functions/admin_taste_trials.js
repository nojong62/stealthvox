"use strict";

const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {requireAdmin} = require("./admin_ops");
const {DEVICE_COLLECTION, SIGNUP_BONUS_SECONDS} = require("./signup_bonus");
const {FIELD, LIMIT_SECONDS, VERSION} = require("./taste_trial_quota");
const DAY = 86400000;
const KST = 9 * 3600000;
const SCAN_LIMIT = 500;

function kstStart(date) {
  if (typeof date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(date)) return NaN;
  const ms = Date.parse(date + "T00:00:00Z");
  if (!Number.isFinite(ms) || new Date(ms).toISOString().slice(0, 10) !== date) return NaN;
  return ms - KST;
}

function rangeOf(data) {
  data = data || {};
  const start = kstStart(data.startDate);
  const last = kstStart(data.endDate);
  if (!(last >= start && last - start < 31 * DAY)) {
    throw new HttpsError("invalid-argument", "Choose 1 to 31 calendar days in Korea time.");
  }
  return {start, end: last + DAY};
}

function wholeSeconds(value, max) {
  return Number.isFinite(value) && value >= 0 ? Math.min(max, Math.floor(value)) : null;
}

function summarizeTrial(grant, user, isMember) {
  const grantedAt = grant.grantedAt.toMillis();
  const grantedSeconds = wholeSeconds(grant.grantedSeconds, SIGNUP_BONUS_SECONDS);
  const base = {grantedAt, grantedSeconds, usedSeconds: null, remainingSeconds: null, talkRemaining: null, studyRemaining: null};
  if (isMember || user?.signup_bonus_given === true) return {...base, status: "member"};
  if (!user) return {...base, status: "unavailable"};
  if (user.activeBillingSessionId) return {...base, status: "active"};
  if (!grantedSeconds) return {...base, status: "unavailable"};
  const q = user[FIELD];
  if (q?.version === VERSION) {
    const talkRemaining = wholeSeconds(q.talk, LIMIT_SECONDS);
    const studyRemaining = wholeSeconds(q.study, LIMIT_SECONDS);
    if (talkRemaining === null || studyRemaining === null) return {...base, status: "unavailable"};
    const remainingSeconds = talkRemaining + studyRemaining;
    return {...base, status: "split", usedSeconds: Math.max(0, grantedSeconds - remainingSeconds),
      remainingSeconds, talkRemaining, studyRemaining};
  }
  const remainingSeconds = wholeSeconds(user.remainingTime, grantedSeconds);
  if (remainingSeconds === null) return {...base, status: "unavailable"};
  return {...base, status: "shared", usedSeconds: grantedSeconds - remainingSeconds, remainingSeconds};
}

async function listTasteTrials({db, data}) {
  const {start, end} = rangeOf(data);
  // One row per original trial grant. Device registry follows account moves;
  // old anonymous users and duplicate device grants are not counted again.
  // Range-only query uses Firestore's existing single-field index.
  const snap = await db.collection(DEVICE_COLLECTION)
    .where("grantedAt", ">=", new Date(start)).where("grantedAt", "<", new Date(end))
    .orderBy("grantedAt", "desc").limit(SCAN_LIMIT + 1)
    .select("source", "uid", "grantedAt", "grantedSeconds").get();
  const truncated = snap.docs.length > SCAN_LIMIT;
  const grants = snap.docs.slice(0, SCAN_LIMIT).map(doc => doc.data())
    .filter(g => g.source === "taste_trial" && g.grantedSeconds > 0);
  const rows = [];
  for (let i = 0; i < grants.length; i += 50) {
    const batch = grants.slice(i, i + 50);
    const ids = [...new Set(batch.map(g => g.uid)
      .filter(uid => typeof uid === "string" && /^[A-Za-z0-9_-]{1,128}$/.test(uid)))];
    const fields = {fieldMask: [FIELD, "remainingTime", "activeBillingSessionId", "signup_bonus_given"]};
    const [users, members] = ids.length ? await Promise.all([
      db.getAll(...ids.map(id => db.doc("users/" + id)), fields),
      db.getAll(...ids.map(id => db.doc("real_members/" + id)), {fieldMask: ["uid"]}),
    ]) : [[], []];
    const byId = new Map(users.filter(s => s.exists).map(s => [s.id, s.data()]));
    const memberIds = new Set(members.filter(s => s.exists).map(s => s.id));
    for (const g of batch) rows.push(summarizeTrial(g, byId.get(g.uid), memberIds.has(g.uid)));
  }
  return {rows, truncated};
}

function tasteTrialsHandler(admin) {
  return async request => {
    requireAdmin(request);
    return listTasteTrials({db: admin.firestore(), data: request.data});
  };
}

function createAdminTasteTrials(admin) {
  return onCall({region: "asia-northeast3"}, tasteTrialsHandler(admin));
}

module.exports = {createAdminTasteTrials, tasteTrialsHandler, listTasteTrials, rangeOf, summarizeTrial};
