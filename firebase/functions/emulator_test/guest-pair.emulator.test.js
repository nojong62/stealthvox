'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const admin = require('firebase-admin');
const {requestDuoBoardPost, openDuoBoardRequest} = require('../duo_board');
const ready = process.env.FIRESTORE_EMULATOR_HOST && process.env.FIREBASE_DATABASE_EMULATOR_HOST;

test('guest pairing requires current trial time at request and acceptance', {skip: !ready}, async () => {
  const projectId = 'demo-sv';
  const app = admin.initializeApp({projectId, databaseURL: 'https://demo-sv-default-rtdb.firebaseio.com'});
  const db = app.firestore();
  const rtdb = app.database();
  const host = 'guest_pair_host';
  const guest = 'guest_pair_viewer';
  const postId = 'guest_pair_post';
  const room = db.doc('duo_sessions/' + postId);
  const partner = db.doc('users/' + guest);
  const hostAccount = db.doc('users/' + host);
  const post = db.doc('duo_board_posts/' + postId);
  const ctx = uid => ({auth:{uid,token:{firebase:{sign_in_provider:'anonymous'}}}});
  const request = () => requestDuoBoardPost.run({postId,attemptId:'guest_pair_req_1'}, ctx(guest));
  const rejectsWith = (promise, reason) => assert.rejects(promise, e => e.details?.reason === reason);
  try {
    await Promise.all([
      db.doc('app_config/duo_board_promo').set({guestPostsEnabled:false}),
      post.set({ownerUid:host,ownerIsMember:false,active:true,state:'active',discoverable:true,
        ownerPaused:false,mode:'interpreter',availability:'request'}),
      db.doc('duo_board_runtime/' + postId).set({ownerUid:host,roomId:postId}),
      room.set({hostUid:host,promoGuestRoom:true,isDuoEnabled:true,isPartnerJoined:false,mode:'interpreter'}),
      db.doc('taste_trial_users/' + host).set({uid:host}),
      db.doc('taste_trial_users/' + guest).set({uid:guest}),
      hostAccount.set({remainingTime:100}),
      partner.set({remainingTime:0}),
      rtdb.ref('duo_board_hosts/' + host + '/fixture').set({foreground:true,lastSeen:Date.now()}),
    ]);
    await rejectsWith(request(), 'requester_no_time');
    await partner.update({remainingTime:90});
    await hostAccount.update({remainingTime:0});
    await rejectsWith(request(), 'host_no_time');
    await hostAccount.update({remainingTime:100});
    const ticket = await request();
    assert.equal(ticket.viaPush,false);
    const req = db.doc('duo_board_requests/' + ticket.requestId);
    assert.equal((await req.get()).get('status'),'waiting');
    const accept = () => openDuoBoardRequest.run({requestId:ticket.requestId}, ctx(host));
    await partner.update({remainingTime:0});
    await rejectsWith(accept(), 'requester_no_time');
    assert.equal((await req.get()).get('status'),'waiting');
    assert.equal((await room.get()).get('partnerUid'),undefined);
    await partner.update({remainingTime:90});
    await accept();
    assert.equal((await req.get()).get('status'),'matched');
    assert.equal((await room.get()).get('partnerUid'),guest);
    assert.equal((await post.get()).get('state'),'reserved');
    // The app marks the room joined; call the existing billed Duo path as both guests.
    await room.update({isPartnerJoined:true});
    const {createBillingSessionFunctions} = require('../billing_session_functions');
    const {startBillingSession} = createBillingSessionFunctions({admin});
    const start = (uid,sessionId) => startBillingSession.run({
      ...ctx(uid),data:{mode:'duo',tier:'basic',roomId:postId,sessionId,requestId:'guest-pair-'+uid},
    });
    const [hostBilling, guestBilling] = await Promise.all([
      start(host,'aa0000000000000000000001'),
      start(guest,'aa0000000000000000000002'),
    ]);
    assert.equal(hostBilling.share,'own');
    assert.equal(guestBilling.share,'own');
    assert.ok((await hostAccount.get()).get('remainingTime') < 100);
    assert.ok((await partner.get()).get('remainingTime') < 90);

  } finally {
    await app.delete();
  }
});
