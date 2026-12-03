import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/actions/server_billing_engine.dart';
import 'package:stealth_vox/custom_code/services/billing_session_client.dart';

import 'server_billing_engine_test.dart' show ScriptedTransport, MemStore, st;

typedef DuoRig = ({
  ServerBillingEngine engine,
  ScriptedTransport t,
  List<String> shares,
  List<String> shareEnded,
  List<String> terminated,
});

DuoRig duoRig(FakeAsync async) {
  final t = ScriptedTransport();
  final shares = <String>[];
  final shareEnded = <String>[];
  final terminated = <String>[];
  final client = BillingSessionClient(
    transport: t,
    store: MemStore(),
    uid: 'u1',
    retryDelays: const [],
    startRetryDelays: const [],
    delay: (_) async {},
  );
  final engine = ServerBillingEngine(
    client: client,
    callbacks: ServerBillingCallbacks(
      onRemaining: (_) {},
      onGrace: (_, __) {},
      onExhausted: (_) {},
      onTerminated: terminated.add,
      onOffline: (_) {},
      onShare: shares.add,
      onShareEnded: shareEnded.add,
    ),
    nowMs: () => async.elapsed.inMilliseconds,
  );
  return (
    engine: engine,
    t: t,
    shares: shares,
    shareEnded: shareEnded,
    terminated: terminated,
  );
}

Future<EngineStartOutcome> startDuo(FakeAsync async, DuoRig r, Map<String, dynamic> reply) async {
  r.t.script.add(('startBillingSession', reply));
  final f = r.engine.start(mode: 'duo', tier: 'premium', roomId: 'room1');
  async.flushMicrotasks();
  return f;
}

void main() {
  test('duo start sends the room id and the server share is reported', () {
    fakeAsync((async) {
      final r = duoRig(async);
      startDuo(async, r, st(extra: {'resumeToken': 't', 'share': 'own', 'billable': true}));
      expect(r.t.payloads.first['mode'], 'duo');
      expect(r.t.payloads.first['roomId'], 'room1');
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.shares, ['own']);
      r.engine.dispose();
    });
  });

  test('billable:false means free: no session, no heartbeat, not a failure', () {
    fakeAsync((async) {
      final r = duoRig(async);
      EngineStartOutcome? out;
      startDuo(async, r, {'ok': true, 'billable': false, 'share': 'none', 'remainingTime': 500, 'serverNowMs': 1})
          .then((v) => out = v);
      async.flushMicrotasks();
      expect(out, EngineStartOutcome.notBillable);
      expect(r.engine.isRunning, false);
      expect(r.shares, ['none']);
      async.elapse(const Duration(seconds: 90));
      expect(r.t.calls, ['startBillingSession'], reason: 'no heartbeat without a session');
      expect(r.terminated, isEmpty);
      r.engine.dispose();
    });
  });

  test('room not ready is not a termination', () {
    fakeAsync((async) {
      final r = duoRig(async);
      EngineStartOutcome? out;
      startDuo(async, r, {'ok': false, 'reason': 'not_joined'}).then((v) => out = v);
      async.flushMicrotasks();
      expect(out, EngineStartOutcome.roomNotReady);
      expect(r.terminated, isEmpty);
      r.engine.dispose();
    });
  });

  test('needsRefresh on a heartbeat triggers a refresh that adopts the new rate', () {
    fakeAsync((async) {
      final r = duoRig(async);
      startDuo(async, r, st(extra: {'resumeToken': 't', 'share': 'own'}));
      r.t.script.add(('billingHeartbeat', st(now: 70000, extra: {'needsRefresh': true, 'share': 'own'})));
      r.t.script.add(('refreshBillingSession', st(rate: 2, now: 70500, extra: {'share': 'both'})));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls, ['startBillingSession', 'billingHeartbeat', 'refreshBillingSession']);
      expect(r.engine.rate, 2);
      expect(r.shares, ['own', 'both']);
      r.engine.dispose();
    });
  });

  test('covered / partner_left end the share but never restart or terminate', () {
    fakeAsync((async) {
      final r = duoRig(async);
      startDuo(async, r, st(extra: {'resumeToken': 't', 'share': 'own'}));
      r.t.script.add((
        'refreshBillingSession',
        st(status: 'ended', endReason: 'covered', reserved: 0, extra: {'share': 'none'}),
      ));
      r.engine.refresh();
      async.flushMicrotasks();
      expect(r.shareEnded, ['covered']);
      expect(r.terminated, isEmpty);
      expect(r.engine.phase, BillingEnginePhase.ended);
      expect(r.t.calls.where((c) => c == 'startBillingSession').length, 1);
      r.engine.dispose();
    });
  });
}
