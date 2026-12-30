const functions = require('firebase-functions/v1');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const { readBlocked } = require('./block_check');
const { positiveRemainingTime } = require('./ai_access');
const { hasTasteMarker } = require('./taste_trial');
const trialQuota = require('./taste_trial_quota');
const { validatePushSchedule, windowIsOpen, canRequestPost, millis } = require('./duo_push_window');

const db = () => admin.firestore();
const openAiApiKey = defineSecret('OPENAI_API_KEY');
const badTopic = /(https?:\/\/|www\.|[\w.+-]+@[\w.-]+\.[a-z]{2,}|\b\d{2,3}[- .]?\d{3,4}[- .]?\d{4}\b|시발|씨발|섹스|강간|마약|살인|fuck|porn|rape)/iu;

// 홍보 기간 비회원 초대. 스위치는 app_config/duo_board_promo 문서 하나다.
// 문서가 없거나 guestPostsEnabled가 true가 아니면 비회원 글은 닫힌다.
const PROMO_CONFIG_PATH = 'app_config/duo_board_promo';
const DEFAULT_DAILY_GUEST_CALL_LIMIT = 50;
// 비회원 한 폰(익명 계정)이 하루에 할 수 있는 비회원끼리 통화 수.
// 한 사람이 하루 상한을 혼자 다 쓰지 못하게 한다.
const DEFAULT_PER_GUEST_DAILY_CALLS = 3;
// 서로 다른 사람 3명이 24시간 안에 신고하면 24시간 게시판 정지.
const REPORT_WINDOW_MS = 24 * 60 * 60 * 1000;
const REPORTS_TO_SUSPEND = 3;
const SUSPEND_MS = 24 * 60 * 60 * 1000;
// 글쓴이가 고르는 "몇 시간 동안 푸시 받기". 그동안은 앱을 닫아도 글이 활성으로
// 남고, 누가 누르면 알림이 간다. 0은 끄기(앱이 켜져 있을 때만 받는다).
const PUSH_HOURS = [0, 1, 2, 4, 8];
// 앱이 켜져 있으면 요청 창이 바로 뜬다. 알림으로 부를 때는 상대가 알림을 보고
// 앱을 여는 시간까지 기다린다.
const IN_APP_REQUEST_WAIT_MS = 2 * 60 * 1000;
const PUSH_REQUEST_WAIT_MS = 3 * 60 * 1000;
const LEGACY_HOST_PROMPT_MS = 25 * 1000;
const WEB_POST_MS = 60 * 60 * 1000;
const WEB_MATCH_MS = 30 * 60 * 1000;
const WEB_ROOM_ENTRY_MS = 5 * 60 * 1000;
const WEB_READY_MS = 45 * 1000;

function text(value, max) {
  const out = String(value || '').trim().replace(/\s+/g, ' ');
  if (out.length < 2 || out.length > max || badTopic.test(out)) {
    throw new functions.https.HttpsError('invalid-argument', '허용되지 않는 대화 주제입니다.',
        {reason: 'topic_rejected'});
  }
  return out;
}

function isAnonymousAuth(context) {
  return context.auth?.token?.firebase?.sign_in_provider === 'anonymous';
}

async function readPromoConfig() {
  const snap = await db().doc(PROMO_CONFIG_PATH).get();
  return promoConfigFrom(snap.exists ? snap.data() : null);
}

function promoConfigFrom(data) {
  const value = data || {};
  const positive = (raw, fallback) => {
    const n = Number(raw);
    return Number.isFinite(n) && n > 0 ? Math.floor(n) : fallback;
  };
  return {
    guestPostsEnabled: value.guestPostsEnabled === true,
    dailyGuestCallLimit: positive(value.dailyGuestCallLimit, DEFAULT_DAILY_GUEST_CALL_LIMIT),
    perGuestDailyCalls: positive(value.perGuestDailyCalls, DEFAULT_PER_GUEST_DAILY_CALLS),
  };
}

function pushHoursFrom(raw) {
  const hours = Number(raw ?? 0);
  if (!PUSH_HOURS.includes(hours)) {
    throw new functions.https.HttpsError('invalid-argument', '푸시 시간이 올바르지 않습니다.');
  }
  return hours;
}

function pushUntilFor(hours, nowMs = Date.now()) {
  return hours > 0
    ? admin.firestore.Timestamp.fromMillis(nowMs + hours * 60 * 60 * 1000)
    : admin.firestore.FieldValue.delete();
}

// 글쓴이가 고른 푸시 시간이 아직 남았는가. 남았으면 앱이 꺼져 있어도 받는다.
function isPushWindowOpen(postData, nowMs = Date.now()) {
  return windowIsOpen(postData, nowMs);
}

function readPushSchedule(data) {
  try {
    return validatePushSchedule(data, Date.now());
  } catch (_) {
    throw new functions.https.HttpsError('invalid-argument',
        '30일 이내에 시작하고 종료가 시작보다 늦은 24시간 이내 구간을 골라 주세요.');
  }
}

function scheduledPostExpired(data, nowMs) {
  const start = millis(data?.pushStartsAt);
  const end = millis(data?.pushUntil);
  return start != null && end != null && end <= nowMs;
}

function deleteBoardInvitation(tx, postRef) {
  tx.delete(postRef);
  tx.delete(db().collection('duo_board_runtime').doc(postRef.id));
}

function pushFields(hours, slot) {
  const stamp = value => admin.firestore.Timestamp.fromMillis(value);
  return {
    pushHours: slot ? 0 : hours,
    pushStartsAt: slot ? stamp(slot.start) : admin.firestore.FieldValue.delete(),
    pushUntil: slot ? stamp(slot.end) : pushUntilFor(hours),
  };
}

// 푸시 알림 문구. 제목(사용자가 쓴 글)은 넣지 않는다 — 잠금 화면에 보인다.
const PUSH_COPY = {
  ko: ['StealthVox · Duo', '누군가 지금 대화하고 싶어 해요. 눌러서 받아 주세요.'],
  ja: ['StealthVox · Duo', '今、話したい人がいます。タップして応答してください。'],
  zh: ['StealthVox · Duo', '有人现在想和你聊天，点击接听。'],
  es: ['StealthVox · Duo', 'Alguien quiere hablar contigo ahora. Toca para responder.'],
  fr: ['StealthVox · Duo', 'Quelqu’un veut te parler maintenant. Touche pour répondre.'],
  de: ['StealthVox · Duo', 'Jemand möchte jetzt mit dir sprechen. Tippe zum Annehmen.'],
  pt: ['StealthVox · Duo', 'Alguém quer conversar com você agora. Toque para atender.'],
  en: ['StealthVox · Duo', 'Someone wants to talk with you now. Tap to answer.'],
};

function pushCopyFor(chatLanguage) {
  const lang = String(chatLanguage || '').toLowerCase();
  const key = lang.startsWith('ko') || lang.includes('korean') ? 'ko'
    : lang.startsWith('ja') || lang.includes('japanese') ? 'ja'
      : lang.startsWith('zh') || lang.includes('chinese') ? 'zh'
        : lang.startsWith('es') || lang.includes('spanish') ? 'es'
          : lang.startsWith('fr') || lang.includes('french') ? 'fr'
            : lang.startsWith('de') || lang.includes('german') ? 'de'
              : lang.startsWith('pt') || lang.includes('portuguese') ? 'pt'
                : 'en';
  return PUSH_COPY[key];
}

// 글쓴이 폰들에 요청 알림을 보낸다. 죽은 토큰은 지운다. 반환: 보낸 수.
async function sendRequestPush(ownerUid, requestId, expiresAtMillis) {
  const tokens = await db().collection('users').doc(ownerUid)
      .collection('fcm_tokens').get();
  const docs = tokens.docs.filter(doc => doc.get('token'));
  if (!docs.length) return 0;
  let sent = 0;
  await Promise.all(docs.map(async doc => {
    const [title, body] = pushCopyFor(doc.get('chatLanguage'));
    try {
      const ttl = expiresAtMillis - Date.now();
      if (ttl <= 0) return;
      await admin.messaging().send({
        token: doc.get('token'),
        notification: {title, body},
        data: {type: 'duo_board_request', requestId},
        android: {priority: 'high', ttl},
      });
      sent += 1;
    } catch (error) {
      const code = error?.errorInfo?.code || error?.code || '';
      if (code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token') {
        await doc.ref.delete().catch(() => null);
      } else {
        console.warn('[DuoBoard] push failed: ' + code);
      }
    }
  }));
  return sent;
}

function guestCallBlockReasonFrom(promo, {dailyCalls, requesterCalls, ownerCalls}) {
  if (dailyCalls >= promo.dailyGuestCallLimit) return 'daily_guest_limit';
  if (requesterCalls >= promo.perGuestDailyCalls) return 'guest_daily_limit_personal';
  if (ownerCalls >= promo.perGuestDailyCalls) return 'host_daily_limit';
  return null;
}

// 잔여 시간은 서버 장부에서만 읽는다. 맛보기 표시가 있어야 기존 Duo
// 차감 경로가 각 비회원의 시간을 차감한다. 시간이나 체험권을 새로 주지 않는다.
async function boardAccountHasTime(reader, store, uid, trialRequired) {
  const [user, trial] = await Promise.all([
    reader === store ? store.doc('users/' + uid).get() : reader.get(store.doc('users/' + uid)),
    trialRequired ? hasTasteMarker(reader, store, uid) : true,
  ]);
  const data = user.data();
  const buckets = trialRequired && trialQuota.readQuota(data && data[trialQuota.FIELD]);
  return trial && (buckets ? buckets.talk > 0 : positiveRemainingTime(data));
}

async function boardPairTimeBlockReason(tx, store, {
  requesterUid, ownerUid, requesterTrialRequired, ownerTrialRequired,
}) {
  const [requester, owner] = await Promise.all([
    boardAccountHasTime(tx, store, requesterUid, requesterTrialRequired),
    boardAccountHasTime(tx, store, ownerUid, ownerTrialRequired),
  ]);
  if (!requester) return 'requester_no_time';
  if (!owner) return 'host_no_time';
  return null;
}

async function guestPairTimeBlockReason(tx, store, pair) {
  return boardPairTimeBlockReason(tx, store, {
    ...pair, requesterTrialRequired: true, ownerTrialRequired: true,
  });
}

async function assertBoardPairCanTalk(tx, requesterUid, ownerUid,
    requesterTrialRequired, ownerTrialRequired) {
  const reason = await boardPairTimeBlockReason(tx, db(), {
    requesterUid, ownerUid, requesterTrialRequired, ownerTrialRequired,
  });
  if (reason) throw guestLimitError(reason);
}

const GUEST_LIMIT_MESSAGES = {
  daily_guest_limit: '오늘 비회원 통화가 모두 마감되었습니다.',
  guest_daily_limit_personal: '오늘 비회원 통화를 모두 사용했습니다.',
  host_daily_limit: '이 초대자는 오늘 비회원 통화를 모두 사용했습니다.',
  requester_no_time: '남은 이용 시간이 없습니다.',
  host_no_time: '초대자의 남은 이용 시간이 없습니다.',
};

function guestLimitError(reason) {
  return new functions.https.HttpsError('resource-exhausted',
      GUEST_LIMIT_MESSAGES[reason] || '지금은 통화할 수 없습니다.', {reason});
}

function promoClosedError() {
  return new functions.https.HttpsError('failed-precondition', '비회원 초대 기간이 끝났습니다.',
      {reason: 'promo_closed'});
}

// 하루는 한국 시간 자정에 넘어간다.
function kstDayKey(nowMs = Date.now()) {
  return new Date(nowMs + 9 * 60 * 60 * 1000).toISOString().slice(0, 10);
}


function pairKey(a, b) {
  return [a, b].sort().join('__');
}

// 제목 검사. 정규식이 1차, OpenAI 모더레이션이 2차다(언어 무관).
// 모더레이션 호출이 실패하면 통과시킨다 — 장애로 게시판 전체를 막지 않는다.
async function isTopicFlagged(topic, {apiKey, fetchImpl = fetch} = {}) {
  if (!apiKey) return false;
  try {
    const response = await fetchImpl('https://api.openai.com/v1/moderations', {
      method: 'POST',
      headers: {Authorization: 'Bearer ' + apiKey, 'Content-Type': 'application/json'},
      body: JSON.stringify({model: 'omni-moderation-latest', input: topic}),
      signal: AbortSignal.timeout(5000),
    });
    if (!response.ok) return false;
    const json = await response.json();
    return Boolean(json?.results?.[0]?.flagged);
  } catch (error) {
    console.warn('[DuoBoard] moderation unavailable: ' + error.name);
    return false;
  }
}

async function readSuspendedUntil(uid) {
  const snap = await db().collection('duo_board_suspensions').doc(uid).get();
  const until = snap.exists ? snap.get('until') : null;
  return until instanceof admin.firestore.Timestamp && until.toMillis() > Date.now()
    ? until : null;
}

async function assertNotSuspended(uid) {
  if (await readSuspendedUntil(uid)) {
    throw new functions.https.HttpsError('permission-denied', '신고가 누적되어 잠시 게시판을 이용할 수 없습니다.',
        {reason: 'suspended'});
  }
}

function uidOf(context) {
  if (!context.auth) throw new functions.https.HttpsError('unauthenticated', '로그인이 필요합니다.');
  return context.auth.uid;
}

// 관리자 웹에서 차단된 계정은 게시판에 새로 올리거나 들어갈 수 없다.
async function assertNotBlocked(uid) {
  if (await readBlocked(db(), uid)) {
    throw new functions.https.HttpsError('permission-denied', '이용이 제한된 계정입니다.');
  }
}

const webMatches = () => db().collection('duo_web_matches');
const webSlot = uid => db().collection('duo_web_slots').doc(uid);
const webDeadline = (now, duration) => admin.firestore.Timestamp.fromMillis(now + duration);
const webMatchLive = (match, now) =>
  match.exists && match.get('expiresAt').toMillis() > now;
const webSlotLive = (slot, now) =>
  slot.exists && slot.get('expiresAt').toMillis() > now;

function webMatchId(value) {
  if (typeof value !== 'string' || !/^[A-Za-z0-9]{20}$/.test(value)) {
    throw new functions.https.HttpsError('invalid-argument', '올바르지 않은 초대입니다.');
  }
  return value;
}

function webSlotData(matchId, expiresAt) {
  return {matchId, expiresAt};
}

exports.duoWebBoard = functions.runWith({secrets: [openAiApiKey]})
    .https.onCall(async (data, context) => {
      const uid = uidOf(context);
      if (isAnonymousAuth(context)) {
        throw new functions.https.HttpsError('unauthenticated', '회원 로그인이 필요합니다.');
      }
      await Promise.all([assertNotBlocked(uid), assertNotSuspended(uid)]);
      const action = data?.action;
      if (action === 'list') {
        const posts = await webMatches().where('status', '==', 'open')
            .where('expiresAt', '>', admin.firestore.Timestamp.now())
            .orderBy('expiresAt', 'desc').limit(30).get();
        return {
          posts: posts.docs.map(post => ({id: post.id, topic: post.get('topic')})),
        };
      }

      if (action === 'publish') {
        const topic = text(data.topic, 80);
        if (webSlotLive(await webSlot(uid).get(), Date.now())) {
          throw new functions.https.HttpsError('already-exists', '진행 중인 초대가 있습니다.');
        }
        if (await isTopicFlagged(topic, {apiKey: openAiApiKey.value()})) {
          throw new functions.https.HttpsError('invalid-argument', '허용되지 않는 대화 주제입니다.');
        }
        const post = webMatches().doc();
        return db().runTransaction(async tx => {
          const slot = await tx.get(webSlot(uid));
          const now = Date.now();
          if (webSlotLive(slot, now)) {
            throw new functions.https.HttpsError('already-exists', '진행 중인 초대가 있습니다.');
          }
          const expiresAt = webDeadline(now, WEB_POST_MS);
          tx.create(post, {ownerUid: uid, topic, status: 'open', expiresAt});
          tx.set(webSlot(uid), webSlotData(post.id, expiresAt));
          return {matchId: post.id};
        });
      }

      const pref = webMatches().doc(webMatchId(data?.matchId));
      return db().runTransaction(async tx => {
        const post = await tx.get(pref);
        const now = Date.now();
        if (!webMatchLive(post, now)) {
          throw new functions.https.HttpsError('not-found', '초대 시간이 지났습니다.');
        }
        const {ownerUid, requesterUid, status} = post.data();
        const isOwner = uid === ownerUid;
        const isRequester = uid === requesterUid;

        if (action === 'request' && status === 'open' && !isOwner) {
          const [slot, blocked] = await Promise.all([
            tx.get(webSlot(uid)),
            tx.get(db().collection('duo_pair_blocks').doc(pairKey(uid, ownerUid))),
          ]);
          if (blocked.exists) {
            throw new functions.https.HttpsError('failed-precondition', '참여할 수 없는 글입니다.');
          }
          if (webSlotLive(slot, now)) {
            throw new functions.https.HttpsError('already-exists', '진행 중인 초대가 있습니다.');
          }
          tx.update(pref, {requesterUid: uid, status: 'requested'});
          tx.set(webSlot(uid), webSlotData(pref.id, post.get('expiresAt')));
          return {matchId: pref.id};
        }

        if (!isOwner && !isRequester) {
          throw new functions.https.HttpsError('permission-denied', '초대 참가자가 아닙니다.');
        }
        if ((action === 'accept' || action === 'decline') && isOwner && status === 'requested') {
          if (action === 'decline') {
            tx.delete(webSlot(requesterUid));
            tx.update(pref, {status: 'open', requesterUid: admin.firestore.FieldValue.delete()});
          } else {
            const expiresAt = webDeadline(now, WEB_MATCH_MS);
            tx.update(pref, {status: 'accepted', expiresAt});
            for (const member of [ownerUid, requesterUid]) {
              tx.set(webSlot(member), webSlotData(pref.id, expiresAt));
            }
          }
          return {};
        }
        if (action === 'cancel' && ['open', 'requested', 'accepted'].includes(status)) {
          if (isRequester && status === 'requested') {
            tx.delete(webSlot(uid));
            tx.update(pref, {status: 'open', requesterUid: admin.firestore.FieldValue.delete()});
          } else {
            tx.delete(pref);
            tx.delete(webSlot(ownerUid));
            if (requesterUid) tx.delete(webSlot(requesterUid));
          }
          return {};
        }
        if (action === 'ready' && status === 'room') return {roomCreated: true};
        if (action === 'ready' && status === 'accepted') {
          const language = typeof data.language === 'string' ? data.language.trim() : '';
          if (!language || language.length > 60) {
            throw new functions.https.HttpsError('invalid-argument', '대화 언어를 설정해 주세요.');
          }
          const readyUntil = webDeadline(now, WEB_READY_MS);
          const tier = data.voiceTier === 'premium' ? 'premium' : 'basic';
          const ready = isOwner
            ? {hostReadyUntil: readyUntil, hostLang: language, voiceTier: tier}
            : {guestReadyUntil: readyUntil};
          const match = {...post.data(), ...ready};
          if (!(match.hostReadyUntil?.toMillis() > now && match.guestReadyUntil?.toMillis() > now)) {
            tx.update(pref, ready);
            return {};
          }
          const blocked = await tx.get(db().collection('duo_pair_blocks').doc(pairKey(uid,
              isOwner ? requesterUid : ownerUid)));
          if (blocked.exists) {
            throw new functions.https.HttpsError('failed-precondition', '연결할 수 없는 초대입니다.');
          }
          const room = db().collection('duo_sessions').doc();
          const expiresAt = webDeadline(now, WEB_ROOM_ENTRY_MS);
          tx.create(room, {
            hostUid: ownerUid, partnerUid: requesterUid, isDuoEnabled: true,
            isPartnerJoined: false, hostIsMember: true, mode: 'interpreter',
            hostLang: match.hostLang, voice_tier: match.voiceTier,
            boardReservedAt: admin.firestore.FieldValue.serverTimestamp(),
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            webMatchExpiresAt: expiresAt,
          });
          tx.update(pref, {status: 'room', expiresAt, roomId: room.id});
          for (const member of [ownerUid, requesterUid]) {
            tx.set(webSlot(member), webSlotData(pref.id, expiresAt));
          }
          return {roomCreated: true};
        }
        throw new functions.https.HttpsError('failed-precondition', '초대 상태가 바뀌었습니다.');
      });
    });

const hostPresenceRef = uid => admin.database().ref(`duo_board_hosts/${uid}`);

async function isHostForeground(uid) {
  const snapshot = await hostPresenceRef(uid).once('value');
  const cutoff = Date.now() - 60 * 1000;
  let online = false;
  snapshot.forEach(child => {
    const value = child.val() || {};
    if (value.foreground === true && Number(value.lastSeen || 0) >= cutoff) {
      online = true;
    }
  });
  return online;
}

exports.publishDuoBoardPost = functions.runWith({secrets: [openAiApiKey]})
    .https.onCall(async (data, context) => {
  const uid = uidOf(context);
  await assertNotBlocked(uid);
  await assertNotSuspended(uid);
  const anonymous = isAnonymousAuth(context);
  if (!await boardAccountHasTime(db(), db(), uid, anonymous)) {
    throw guestLimitError('requester_no_time');
  }
  const roomId = String(data.roomId || '').trim();
  const historyPath = String(data.historyPath || '').trim();
  const mode = 'interpreter';
  const availability = 'request';
  const topic = text(data.topic, 80);
  const topicLanguage = String(data.topicLanguage || '').trim();
  const pushHours = pushHoursFrom(data.pushHours);
  const pushSlot = readPushSchedule(data);
  const directLanguage = '';
  if (!roomId || !historyPath.startsWith(`users/${uid}/chat_history/`) ||
      data.mode === 'direct' || !topicLanguage) {
    throw new functions.https.HttpsError('invalid-argument', '초대 방 정보가 올바르지 않습니다.');
  }
  if (await isTopicFlagged(topic, {apiKey: openAiApiKey.value()})) {
    throw new functions.https.HttpsError('invalid-argument', '허용되지 않는 대화 주제입니다.',
        {reason: 'topic_rejected'});
  }
  const ownPosts = db().collection('duo_board_posts')
      .where('ownerUid', '==', uid).where('active', '==', true).limit(5);
  const roomRef = db().collection('duo_sessions').doc(roomId);
  const postRef = db().collection('duo_board_posts').doc(roomId);
  const runtimeRef = db().collection('duo_board_runtime').doc(roomId);
  await db().runTransaction(async tx => {
    const [room, own, hasTime] = await Promise.all([
      tx.get(roomRef), tx.get(ownPosts), boardAccountHasTime(tx, db(), uid, anonymous),
    ]);
    if (!hasTime) throw guestLimitError('requester_no_time');
    const now = Date.now();
    const expired = own.docs.filter(doc => scheduledPostExpired(doc.data(), now));
    if (expired.some(doc => doc.id === roomId)) {
      throw new functions.https.HttpsError('failed-precondition', '예약이 끝났습니다. 새 초대글을 올려 주세요.');
    }
    if (own.docs.some(doc => doc.id !== roomId && !scheduledPostExpired(doc.data(), now))) {
      throw new functions.https.HttpsError('already-exists', '이미 올린 초대글이 있습니다.',
          {reason: 'one_post_per_guest'});
    }
    if (!room.exists || room.get('hostUid') !== uid ||
        room.get('isDuoEnabled') !== true || room.get('mode') !== 'interpreter' ||
        room.get('isPartnerJoined') === true || room.get('partnerJoinedAt') != null) {
      throw new functions.https.HttpsError('failed-precondition', '활성화된 본인 Duo 방이 아닙니다.');
    }
    for (const doc of expired) deleteBoardInvitation(tx, doc.ref);
    if (anonymous) {
      // 맛보기 잔액 차감과 기존 앱 호환에 쓰는 내부 표시다.
      tx.update(roomRef, {promoGuestRoom: true});
    }
    tx.set(postRef, {
      ownerUid: uid, ownerIsMember: !anonymous,
      topic, topicLanguage, mode, directLanguage, availability,
      // A successful callable invocation proves that the host app is in the
      // foreground. RTDB presence keeps this synchronized after publishing,
      // but it must not block creation of the post.
      active: true, state: 'active', discoverable: !pushSlot, ownerPaused: false,
      inactiveSince: admin.firestore.FieldValue.delete(),
      ...pushFields(pushHours, pushSlot),
      noResponseHiddenAt: admin.firestore.FieldValue.delete(),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
    tx.set(runtimeRef, {
      ownerUid: uid, roomId, historyPath, claimUid: null, claimExpiresAt: null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  });
  return {postId: postRef.id};
});

// 글을 올린 뒤 푸시 시간을 바꾼다(0 = 끄기). 시간을 켜면 글도 활성으로 켠다.
exports.setDuoBoardPushWindow = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const postId = String(data.postId || '').trim();
  const hours = pushHoursFrom(data.hours);
  const slot = readPushSchedule(data);
  if (!postId) throw new functions.https.HttpsError('invalid-argument', 'postId가 필요합니다.');
  const foreground = await isHostForeground(uid);
  const postRef = db().collection('duo_board_posts').doc(postId);
  const fields = pushFields(hours, slot);
  await db().runTransaction(async tx => {
    const post = await tx.get(postRef);
    if (!post.exists || post.get('ownerUid') !== uid || post.get('active') !== true) {
      throw new functions.https.HttpsError('not-found', '본인 초대글이 아닙니다.');
    }
    if (scheduledPostExpired(post.data(), Date.now())) {
      throw new functions.https.HttpsError('failed-precondition', '예약이 끝났습니다. 새 초대글을 올려 주세요.');
    }
    const reserved = post.get('state') === 'reserved';
    if (reserved && slot) {
      throw new functions.https.HttpsError('failed-precondition', '연결 중에는 시간을 바꿀 수 없습니다.');
    }
    const visible = !reserved && !slot &&
        (hours > 0 || (foreground && post.get('ownerPaused') !== true));
    tx.update(postRef, {
      ...fields,
      noResponseHiddenAt: admin.firestore.FieldValue.delete(),
      ...(reserved ? {} : {
        discoverable: visible,
        ownerPaused: slot || hours > 0 ? false : post.get('ownerPaused') === true,
        inactiveSince: visible ? admin.firestore.FieldValue.delete()
          : (post.get('inactiveSince') || admin.firestore.FieldValue.serverTimestamp()),
      }),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });
  return {hours: fields.pushHours, pushUntilMillis: millis(fields.pushUntil) ?? 0,
    pushStartsAtMillis: slot?.start ?? null};
});

exports.withdrawDuoBoardPost = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const postId = String(data.postId || '').trim();
  if (!postId) throw new functions.https.HttpsError('invalid-argument', 'postId가 필요합니다.');
  const postRef = db().collection('duo_board_posts').doc(postId);
  const runtimeRef = db().collection('duo_board_runtime').doc(postId);
  const requestRef = db().collection('duo_board_requests').doc(postId);
  await db().runTransaction(async tx => {
    const [post, request] = await Promise.all([tx.get(postRef), tx.get(requestRef)]);
    if (!post.exists || post.get('ownerUid') !== uid || post.get('active') !== true) {
      throw new functions.https.HttpsError('not-found', '삭제할 수 있는 본인 글이 아닙니다.');
    }
    tx.update(postRef, {active: false, withdrawnAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.delete(runtimeRef);
    if (request.exists && request.get('status') === 'waiting') {
      tx.update(requestRef, {status: 'cancelled', cancelledAt: admin.firestore.FieldValue.serverTimestamp()});
      tx.set(db().collection('duo_board_requesters').doc(request.get('requesterUid')),
          {status: 'cancelled', updatedAt: admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
    }
  });
  return {withdrawn: true};
});

exports.claimDuoBoardPost = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  await assertNotBlocked(uid);
  const postId = String(data.postId || '').trim();
  if (!postId) throw new functions.https.HttpsError('invalid-argument', 'postId가 필요합니다.');
  const postRef = db().collection('duo_board_posts').doc(postId);
  const runtimeRef = db().collection('duo_board_runtime').doc(postId);
  const now = admin.firestore.Timestamp.now();
  const expires = admin.firestore.Timestamp.fromMillis(Date.now() + 5 * 60 * 1000);
  const initialPost = await postRef.get();
  if (!initialPost.exists || !await isHostForeground(initialPost.get('ownerUid'))) {
    throw new functions.https.HttpsError('failed-precondition', '초대자가 현재 앱에 없습니다.');
  }
  return db().runTransaction(async tx => {
    const [post, runtime] = await Promise.all([tx.get(postRef), tx.get(runtimeRef)]);
    if (!post.exists || !runtime.exists || post.get('active') !== true ||
        post.get('availability') !== 'now' || post.get('pushStartsAt') != null) {
      throw new functions.https.HttpsError('failed-precondition', '지금 참여할 수 없는 글입니다.');
    }
    const ownerUid = post.get('ownerUid');
    if (ownerUid === uid) throw new functions.https.HttpsError('failed-precondition', '본인 글에는 참여할 수 없습니다.');
    const pairBlock = await tx.get(db().collection('duo_pair_blocks').doc(pairKey(uid, ownerUid)));
    if (pairBlock.exists) {
      throw new functions.https.HttpsError('failed-precondition', '요청을 받을 수 없는 글입니다.');
    }
    await assertBoardPairCanTalk(tx, uid, ownerUid, isAnonymousAuth(context),
        post.get('ownerIsMember') === false);
    const previousExpiry = runtime.get('claimExpiresAt');
    if (runtime.get('claimUid') && previousExpiry && previousExpiry.toMillis() > now.toMillis()) {
      throw new functions.https.HttpsError('already-exists', '다른 사용자가 먼저 선택했습니다.');
    }
    const roomId = runtime.get('roomId');
    const roomRef = db().collection('duo_sessions').doc(roomId);
    const room = await tx.get(roomRef);
    if (!room.exists || room.get('isDuoEnabled') !== true || room.get('isPartnerJoined') === true) {
      throw new functions.https.HttpsError('failed-precondition', 'Duo 방을 사용할 수 없습니다.');
    }
    tx.update(runtimeRef, {claimUid: uid, claimExpiresAt: expires,
      updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.update(postRef, {availability: 'request',
      updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    return {roomId, ownerUid};
  });
});

exports.requestDuoBoardPost = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  await assertNotBlocked(uid);
  await assertNotSuspended(uid);
  const requesterAnonymous = isAnonymousAuth(context);
  const postId = String(data.postId || '').trim();
  const rawAttemptId = String(data.attemptId || '').trim();
  const attemptId = /^[A-Za-z0-9_-]{8,80}$/.test(rawAttemptId)
    ? rawAttemptId : '';
  if (!postId) throw new functions.https.HttpsError('invalid-argument', 'postId가 필요합니다.');
  const postRef = db().collection('duo_board_posts').doc(postId);
  // New clients supply an auto-id per tap. Legacy clients remain on postId so
  // their existing presence path continues to work until they update.
  const requestId = attemptId || postId;
  const runtimeRef = db().collection('duo_board_runtime').doc(postId);
  const requestRef = db().collection('duo_board_requests').doc(requestId);
  const requesterRef = db().collection('duo_board_requesters').doc(uid);
  // 앱이 켜져 있으면 바로 창을 띄우고, 꺼져 있으면 푸시 시간 안에서만 알림으로
  // 부른다. 주인이 앱에 있는지는 트랜잭션 밖에서 미리 본다(RTDB).
  const initialPost = await postRef.get();
  const initialOwner = initialPost.exists ? initialPost.get('ownerUid') : '';
  const ownerForeground = initialOwner ? await isHostForeground(initialOwner) : false;
  const viaPush = !ownerForeground;
  let expiresAt;
  let ownerUid;
  try {
    await db().runTransaction(async tx => {
      const [post, runtime, previous, requester] = await Promise.all([
        tx.get(postRef), tx.get(runtimeRef), tx.get(requestRef), tx.get(requesterRef),
      ]);
      const now = Date.now();
      if (!post.exists || !runtime.exists || !canRequestPost(post.data(), ownerForeground, now)) {
        throw new functions.https.HttpsError('failed-precondition', '요청을 받을 수 없는 글입니다.');
      }
      ownerUid = post.get('ownerUid');
      if (ownerUid === uid) throw new functions.https.HttpsError('failed-precondition', '본인 글에는 요청할 수 없습니다.');
      if (ownerUid !== initialOwner) {
        throw new functions.https.HttpsError('failed-precondition', '요청을 받을 수 없는 글입니다.');
      }
      const scheduledEnd = post.get('pushStartsAt') != null ? millis(post.get('pushUntil')) : null;
      expiresAt = admin.firestore.Timestamp.fromMillis(Math.min(
          now + (viaPush ? PUSH_REQUEST_WAIT_MS : IN_APP_REQUEST_WAIT_MS),
          scheduledEnd ?? Infinity));
      // 신고로 갈라진 두 사람은 다시 만나지 않는다. 이유는 알리지 않는다.
      const pairBlock = await tx.get(db().collection('duo_pair_blocks').doc(pairKey(uid, ownerUid)));
      if (pairBlock.exists) {
        throw new functions.https.HttpsError('failed-precondition', '요청을 받을 수 없는 글입니다.');
      }
      await assertBoardPairCanTalk(tx, uid, ownerUid, requesterAnonymous,
          post.get('ownerIsMember') === false);
      const pendingRequestId = runtime.get('pendingRequestId') || '';
      const pendingExpiresAt = runtime.get('pendingRequestExpiresAt');
      if (pendingRequestId && pendingExpiresAt) {
        const pending = await tx.get(
            db().collection('duo_board_requests').doc(pendingRequestId));
        const pendingOpen = pendingExpiresAt.toMillis() > Date.now();
        if (!pendingOpen && pending.exists && pending.get('status') === 'waiting') {
          throw new functions.https.HttpsError('failed-precondition', '초대자가 응답하지 않았습니다.',
              {unansweredRequestId: pendingRequestId});
        }
        if (pendingOpen && pending.exists && ['waiting', 'matched'].includes(pending.get('status'))) {
          if (pending.get('requesterUid') === uid) {
            throw new functions.https.HttpsError('already-exists', '이미 기다리고 있습니다.');
          }
          throw new functions.https.HttpsError('resource-exhausted', '다른 요청자가 기다리고 있습니다.');
        }
      }
      if (previous.exists && ['waiting', 'matched'].includes(previous.get('status')) &&
          previous.get('expiresAt')?.toMillis() > Date.now()) {
        if (previous.get('requesterUid') === uid) {
          throw new functions.https.HttpsError('already-exists', '이미 기다리고 있습니다.');
        }
        throw new functions.https.HttpsError('resource-exhausted', '다른 요청자가 기다리고 있습니다.');
      }
      if (requester.exists && ['waiting', 'matched'].includes(requester.get('status')) &&
          requester.get('expiresAt')?.toMillis() > Date.now()) {
        throw new functions.https.HttpsError('already-exists', '이미 다른 글에서 기다리고 있습니다.');
      }
      const claimExpiry = runtime.get('claimExpiresAt');
      if (runtime.get('claimUid') && claimExpiry &&
          claimExpiry.toMillis() > Date.now()) {
        throw new functions.https.HttpsError('resource-exhausted', '다른 참여자가 연결 중입니다.');
      }
      const roomId = runtime.get('roomId');
      const room = await tx.get(db().collection('duo_sessions').doc(roomId));
      if (!room.exists || room.get('hostUid') !== ownerUid ||
          room.get('isDuoEnabled') !== true || room.get('isPartnerJoined') === true) {
        throw new functions.https.HttpsError('failed-precondition', 'Duo 방을 사용할 수 없습니다.');
      }
      tx.set(requestRef, {
        postId, ownerUid, requesterUid: uid, status: 'waiting',
        attemptId, requesterAnonymous,
        mode: post.get('mode'), directLanguage: post.get('directLanguage') || '',
        createdAt: admin.firestore.FieldValue.serverTimestamp(), expiresAt,
        receiveWindowStartMs: millis(post.get('pushStartsAt')),
        receiveWindowEndMs: millis(post.get('pushUntil')),
        roomId,
        historyPath: runtime.get('historyPath') || '',
      });
      tx.set(requesterRef, {
        requestId, attemptId, status: 'waiting', expiresAt,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      tx.update(runtimeRef, {pendingRequestId: requestId,
        pendingRequestExpiresAt: expiresAt,
        updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    });
  } catch (error) {
    const unanswered = error.details?.unansweredRequestId;
    if (unanswered) {
      await finishDuoBoardRequest(db().collection('duo_board_requests').doc(unanswered),
          {internal: true, reason: 'timeout'});
      throw new functions.https.HttpsError('failed-precondition',
          '초대자가 응답하지 않아 요청을 받을 수 없습니다. 다른 초대에 참여해 주세요.');
    }
    throw error;
  }
  // 앱이 켜져 있으면 Firestore 리스너가 창을 띄운다. 꺼져 있으면(푸시 시간 안)
  // 알림을 보낸다. 받을 폰이 하나도 없으면 요청을 바로 닫는다.
  if (viaPush && await sendRequestPush(ownerUid, requestId, expiresAt.toMillis()) === 0) {
    await requestRef.set({status: 'expired', expiredAt:
      admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
    await requesterRef.set({status: 'expired', updatedAt:
      admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
    throw new functions.https.HttpsError('failed-precondition', '초대자가 현재 앱에 없습니다.');
  }
  return {requestId, attemptId, viaPush,
    expiresAtMillis: expiresAt.toMillis()};
});

exports.openDuoBoardRequest = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const requestId = String(data.requestId || '').trim();
  const requestRef = db().collection('duo_board_requests').doc(requestId);
  const before = await requestRef.get();
  if (!before.exists || before.get('ownerUid') !== uid ||
      before.get('status') !== 'waiting') {
    throw new functions.https.HttpsError('not-found', '요청자가 더 이상 기다리고 있지 않습니다.');
  }
  const requesterUid = before.get('requesterUid');
  const presenceRef = admin.database()
      .ref(`duo_board_waiting/${requestId}/${requesterUid}`);
  const gate = await presenceRef.transaction(current => {
    if (current?.matching === true) return;
    return {...(current || {}), matching: true, matchingOwnerUid: uid,
      matchingAt: admin.database.ServerValue.TIMESTAMP};
  }, undefined, false);
  if (!gate.committed) {
    if (gate.snapshot.val()?.matching === true) {
      throw new functions.https.HttpsError('already-exists', '요청을 확인하고 있습니다.');
    }
    await requestRef.set({status: 'expired'}, {merge: true});
    await db().collection('duo_board_requesters').doc(requesterUid)
        .set({status: 'expired'}, {merge: true});
    throw new functions.https.HttpsError('not-found', '요청자가 더 이상 기다리고 있지 않습니다.');
  }
  try {
    return await db().runTransaction(async tx => {
      const request = await tx.get(requestRef);
      if (!request.exists || request.get('ownerUid') !== uid ||
          request.get('status') !== 'waiting' ||
          request.get('expiresAt').toMillis() <= Date.now()) {
        throw new functions.https.HttpsError('not-found', '요청자가 더 이상 기다리고 있지 않습니다.');
      }
      const roomId = request.get('roomId');
      const roomRef = db().collection('duo_sessions').doc(roomId);
      const postRef = db().collection('duo_board_posts').doc(request.get('postId'));
      const [room, post] = await Promise.all([tx.get(roomRef), tx.get(postRef)]);
      if (!room.exists || room.get('hostUid') !== uid ||
          room.get('isDuoEnabled') !== true || room.get('isPartnerJoined') === true ||
          !post.exists || post.get('active') !== true) {
        throw new functions.https.HttpsError('failed-precondition', 'Duo 방을 다시 열 수 없습니다.');
      }
      if (post.get('state') === 'reserved' || post.get('ownerPaused') === true ||
          (post.get('pushStartsAt') != null && !isPushWindowOpen(post.data()))) {
        throw new functions.https.HttpsError('failed-precondition', '지금은 이 요청을 수락할 수 없습니다.');
      }
      const requesterUid = request.get('requesterUid');
      const pairBlock = await tx.get(db().collection('duo_pair_blocks').doc(pairKey(uid, requesterUid)));
      if (pairBlock.exists) {
        throw new functions.https.HttpsError('failed-precondition', '요청을 받을 수 없는 글입니다.');
      }
      await assertBoardPairCanTalk(tx, requesterUid, uid,
          request.get('requesterAnonymous') === true,
          isAnonymousAuth(context) || post.get('ownerIsMember') === false);
      tx.update(requestRef, {status: 'matched', matchedAt:
        admin.firestore.FieldValue.serverTimestamp()});
      tx.set(db().collection('duo_board_requesters').doc(request.get('requesterUid')),
          {status: 'matched', updatedAt: admin.firestore.FieldValue.serverTimestamp()},
          {merge: true});
      tx.update(roomRef, {partnerUid: request.get('requesterUid'),
        boardReservedAt: admin.firestore.FieldValue.serverTimestamp()});
      tx.update(postRef, {state: 'reserved', discoverable: false,
        reservedAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp()});
      return {roomId, requestId, mode: request.get('mode'),
        historyPath: request.get('historyPath') || ''};
    });
  } catch (error) {
    await presenceRef.transaction(current => {
      if (!current || current.matchingOwnerUid !== uid) return current;
      delete current.matching;
      delete current.matchingOwnerUid;
      delete current.matchingAt;
      return current;
    }, undefined, false);
    throw error;
  }
});

async function finishDuoBoardRequest(requestRef, {
  uid, internal = false, reason, legacyHostPrompt = false,
}) {
  return db().runTransaction(async tx => {
    const request = await tx.get(requestRef);
    if (!request.exists || (!internal && request.get('ownerUid') !== uid &&
        !(reason === 'timeout' && request.get('requesterUid') === uid))) {
      return {declined: false};
    }
    const status = request.get('status');
    if (status !== 'waiting') return {declined: false, status,
      ...(status === 'matched' && request.get('requesterUid') === uid
        ? {roomId: request.get('roomId'), ownerUid: request.get('ownerUid')} : {})};
    const deadline = millis(request.get('expiresAt'));
    const createdAt = millis(request.get('createdAt'));
    const now = Date.now();
    const deadlineReached = deadline != null && now >= deadline;
    // An older host dialog closes on its own after 25s and cannot accept
    // thereafter. Release the pending request, but don't hide the post before
    // the server deadline. Never let the requester shorten that deadline.
    const legacyDialogClosed = reason === 'timeout' && legacyHostPrompt &&
      uid === request.get('ownerUid') && createdAt != null &&
      now >= createdAt + LEGACY_HOST_PROMPT_MS;
    if (reason === 'timeout' && !deadlineReached && !legacyDialogClosed) {
      return {declined: false, status};
    }
    const hideOnTimeout = reason === 'timeout' && deadlineReached;
    const requesterRef = db().collection('duo_board_requesters').doc(request.get('requesterUid'));
    const runtimeRef = db().collection('duo_board_runtime').doc(request.get('postId'));
    const postRef = db().collection('duo_board_posts').doc(request.get('postId'));
    const [requester, runtime, post] = await Promise.all([
      tx.get(requesterRef), tx.get(runtimeRef),
      hideOnTimeout ? tx.get(postRef) : Promise.resolve(null),
    ]);
    const respondedAt = admin.firestore.FieldValue.serverTimestamp();
    tx.update(requestRef, {status: reason, respondedAt});
    if (requester.get('requestId') === requestRef.id) {
      tx.update(requesterRef, {status: reason, updatedAt: respondedAt});
    }
    if (runtime.get('pendingRequestId') === requestRef.id) {
      tx.update(runtimeRef, {pendingRequestId: admin.firestore.FieldValue.delete(),
        pendingRequestExpiresAt: admin.firestore.FieldValue.delete(), updatedAt: respondedAt});
      if (post?.exists && post.get('ownerUid') === request.get('ownerUid') &&
          post.get('active') === true && post.get('state') !== 'reserved' &&
          post.get('ownerPaused') !== true &&
          (request.get('receiveWindowStartMs') ?? null) === millis(post.get('pushStartsAt')) &&
          (request.get('receiveWindowEndMs') ?? null) === millis(post.get('pushUntil'))) {
        // Keep the owner's copy and the reason; do not automatically reopen it.
        tx.update(postRef, {
          discoverable: false, ownerPaused: true, noResponseHiddenAt: respondedAt,
          inactiveSince: respondedAt, updatedAt: respondedAt,
        });
      }
    }
    return {declined: true, reason, status: reason};
  });
}

exports.declineDuoBoardRequest = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const requestId = String(data.requestId || '').trim();
  if (!requestId) throw new functions.https.HttpsError('invalid-argument', 'requestId가 필요합니다.');
  return finishDuoBoardRequest(db().collection('duo_board_requests').doc(requestId), {
    uid, reason: data.reason === 'timeout' ? 'timeout' : 'busy',
    legacyHostPrompt: data.deadlineAware == null,
  });
});

exports.resumeDuoBoardPost = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const postId = String(data.postId || '').trim();
  const postRef = db().collection('duo_board_posts').doc(postId);
  const roomRef = db().collection('duo_sessions').doc(postId);
  return db().runTransaction(async tx => {
    const [post, room] = await Promise.all([tx.get(postRef), tx.get(roomRef)]);
    if (!post.exists || post.get('ownerUid') !== uid || post.get('active') !== true) {
      return {resumed: false};
    }
    if (post.get('noResponseHiddenAt') != null ||
        scheduledPostExpired(post.data(), Date.now())) return {resumed: false};
    if (!room.exists || room.get('hostUid') !== uid ||
        room.get('isDuoEnabled') !== true || room.get('isPartnerJoined') === true) {
      tx.update(postRef, {active: false, discoverable: false, state: 'expired',
        updatedAt: admin.firestore.FieldValue.serverTimestamp()});
      return {resumed: false};
    }
    tx.update(roomRef, {partnerUid: null, boardReservedAt: null});
    // The member explicitly continued the invitation while using the app.
    const visible = post.get('pushStartsAt') == null || isPushWindowOpen(post.data());
    tx.update(postRef, {state: 'active', discoverable: visible, ownerPaused: false,
      inactiveSince: admin.firestore.FieldValue.delete(),
      reservedAt: null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    return {resumed: true};
  });
});

exports.setDuoBoardPostVisibility = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const postId = String(data.postId || '').trim();
  const enabled = data.enabled === true;
  if (!postId) {
    throw new functions.https.HttpsError('invalid-argument', 'postId가 필요합니다.');
  }
  const postRef = db().collection('duo_board_posts').doc(postId);
  let visible = false;
  await db().runTransaction(async tx => {
    const post = await tx.get(postRef);
    if (!post.exists || post.get('ownerUid') !== uid ||
        post.get('active') !== true || post.get('state') === 'reserved' ||
        scheduledPostExpired(post.data(), Date.now())) {
      throw new functions.https.HttpsError(
          'failed-precondition', '상태를 변경할 수 있는 본인 초대글이 아닙니다.');
    }
    if (enabled && post.get('noResponseHiddenAt') != null &&
        data.cancelSchedule !== true) return;
    const hasSchedule = post.get('pushStartsAt') != null;
    const clearWindow = data.cancelSchedule === true ||
        (!enabled && !(data.preserveSchedule === true && hasSchedule));
    const keepSchedule = hasSchedule && !clearWindow;
    visible = enabled && (!keepSchedule || isPushWindowOpen(post.data()));
    tx.update(postRef, {
      ownerPaused: !enabled,
      discoverable: visible,
      ...(clearWindow ? pushFields(0, null) : {}),
      ...(enabled && data.cancelSchedule === true
        ? {noResponseHiddenAt: admin.firestore.FieldValue.delete()} : {}),
      inactiveSince: visible
        ? admin.firestore.FieldValue.delete()
        : (post.get('inactiveSince') ||
          admin.firestore.FieldValue.serverTimestamp()),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });
  return {discoverable: visible};
});

// Materialize RTDB foreground presence onto board posts so the public list can
// hide an invitation without opening one RTDB listener per card.
exports.syncDuoBoardHostPresence = functions.database
    .ref('/duo_board_hosts/{uid}/{connectionId}')
    .onWrite(async (change, context) => {
      const uid = context.params.uid;
      const discoverable = await isHostForeground(uid);
      const posts = await db().collection('duo_board_posts')
          .where('ownerUid', '==', uid).get();
      // Presence events can race a member's activate/deactivate tap. Re-read
      // each document transactionally so a stale presence snapshot can never
      // overwrite the newly written ownerPaused flag.
      await Promise.all(posts.docs.map(doc => db().runTransaction(async tx => {
        const current = await tx.get(doc.ref);
        if (!current.exists || current.get('active') !== true ||
            current.get('state') === 'reserved') return;
        const visible = current.get('ownerPaused') === true
          ? false
                    : current.get('pushStartsAt') != null
            ? isPushWindowOpen(current.data())
            : discoverable || isPushWindowOpen(current.data());
        tx.update(doc.ref, {
          discoverable: visible,
          inactiveSince: visible
            ? admin.firestore.FieldValue.delete()
            : (current.get('inactiveSince') ||
              admin.firestore.FieldValue.serverTimestamp()),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      })));
      return null;
    });

const INACTIVE_POST_TTL_MS = 3 * 24 * 60 * 60 * 1000;
const RESERVED_POST_TTL_MS = 5 * 60 * 1000;

// Keep temporarily unavailable invitations visible to intro guests, but delete
// them after 3 continuous days without becoming discoverable again. A board
// match reserves a post before the guest has actually joined; release that
// reservation if the join never arrives so one abandoned request cannot hide a
// post forever.
exports.recoverDuoBoardReservations = functions.pubsub
    .schedule('every 5 minutes')
    .onRun(async () => {
      const due = await db().collection('duo_board_requests').where('status', '==', 'waiting')
          .where('expiresAt', '<=', admin.firestore.Timestamp.now()).limit(100).get();
      for (const doc of due.docs) {
        await finishDuoBoardRequest(doc.ref, {internal: true, reason: 'timeout'});
      }
      const now = admin.firestore.Timestamp.now();
      const expired = await db().collection('duo_board_posts')
          .where('pushHours', '==', 0).where('pushUntil', '<=', now).limit(100).get();
      for (const candidate of expired.docs) {
        await db().runTransaction(async tx => {
          const current = await tx.get(candidate.ref);
          if (current.exists && scheduledPostExpired(current.data(), now.toMillis())) {
            deleteBoardInvitation(tx, candidate.ref);
          }
        });
      }
      const reservedCutoff = admin.firestore.Timestamp.fromMillis(now.toMillis() - RESERVED_POST_TTL_MS);
      const posts = await db().collection('duo_board_posts')
          .where('state', '==', 'reserved').where('reservedAt', '<=', reservedCutoff).get();
      for (const candidate of posts.docs) {
        const inApp = await isHostForeground(candidate.get('ownerUid'));
        await db().runTransaction(async tx => {
          const current = await tx.get(candidate.ref);
          if (!current.exists || current.get('active') !== true ||
              current.get('state') !== 'reserved') return;
            const reservedAt = current.get('reservedAt');
            if (!(reservedAt instanceof admin.firestore.Timestamp) ||
                reservedAt.toMillis() > reservedCutoff.toMillis()) {
              return null;
            }
            const roomRef = db().collection('duo_sessions').doc(candidate.id);
            const room = await tx.get(roomRef);
            if (scheduledPostExpired(current.data(), Date.now()) || !room.exists ||
                room.get('isDuoEnabled') !== true || room.get('isPartnerJoined') === true ||
                room.get('partnerJoinedAt') != null) {
              deleteBoardInvitation(tx, candidate.ref);
              return 'expired';
            }
            const visible = current.get('ownerPaused') !== true &&
                (current.get('pushStartsAt') != null
                  ? isPushWindowOpen(current.data()) : inApp || isPushWindowOpen(current.data()));
            tx.update(candidate.ref, {
              state: 'active',
              discoverable: visible,
              reservedAt: admin.firestore.FieldValue.delete(),
              inactiveSince: visible ? admin.firestore.FieldValue.delete()
                : admin.firestore.FieldValue.serverTimestamp(),
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            if (room.exists) {
              tx.update(roomRef, {partnerUid: null, boardReservedAt: null});
            }
            return 'released';
        });
      }
      return null;
    });

exports.expireInactiveDuoBoardPosts = functions.pubsub
    .schedule('every 60 minutes')
    .onRun(async () => {
      const webExpired = await webMatches()
          .where('expiresAt', '<=', admin.firestore.Timestamp.now()).limit(100).get();
      for (const candidate of webExpired.docs) {
        await db().runTransaction(async tx => {
          const match = await tx.get(candidate.ref);
          if (!match.exists || webMatchLive(match, Date.now())) return;
          const {ownerUid, requesterUid, roomId} = match.data();
          const slots = await Promise.all(
              [ownerUid, requesterUid].filter(Boolean).map(uid => tx.get(webSlot(uid))));
          const room = roomId ? await tx.get(db().collection('duo_sessions').doc(roomId)) : null;
          for (const slot of slots) {
            if (slot.get('matchId') === match.id) tx.delete(slot.ref);
          }
          if (room?.exists && !room.get('partnerJoinedAt') && room.get('isPartnerJoined') !== true) {
            tx.delete(room.ref);
          }
          tx.delete(match.ref);
        });
      }
      const cutoff = admin.firestore.Timestamp.fromMillis(
          Date.now() - INACTIVE_POST_TTL_MS);
      const snapshot = await db().collection('duo_board_posts')
          .where('active', '==', true)
          .get();
      // 접속 표시가 멈춘 채 남은 글을 내린다. 동기화는 접속 표시가 **바뀔 때만**
      // 돌아서, 폰이 갑자기 꺼지거나 로그인으로 uid가 바뀌어 옛 표시를 못 지운
      // 경우(10-30 실기기) 글이 "활성"으로 남고 요청은 "앱에 없음"으로 거절됐다.
      const foreground = new Map();
      for (const doc of snapshot.docs) {
        if (doc.get('discoverable') !== true) continue;
        const owner = doc.get('ownerUid');
        if (!foreground.has(owner)) foreground.set(owner, await isHostForeground(owner));
      }
      let staled = 0;
      let deleted = 0;
      let initialized = 0;
      for (const candidate of snapshot.docs) {
        const result = await db().runTransaction(async tx => {
          const current = await tx.get(candidate.ref);
          if (!current.exists || current.get('active') !== true) return null;
          if (scheduledPostExpired(current.data(), Date.now())) {
            // Also handles old scheduled records missing pushHours.
            deleteBoardInvitation(tx, candidate.ref);
            return 'deleted';
          }

          if (current.get('discoverable') === true &&
              current.get('state') !== 'reserved' &&
              foreground.get(current.get('ownerUid')) === false &&
              !isPushWindowOpen(current.data())) {
            tx.update(candidate.ref, {
              discoverable: false,
              inactiveSince: admin.firestore.FieldValue.serverTimestamp(),
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            return 'staled';
          }

          if (current.get('state') === 'reserved' || current.get('noResponseHiddenAt') != null) return null;
          if (current.get('pushStartsAt') != null && millis(current.get('pushUntil')) > Date.now()) return null;

          if (current.get('discoverable') === true &&
              current.get('state') !== 'reserved' &&
              foreground.get(current.get('ownerUid')) === false &&
              !isPushWindowOpen(current.data())) {
            tx.update(candidate.ref, {
              discoverable: false,
              inactiveSince: admin.firestore.FieldValue.serverTimestamp(),
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            return 'staled';
          }

          if (current.get('state') === 'reserved' || current.get('noResponseHiddenAt') != null) return null;
          if (current.get('pushStartsAt') != null && millis(current.get('pushUntil')) > Date.now()) return null;

          const inactiveSince = current.get('inactiveSince');
          if (current.get('discoverable') === true) return null;
          if (!inactiveSince) {
            tx.update(candidate.ref, {
              inactiveSince: admin.firestore.FieldValue.serverTimestamp(),
            });
            return 'initialized';
          }
          if (!(inactiveSince instanceof admin.firestore.Timestamp) ||
              inactiveSince.toMillis() > cutoff.toMillis()) return null;
          tx.delete(candidate.ref);
          tx.delete(db().collection('duo_board_runtime').doc(candidate.id));
          return 'deleted';
        });
        if (result === 'deleted') deleted += 1;
        if (result === 'initialized') initialized += 1;
        if (result === 'staled') staled += 1;
      }
      if (staled > 0) {
        console.log('Hid ' + staled + ' posts whose host presence went stale.');
      }
      console.log('Deleted ' + deleted + ' inactive Duo board posts; initialized ' +
          initialized + ' inactive posts.');
      return null;
    });
// Waiting guests have reserved an invite, not joined a billable call.
function privateInvitePushPending(before, after, now) {
  const uid = String(after.privatePendingGuestUid || '');
  const until = millis(after.privatePendingGuestUntil);
  return Boolean(after.privateInviteWaiting === true && after.isDuoEnabled === true &&
    after.isPartnerJoined !== true && uid && uid !== after.hostUid &&
    until > now && millis(after.privateInviteExpiresAt) > now &&
    (before.privateReservationId !== after.privateReservationId || before.privatePendingGuestUid !== uid ||
      millis(before.privatePendingGuestUntil) !== until));
}

exports.notifyPrivateDuoInviteWaiting = functions.firestore
    .document('duo_sessions/{roomId}')
    .onUpdate(async (change, context) => {
      const before = change.before.data() || {};
      const after = change.after.data() || {};
      if (!privateInvitePushPending(before, after, Date.now())) return null;
      const fresh = (await change.after.ref.get()).data() || {};
      if (fresh.privateReservationId !== after.privateReservationId || fresh.privatePendingGuestUid !== after.privatePendingGuestUid ||
          millis(fresh.privatePendingGuestUntil) !== millis(after.privatePendingGuestUntil) ||
          !privateInvitePushPending(before, fresh, Date.now())) return null;
      const tokens = await db().collection('users').doc(fresh.hostUid)
          .collection('fcm_tokens').get();
      await Promise.all(tokens.docs.filter(doc => doc.get('token')).map(async doc => {
        const ttl = millis(fresh.privatePendingGuestUntil) - Date.now();
        if (ttl <= 0) return;
        const [title, body] = pushCopyFor(doc.get('systemLanguage') || doc.get('chatLanguage'));
        try {
          await admin.messaging().send({
            token: doc.get('token'),
            notification: {title, body},
            data: {type: 'duo_private_invite', roomId: context.params.roomId, reservationId: String(fresh.privateReservationId || '')},
            android: {priority: 'high', ttl, collapseKey: context.params.roomId,
              notification: {tag: context.params.roomId, defaultSound: true, defaultVibrateTimings: true}},
          });
        } catch (error) {
          const code = error?.errorInfo?.code || error?.code || '';
          if (code === 'messaging/registration-token-not-registered' ||
              code === 'messaging/invalid-registration-token') {
            await doc.ref.delete().catch(() => null);
          } else {
            console.warn('[PrivateDuo] push failed: ' + code);
          }
        }
      }));
      return null;
    });
exports.privateInvitePushPending = privateInvitePushPending;

// Acceptance alone is not enough; the partner must enter the call.
exports.completeDuoBoardPostOnJoin = functions.firestore
    .document('duo_sessions/{roomId}')
    .onUpdate(async (change, context) => {
      if (change.before.get('isPartnerJoined') === true ||
          change.after.get('isPartnerJoined') !== true) return null;
      const postRef = db().collection('duo_board_posts').doc(context.params.roomId);
      await db().runTransaction(async tx => {
        const post = await tx.get(postRef);
        if (post.exists) deleteBoardInvitation(tx, postRef);
      });
      return null;
    });

exports.cancelDuoBoardRequest = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const requestId = String(data.requestId || '').trim();
  if (!requestId) throw new functions.https.HttpsError('invalid-argument', 'requestId가 필요합니다.');
  const attemptId = String(data.attemptId || '').trim();
  const requestRef = db().collection('duo_board_requests').doc(requestId);
  const requesterRef = db().collection('duo_board_requesters').doc(uid);
  await db().runTransaction(async tx => {
    const request = await tx.get(requestRef);
    if (!request.exists || request.get('requesterUid') !== uid ||
        request.get('status') !== 'waiting') return;
    const currentAttemptId = request.get('attemptId') || '';
    // If the deadline is already past, leave a waiting request for the timeout
    // handler rather than letting an old client turn it into a cancellation.
    const deadline = millis(request.get('expiresAt'));
    if (deadline != null && Date.now() >= deadline) return;
    // A disposed dialog from an earlier attempt must never cancel a newer
    // request that reused the board post document id.
    if (currentAttemptId !== attemptId) return;
    tx.update(requestRef, {status: 'cancelled',
      cancelledAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.set(requesterRef, {status: 'cancelled',
      updatedAt: admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
  });
  return {cancelled: true};
});

// 신고 3단계.
//   1. 신고 한 건: 신고자와 상대는 서로 다시 매칭되지 않는다. 상대에게 다른 불이익은 없다.
//   2. 24시간 안에 서로 다른 신고자 3명: 상대는 24시간 게시판 글쓰기·참여 정지.
//   3. 영구 차단은 관리자가 대화 기록을 보고 user_flags로 정한다.
// 무고 신고 한 건으로는 상대가 잃는 것이 없게 하는 것이 이 설계의 핵심이다.
function distinctRecentReporters(reports, nowMs) {
  const reporters = new Set();
  for (const report of reports) {
    const at = report.createdAt;
    const millis = at instanceof admin.firestore.Timestamp ? at.toMillis() : 0;
    if (nowMs - millis <= REPORT_WINDOW_MS && report.reporterUid) {
      reporters.add(report.reporterUid);
    }
  }
  return reporters.size;
}

exports.reportDuoPartner = functions.https.onCall(async (data, context) => {
  const uid = uidOf(context);
  const roomId = String(data.roomId || '').trim();
  if (!roomId) throw new functions.https.HttpsError('invalid-argument', 'roomId가 필요합니다.');
  const room = await db().collection('duo_sessions').doc(roomId).get();
  const voiceRef = db().collection('duo_original_voice').doc(roomId);
  // A simultaneous hang-up can delete the live room before the report arrives.
  const parties = room.exists ? room : await voiceRef.get();
  if (!parties.exists || (!room.exists && parties.get('uploadUntil').toMillis() <= Date.now())) {
    throw new functions.https.HttpsError('not-found', '통화를 찾을 수 없습니다.');
  }
  const hostUid = parties.get('hostUid') || '';
  const partnerUid = parties.get('partnerUid') || '';
  const targetUid = hostUid === uid ? partnerUid : partnerUid === uid ? hostUid : '';
  if (!targetUid || targetUid === uid) {
    throw new functions.https.HttpsError('failed-precondition', '이 통화의 참가자가 아닙니다.');
  }
  const reportRef = db().collection('duo_reports').doc(`${roomId}__${uid}`);
  const created = await db().runTransaction(async tx => {
    const existing = await tx.get(reportRef);
    const voice = await tx.get(voiceRef);
    if (existing.exists) return false;
    if (voice.exists &&
        [voice.get('hostUid'), voice.get('partnerUid')].includes(uid) &&
        [voice.get('hostUid'), voice.get('partnerUid')].includes(targetUid)) {
      tx.update(voice.ref, {
        revokedAt: admin.firestore.FieldValue.serverTimestamp(),
        expiresAt: admin.firestore.Timestamp.now(),
      });
    }
    tx.set(reportRef, {
      roomId, reporterUid: uid, targetUid,
      reporterAnonymous: isAnonymousAuth(context),
      promoGuestRoom: room.get('promoGuestRoom') === true,
      status: 'open',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(db().collection('duo_pair_blocks').doc(pairKey(uid, targetUid)), {
      uids: [uid, targetUid].sort(), roomId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return true;
  });
  if (!created) return {reported: true, suspended: false};

  const recent = await db().collection('duo_reports')
      .where('targetUid', '==', targetUid).limit(200).get();
  const count = distinctRecentReporters(recent.docs.map(doc => doc.data()), Date.now());
  if (count < REPORTS_TO_SUSPEND) return {reported: true, suspended: false};

  await db().collection('duo_board_suspensions').doc(targetUid).set({
    until: admin.firestore.Timestamp.fromMillis(Date.now() + SUSPEND_MS),
    reason: 'reports', reporterCount: count,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
  const posts = await db().collection('duo_board_posts')
      .where('ownerUid', '==', targetUid).where('active', '==', true).get();
  await Promise.all(posts.docs.map(doc => doc.ref.update({
    active: false, discoverable: false, state: 'suspended',
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  })));
  console.log('[DuoBoard] suspended ' + targetUid + ' after ' + count + ' reporters');
  return {reported: true, suspended: false};
});

exports._test = {promoConfigFrom, kstDayKey, pairKey, isTopicFlagged, distinctRecentReporters,
  guestCallBlockReasonFrom, guestPairTimeBlockReason, boardPairTimeBlockReason, pushHoursFrom, isPushWindowOpen, pushCopyFor};
