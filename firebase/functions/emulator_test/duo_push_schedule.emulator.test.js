'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const admin = require('firebase-admin');
const {
  setDuoBoardPushWindow, requestDuoBoardPost, setDuoBoardPostVisibility,
  recoverDuoBoardReservations, expireInactiveDuoBoardPosts, declineDuoBoardRequest,
  resumeDuoBoardPost, cancelDuoBoardRequest,
} = require('../duo_board');

if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_DATABASE_EMULATOR_HOST) {
  test('Duo push schedule integration needs local Firestore and Realtime Database',
      {skip: 'start both emulators with the demo-sv project'}, () => {});
  return;
}
admin.initializeApp({projectId: 'demo-sv', databaseURL: 'https://demo-sv-default-rtdb.firebaseio.com'});
const db = admin.firestore();
const ts = value => admin.firestore.Timestamp.fromMillis(value);
const context = uid => ({auth: {uid, token: {firebase: {sign_in_provider: 'google'}}}});
const postId = 'calendar_test_post';
const owner = 'calendar_owner';
const viewer = 'calendar_viewer';
const p = db.doc('duo_board_posts/' + postId);
test.before(async () => {
  const accounts = [
    owner, viewer, 'decline_host_a', 'decline_host_b', 'decline_viewer',
    'timeout_owner', 'timeout_guest', 'later_viewer',
    'push_deadline_host', 'push_deadline_viewer', 'legacy_prompt_host', 'legacy_prompt_viewer',
  ];
  await Promise.all(accounts.map(uid => db.doc('users/' + uid).set({remainingTime: 120})));
});

test('respects scheduled boundary without a scan; recovery releases only elapsed reservations', async () => {
  const now = Date.now();
  await db.doc('duo_sessions/' + postId).set({
    hostUid: owner, isDuoEnabled: true, isPartnerJoined: false, mode: 'interpreter',
  });
  await db.doc('duo_board_runtime/' + postId).set({ownerUid: owner, roomId: postId});
  await p.set({ownerUid: owner, active: true, state: 'active', discoverable: true,
    ownerPaused: false, ownerIsMember: true, mode: 'interpreter'});
  await admin.database().ref('duo_board_hosts/' + owner + '/device').set({
    foreground: true, lastSeen: now,
  });
  const schedule = await setDuoBoardPushWindow.run({
    postId, pushStartsAtMillis: now + 30000, pushEndsAtMillis: now + 90000,
  }, context(owner));
  assert.equal(schedule.pushStartsAtMillis, now + 30000);
  assert.equal((await p.get()).get('discoverable'), false);

  await setDuoBoardPostVisibility.run({postId, enabled: false, preserveSchedule: true}, context(owner));
  assert.equal((await p.get()).get('pushStartsAt').toMillis(), now + 30000);
  await setDuoBoardPostVisibility.run({postId, enabled: true}, context(owner));

  const request = () => requestDuoBoardPost.run({postId, attemptId: 'calendar_request_1'},
      context(viewer));
  await assert.rejects(request(), {code: 'failed-precondition'});

  // Simulate a clock inside the window without a scheduled job or a presence event.
  await p.update({pushStartsAt: ts(now - 1000), pushUntil: ts(now + 60000), discoverable: false});
  const reply = await request();
  assert.equal(reply.viaPush, false);
  assert.ok(reply.expiresAtMillis <= now + 60000);
  await p.update({pushUntil: ts(now - 1), discoverable: true});
  await assert.rejects(request(), {code: 'failed-precondition'});

  const room = db.doc('duo_sessions/' + postId);
  await room.update({partnerUid: viewer});
  await p.update({state: 'reserved', reservedAt: ts(now - 6 * 60000),
    pushStartsAt: ts(now + 8 * 86400000), pushUntil: ts(now + 8 * 86400000 + 60000),
    discoverable: false, inactiveSince: ts(now - 4 * 86400000)});
  const unrelated = db.doc('duo_board_posts/calendar_unrelated');
  await unrelated.set({ownerUid: owner, active: true, state: 'active',
    discoverable: false, inactiveSince: ts(now - 4 * 86400000)});
  const fresh = db.doc('duo_board_posts/calendar_recent');
  await fresh.set({ownerUid: owner, active: true, state: 'reserved', reservedAt: ts(now)});
  await recoverDuoBoardReservations.run({});
  assert.equal((await p.get()).get('state'), 'active');
  assert.equal((await room.get()).get('partnerUid'), null);
  assert.equal((await fresh.get()).get('state'), 'reserved');
  assert.equal((await unrelated.get()).exists, true);

  await p.update({inactiveSince: ts(now - 4 * 86400000)});
  await expireInactiveDuoBoardPosts.run({});
  assert.equal((await p.get()).exists, true);
  assert.equal((await unrelated.get()).exists, false);

  await setDuoBoardPostVisibility.run({postId, enabled: false, cancelSchedule: true}, context(owner));
  assert.equal((await p.get()).get('pushStartsAt'), undefined);
});

test('host decline releases waiting viewer immediately and cannot unlock a later request', async () => {
  const now = Date.now();
  const a = 'decline_host_a';
  const b = 'decline_host_b';
  const guest = 'decline_viewer';
  for (const uid of [a, b]) {
    const roomId = 'room_' + uid;
    await db.doc('duo_board_posts/' + roomId).set({
      ownerUid: uid, active: true, state: 'active', discoverable: true,
      ownerIsMember: true, mode: 'interpreter',
    });
    await db.doc('duo_board_runtime/' + roomId).set({ownerUid: uid, roomId});
    await db.doc('duo_sessions/' + roomId).set({hostUid: uid, isDuoEnabled: true});
    await admin.database().ref('duo_board_hosts/' + uid + '/device').set({
      foreground: true, lastSeen: now,
    });
  }
  const request = (uid, attemptId) => requestDuoBoardPost.run({
    postId: 'room_' + uid, attemptId,
  }, context(guest));
  const first = await request(a, 'decline_request_one');
  await assert.rejects(request(b, 'decline_request_two'), {code: 'already-exists'});
  await declineDuoBoardRequest.run({requestId: first.requestId, reason: 'busy'}, context(a));
  assert.equal((await db.doc('duo_board_requests/' + first.requestId).get()).get('status'), 'busy');
  assert.equal((await db.doc('duo_board_runtime/room_' + a).get())
      .get('pendingRequestId'), undefined);
  assert.equal((await db.doc('duo_board_posts/room_' + a).get()).get('active'), true);
  const second = await request(b, 'decline_request_two');

  await db.doc('duo_board_requests/' + first.requestId).update({status: 'waiting'});
  await declineDuoBoardRequest.run({requestId: first.requestId, reason: 'busy'}, context(a));
  const waiting = await db.doc('duo_board_requesters/' + guest).get();
  assert.equal(waiting.get('requestId'), second.requestId);
  assert.equal(waiting.get('status'), 'waiting');
});

test('no response hides exactly the unanswered post, allows retry and preserves a manual republication', async () => {
  const now = Date.now();
  const owner = 'timeout_owner';
  const guest = 'timeout_guest';
  const postId = 'timeout_post';
  const rePostId = 'timeout_other_post';
  const doc = id => db.doc('duo_board_posts/' + id);
  for (const id of [postId, rePostId]) {
    await doc(id).set({ownerUid: owner, active: true, state: 'active', discoverable: true,
      ownerIsMember: true, mode: 'interpreter'});
    await db.doc('duo_board_runtime/' + id).set({ownerUid: owner, roomId: id});
    await db.doc('duo_sessions/' + id).set({hostUid: owner, isDuoEnabled: true});
  }
  await admin.database().ref('duo_board_hosts/' + owner + '/device').set({
    foreground: true, lastSeen: now,
  });
  const send = (id, attemptId, user = guest) => requestDuoBoardPost.run({
    postId: id, attemptId,
  }, context(user));
  const end = (id, user = guest) => declineDuoBoardRequest.run({
    requestId: id, reason: 'timeout',
  }, context(user));
  async function forceDeadline(id, attempt) {
    const past = ts(Date.now() - 1);
    await db.doc('duo_board_requests/' + attempt).update({expiresAt: past});
    await db.doc('duo_board_runtime/' + id).update({pendingRequestExpiresAt: past});
  }

  const first = await send(postId, 'timeout_attempt_1');
  await end(first.requestId, 'unrelated_user');
  assert.equal((await end(first.requestId)).status, 'waiting');
  assert.equal((await doc(postId).get()).get('discoverable'), true);
  await forceDeadline(postId, first.requestId);
  await cancelDuoBoardRequest.run({requestId: first.requestId, attemptId: 'timeout_attempt_1'}, context(guest));
  assert.equal((await end(first.requestId)).status, 'timeout');
  const hidden = await doc(postId).get();
  assert.equal(hidden.get('active'), true);
  assert.equal(hidden.get('ownerPaused'), true);
  assert.equal(hidden.get('discoverable'), false);
  assert.ok(hidden.get('noResponseHiddenAt'));
  assert.equal((await resumeDuoBoardPost.run({postId}, context(owner))).resumed, false);
  await setDuoBoardPostVisibility.run({postId, enabled: true}, context(owner));
  assert.equal((await doc(postId).get()).get('discoverable'), false);

  const second = await send(rePostId, 'timeout_attempt_2');
  await forceDeadline(rePostId, second.requestId);
  await recoverDuoBoardReservations.run({});
  assert.equal((await db.doc('duo_board_requests/' + second.requestId).get()).get('status'), 'timeout');
  assert.ok((await doc(rePostId).get()).get('noResponseHiddenAt'));
  await doc(postId).update({inactiveSince: ts(Date.now() - 5 * 86400000)});
  await expireInactiveDuoBoardPosts.run({});
  assert.equal((await doc(postId).get()).exists, true);

  await setDuoBoardPostVisibility.run({postId, enabled: true, cancelSchedule: true}, context(owner));
  assert.equal((await doc(postId).get()).get('noResponseHiddenAt'), undefined);
  assert.equal((await doc(postId).get()).get('discoverable'), true);
  const third = await send(postId, 'timeout_attempt_3');
  await forceDeadline(postId, third.requestId);
  await assert.rejects(send(postId, 'timeout_attempt_4', 'later_viewer'), {code: 'failed-precondition'});
  assert.ok((await doc(postId).get()).get('noResponseHiddenAt'));
});

test.after(async () => admin.app().delete());
test('background host gets a three-minute deadline and a push with the same expiry', async (t) => {
  const uid = 'push_deadline_host';
  const viewer = 'push_deadline_viewer';
  const postId = 'push_deadline_room';
  const now = Date.now();
  const end = now + 8 * 60000;
  const post = db.doc('duo_board_posts/' + postId);
  await post.set({
    ownerUid: uid, active: true, state: 'active', discoverable: true,
    ownerIsMember: true, mode: 'interpreter',
    pushStartsAt: ts(now - 1000), pushUntil: ts(end),
  });
  await db.doc('duo_board_runtime/' + postId).set({ownerUid: uid, roomId: postId});
  await db.doc('duo_sessions/' + postId).set({hostUid: uid, isDuoEnabled: true});
  await db.doc('users/' + uid + '/fcm_tokens/local').set({token: 'test-only-token'});
  const sent = [];
  t.mock.method(admin.messaging(), 'send', async message => {
    sent.push({message, now: Date.now()});
    return 'local-only';
  });

  const start = Date.now();
  const reply = await requestDuoBoardPost.run(
      {postId, attemptId: 'push_deadline_first'}, context(viewer));
  assert.equal(reply.viaPush, true);
  assert.ok(reply.expiresAtMillis >= start + 180000);
  assert.ok(reply.expiresAtMillis <= Date.now() + 180000);
  assert.equal(sent.length, 1);
  assert.equal(sent[0].message.data.requestId, reply.requestId);
  assert.ok(sent[0].message.android.ttl <= 180000);
  assert.ok(sent[0].now + sent[0].message.android.ttl >= reply.expiresAtMillis);

  await cancelDuoBoardRequest.run({requestId: reply.requestId, attemptId: 'push_deadline_first'}, context(viewer));
  const clipped = Date.now() + 90000;
  await post.update({pushUntil: ts(clipped)});
  const next = await requestDuoBoardPost.run(
      {postId, attemptId: 'push_deadline_clipped'}, context(viewer));
  assert.equal(next.expiresAtMillis, clipped);
  assert.equal(sent.length, 2);
  assert.ok(sent[1].message.android.ttl <= 90000);
});

test('legacy host dialog closes early without hiding the post; modern deadlines stay intact', async () => {
  const now = Date.now();
  const uid = 'legacy_prompt_host';
  const viewer = 'legacy_prompt_viewer';
  const postId = 'legacy_prompt_room';
  const other = 'legacy_other_room';
  for (const id of [postId, other]) {
    await db.doc('duo_board_posts/' + id).set({
      ownerUid: uid, active: true, state: 'active', discoverable: true,
      ownerIsMember: true, mode: 'interpreter',
    });
    await db.doc('duo_board_runtime/' + id).set({ownerUid: uid, roomId: id});
    await db.doc('duo_sessions/' + id).set({hostUid: uid, isDuoEnabled: true});
  }
  await admin.database().ref('duo_board_hosts/' + uid + '/device').set({
    foreground: true, lastSeen: now,
  });
  const first = await requestDuoBoardPost.run({postId}, context(viewer));
  // Old requester and FCM clients use the post id as their request id.
  assert.equal(first.requestId, postId);
  const finish = (requestId, as, extra = {}) => declineDuoBoardRequest.run({
    requestId, reason: 'timeout', ...extra,
  }, context(as));
  assert.equal((await finish(first.requestId, uid)).status, 'waiting');
  const request = db.doc('duo_board_requests/' + first.requestId);
  await request.update({createdAt: ts(now - 26000)});
  assert.equal((await finish(first.requestId, viewer)).status, 'waiting');
  assert.equal((await finish(first.requestId, uid, {deadlineAware: true})).status, 'waiting');
  assert.equal((await finish(first.requestId, uid)).status, 'timeout');
  assert.equal((await request.get()).get('status'), 'timeout');
  const posted = await db.doc('duo_board_posts/' + postId).get();
  assert.equal(posted.get('discoverable'), true);
  assert.equal(posted.get('noResponseHiddenAt'), undefined);
  assert.equal((await db.doc('duo_board_runtime/' + postId).get()).get('pendingRequestId'), undefined);

  const next = await requestDuoBoardPost.run({postId: other, attemptId: 'legacy_then_modern'},
      context(viewer));
  assert.equal(next.viaPush, false);
  const nextRequest = db.doc('duo_board_requests/' + next.requestId);
  await nextRequest.update({createdAt: ts(now - 26000)});
  assert.equal((await finish(next.requestId, uid, {deadlineAware: true})).status, 'waiting');
  await nextRequest.update({expiresAt: ts(Date.now() - 1)});
  assert.equal((await finish(next.requestId, uid, {deadlineAware: true})).status, 'timeout');
  assert.ok((await db.doc('duo_board_posts/' + other).get()).get('noResponseHiddenAt'));
});


test('a completed call deletes just the invitation and its runtime', async () => {
  const {completeDuoBoardPostOnJoin} = require('../duo_board');
  const roomId = 'board_used_post';
  const post = db.doc('duo_board_posts/' + roomId);
  const runtime = db.doc('duo_board_runtime/' + roomId);
  const room = db.doc('duo_sessions/' + roomId);
  const history = db.doc('users/calendar_owner/chat_history/board_used_history');
  await Promise.all([
    post.set({active: true, state: 'reserved', ownerUid: owner}),
    runtime.set({roomId}),
    room.set({isPartnerJoined: false, hostUid: owner}),
    history.set({content: 'keep this conversation'}),
  ]);
  const before = await room.get();
  const context = {params: {roomId}};
  await completeDuoBoardPostOnJoin.run({before, after: before}, context);
  assert.equal((await post.get()).exists, true);
  await room.update({isPartnerJoined: true});
  const after = await room.get();
  await completeDuoBoardPostOnJoin.run({before, after}, context);
  await completeDuoBoardPostOnJoin.run({before, after}, context);
  assert.equal((await post.get()).exists, false);
  assert.equal((await runtime.get()).exists, false);
  assert.equal((await room.get()).exists, true);
  assert.equal((await history.get()).get('content'), 'keep this conversation');
});

test('the five-minute cleanup deletes only expired scheduled invitations', async () => {
  const now = Date.now();
  const make = async (id, until, scheduled) => {
    const post = db.doc('duo_board_posts/' + id);
    const runtime = db.doc('duo_board_runtime/' + id);
    await Promise.all([
      post.set({active: true, state: 'active', ownerUid: owner,
        pushUntil: ts(until), pushHours: scheduled ? 0 : 2,
        ...(scheduled ? {pushStartsAt: ts(now - 5 * 60000)} : {})}),
      runtime.set({roomId: id}),
    ]);
    return {post, runtime};
  };
  const expired = await make('board_expired_scheduled', now - 1, true);
  const future = await make('board_unexpired_scheduled', now + 60000, true);
  const immediate = await make('board_expired_immediate_push', now - 1, false);
  await assert.rejects(setDuoBoardPushWindow.run({
    postId: expired.post.id, pushStartsAtMillis: now + 120000, pushEndsAtMillis: now + 240000,
  }, context(owner)), {code: 'failed-precondition'});
  await recoverDuoBoardReservations.run({});
  assert.equal((await expired.post.get()).exists, false);
  assert.equal((await expired.runtime.get()).exists, false);
  assert.equal((await future.post.get()).exists, true);
  assert.equal((await immediate.post.get()).exists, true);
});
