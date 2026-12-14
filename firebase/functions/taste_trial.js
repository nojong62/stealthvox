"use strict";

// 맛보기 — 인트로 "맛보기" 버튼이 부르는 함수(2026-12-10 실장님).
//
//   · 가입 전 익명 계정에 1시간을 넣는다. 대화방·Duo·공부방을 합쳐 이 시간으로 쓴다.
//   · **가입 보너스와 같은 1시간이다.** 기기 기록을 가입 보너스와 같은
//     signup_bonus_devices에 남긴다. 그래서
//       - 맛보기를 받은 폰은 가입해도 보너스를 또 받지 않고(남은 시간은 그대로 이어진다),
//       - 이미 가입 보너스를 받은 폰은 맛보기 시간이 없다.
//   · signup_bonus_given은 쓰지 않는다 — 앱이 그 값으로 재방문 회원을 가린다.
//     가입하면 grantSignupBonus가 기기 기록을 보고 0초로 그 표시만 남긴다.
//   · taste_trial_users/{uid}는 서버만 쓰는 표시다. Duo 과금이 체험자를
//     회원처럼(자기 몫을 자기 시간에서) 다루는 근거다(billing_duo.js).
//   · 같은 익명 계정이 다시 부르면 새로 주지 않고 남은 시간만 알려 준다.
//   · 로그아웃·재설치로 익명 계정이 바뀌어도, 같은 폰이면 남은 시간을 새 계정으로
//     옮긴다(총량은 그대로 1시간). 그 계정으로 가입했으면 옮기지 않는다.

const {HttpsError, onCall} = require("firebase-functions/v2/https");
const signupBonus = require("./signup_bonus");
const quota = require("./taste_trial_quota");
const {readBlocked} = require("./block_check");

const REGION = "asia-northeast3";
const USER_COLLECTION = "taste_trial_users";

function isAnonymousToken(token) {
  return Boolean(token && token.firebase &&
    token.firebase.sign_in_provider === "anonymous");
}

function balanceOf(data) {
  const value = data && data.remainingTime;
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

/**
 * 순수 장부 처리. 반환: { granted, resumed, remainingTime, reason? }
 *   resumed      이 폰의 맛보기를 이어 쓴다(같은 계정, 또는 옛 익명 계정에서 옮김)
 *   device_used  이 폰은 맛보기나 가입 보너스를 이미 받았다
 */
async function grantTasteTrial({db, uid, deviceKey, serverTimestamp, splitEnabled = false, splitCapable = false}) {
  const userRef = db.doc(`users/${uid}`);
  const markerRef = db.doc(`${USER_COLLECTION}/${uid}`);
  const deviceRef = db.doc(`${signupBonus.DEVICE_COLLECTION}/${deviceKey}`);
  return db.runTransaction(async (tx) => {
    const userSnap = await tx.get(userRef);
    const markerSnap = await tx.get(markerRef);
    const deviceSnap = await tx.get(deviceRef);
    const current = userSnap.exists ? balanceOf(userSnap.data()) : 0;
    const existingUser = userSnap.exists ? userSnap.data() : {};
    const existingQuota = quota.readQuota(existingUser[quota.FIELD]);
    const unsupported = {granted: false, resumed: false, remainingTime: 0, reason: "update_required"};
    if (markerSnap.exists) {
      if (existingQuota && !splitCapable) return unsupported;
      let allowance = existingQuota;
      if (!allowance && splitEnabled && splitCapable && !existingUser.activeBillingSessionId) {
        allowance = quota.migrateQuota(current);
        tx.set(userRef, {[quota.FIELD]: allowance, remainingTime: quota.quotaTotal(allowance)}, {merge: true});
      }
      return {
        granted: false, resumed: true,
        remainingTime: allowance ? quota.quotaTotal(allowance) : current,
        ...(allowance ? {trialQuota: allowance} : {}),
      };
    }
    if (deviceSnap.exists) {
      const used = {granted: false, resumed: false, remainingTime: current, reason: "device_used"};
      const record = deviceSnap.data() || {};
      const oldUid = record.uid;
      if (record.source !== "taste_trial" || !oldUid || oldUid === uid) return used;
      const oldRef = db.doc(`users/${oldUid}`);
      const oldSnap = await tx.get(oldRef);
      const oldMarker = await tx.get(db.doc(`${USER_COLLECTION}/${oldUid}`));
      const oldMember = await tx.get(db.doc(`real_members/${oldUid}`));
      const old = (oldSnap.exists && oldSnap.data()) || {};
      // 가입해 회원이 된 계정의 시간은 그 회원 것이다.
      if (!oldMarker.exists || oldMember.exists || old.signup_bonus_given === true) return used;
      const oldQuota = quota.readQuota(old[quota.FIELD]);
      if (oldQuota && !splitCapable) return unsupported;
      // Never move an allowance while an old account still owns a billing
      // reservation: it could be refunded after the device transfer.
      if (old.activeBillingSessionId) {
        return {granted: false, resumed: false, remainingTime: 0, reason: "trial_session_active"};
      }
      const allowance = oldQuota || (splitEnabled && splitCapable
        ? quota.migrateQuota(balanceOf(old)) : null);
      const updated = allowance ? quota.quotaTotal(allowance)
        : current + Math.max(0, balanceOf(old));
      tx.set(oldRef, {
        remainingTime: 0,
        ...(allowance ? {[quota.FIELD]: quota.migrateQuota(0)} : {}),
      }, {merge: true});
      tx.set(deviceRef, {uid}, {merge: true});
      tx.set(markerRef, {
        uid, grantedSeconds: 0, grantedAt: serverTimestamp(), movedFrom: oldUid,
      });
      tx.set(userRef, {
        remainingTime: updated,
        ...(allowance ? {[quota.FIELD]: allowance} : {}),
        taste_trial: true,
        taste_trial_granted_at: serverTimestamp(),
      }, {merge: true});
      return {granted: false, resumed: true, remainingTime: updated,
        ...(allowance ? {trialQuota: allowance} : {})};
    }
    const seconds = signupBonus.SIGNUP_BONUS_SECONDS;
    const allowance = splitEnabled && splitCapable ? quota.initialQuota() : null;
    const updated = allowance ? quota.quotaTotal(allowance) : current + seconds;
    tx.set(deviceRef, {
      uid, grantedSeconds: seconds, grantedAt: serverTimestamp(), source: "taste_trial",
    });
    tx.set(markerRef, {uid, grantedSeconds: seconds, grantedAt: serverTimestamp()});
    tx.set(userRef, {
      remainingTime: updated,
      ...(allowance ? {[quota.FIELD]: allowance} : {}),
      taste_trial: true,
      taste_trial_granted_at: serverTimestamp(),
    }, {merge: true});
    return {granted: true, resumed: false, remainingTime: updated,
      ...(allowance ? {trialQuota: allowance} : {})};
  });
}

/**
 * 회원이 쓰는 폰을 기록한다(2026-12-10 실장님). 회원이 한 번이라도 로그인한
 * 폰에서는 맛보기가 열리지 않는다(같은 signup_bonus_devices를 본다).
 *
 * ⚠️ 가입 보너스를 가로채지 않게, 이 계정이 가입 보너스 판정을 이미 거친
 * 뒤(signup_bonus_given)에만 기록한다. 새로 가입한 사람은 grantSignupBonus가
 * 먼저 보너스를 주고 그 자리에서 기록한다.
 * 반환: { recorded, reason? }
 */
async function recordMemberDevice({db, uid, deviceKey, serverTimestamp}) {
  const userRef = db.doc(`users/${uid}`);
  const deviceRef = db.doc(`${signupBonus.DEVICE_COLLECTION}/${deviceKey}`);
  return db.runTransaction(async (tx) => {
    const userSnap = await tx.get(userRef);
    const deviceSnap = await tx.get(deviceRef);
    const user = userSnap.exists ? userSnap.data() : {};
    if (!user || user.signup_bonus_given !== true) {
      return {recorded: false, reason: "bonus_not_settled"};
    }
    if (deviceSnap.exists) return {recorded: false, reason: "already_recorded"};
    tx.set(deviceRef, {
      uid, grantedSeconds: 0, grantedAt: serverTimestamp(), source: "member_login",
    });
    return {recorded: true};
  });
}

/** 이 사람을 Duo 과금에서 회원처럼 보는가(맛보기 표시가 있는가). 트랜잭션 안팎 모두. */
async function hasTasteMarker(reader, db, uid) {
  if (!uid) return false;
  const ref = db.doc(`${USER_COLLECTION}/${uid}`);
  const snap = await (reader === db ? ref.get() : reader.get(ref));
  return Boolean(snap && snap.exists);
}

function createTasteTrial({admin}) {
  const db = () => admin.firestore();
  const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();
  return {
    startTasteTrial: onCall({region: REGION, enforceAppCheck: true}, async (request) => {
      const uid = request.auth && request.auth.uid;
      if (!uid) throw new HttpsError("unauthenticated", "Authentication is required.");
      if (!isAnonymousToken(request.auth.token)) {
        throw new HttpsError("failed-precondition", "Taste trial is for guests only.");
      }
      const deviceKey = signupBonus.bonusDeviceKey((request.data || {}).deviceId);
      if (!deviceKey) throw new HttpsError("invalid-argument", "deviceId is invalid.");
      if (await readBlocked(db(), uid)) {
        throw new HttpsError("permission-denied", "This account is restricted.");
      }
      const store = db();
      const splitCapable = (request.data || {}).trialQuotaVersion === quota.VERSION;
      const setting = splitCapable ? await store.doc("app_config/taste_trial").get() : null;
      const splitEnabled = Boolean(setting && setting.exists &&
        setting.data().splitQuotaEnabled === true);
      const result = await grantTasteTrial({db: store, uid, deviceKey, serverTimestamp,
        splitCapable, splitEnabled});
      console.info("startTasteTrial", {uid, ...result});
      return result;
    }),

    recordMemberDevice: onCall({region: REGION, enforceAppCheck: true}, async (request) => {
      const uid = request.auth && request.auth.uid;
      if (!uid) throw new HttpsError("unauthenticated", "Authentication is required.");
      if (isAnonymousToken(request.auth.token)) {
        throw new HttpsError("failed-precondition", "Members only.");
      }
      const deviceKey = signupBonus.bonusDeviceKey((request.data || {}).deviceId);
      if (!deviceKey) throw new HttpsError("invalid-argument", "deviceId is invalid.");
      return recordMemberDevice({db: db(), uid, deviceKey, serverTimestamp});
    }),
  };
}

module.exports = {
  USER_COLLECTION,
  createTasteTrial,
  grantTasteTrial,
  hasTasteMarker,
  isAnonymousToken,
  recordMemberDevice,
};
