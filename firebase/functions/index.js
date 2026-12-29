// ============================================================================
// firebase/functions/index.js
// ----------------------------------------------------------------------------
// Cloud Functions for StealthVox
//   - onUserDeleted:        cleanup when a Firebase Auth user is deleted
//   - deductRemainingTime:  callable that deducts user's subscription time
//                           (with auth check, range validation, transaction)
//   - kakaoCustomAuth:      callable that maps a Kakao account to a Firebase uid
//   - linkOrCreateAccount:  callable that resolves accounts by email
// Runtime:  Node.js 20
// Region:   us-central1 (default)
// ============================================================================

const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
const crypto = require("crypto");
const { defineSecret } = require("firebase-functions/params");
const { resolveLegacyGoogleAccount } = require("./legacy_google_account");
const { processRevenueCatPurchase } = require("./revenuecat_purchase");
const { writeUsageLogIdempotently } = require("./usage_log");
const { deductTimeIdempotently } = require("./deduct_time");
const { readBlocked } = require("./block_check");
const revenueCatWebhookSecret = defineSecret("REVENUECAT_WEBHOOK_SECRET");

// ----------------------------------------------------------------------------
// Duo direct-talk TURN credentials.
//
// TURN relays actual call media, so its credentials are billed by bandwidth.
// A static password shipped inside the APK can be extracted and used by anyone
// to relay their own traffic on our bill -- so the long-term secret lives ONLY
// here, and the app receives short-lived credentials derived from it.
//
// TURN_SHARED_SECRET  the coturn `static-auth-secret` (REST API / long-term
//                     credential mechanism). Never leaves the server.
// TURN_URLS           comma-separated turn: / turns: URLs. Not a secret, but
//                     kept in config so the provider can change without a
//                     client release.
//
// Both are unset until a TURN provider is chosen. When either is missing this
// callable returns 'not-found' and the client falls back to STUN-only -- it
// never invents an address or a password.
// ----------------------------------------------------------------------------
const turnSharedSecret = defineSecret("TURN_SHARED_SECRET");

// Google ID Token을 받아 줄 audience 화이트리스트. StealthVox가 발급한 OAuth
// 클라이언트만 통과시킨다. GoogleSignIn(Android)이 만든 ID Token의 aud는 보통
// web client(type=3)이고, 구성에 따라 Android client(type=1)가 될 수도 있어
// 둘 다 넣는다. 값은 비밀이 아니다(google-services.json에 그대로 들어 있다).
const GOOGLE_ALLOWED_AUDIENCES = [
  "450483026108-j5nmgab8pebqlfu2ilm5dfbq78j6jv4r.apps.googleusercontent.com",
];

let _googleOAuthClient = null;
function googleOAuthClient() {
  if (!_googleOAuthClient) {
    const { OAuth2Client } = require("google-auth-library");
    _googleOAuthClient = new OAuth2Client();
  }
  return _googleOAuthClient;
}


admin.initializeApp();
const { interpretUtterance } = require("./duo_interpreter");
const duoOriginalVoice = require("./duo_original_voice");
const duoBoard = require("./duo_board");
const secureAiGateway = require("./secure_ai_gateway");
const memberRegistry = require("./member_registry");
const accountDeletion = require("./account_deletion");
const accountDiscovery = require("./account_discovery");

// Callable Interpreter v2 is deployed dark while the client rollout flag is
// false. Existing direct/realtime functions keep their original regions and
// implementations.
exports.interpretUtterance = interpretUtterance;
exports.allowDuoOriginalVoice = duoOriginalVoice.allowDuoOriginalVoice;
exports.uploadDuoOriginalVoice = duoOriginalVoice.uploadDuoOriginalVoice;
exports.deleteDuoOriginalVoiceForHistory = duoOriginalVoice.deleteDuoOriginalVoiceForHistory;
exports.expireDuoOriginalVoice = duoOriginalVoice.expireDuoOriginalVoice;
exports.publishDuoBoardPost = duoBoard.publishDuoBoardPost;
exports.withdrawDuoBoardPost = duoBoard.withdrawDuoBoardPost;
exports.claimDuoBoardPost = duoBoard.claimDuoBoardPost;
exports.requestDuoBoardPost = duoBoard.requestDuoBoardPost;
exports.openDuoBoardRequest = duoBoard.openDuoBoardRequest;
exports.cancelDuoBoardRequest = duoBoard.cancelDuoBoardRequest;
exports.declineDuoBoardRequest = duoBoard.declineDuoBoardRequest;
exports.resumeDuoBoardPost = duoBoard.resumeDuoBoardPost;
exports.setDuoBoardPostVisibility = duoBoard.setDuoBoardPostVisibility;
exports.syncDuoBoardHostPresence = duoBoard.syncDuoBoardHostPresence;
exports.completeDuoBoardPostOnJoin = duoBoard.completeDuoBoardPostOnJoin;
exports.notifyPrivateDuoInviteWaiting = duoBoard.notifyPrivateDuoInviteWaiting;
exports.expireInactiveDuoBoardPosts = duoBoard.expireInactiveDuoBoardPosts;
exports.recoverDuoBoardReservations = duoBoard.recoverDuoBoardReservations;
exports.reportDuoPartner = duoBoard.reportDuoPartner;
exports.setDuoBoardPushWindow = duoBoard.setDuoBoardPushWindow;
exports.duoWebBoard = duoBoard.duoWebBoard;
const duoHistoryHandoff = require("./duo_history_handoff");
exports.issueDuoHistoryHandoff = duoHistoryHandoff.issueDuoHistoryHandoff;
exports.redeemDuoHistoryHandoff = duoHistoryHandoff.redeemDuoHistoryHandoff;
exports.mintAiGatewaySession = secureAiGateway.mintAiGatewaySession;
exports.mintDeepgramToken = secureAiGateway.mintDeepgramToken;
exports.mintOpenAiRealtimeToken = secureAiGateway.mintOpenAiRealtimeToken;
exports.openAiProxy = secureAiGateway.openAiProxy;
exports.syncRealMemberProfile =
  memberRegistry.createSyncRealMemberProfile(admin);

// 관리자 웹 전용 (Claim admin == true). firebase/functions/admin_ops.js
const adminOps = require("./admin_ops").createAdminOps(admin);
const apiCosts = require("./api_costs");
exports.adminGetApiCosts = apiCosts.adminGetApiCosts;
exports.adminSaveApiCostSettings = apiCosts.adminSaveApiCostSettings;
exports.adminRefreshApiCosts = apiCosts.adminRefreshApiCosts;
exports.dailyApiCosts = apiCosts.dailyApiCosts;
exports.adminAddNote = adminOps.adminAddNote;
exports.adminDeleteNote = adminOps.adminDeleteNote;
exports.adminSetTestAccount = adminOps.adminSetTestAccount;
exports.adminAdjustTime = adminOps.adminAdjustTime;
exports.adminSetBlocked = adminOps.adminSetBlocked;
exports.adminSetHold = adminOps.adminSetHold;
exports.adminListTasteTrials = require("./admin_taste_trials").createAdminTasteTrials(admin);

// 공부방 체험 (인트로 버튼). firebase/functions/study_trial.js
const studyTrial = require("./study_trial").createStudyTrial({admin});
exports.startStudyTrial = studyTrial.startStudyTrial;
// 맛보기 (인트로 버튼, 가입 보너스와 같은 1시간). firebase/functions/taste_trial.js
const tasteTrial = require("./taste_trial").createTasteTrial({admin});
exports.startTasteTrial = tasteTrial.startTasteTrial;
exports.recordMemberDevice = tasteTrial.recordMemberDevice;
const signupBonus = require("./signup_bonus");

// 서버 세션·예약·정산 (설계서 docs/billing_server_session_design.md). 새 앱 전용.
// 옛 deductRemainingTime은 이전 기간 동안 그대로 둔다.
const billingSessions = require("./billing_session_functions").createBillingSessionFunctions({ admin });
exports.startBillingSession = billingSessions.startBillingSession;
exports.billingHeartbeat = billingSessions.billingHeartbeat;
exports.pauseBillingSession = billingSessions.pauseBillingSession;
exports.resumeBillingSession = billingSessions.resumeBillingSession;
exports.rollBillingSegment = billingSessions.rollBillingSegment;
exports.endBillingSession = billingSessions.endBillingSession;
exports.refreshBillingSession = billingSessions.refreshBillingSession;
exports.approveDuoCover = billingSessions.approveDuoCover;
exports.sweepBillingSessions = billingSessions.sweepBillingSessions;

// 쿠폰 코드 (스토어 입력칸 + 관리자 웹 발급). firebase/functions/coupons.js
const coupons = require("./coupons").createCouponFunctions({admin});
exports.redeemCoupon = coupons.redeemCoupon;
exports.adminCreateCoupons = coupons.adminCreateCoupons;
exports.adminUpdateCoupon = coupons.adminUpdateCoupon;

// 쇼츠 링크 → 시나리오톡 세 칸. firebase/functions/shorts_scenario.js
const shortsScenario = require("./shorts_scenario").createShortsScenario({admin});
exports.extractShortsScenario = shortsScenario.extractShortsScenario;
// 녹음 가져오기 → 공부방 대화. firebase/functions/recording_scenario.js
const recordingScenario = require("./recording_scenario").createRecordingScenario({admin});
exports.extractRecordingScenario = recordingScenario.extractRecordingScenario;

// 헬스체크(자가진단) — 매일 07:00 KST + 관리자 수동 실행. firebase/functions/health_check.js
const healthCheck = require("./health_check");
exports.dailyHealthCheck = healthCheck.dailyHealthCheck;
exports.runHealthCheckNow = healthCheck.runHealthCheckNow;

// Crashlytics 알림 메일 — 새 치명 오류·ANR·재발·급증. firebase/functions/crash_alert.js
const crashAlert = require("./crash_alert");
exports.crashAlertNewFatal = crashAlert.crashAlertNewFatal;
exports.crashAlertNewAnr = crashAlert.crashAlertNewAnr;
exports.crashAlertRegression = crashAlert.crashAlertRegression;
exports.crashAlertVelocity = crashAlert.crashAlertVelocity;


async function verifyGoogleOAuthIdToken(idToken) {
  if (!idToken || typeof idToken !== "string") {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "idToken is required for Google provider."
    );
  }

  // linkOrCreateAccount와 같은 검증. tokeninfo는 audience를 제한하지 않아
  // 다른 앱에 발급된 같은 Google 계정의 토큰도 통과했다(계정 복구 로그인 경로).
  let payload;
  try {
    const ticket = await googleOAuthClient().verifyIdToken({
      idToken: idToken,
      audience: GOOGLE_ALLOWED_AUDIENCES,
    });
    payload = ticket.getPayload();
  } catch (e) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Google token verification failed."
    );
  }
  if (!payload || payload.email_verified !== true || !payload.sub) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Google token verification failed."
    );
  }
  return {
    providerUid: String(payload.sub),
    email: payload.email || null,
    displayName: payload.name || null,
  };
}

async function verifyKakaoAccessToken(accessToken) {
  if (!accessToken || typeof accessToken !== "string") {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "kakaoAccessToken (string) is required."
    );
  }

  try {
    const resp = await fetch("https://kapi.kakao.com/v2/user/me", {
      method: "GET",
      headers: { Authorization: "Bearer " + accessToken },
    });
    if (!resp.ok) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "Kakao token rejected (status " + resp.status + ")."
      );
    }
    const profile = await resp.json();
    return {
      providerUid: profile && profile.id != null ? String(profile.id) : null,
      email:
        profile && profile.kakao_account && profile.kakao_account.email
          ? profile.kakao_account.email
          : null,
    };
  } catch (e) {
    if (e instanceof functions.https.HttpsError) throw e;
    throw new functions.https.HttpsError(
      "internal",
      "Kakao verification failed: " + String(e)
    );
  }
}
// ----------------------------------------------------------------------------
// createTurnCredential
//
// Mints a short-lived TURN credential for a Duo direct-talk call, using the
// coturn REST-API (long-term credential) scheme:
//
//   username   = "<unix-expiry>:<uid>"
//   credential = base64( HMAC-SHA1( shared_secret, username ) )
//
// The TURN server validates this itself, so no per-call state is kept here.
// The shared secret never reaches the client.
//
// Anonymous Duo guests are allowed: they sign in with signInAnonymously() and
// are real participants in the call. What is NOT allowed is an unauthenticated
// caller.
//
// Returns 'not-found' when no TURN provider is configured yet. That is a
// normal state before a provider is chosen -- the client then runs STUN-only
// and logs that P2P-impossible networks will fail silently.
// ----------------------------------------------------------------------------
const TURN_CREDENTIAL_TTL_SECONDS = 600;
const turnRequestTimestamps = new Map();

function checkTurnRateLimit(uid) {
  const now = Date.now();
  const windowMs = 60 * 1000;
  const recent = (turnRequestTimestamps.get(uid) || []).filter(
    (timestamp) => now - timestamp < windowMs
  );
  if (recent.length >= 10) return false;
  recent.push(now);
  turnRequestTimestamps.set(uid, recent);
  if (turnRequestTimestamps.size > 1000) {
    for (const [key, values] of turnRequestTimestamps.entries()) {
      if (values.every((timestamp) => now - timestamp >= windowMs)) {
        turnRequestTimestamps.delete(key);
      }
    }
  }
  return true;
}

exports.createTurnCredential = functions
  .region("us-central1")
  // minInstances: 앱의 대기 한도(kDuoTurnFetchTimeout, 당시 6초→현재 10초)에 비해 콜드스타트가
  // 5.7~6.2초 걸려 첫 호출이 시간 초과 → TURN 없이 STUN만으로 붙던 문제(2026-12-02 실측).
  .runWith({ secrets: [turnSharedSecret], minInstances: 1 })
  .https.onCall(async (data, context) => {
    if (!context.auth || !context.auth.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "Authentication is required."
      );
    }
    // 차단 확인은 2초까지만 기다린다. 한동안 놀고 난 뒤 첫 Firestore 읽기가 ~5초 걸려
    // 앱의 6초 제한(kDuoTurnFetchTimeout)을 넘기던 문제(2026-12-02 실측). 시간 초과·읽기 실패는
    // 통과로 본다(block_check.js의 기존 정책과 같다). 임시 TURN 자격증명은 10분짜리라 영향이 작다.
    const blocked = await Promise.race([
      readBlocked(admin.firestore(), context.auth.uid).catch(() => false),
      new Promise((resolve) => setTimeout(() => resolve(false), 2000)),
    ]);
    if (blocked) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "This account is restricted."
      );
    }
    if (!checkTurnRateLimit(context.auth.uid)) {
      throw new functions.https.HttpsError(
        "resource-exhausted",
        "Too many TURN credential requests."
      );
    }

    // TURN_URLS is plain config, not a secret. Comma-separated.
    const urls = String(process.env.TURN_URLS || "")
      .split(",")
      .map((u) => u.trim())
      .filter((u) => u.startsWith("turn:") || u.startsWith("turns:"));

    let secret = "";
    try {
      secret = turnSharedSecret.value() || "";
    } catch (_) {
      secret = "";
    }

    if (urls.length === 0 || !secret) {
      // Not configured yet. Say so plainly instead of returning a broken
      // credential the client would spend 20 seconds failing on.
      throw new functions.https.HttpsError(
        "not-found",
        "No TURN provider is configured."
      );
    }

    const expiry = Math.floor(Date.now() / 1000) + TURN_CREDENTIAL_TTL_SECONDS;
    const username = expiry + ":" + context.auth.uid;
    const credential = crypto
      .createHmac("sha1", secret)
      .update(username)
      .digest("base64");

    return {
      iceServers: [
        { urls: ["stun:stun.l.google.com:19302"] },
        { urls, username, credential },
      ],
      expiresAt: expiry,
    };
  });

// ----------------------------------------------------------------------------
// onUserDeleted
// Trigger: Firebase Auth user.delete
// Cleans up the user's Firestore document when their account is deleted,
// then the member row and login maps (account_deletion.js).
// ----------------------------------------------------------------------------
exports.onUserDeleted = functions.auth.user().onDelete(async (user) => {
  const firestore = admin.firestore();
  const userRef = firestore.doc("users/" + user.uid);

  try {
    await duoOriginalVoice.revokeDuoOriginalVoiceForAccount(user.uid);
  } catch (err) {
    console.error(`[onUserDeleted] Error revoking Duo original voice for uid=${user.uid}:`, err);
  }

  try {
    // Delete the user document and all nested collections.
    await firestore.recursiveDelete(userRef);
    console.log(`[onUserDeleted] Deleted all data for uid=${user.uid}`);
  } catch (err) {
    console.error(`[onUserDeleted] Error deleting data for uid=${user.uid}:`, err);
  }

  try {
    const removed = await accountDeletion.cleanUpDeletedAccount(firestore, user.uid);
    console.log(`[onUserDeleted] Cleared member row and login maps for uid=${user.uid}`,
      removed.length);
  } catch (err) {
    console.error(`[onUserDeleted] Error clearing member row for uid=${user.uid}:`, err);
  }
});

// ----------------------------------------------------------------------------
// deductRemainingTime
// Type:   HTTPS Callable
// Input:  { seconds: number }   integer, 1 to 600
// Output: { remainingTime: number }
//
// Anti-tamper safeguards:
//   1. Caller must be authenticated.
//   2. seconds must be an integer in the range [1, 600].
//   3. Uses a Firestore transaction to avoid race conditions when multiple
//      clients (or rapid successive calls) try to deduct concurrently.
//
// Logs every deduction (uid, before, deducted, after) for audit/debug.
// ----------------------------------------------------------------------------
exports.deductRemainingTime = functions.https.onCall(async (data, context) => {
  // 1. Authentication check
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Request must be authenticated."
    );
  }

  // 2. Input validation
  const seconds = data.seconds;
  if (
    typeof seconds !== "number" ||
    !Number.isInteger(seconds) ||
    seconds <= 0 ||
    seconds > 600
  ) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "seconds must be an integer between 1 and 600."
    );
  }

  const requestId = typeof data.request_id === "string" ? data.request_id : "";
  if (requestId && !/^[A-Za-z0-9_-]{10,120}$/.test(requestId)) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "request_id must be a stable 10-120 character identifier."
    );
  }

  // 3. Transactional deduction (prevents race conditions and, with
  //    request_id, a second deduction when a lost response is retried)
  const uid = context.auth.uid;
  const result = await deductTimeIdempotently({
    db: admin.firestore(),
    uid,
    seconds,
    requestId,
    anonymousCaller: context.auth.token?.firebase?.sign_in_provider === "anonymous",
    serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
  });
  if (result.requiresTrialSession) {
    throw new functions.https.HttpsError("failed-precondition", "Use a mode-specific trial session.");
  }

  functions.logger.info("deductRemainingTime", {
    uid: uid,
    before: result.before,
    deducted: result.duplicate ? 0 : seconds,
    after: result.after,
    duplicate: result.duplicate,
    idempotency: requestId ? "client" : "legacy",
  });

  return { remainingTime: result.after };
});

// ----------------------------------------------------------------------------
// grantSignupBonus
// Type:   HTTPS Callable
// Output: { granted: boolean, remainingTime: number }
//
// Grants a one-time signup bonus during the test period. The client may call
// this after Google/Kakao auth, but the server owns the idempotency check.
//
// The bonus was 0 from 2026-10-17 (Study Room trial instead). Since 2026-11-06
// it is 30 minutes (1 hour from 2026-11-07), once per phone
// (signup_bonus_devices/{sha256(deviceId)}).
// The call always marks signup_bonus_given, because the client reads that flag
// to tell a returning member from a new one.
// ----------------------------------------------------------------------------
exports.grantSignupBonus = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Request must be authenticated."
    );
  }

  const uid = context.auth.uid;
  if (await readBlocked(admin.firestore(), uid)) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "This account is restricted."
    );
  }
  const userRef = admin.firestore().doc("users/" + uid);
  // 2026-11-06: 폰 하나에 한 번(11-07부터 1시간, signup_bonus.js). 기기 ID가 없으면 0.
  const deviceKey = signupBonus.bonusDeviceKey(data && data.deviceId);
  const deviceRef = deviceKey
    ? admin.firestore().doc(signupBonus.DEVICE_COLLECTION + "/" + deviceKey)
    : null;

  const result = await admin.firestore().runTransaction(async (tx) => {
    const snap = await tx.get(userRef);
    const deviceSnap = deviceRef ? await tx.get(deviceRef) : null;
    const userData = snap.exists ? snap.data() : {};
    const current =
      userData && typeof userData.remainingTime === "number"
        ? userData.remainingTime
        : 0;

    if (userData && userData.signup_bonus_given === true) {
      return { granted: false, remainingTime: current };
    }

    const bonusSeconds = signupBonus.bonusSecondsFor({
      key: deviceKey,
      deviceRecordExists: !!(deviceSnap && deviceSnap.exists),
    });
    if (deviceRef && !(deviceSnap && deviceSnap.exists)) {
      tx.set(deviceRef, {
        uid: uid,
        grantedSeconds: bonusSeconds,
        grantedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    const updated = current + bonusSeconds;
    tx.set(
      userRef,
      {
        remainingTime: updated,
        signup_bonus_given: true,
        signup_bonus_granted_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    functions.logger.info("grantSignupBonus", {
      uid: uid,
      before: current,
      bonusSeconds: bonusSeconds,
      after: updated,
    });

    return { granted: bonusSeconds > 0, remainingTime: updated };
  });

  return result;
});
// ----------------------------------------------------------------------------
// revenueCatWebhook
// Type:   HTTPS Request (called by RevenueCat, NOT a Firebase callable)
// Purpose: Server-side time top-up. Replaces client-side remainingTime writes.
//
// Secret handling: uses defineSecret() (Cloud Secret Manager), NOT functions.config().
//   Set it once with:
//     firebase functions:secrets:set REVENUECAT_WEBHOOK_SECRET
//
// Security / safeguards:
//   1. POST only.
//   2. Authorization header must match the configured webhook secret.
//   3. Only INITIAL_PURCHASE / NON_RENEWING_PURCHASE events are processed.
//   4. PRODUCTION is accepted; SANDBOX requires a server-side UID allowlist.
//   5. product_id must be in PRODUCTS map (unknown products ignored).
//   6. Idempotent on event.id (RevenueCat may deliver the same event twice).
//   7. Transactional credit (mirrors deductRemainingTime's pattern).
// ----------------------------------------------------------------------------

// product_id -> { seconds to credit, display title } (StealthVox consumables)
//
// Titles must match lib/custom_code/widgets/store_master.dart (kStorePlans), so
// the Purchase History sheet shows the same name the Store sells. Keeping
// seconds and title side by side stops the two from drifting apart.
const PRODUCTS = {
  stealthvox_10m: { seconds: 600, title: "10 Minutes" },
  stealthvox_1h: { seconds: 3600, title: "1 Hour" },
  stealthvox_5h: { seconds: 18000, title: "5 Hours" },
  stealthvox_10h: { seconds: 36000, title: "10 Hours" },
};

exports.revenueCatWebhook = functions
  .runWith({ secrets: [revenueCatWebhookSecret] })
  .https.onRequest(async (req, res) => {
    // 1. POST only
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }

    // 2. Authorization header check (secret from Cloud Secret Manager)
    const expectedAuth = revenueCatWebhookSecret.value();
    const gotAuth = req.headers["authorization"] || "";
    if (!expectedAuth || gotAuth !== expectedAuth) {
      functions.logger.warn("revenueCatWebhook: unauthorized", {
        reason: "unauthorized",
      });
      res.status(401).send("Unauthorized");
      return;
    }

    // 3. Parse event
    const event = req.body && req.body.event ? req.body.event : null;
    if (!event) {
      res.status(400).send("Bad Request: missing event");
      return;
    }

    const eventType = event.type;
    const eventId = event.id;
    const appUserId = event.app_user_id;
    const productId = event.product_id;
    const environment = event.environment;

    // Acknowledge (200) for anything we intentionally skip, so RevenueCat
    // does not retry. Only credit time for the cases below.

    // 3a. Only purchase-type events
    if (
      eventType !== "INITIAL_PURCHASE" &&
      eventType !== "NON_RENEWING_PURCHASE"
    ) {
      res.status(200).send("Ignored: event type " + eventType);
      return;
    }

    // 4. Validation, sandbox allowlist, and idempotent transactional credit.
    const firestore = admin.firestore();

    try {
      const result = await processRevenueCatPurchase({
        firestore,
        event,
        products: PRODUCTS,
        serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
      });
      const logData = {
        reason: result.reason,
        eventId: result.eventId || eventId,
        appUserId: result.appUserId || appUserId,
        productId: result.productId || productId,
        environment: result.environment || environment,
      };
      if (result.reason === "success") {
        functions.logger.info("revenueCatWebhook: success", {
          ...logData,
          secondsAdded: result.secondsAdded,
          remainingTime: result.remainingTime,
        });
        res.status(200).send("OK: success");
        return;
      }
      functions.logger.info("revenueCatWebhook: " + result.reason, logData);
      res.status(200).send("Ignored: " + result.reason);
    } catch (err) {
      functions.logger.error("revenueCatWebhook: transaction failed", {
        eventId: eventId,
        appUserId: appUserId,
        error: String(err),
      });
      // 500 → RevenueCat will retry later, which is what we want on a real failure.
      res.status(500).send("Internal Error");
    }
  });

// [B-BILLING] Server-owned usage_logs writer. The client only calls this
// callable; created_at/after/before are derived on the server for consistency.
// Admin SDK bypasses Firestore rules, so client direct writes remain blocked.
exports.logUsageSession = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Request must be authenticated."
    );
  }
  const uid = context.auth.uid;

  const mode = typeof data.mode === "string" ? data.mode : "";
  const rate = typeof data.rate === "number" ? data.rate : null;
  const secondsUsed = data.seconds_used;
  const actualSeconds = data.actual_seconds;
  const roomId = typeof data.room_id === "string" ? data.room_id : "";
  const sessionId = typeof data.session_id === "string" ? data.session_id : "";
  const requestId = typeof data.request_id === "string" ? data.request_id : "";

  if (
    typeof secondsUsed !== "number" ||
    !Number.isInteger(secondsUsed) ||
    secondsUsed <= 0 ||
    secondsUsed > 86400
  ) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "seconds_used must be a positive integer (<= 86400)."
    );
  }
  if (
    typeof actualSeconds !== "number" ||
    !Number.isInteger(actualSeconds) ||
    actualSeconds < 0 ||
    actualSeconds > 86400
  ) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "actual_seconds must be a non-negative integer (<= 86400)."
    );
  }
  if (requestId && !/^[A-Za-z0-9_-]{10,120}$/.test(requestId)) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "request_id must be a stable 10-120 character identifier."
    );
  }
  // Older installed builds do not send request_id. Keep them working during
  // rollout; only new builds receive retry deduplication guarantees.
  const effectiveRequestId = requestId ||
    `legacy_${crypto.randomBytes(16).toString("hex")}`;

  const result = await writeUsageLogIdempotently({
    db: admin.firestore(),
    uid,
    requestId: effectiveRequestId,
    fields: {
      mode,
      rate,
      seconds_used: secondsUsed,
      actual_seconds: actualSeconds,
      room_id: roomId,
      session_id: sessionId,
    },
    serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
  });

  functions.logger.info("logUsageSession", {
    uid: uid,
    mode: mode,
    seconds_used: secondsUsed,
    before: result.beforeSeconds,
    after: result.afterSeconds,
    duplicate: result.duplicate,
    idempotency: requestId ? "client" : "legacy",
  });

  return {
    ok: true,
    duplicate: result.duplicate,
    before_seconds: result.beforeSeconds,
    after_seconds: result.afterSeconds,
  };
});

// ----------------------------------------------------------------------------
// kakaoCustomAuth
// Type:   HTTPS Callable (caller must already be authenticated; anonymous ok)
// Input:  { kakaoAccessToken: string }
// Output: { token: string }   // Client uses signInWithCustomToken.
//
// Integration policy:
//   1. Verify the Kakao access token via kapi.kakao.com/v2/user/me.
//   2. Resolve kakao_uid_map/{kakaoId}.
//        - Existing map: return that uid for repeat Kakao logins.
//        - Missing map: bind the current anonymous uid to preserve its data.
//   3. Issue a Firebase custom token for the resolved uid.
// ----------------------------------------------------------------------------
exports.kakaoCustomAuth = functions
  .region("us-central1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "Request must be authenticated (anonymous ok)."
      );
    }
    const anonUid = context.auth.uid;

    const accessToken = data && data.kakaoAccessToken;
    if (!accessToken || typeof accessToken !== "string") {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "kakaoAccessToken (string) is required."
      );
    }

    let kakaoId = null;
    let kakaoEmail = null;
    let kakaoNickname = null;
    try {
      const resp = await fetch("https://kapi.kakao.com/v2/user/me", {
        method: "GET",
        headers: { Authorization: "Bearer " + accessToken },
      });
      if (!resp.ok) {
        throw new functions.https.HttpsError(
          "unauthenticated",
          "Kakao token rejected (status " + resp.status + ")."
        );
      }
      const profile = await resp.json();
      kakaoId = profile && profile.id != null ? String(profile.id) : null;
      kakaoEmail =
        profile && profile.kakao_account && profile.kakao_account.email
          ? profile.kakao_account.email
          : null;
      kakaoNickname = kakaoNicknameOf(profile);
    } catch (e) {
      if (e instanceof functions.https.HttpsError) throw e;
      throw new functions.https.HttpsError(
        "internal",
        "Kakao verification failed: " + String(e)
      );
    }
    if (!kakaoId) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "No Kakao id found in profile."
      );
    }

    const firestore = admin.firestore();
    const mapRef = firestore.collection("kakao_uid_map").doc(kakaoId);

    // ------------------------------------------------------------------
    // Fast path: 재방문자는 이메일 매칭/재확인을 스킵하고 바로 토큰 발급.
    // authEmailSet=true 는 과거 로그인에서 이메일 확인 절차를 이미
    // 1회 완료했다는 의미 (카카오 계정에 이메일이 없는 사용자도 포함).
    // ------------------------------------------------------------------
    const preCheckDoc = await mapRef.get();
    if (
      preCheckDoc.exists &&
      preCheckDoc.data().uid &&
      preCheckDoc.data().authEmailSet === true
    ) {
      const resolvedUid = preCheckDoc.data().uid;
      // 관리자 웹이 카카오 회원을 알아보도록 닉네임을 표에 적어 둔다(바뀔 때만).
      if (kakaoNickname && preCheckDoc.data().kakao_nickname !== kakaoNickname) {
        try {
          await mapRef.set({ kakao_nickname: kakaoNickname }, { merge: true });
        } catch (nickErr) {
          functions.logger.warn("kakaoCustomAuth: nickname write failed", {
            uid: resolvedUid,
            error: String(nickErr),
          });
        }
      }
      const token = await admin
        .auth()
        .createCustomToken(resolvedUid, { provider: "kakaocorp.com" });

      functions.logger.info("kakaoCustomAuth: fast path (returning user)", {
        anonUid: anonUid,
        resolvedUid: resolvedUid,
        kakaoIdPrefix: kakaoId.substring(0, 6),
      });

      return { token: token };
    }

    // ------------------------------------------------------------------
    // Slow path: 신규 가입자 또는 authEmailSet 미완료 사용자 (최초 1회 또는 재시도)
    // ------------------------------------------------------------------
    let emailMatchUid = null;
    if (kakaoEmail) {
      try {
        const existingUser = await admin.auth().getUserByEmail(kakaoEmail);
        if (existingUser && existingUser.uid) {
          emailMatchUid = existingUser.uid;
          functions.logger.info("kakaoCustomAuth: email match found", {
            kakaoEmail: kakaoEmail,
            existingUid: existingUser.uid,
          });
        }
      } catch (emailErr) {
        if (emailErr.code !== "auth/user-not-found") {
          functions.logger.warn("kakaoCustomAuth: getUserByEmail error", {
            error: String(emailErr),
          });
        }
      }
    }

    const resolvedUid = await firestore.runTransaction(async (tx) => {
      const mapDoc = await tx.get(mapRef);
      if (mapDoc.exists && mapDoc.data().uid) {
        return mapDoc.data().uid;
      }

      const targetUid = emailMatchUid || anonUid;
      tx.set(mapRef, {
        uid: targetUid,
        kakao_id: kakaoId,
        kakao_email: kakaoEmail || null,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      return targetUid;
    });

    const token = await admin
      .auth()
      .createCustomToken(resolvedUid, { provider: "kakaocorp.com" });

    // Firebase Auth record email is required for later email-based account linking.
    if (kakaoEmail) {
      try {
        const existingAuthUser = await admin.auth().getUser(resolvedUid);
        if (!existingAuthUser.email) {
          await admin.auth().updateUser(resolvedUid, { email: kakaoEmail });
          functions.logger.info("kakaoCustomAuth: email set on auth record", {
            uid: resolvedUid,
            email: kakaoEmail,
          });
        }
      } catch (updateErr) {
        functions.logger.warn("kakaoCustomAuth: updateUser email failed", {
          uid: resolvedUid,
          error: String(updateErr),
        });
      }
    }

    // 이메일 확인 절차 완료 표시 -> 다음 로그인부터 fast path 진입
    try {
      await mapRef.set(
        kakaoNickname
          ? { authEmailSet: true, kakao_nickname: kakaoNickname }
          : { authEmailSet: true },
        { merge: true }
      );
    } catch (flagErr) {
      functions.logger.warn("kakaoCustomAuth: authEmailSet flag write failed", {
        uid: resolvedUid,
        error: String(flagErr),
      });
    }

    functions.logger.info("kakaoCustomAuth", {
      anonUid: anonUid,
      resolvedUid: resolvedUid,
      kakaoIdPrefix: kakaoId.substring(0, 6),
      returning: resolvedUid !== anonUid,
    });

    return { token: token };
  });

// ----------------------------------------------------------------------------
// linkOrCreateAccount
// Type:   HTTPS Callable
// Input:  { provider: "google" | "email", idToken?: string, email?: string }
// Output: { token: string, isNewUser: boolean }
//
// Email-based account linking:
//   1. Extract an email from the provider payload.
//   2. Resolve an existing Firebase Auth account by email.
//   3. Return a custom token for the existing account, or create a new account.
// ----------------------------------------------------------------------------
exports.linkOrCreateAccount = functions
  .region("us-central1")
  .https.onCall(async (data, context) => {
    const provider = data && data.provider;
    if (!provider || !["google", "email"].includes(provider)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "provider must be 'google' or 'email'."
      );
    }

    let email = null;
    let displayName = null;
    let googleSub = null;

    if (provider === "google") {
      const idToken = data.idToken;
      if (!idToken || typeof idToken !== "string") {
        throw new functions.https.HttpsError(
          "invalid-argument",
          "idToken is required for Google provider."
        );
      }

      // Google 공식 검증 라이브러리로 서명·issuer·audience·만료를 한 번에
      // 검사한다. 예전의 tokeninfo HTTP 조회는 audience를 제한하지 않아,
      // 다른 앱에서 발급된 토큰도 통과할 수 있었다.
      try {
        const ticket = await googleOAuthClient().verifyIdToken({
          idToken: idToken,
          audience: GOOGLE_ALLOWED_AUDIENCES,
        });
        const payload = ticket.getPayload();
        if (!payload) throw new Error("empty payload");
        if (payload.email_verified !== true) {
          throw new Error("Google email is not verified.");
        }
        email = payload.email || null;
        displayName = payload.name || null;
        googleSub = payload.sub || null;
      } catch (e) {
        throw new functions.https.HttpsError(
          "unauthenticated",
          "Invalid Google ID token: " + String(e)
        );
      }
    } else if (provider === "email") {
      email = data.email;
      if (!email || typeof email !== "string") {
        throw new functions.https.HttpsError(
          "invalid-argument",
          "email is required for email provider."
        );
      }
    }

    if (!email) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Could not extract email from provider data."
      );
    }

    // ── Google: 매핑만으로 판정한다. 이메일 폴백 없음 ────────────────────
    if (provider === "google") {
      const verdict = await resolveLegacyGoogleAccount({
        googleSub: googleSub,
        lookupMapping: (sub) => resolveMappedDiscoveryUid("google", sub),
        getUser: (uid) => admin.auth().getUser(uid),
      });

      if (verdict.status === "stale") {
        // 과거 연결 흔적이 있는데 계정이 없다. 이메일로 다른 UID를 집어오거나
        // 새 계정을 만들면 안 된다 — 조사가 필요한 상태다.
        functions.logger.error("linkOrCreateAccount: stale google mapping");
        throw new functions.https.HttpsError(
          "failed-precondition",
          "This Google account has a stale mapping. Contact support."
        );
      }

      if (verdict.status === "none") {
        // 등록된 기존 회원이 아니다. 서버는 아무것도 만들지 않고, 앱이 공식
        // Firebase Google 로그인으로 새 계정을 만든다.
        functions.logger.info("linkOrCreateAccount: no legacy google mapping");
        return { token: null, isNewUser: true, legacyAccount: false };
      }

      const token = await admin.auth().createCustomToken(verdict.uid, {
        provider: provider,
        linked: true,
      });
      functions.logger.info("linkOrCreateAccount: legacy google member matched");
      return { token: token, isNewUser: false, legacyAccount: true };
    }

    // ── email 경로: 기존 동작 유지 ───────────────────────────────────────
    let existingUser = null;
    try {
      existingUser = await admin.auth().getUserByEmail(email);
    } catch (e) {
      if (e.code !== "auth/user-not-found") {
        throw new functions.https.HttpsError(
          "internal",
          "Failed to check existing account: " + String(e)
        );
      }
    }

    if (existingUser) {
      const token = await admin.auth().createCustomToken(existingUser.uid, {
        provider: provider,
        linked: true,
      });

      functions.logger.info("linkOrCreateAccount: existing user matched", {
        provider: provider,
      });

      return { token: token, isNewUser: false };
    }

    const newUser = await admin.auth().createUser({
      email: email,
      displayName: displayName,
    });

    const token = await admin.auth().createCustomToken(newUser.uid, {
      provider: provider,
      linked: false,
    });

    functions.logger.info("linkOrCreateAccount: new user created", {
      provider: provider,
    });

    return { token: token, isNewUser: true };
  });


// ----------------------------------------------------------------------------
// Account discovery helpers
// ----------------------------------------------------------------------------
const ACCOUNT_DISCOVERY_TICKET_TTL_MS = 10 * 60 * 1000;

function hashAccountDiscoveryTicket(ticket) {
  return crypto.createHash("sha256").update(ticket).digest("hex");
}

function maskAccountIdentifier(email) {
  if (!email || typeof email !== "string") return "";
  const parts = email.split("@");
  if (parts.length !== 2) return "";
  const name = parts[0];
  const domain = parts[1];
  const visible = name.slice(0, Math.min(3, name.length));
  return visible + "***@" + domain;
}

async function getAccountDiscoverySummary(uid) {
  const firestore = admin.firestore();
  const userRef = firestore.collection("users").doc(uid);
  const userDoc = await userRef.get();
  if (!userDoc.exists) {
    return { found: false, reason: "no_user_document" };
  }

  const userData = userDoc.data() || {};
  const historyBase = userRef.collection("chat_history");

  let historyCount = 0;
  try {
    const countSnap = await historyBase.count().get();
    historyCount = countSnap.data().count || 0;
  } catch (e) {
    functions.logger.warn("accountDiscovery: history count failed", {
      uid,
      error: String(e),
    });
  }

  let lastUsedAt = null;
  try {
    const latestSnap = await historyBase
      .orderBy("created_at", "desc")
      .limit(1)
      .get();
    if (!latestSnap.empty) {
      const latestData = latestSnap.docs[0].data() || {};
      const createdAt = latestData.created_at;
      if (createdAt && typeof createdAt.toMillis === "function") {
        lastUsedAt = createdAt.toMillis();
      }
    }
  } catch (e) {
    functions.logger.warn("accountDiscovery: latest history failed", {
      uid,
      error: String(e),
    });
  }

  const remainingTime =
    typeof userData.remainingTime === "number" ? userData.remainingTime : 0;
  const hasBirthYear = userData.birthYear != null;
  const parentConsentPending = userData.parentConsentPending === true;
  const hasMemberData =
    remainingTime > 0 || historyCount > 0 || hasBirthYear || parentConsentPending;

  return {
    found: true,
    hasMemberData,
    remainingTime,
    historyCount,
    lastUsedAt,
    hasBirthYear,
    parentConsentPending,
    maskedIdentifier: maskAccountIdentifier(userData.email),
  };
}

function resolveMappedDiscoveryUid(provider, providerUid) {
  return accountDiscovery.resolveDiscoveryUid(
    {db: admin.firestore(), auth: admin.auth()},
    provider,
    providerUid
  );
}

async function verifyAccountDiscoveryProvider(data) {
  const provider = data && data.provider;
  if (!provider || !["google", "kakao"].includes(provider)) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "provider must be 'google' or 'kakao'."
    );
  }

  if (provider === "google") {
    const profile = await verifyGoogleOAuthIdToken(data.idToken);
    return {
      provider,
      providerUid: profile.providerUid,
      email: profile.email || null,
    };
  }

  const profile = await verifyKakaoAccessToken(data.kakaoAccessToken);
  if (!profile.providerUid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "No Kakao id found in profile."
    );
  }
  return {
    provider,
    providerUid: profile.providerUid,
    email: profile.email || null,
  };
}

// ----------------------------------------------------------------------------
// lookupAccountForRecovery
// ----------------------------------------------------------------------------
exports.lookupAccountForRecovery = functions
  .region("us-central1")
  .https.onCall(async (data, context) => {
    const verified = await verifyAccountDiscoveryProvider(data);
    const mappedUid = await resolveMappedDiscoveryUid(
      verified.provider,
      verified.providerUid
    );

    if (!mappedUid) {
      return { status: "not_found", provider: verified.provider };
    }

    const summary = await getAccountDiscoverySummary(mappedUid);
    if (!summary.found) {
      return {
        status: "not_found",
        provider: verified.provider,
        reason: summary.reason,
      };
    }

    const ticket = crypto.randomBytes(32).toString("base64url");
    const now = Date.now();
    const expiresAt = now + ACCOUNT_DISCOVERY_TICKET_TTL_MS;

    await admin
      .firestore()
      .collection("account_discovery_tickets")
      .doc(hashAccountDiscoveryTicket(ticket))
      .set({
        provider: verified.provider,
        provider_uid: verified.providerUid,
        provider_uid_hash: crypto
          .createHash("sha256")
          .update(verified.providerUid)
          .digest("hex"),
        uid: mappedUid,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        expires_at: expiresAt,
        consumed: false,
      });

    return {
      status: "found",
      provider: verified.provider,
      account: {
        provider: verified.provider,
        maskedIdentifier:
          summary.maskedIdentifier || maskAccountIdentifier(verified.email),
        remainingTime: summary.remainingTime,
        historyCount: summary.historyCount,
        lastUsedAt: summary.lastUsedAt,
        hasBirthYear: summary.hasBirthYear,
        parentConsentPending: summary.parentConsentPending,
        hasMemberData: summary.hasMemberData,
        ticket,
        expiresAt,
      },
    };
  });

// ----------------------------------------------------------------------------
// completeAccountRecoveryLogin
// ----------------------------------------------------------------------------
exports.completeAccountRecoveryLogin = functions
  .region("us-central1")
  .https.onCall(async (data, context) => {
    const verified = await verifyAccountDiscoveryProvider(data);
    const ticket = data && data.ticket;
    if (!ticket || typeof ticket !== "string") {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "ticket is required."
      );
    }

    const ticketRef = admin
      .firestore()
      .collection("account_discovery_tickets")
      .doc(hashAccountDiscoveryTicket(ticket));
    const ticketDoc = await ticketRef.get();
    if (!ticketDoc.exists) {
      throw new functions.https.HttpsError("not-found", "Discovery ticket not found.");
    }

    const ticketData = ticketDoc.data() || {};
    if (ticketData.consumed === true || Number(ticketData.expires_at) < Date.now()) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "Discovery ticket expired."
      );
    }
    if (ticketData.provider !== verified.provider) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Discovery provider mismatch."
      );
    }
    if (ticketData.provider_uid !== verified.providerUid) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Discovery account mismatch."
      );
    }

    const mappedUid = await resolveMappedDiscoveryUid(
      verified.provider,
      verified.providerUid
    );
    if (!mappedUid || mappedUid !== ticketData.uid) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "Account mapping changed."
      );
    }

    const summary = await getAccountDiscoverySummary(mappedUid);
    if (!summary.found) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "StealthVox account no longer exists."
      );
    }

    await ticketRef.set(
      {
        consumed: true,
        consumed_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    const token = await admin.auth().createCustomToken(mappedUid, {
      provider: verified.provider,
      accountDiscovery: true,
    });

    functions.logger.info("completeAccountRecoveryLogin: token issued", {
      provider: verified.provider,
      uid: mappedUid,
    });

    return { token, provider: verified.provider };
  });
// ----------------------------------------------------------------------------
// Parent consent email token helpers
// ----------------------------------------------------------------------------
const PARENT_CONSENT_TOKEN_TTL_MS = 7 * 24 * 60 * 60 * 1000;
const PARENT_CONSENT_TOKEN_COLLECTION = "parent_consent_tokens";

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function maskEmailForLog(email) {
  const atIndex = email.indexOf("@");
  if (atIndex <= 1) return "***";
  return `${email.slice(0, 2)}***${email.slice(atIndex)}`;
}

function maskTokenForLog(token) {
  return typeof token === "string" ? `${token.slice(0, 8)}...` : null;
}

function hashIp(value) {
  if (!value || typeof value !== "string") return null;
  return crypto.createHash("sha256").update(value).digest("hex");
}

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function renderConsentPage(title, message, type) {
  const colors = {
    success: "#2F8F5B",
    info: "#4A90D9",
    warning: "#B7791F",
    error: "#D64545",
  };
  const accent = colors[type] || colors.info;

  return `
    <!DOCTYPE html>
    <html lang="ko">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>${escapeHtml(title)} - StealthVox</title>
      <style>
        * { box-sizing: border-box; }
        body {
          margin: 0;
          min-height: 100vh;
          display: flex;
          align-items: center;
          justify-content: center;
          padding: 32px 18px;
          font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
          background: #111827;
          color: #111827;
        }
        .card {
          width: 100%;
          max-width: 440px;
          padding: 32px 26px;
          border-radius: 14px;
          background: #ffffff;
          text-align: center;
          box-shadow: 0 22px 60px rgba(0, 0, 0, 0.28);
        }
        .brand {
          margin: 0 0 18px;
          color: #6B7280;
          font-size: 14px;
          font-weight: 700;
          letter-spacing: 0;
        }
        .mark {
          width: 48px;
          height: 48px;
          margin: 0 auto 18px;
          border-radius: 50%;
          background: ${accent};
        }
        h1 {
          margin: 0 0 14px;
          font-size: 24px;
          line-height: 1.32;
          letter-spacing: 0;
        }
        p {
          margin: 0;
          color: #4B5563;
          font-size: 16px;
          line-height: 1.7;
        }
      </style>
    </head>
    <body>
      <main class="card">
        <div class="brand">StealthVox</div>
        <div class="mark" aria-hidden="true"></div>
        <h1>${escapeHtml(title)}</h1>
        <p>${escapeHtml(message)}</p>
      </main>
    </body>
    </html>
  `;
}

function getChildNickname(userData, uid) {
  const candidates = [
    userData.display_name,
    userData.displayName,
    userData.nickname,
    userData.email,
  ];
  const value = candidates.find(
    (candidate) => typeof candidate === "string" && candidate.trim().length > 0
  );
  return value ? value.trim() : `user-${uid.slice(0, 6)}`;
}

async function ensureParentConsentMailTemplate(firestore) {
  const templateRef = firestore.collection("mail_templates").doc("parental_consent");
  await templateRef.set(
    {
      subject: "[StealthVox] 자녀 회원가입 부모 동의 요청",
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; color: #1f2937;">
          <h2 style="margin: 0 0 16px; color: #111827;">StealthVox 보호자 동의 안내</h2>
          <p style="line-height: 1.7; color: #4b5563;">
            {{childNickname}} 님이 StealthVox 앱에 가입하려고 합니다.<br>
            StealthVox는 AI 영어 회화 연습을 돕는 서비스입니다.
          </p>
          <p style="line-height: 1.7; color: #4b5563;">
            만 14세 미만 사용자는 보호자 동의가 필요합니다. 아래 버튼을 눌러 자녀의 StealthVox 이용에 동의해 주세요.
          </p>
          <a href="{{consentUrl}}"
             style="display: inline-block; padding: 14px 30px; background-color: #4A90D9;
                    color: #ffffff; text-decoration: none; border-radius: 8px; font-weight: bold;
                    margin: 16px 0;">
            동의합니다
          </a>
          <p style="line-height: 1.7; color: #4b5563;">
            버튼이 열리지 않으면 아래 링크를 브라우저에 복사해 주세요.<br>
            <a href="{{consentUrl}}" style="color: #2563eb; word-break: break-all;">{{consentUrl}}</a>
          </p>
          <p style="line-height: 1.7; color: #6b7280; font-size: 13px;">
            본인이 요청하지 않았다면 이 이메일을 무시하셔도 됩니다.<br>
            이 링크는 7일 후 만료됩니다.
          </p>
        </div>
      `,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );
}

async function queueParentConsentTemplateMail(firestore, uid, userData) {
  const rawParentEmail = userData && userData.parentEmail;
  if (!rawParentEmail || typeof rawParentEmail !== "string") {
    functions.logger.error("queueParentConsentTemplateMail: missing parentEmail", {
      uid,
    });
    return false;
  }

  const parentEmail = rawParentEmail.trim().toLowerCase();
  if (!isValidEmail(parentEmail)) {
    functions.logger.error("queueParentConsentTemplateMail: invalid parentEmail", {
      uid,
      parentEmail: maskEmailForLog(parentEmail),
    });
    return false;
  }

  const token = crypto.randomBytes(32).toString("hex");
  const tokenRef = firestore.collection(PARENT_CONSENT_TOKEN_COLLECTION).doc(token);
  const expiresAt = admin.firestore.Timestamp.fromMillis(
    Date.now() + PARENT_CONSENT_TOKEN_TTL_MS
  );
  const projectId = process.env.GCLOUD_PROJECT || "stealth-vox-3p3rq3";
  const consentUrl =
    `https://us-central1-${projectId}.cloudfunctions.net/confirmParentConsent?token=${encodeURIComponent(token)}`;
  const childNickname = getChildNickname(userData, uid);

  await tokenRef.create({
    uid,
    parentEmail,
    status: "pending",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    expiresAt,
    approvedAt: null,
    consumedCount: 0,
    approvedIpHash: null,
    userAgent: null,
    mailDocId: null,
  });

  await ensureParentConsentMailTemplate(firestore);

  const mailRef = firestore.collection("mail").doc();
  await mailRef.set({
    to: [parentEmail],
    template: {
      name: "parental_consent",
      data: {
        childNickname,
        consentUrl,
      },
    },
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await tokenRef.set({ mailDocId: mailRef.id }, { merge: true });

  functions.logger.info("queueParentConsentTemplateMail: mail queued", {
    uid,
    parentEmail: maskEmailForLog(parentEmail),
    token: maskTokenForLog(token),
    mailDocId: mailRef.id,
  });

  return true;
}

// ----------------------------------------------------------------------------
// queueParentConsentEmailOnUserWrite
// Trigger: users/{uid} write
// Queues a Firebase Email Extension template mail when a minor user's
// parentConsentPending flag becomes true with a valid parentEmail.
// ----------------------------------------------------------------------------
exports.queueParentConsentEmailOnUserWrite = functions
  .region("asia-northeast3")
  .firestore.document("users/{uid}")
  .onWrite(async (change, context) => {
    if (!change.after.exists) return;

    const beforeData = change.before.exists ? change.before.data() || {} : {};
    const afterData = change.after.data() || {};
    const uid = context.params.uid;

    if (afterData.parentConsentPending !== true) return;
    if (afterData.parentConsentEmailQueuedAt) return;

    const beforeParentEmail =
      typeof beforeData.parentEmail === "string"
        ? beforeData.parentEmail.trim().toLowerCase()
        : "";
    const afterParentEmail =
      typeof afterData.parentEmail === "string"
        ? afterData.parentEmail.trim().toLowerCase()
        : "";
    const becamePending = beforeData.parentConsentPending !== true;
    const parentEmailChanged = beforeParentEmail !== afterParentEmail;
    if (!becamePending && !parentEmailChanged) return;

    try {
      const queued = await queueParentConsentTemplateMail(
        admin.firestore(),
        uid,
        afterData
      );
      if (!queued) return;

      await change.after.ref.set(
        {
          parentConsentEmailQueuedAt:
            admin.firestore.FieldValue.serverTimestamp(),
          parentConsentEmailQueuedBy: "queueParentConsentEmailOnUserWrite",
        },
        { merge: true }
      );
    } catch (e) {
      functions.logger.error("queueParentConsentEmailOnUserWrite: error", {
        uid,
        error: String(e),
      });
    }
  });
// ----------------------------------------------------------------------------
// sendParentConsentEmail
// Type:   HTTPS Callable
// Input:  { parentEmail: string }
// Output: { sent: boolean, alreadyApproved?: boolean }
//
// 14세 미만 가입자의 보호자에게 1회성 토큰 기반 동의 요청 이메일을 발송한다.
// ----------------------------------------------------------------------------
exports.sendParentConsentEmail = functions
  .region("us-central1")
  .https.onCall(async (data, context) => {
    if (!context.auth || !context.auth.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "로그인이 필요합니다."
      );
    }

    const rawParentEmail = data && data.parentEmail;
    if (!rawParentEmail || typeof rawParentEmail !== "string") {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "parentEmail is required."
      );
    }

    const parentEmail = rawParentEmail.trim().toLowerCase();
    if (!isValidEmail(parentEmail)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "유효한 보호자 이메일을 입력해 주세요."
      );
    }

    const uid = context.auth.uid;
    const firestore = admin.firestore();
    const userRef = firestore.collection("users").doc(uid);
    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "사용자 정보를 찾을 수 없습니다."
      );
    }

    const userData = userDoc.data() || {};
    if (userData.parentConsentPending === false) {
      functions.logger.info("sendParentConsentEmail: already approved", { uid });
      return { sent: false, alreadyApproved: true };
    }

    if (userData.parentConsentPending !== true) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "보호자 동의가 필요한 상태가 아닙니다."
      );
    }

    const savedParentEmail =
      typeof userData.parentEmail === "string"
        ? userData.parentEmail.trim().toLowerCase()
        : null;

    if (savedParentEmail && savedParentEmail !== parentEmail) {
      functions.logger.warn("sendParentConsentEmail: parent email mismatch", {
        uid,
        requestedParentEmail: maskEmailForLog(parentEmail),
        savedParentEmail: maskEmailForLog(savedParentEmail),
      });
      throw new functions.https.HttpsError(
        "permission-denied",
        "저장된 보호자 이메일과 일치하지 않습니다."
      );
    }

    if (!savedParentEmail) {
      await userRef.set({ parentEmail }, { merge: true });
      functions.logger.info("sendParentConsentEmail: parent email saved", {
        uid,
        parentEmail: maskEmailForLog(parentEmail),
      });
    }

    const token = crypto.randomBytes(32).toString("hex");
    const tokenRef = firestore.collection(PARENT_CONSENT_TOKEN_COLLECTION).doc(token);
    const expiresAt = admin.firestore.Timestamp.fromMillis(
      Date.now() + PARENT_CONSENT_TOKEN_TTL_MS
    );
    const projectId = process.env.GCLOUD_PROJECT || "stealth-vox-3p3rq3";
    const consentUrl =
      `https://us-central1-${projectId}.cloudfunctions.net/confirmParentConsent?token=${encodeURIComponent(token)}`;

    await tokenRef.create({
      uid,
      parentEmail,
      status: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt,
      approvedAt: null,
      consumedCount: 0,
      approvedIpHash: null,
      userAgent: null,
      mailDocId: null,
    });

    await ensureParentConsentMailTemplate(firestore);

    const mailRef = firestore.collection("mail").doc();
    await mailRef.set({
      to: [parentEmail],
      message: {
        subject: "StealthVox - 자녀 가입 동의 요청",
        html: `
          <div style="font-family: Arial, sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; color: #1f2937;">
            <h2 style="margin: 0 0 16px; color: #111827;">StealthVox 보호자 동의 안내</h2>
            <p style="line-height: 1.7; color: #4b5563;">
              자녀가 StealthVox 앱에 가입하려고 합니다.<br>
              만 14세 미만 사용자는 보호자 동의가 필요합니다.
            </p>
            <p style="line-height: 1.7; color: #4b5563;">
              아래 버튼을 눌러 자녀의 StealthVox 이용에 동의해 주세요.
            </p>
            <a href="${consentUrl}"
               style="display: inline-block; padding: 14px 30px; background-color: #4A90D9;
                      color: #ffffff; text-decoration: none; border-radius: 8px; font-weight: bold;
                      margin: 16px 0;">
              동의합니다
            </a>
            <p style="line-height: 1.7; color: #4b5563;">
              버튼이 열리지 않으면 아래 링크를 브라우저에 복사해 주세요.<br>
              <a href="${consentUrl}" style="color: #2563eb; word-break: break-all;">${consentUrl}</a>
            </p>
            <p style="line-height: 1.7; color: #6b7280; font-size: 13px;">
              본인이 요청하지 않았다면 이 이메일을 무시하셔도 됩니다.<br>
              이 링크는 7일 후 만료됩니다.
            </p>
          </div>
        `,
      },
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await tokenRef.set({ mailDocId: mailRef.id }, { merge: true });

    functions.logger.info("sendParentConsentEmail: mail queued", {
      uid,
      parentEmail: maskEmailForLog(parentEmail),
      token: maskTokenForLog(token),
      mailDocId: mailRef.id,
    });

    return { sent: true };
  });

// ----------------------------------------------------------------------------
// confirmParentConsent
// Type:   HTTPS Request (GET)
// Query:  ?token=<random_token>
// Action: Validates token and grants parent consent on the server only.
// Response: Mobile-friendly HTML page.
// ----------------------------------------------------------------------------
exports.confirmParentConsent = functions
  .region("us-central1")
  .https.onRequest(async (req, res) => {
    res.set("Content-Type", "text/html; charset=utf-8");

    if (req.method !== "GET") {
      res.status(405).send(renderConsentPage(
        "유효하지 않은 동의 링크입니다",
        "허용되지 않은 요청 방식입니다.",
        "error"
      ));
      return;
    }

    if (req.query.uid) {
      res.status(400).send(renderConsentPage(
        "유효하지 않은 동의 링크입니다",
        "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
        "error"
      ));
      return;
    }

    const token = req.query.token;
    if (!token || typeof token !== "string" || token.length < 64) {
      res.status(400).send(renderConsentPage(
        "유효하지 않은 동의 링크입니다",
        "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
        "error"
      ));
      return;
    }

    const firestore = admin.firestore();
    const tokenRef = firestore.collection(PARENT_CONSENT_TOKEN_COLLECTION).doc(token);

    try {
      const tokenDoc = await tokenRef.get();
      if (!tokenDoc.exists) {
        res.status(404).send(renderConsentPage(
          "유효하지 않은 동의 링크입니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "error"
        ));
        return;
      }

      const tokenData = tokenDoc.data() || {};
      const expiresAt = tokenData.expiresAt;
      const now = admin.firestore.Timestamp.now();

      if (!expiresAt || expiresAt.toMillis() <= now.toMillis()) {
        await tokenRef.set({ status: "expired" }, { merge: true });
        res.status(410).send(renderConsentPage(
          "동의 링크가 만료되었습니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "warning"
        ));
        return;
      }

      if (tokenData.status === "approved") {
        res.status(200).send(renderConsentPage(
          "이미 동의가 완료되었습니다",
          "StealthVox 자녀 계정 이용 동의가 이미 완료되었습니다.",
          "info"
        ));
        return;
      }

      if (tokenData.status !== "pending") {
        res.status(400).send(renderConsentPage(
          "유효하지 않은 동의 링크입니다",
          "사용할 수 없는 동의 링크입니다.",
          "error"
        ));
        return;
      }

      const uid = tokenData.uid;
      if (!uid || typeof uid !== "string") {
        res.status(400).send(renderConsentPage(
          "유효하지 않은 동의 링크입니다",
          "사용자 정보를 확인할 수 없습니다.",
          "error"
        ));
        return;
      }

      const userRef = firestore.collection("users").doc(uid);
      const userDoc = await userRef.get();
      if (!userDoc.exists) {
        res.status(404).send(renderConsentPage(
          "사용자 정보를 찾을 수 없습니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "error"
        ));
        return;
      }

      const userAgent = req.headers["user-agent"] || null;
      const forwardedFor = req.headers["x-forwarded-for"];
      const rawIp = Array.isArray(forwardedFor)
        ? forwardedFor[0]
        : (forwardedFor || req.ip || null);
      const approvedIpHash = hashIp(rawIp);

      await firestore.runTransaction(async (transaction) => {
        const freshTokenDoc = await transaction.get(tokenRef);
        if (!freshTokenDoc.exists) {
          throw new Error("token-not-found");
        }

        const freshTokenData = freshTokenDoc.data() || {};
        const freshExpiresAt = freshTokenData.expiresAt;
        if (!freshExpiresAt || freshExpiresAt.toMillis() <= Date.now()) {
          transaction.set(tokenRef, { status: "expired" }, { merge: true });
          throw new Error("token-expired");
        }

        if (freshTokenData.status === "approved") {
          throw new Error("token-approved");
        }
        if (freshTokenData.status !== "pending") {
          throw new Error("token-not-pending");
        }

        const freshUserRef = firestore.collection("users").doc(freshTokenData.uid);
        const freshUserDoc = await transaction.get(freshUserRef);
        if (!freshUserDoc.exists) {
          throw new Error("user-not-found");
        }

        transaction.set(freshUserRef, {
          parentConsentPending: false,
          parentConsentGrantedAt: admin.firestore.FieldValue.serverTimestamp(),
          parentConsentMethod: "email_link",
          parentConsentEmail: freshTokenData.parentEmail || null,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

        transaction.set(tokenRef, {
          status: "approved",
          approvedAt: admin.firestore.FieldValue.serverTimestamp(),
          consumedCount: admin.firestore.FieldValue.increment(1),
          userAgent,
          approvedIpHash,
        }, { merge: true });
      });

      functions.logger.info("confirmParentConsent: consent granted", {
        uid,
        token: maskTokenForLog(token),
      });

      res.status(200).send(renderConsentPage(
        "보호자 동의가 완료되었습니다",
        "StealthVox 자녀 계정 이용 동의가 완료되었습니다. 이제 앱에서 정상 이용할 수 있습니다.",
        "success"
      ));
    } catch (e) {
      const code = e && e.message;
      if (code === "token-expired") {
        res.status(410).send(renderConsentPage(
          "동의 링크가 만료되었습니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "warning"
        ));
        return;
      }
      if (code === "token-approved") {
        res.status(200).send(renderConsentPage(
          "이미 동의가 완료되었습니다",
          "StealthVox 자녀 계정 이용 동의가 이미 완료되었습니다.",
          "info"
        ));
        return;
      }
      if (code === "token-not-found" || code === "token-not-pending") {
        res.status(400).send(renderConsentPage(
          "유효하지 않은 동의 링크입니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "error"
        ));
        return;
      }
      if (code === "user-not-found") {
        res.status(404).send(renderConsentPage(
          "사용자 정보를 찾을 수 없습니다",
          "앱에서 보호자 동의 메일을 다시 요청해 주세요.",
          "error"
        ));
        return;
      }

      functions.logger.error("confirmParentConsent: error", {
        token: maskTokenForLog(token),
        error: String(e),
      });
      res.status(500).send(renderConsentPage(
        "일시적인 오류가 발생했습니다",
        "잠시 후 다시 시도해 주세요.",
        "error"
      ));
    }
  });

exports.pronunciationCoach = require('./pronunciation_coach').createPronunciationCoach(admin);

exports.pronunciationScore = require('./pronunciation_score').createPronunciationScore(admin);
