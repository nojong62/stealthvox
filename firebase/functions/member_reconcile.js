"use strict";

// Reporting repair from authoritative Firebase Auth + completed signup state.
// Never change users, credits, purchases, sessions, flags, or App Check policy.
const LOOKBACK_MS = 7 * 24 * 60 * 60 * 1000;
const MAX_AUTH_PAGES = 10;
const {normalizedProviderIds} = require('./member_registry');

function asMs(value) {
  if (value && typeof value.toMillis === 'function') return value.toMillis();
  return Date.parse(value || '');
}
function isRecent(account, nowMs) {
  const last = asMs(account.metadata?.lastSignInTime);
  return !account.disabled && Number.isFinite(last) && last >= nowMs - LOOKBACK_MS && last <= nowMs;
}

async function reconcileOne({db, account, timestamp, serverTimestamp}) {
  const {uid} = account;
  const last = asMs(account.metadata?.lastSignInTime);
  const joined = asMs(account.metadata?.creationTime);
  if (!Number.isFinite(last) || !Number.isFinite(joined) || account.disabled) return 'skipped';
  const ref = db.doc('real_members/' + uid);
  const userRef = db.doc('users/' + uid);
  return db.runTransaction(async tx => {
    const existing = await tx.get(ref);
    if (existing.exists && existing.data()?.isRealMember === true) {
      const before = asMs(existing.data().lastSignInAt);
      if (!Number.isFinite(before) || before < last) {
        tx.set(ref, {lastSignInAt: timestamp(last)}, {merge: true});
        return 'updated';
      }
      return 'current';
    }
    // A mere Auth record is not evidence of completed app signup.
    const user = await tx.get(userRef);
    if (!user.exists || user.data()?.signup_bonus_given !== true) return 'incomplete';
    let primaryProvider = normalizedProviderIds(account).includes('google.com') ? 'google.com' : null;
    let kakao = {};
    if (!primaryProvider) {
      const map = await tx.get(db.collection('kakao_uid_map').where('uid', '==', uid).limit(1));
      if (!map.empty) {
        const row = map.docs[0];
        const data = row.data() || {};
        primaryProvider = 'kakaocorp.com';
        kakao = {kakaoId: String(data.kakao_id || row.id)};
        if (data.kakao_nickname) kakao.kakaoNickname = String(data.kakao_nickname);
      }
    }
    if (!primaryProvider) return 'unverified';
    const fields = {
      uid, email: account.email || null, displayName: account.displayName || null,
      providers: normalizedProviderIds(account, primaryProvider), primaryProvider,
      ...kakao, joinedAt: timestamp(joined), lastSignInAt: timestamp(last),
      isRealMember: true, registryRecoveredAt: serverTimestamp(),
    };
    // No fabricated lastSeenAt: only a successful app sync can report lobby activity.
    if (existing.exists) tx.set(ref, fields, {merge: true});
    else tx.create(ref, fields);
    return 'restored';
  });
}

async function reconcileRecentMembers({admin, nowMs = Date.now()}) {
  const auth = admin.auth();
  const db = admin.firestore();
  const timestamp = ms => admin.firestore.Timestamp.fromMillis(ms);
  const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();
  const counts = {scanned: 0, recent: 0, restored: 0, updated: 0, current: 0, incomplete: 0,
    unverified: 0, skipped: 0, errors: 0, truncated: false};
  let nextPageToken;
  for (let page = 0; page < MAX_AUTH_PAGES; page++) {
    const result = await auth.listUsers(1000, nextPageToken);
    counts.scanned += result.users.length;
    for (const account of result.users) {
      if (!isRecent(account, nowMs)) continue;
      // Auth anonymous accounts cannot have a Google provider or completed signup marker.
      // The transaction checks authoritative signup information and Kakao mapping.
      counts.recent++;
      try {
        const action = await reconcileOne({db, account, timestamp, serverTimestamp});
        counts[action]++;
      } catch (_) {
        counts.errors++;
      }
    }
    nextPageToken = result.pageToken;
    if (!nextPageToken) return counts;
  }
  counts.truncated = Boolean(nextPageToken);
  return counts;
}
module.exports = {reconcileRecentMembers, reconcileOne, isRecent, LOOKBACK_MS};
