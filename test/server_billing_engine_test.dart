import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/actions/server_billing_engine.dart';
import 'package:stealth_vox/custom_code/services/billing_session_client.dart';

class ScriptedTransport implements BillingTransport {
  final calls = <String>[];
  final payloads = <Map<String, dynamic>>[];
  final script = <(String, Object)>[];
  final timeouts = <Duration?>[];

  /// 다음 호출을 이 Completer가 풀릴 때까지 붙잡아 둔다(진행 중인 요청을 흉내 낸다).
  Completer<void>? holdNext;

  /// 특정 함수의 다음 호출만 붙잡아 둔다.
  final holds = <String, Completer<void>>{};

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> data, {Duration? timeout}) async {
    calls.add(function);
    payloads.add(Map<String, dynamic>.from(data));
    timeouts.add(timeout);
    final hold = holdNext;
    holdNext = null;
    if (hold != null) await hold.future;
    final named = holds.remove(function);
    if (named != null) await named.future;
    if (script.isEmpty) throw StateError('unexpected call $function');
    final (expected, result) = script.removeAt(0);
    if (expected != function) throw StateError('expected $expected but got $function');
    if (result is BillingClientException) throw result;
    return Map<String, dynamic>.from(result as Map);
  }
}

class MemStore implements BillingTicketStore {
  final data = <String, ResumeTicket>{};
  @override
  Future<ResumeTicket?> load(String uid) async => data[uid];
  @override
  Future<void> save(String uid, ResumeTicket t) async => data[uid] = t;
  @override
  Future<void> clear(String uid) async => data.remove(uid);
}

Map<String, dynamic> st({
  String id = 's1',
  String status = 'active',
  int bal = 540,
  int reserved = 60,
  double rate = 1,
  int lease = 100000,
  int now = 40000,
  int? grace,
  String? endReason,
  Map<String, dynamic> extra = const {},
}) =>
    {
      'ok': true,
      'sessionId': id,
      'status': status,
      'rate': rate,
      'leaseUntilMs': lease,
      'graceUntilMs': grace,
      'serverNowMs': now,
      'remainingTime': bal,
      'reservedPremium': reserved,
      'lastSeq': 0,
      'endReason': endReason,
      'heartbeatSeconds': 30,
      ...extra,
    };

BillingClientException down() =>
    BillingClientException('unavailable', 'down', transient: true);

class Events {
  final remaining = <int>[];
  final grace = <bool>[];
  final exhausted = <String>[];
  final terminated = <String>[];
  final offline = <bool>[];
  final aiBlocked = <bool>[];
  ServerBillingCallbacks get callbacks => ServerBillingCallbacks(
        onAiBlocked: aiBlocked.add,
        onRemaining: remaining.add,
        onGrace: (a, _) => grace.add(a),
        onExhausted: exhausted.add,
        onTerminated: terminated.add,
        onOffline: offline.add,
      );
}

typedef Rig = ({ServerBillingEngine engine, ScriptedTransport t, Events ev, MemStore store});

Rig rig(FakeAsync async, {int maxRestarts = 3}) {
  final t = ScriptedTransport();
  final store = MemStore();
  final ev = Events();
  final client = BillingSessionClient(
    transport: t,
    store: store,
    uid: 'u1',
    retryDelays: const [],
    startRetryDelays: const [],
    delay: (_) async {},
  );
  final engine = ServerBillingEngine(
    client: client,
    callbacks: ev.callbacks,
    nowMs: () => async.elapsed.inMilliseconds,
    offlineRetry: const Duration(seconds: 5),
    maxRestartsPerMinute: maxRestarts,
  );
  return (engine: engine, t: t, ev: ev, store: store);
}

Future<EngineStartOutcome> begin(FakeAsync async, Rig r, {Map<String, dynamic>? first}) async {
  r.t.script.add(('startBillingSession', first ?? st(extra: {'resumeToken': 'tok'})));
  final f = r.engine.start(mode: 'circle_talk', tier: 'premium');
  async.flushMicrotasks();
  return f;
}

void main() {
  test('start shows balance plus the reservation; tick eases it down by the rate', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.remaining.last, 600, reason: '540 balance + 60 reserved');
      async.elapse(const Duration(seconds: 10));
      r.engine.tick();
      expect(r.ev.remaining.last, 590);
      r.engine.dispose();
    });
  });

  test('basic tier (rate 0.5) counts half', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r, first: st(rate: 0.5, extra: {'resumeToken': 't'}));
      async.elapse(const Duration(seconds: 10));
      r.engine.tick();
      expect(r.ev.remaining.last, 595);
      r.engine.dispose();
    });
  });

  test('a heartbeat every 30s corrects the display to the server value', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls.last, 'billingHeartbeat');
      expect(r.ev.remaining.last, 570);
      r.engine.dispose();
    });
  });

  test('server grace status is announced and freezes the display', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', st(status: 'grace', bal: 0, reserved: 0, grace: 250000, now: 70000)));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.grace.last, true);
      expect(r.engine.inGrace, true);
      async.elapse(const Duration(seconds: 20));
      r.engine.tick();
      expect(r.ev.remaining.last, 0);
      r.engine.dispose();
    });
  });

  test('the engine enters grace locally once the lease passes (before the next heartbeat)', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r, first: st(bal: 0, reserved: 20, lease: 60000, now: 40000, grace: 240000, extra: {'resumeToken': 't'}));
      async.elapse(const Duration(seconds: 25)); // 서버 시각 65000 > lease 60000
      r.engine.tick();
      expect(r.engine.inGrace, true);
      expect(r.ev.grace.last, true);
      r.engine.dispose();
    });
  });

  test('ended by balance or grace end reaches the exhausted path', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', st(status: 'ended', bal: 0, reserved: 0, endReason: 'grace_end')));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.exhausted, ['grace_end']);
      expect(r.engine.phase, BillingEnginePhase.ended);
      r.engine.dispose();
    });
  });

  test('superseded and blocked end the session for good', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', st(status: 'ended', endReason: 'superseded')));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.terminated, ['superseded']);
      r.engine.dispose();
    });
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', st(status: 'ended', endReason: 'blocked')));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.terminated, ['blocked']);
      r.engine.dispose();
    });
  });

  test('max_duration restarts silently with no callback', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.addAll([
        ('billingHeartbeat', st(status: 'ended', endReason: 'max_duration')),
        ('startBillingSession', st(id: 's2', extra: {'resumeToken': 'tok2'})),
      ]);
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls.last, 'startBillingSession');
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.exhausted, isEmpty);
      expect(r.ev.terminated, isEmpty);
      r.engine.dispose();
    });
  });

  test('silent restart refused for lack of balance means exhausted', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.addAll([
        ('billingHeartbeat', st(status: 'ended', endReason: 'lease_expired')),
        ('startBillingSession', {'ok': false, 'reason': 'insufficient_balance'}),
      ]);
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.exhausted, ['balance']);
      r.engine.dispose();
    });
  });

  test('restarts are rate limited', () {
    fakeAsync((async) {
      final r = rig(async, maxRestarts: 2);
      begin(async, r);
      for (var i = 0; i < 2; i++) {
        r.t.script.addAll([
          ('billingHeartbeat', st(status: 'ended', endReason: 'max_duration')),
          ('startBillingSession', st(id: 'n$i', extra: {'resumeToken': 't$i'})),
        ]);
        async.elapse(const Duration(seconds: 30));
        async.flushMicrotasks();
      }
      r.t.script.add(('billingHeartbeat', st(status: 'ended', endReason: 'max_duration')));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.ev.terminated, ['restart_failed']);
      r.engine.dispose();
    });
  });

  test('pause freezes the display, resume continues and restarts the heartbeat', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      async.elapse(const Duration(seconds: 10));
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 588, reserved: 0, now: 50000)));
      r.engine.pause();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.paused);
      expect(r.ev.remaining.last, 588);
      async.elapse(const Duration(seconds: 120)); // 정지 중에는 신호도 없다
      expect(r.t.calls.where((c) => c == 'billingHeartbeat'), isEmpty);
      r.t.script.add(('resumeBillingSession', st(bal: 528, reserved: 60, now: 170000)));
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.remaining.last, 588);
      r.t.script.add(('billingHeartbeat', st(bal: 498, reserved: 60, now: 200000)));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls.last, 'billingHeartbeat');
      r.engine.dispose();
    });
  });

  test('failed pause remains potentially billed and retries without heartbeat', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', down()));
      r.engine.pause();
      async.flushMicrotasks();
      expect(r.engine.serverPauseConfirmed, false);
      expect(r.engine.serverMayBeCharging, true);
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 595, reserved: 0, now: 45000)));
      async.elapse(const Duration(seconds: 5));
      async.flushMicrotasks();
      expect(r.engine.serverPauseConfirmed, true);
      expect(r.engine.serverMayBeCharging, false);
      expect(r.t.calls, ['startBillingSession', 'pauseBillingSession', 'pauseBillingSession']);
      r.engine.dispose();
    });
  });

  test('resume after failed pause explicitly syncs and restarts heartbeat', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', down()));
      r.engine.pause();
      async.flushMicrotasks();
      r.t.script.add(('resumeBillingSession', st(now: 42000)));
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.t.calls.last, 'resumeBillingSession');
      r.t.script.add(('billingHeartbeat', st(now: 72000)));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls.last, 'billingHeartbeat');
      r.engine.dispose();
    });
  });

  test('resume failure then recovery paused response resumes again and restores heartbeat', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 590, reserved: 0)));
      r.engine.pause();
      async.flushMicrotasks();
      r.t.script.add(('resumeBillingSession', down()));
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.offline);
      r.t.script.addAll([
        ('billingHeartbeat', st(status: 'paused', bal: 590, reserved: 0, now: 45000)),
        ('resumeBillingSession', st(bal: 530, reserved: 60, now: 45000)),
      ]);
      async.elapse(const Duration(seconds: 5));
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.t.calls.last, 'resumeBillingSession');
      expect(r.engine.serverMayBeCharging, true);
      r.t.script.add(('billingHeartbeat', st(bal: 500, reserved: 60, now: 75000)));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.calls.last, 'billingHeartbeat');
      r.engine.dispose();
    });
  });

  test('resume answered with an ended session silently starts a new one', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 588, reserved: 0)));
      r.engine.pause();
      async.flushMicrotasks();
      r.t.script.addAll([
        ('resumeBillingSession', st(status: 'ended', endReason: 'superseded')),
      ]);
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.ev.terminated, ['superseded'], reason: 'another device took over');
      r.engine.dispose();
    });
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 588, reserved: 0)));
      r.engine.pause();
      async.flushMicrotasks();
      r.t.script.addAll([
        ('resumeBillingSession', st(status: 'expired', endReason: 'pause_timeout')),
        ('startBillingSession', st(id: 's2', extra: {'resumeToken': 'tok2'})),
      ]);
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.terminated, isEmpty);
      expect(r.t.calls.last, 'startBillingSession');
      r.engine.dispose();
    });
  });

  test('resume refused for lack of balance is exhausted; blocked is terminated', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('pauseBillingSession', st(status: 'paused', bal: 0, reserved: 0)));
      r.engine.pause();
      async.flushMicrotasks();
      r.t.script.add(('resumeBillingSession', {'ok': false, 'reason': 'insufficient_balance', 'status': 'paused', 'sessionId': 's1'}));
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.ev.exhausted, ['balance']);
      r.engine.dispose();
    });
  });

  test('start outcomes: insufficient balance, other device, unsupported, failure', () {
    fakeAsync((async) {
      final cases = <(Map<String, dynamic>?, EngineStartOutcome)>[
        ({'ok': false, 'reason': 'insufficient_balance'}, EngineStartOutcome.insufficientBalance),
        ({'ok': false, 'reason': 'session_active', 'retryAfterMs': 30000}, EngineStartOutcome.otherDeviceActive),
        ({'ok': false, 'reason': 'unsupported_mode'}, EngineStartOutcome.unsupported),
        (null, EngineStartOutcome.failed),
      ];
      for (final (resp, outcome) in cases) {
        final r = rig(async);
        r.t.script.add(('startBillingSession', resp ?? down()));
        EngineStartOutcome? got;
        r.engine.start(mode: 'circle_talk', tier: 'premium').then((o) => got = o);
        async.flushMicrotasks();
        expect(got, outcome);
        expect(r.engine.phase, BillingEnginePhase.idle);
        if (outcome == EngineStartOutcome.otherDeviceActive) {
          expect(r.engine.otherDeviceRetryAfterMs, 30000);
        }
      }
    });
  });

  test('no answer past the lease goes offline, and recovery resumes normal work', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r); // lease 100000, now 40000 → 60초 임대
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active, reason: 'lease still valid');
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 31));
      async.flushMicrotasks();
      r.engine.tick(); // 임대가 지났는데 신호가 계속 실패 중
      expect(r.engine.phase, BillingEnginePhase.offline);
      expect(r.ev.offline.last, true);
      r.t.script.add(('billingHeartbeat', st(bal: 480, reserved: 60, now: 140000)));
      async.elapse(const Duration(seconds: 5));
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.offline.last, false);
      r.engine.dispose();
    });
  });

  test('local zero triggers an immediate check instead of waiting for the next beat', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r, first: st(bal: 0, reserved: 5, lease: 45000, now: 40000, extra: {'resumeToken': 't'}));
      async.elapse(const Duration(seconds: 6));
      r.t.script.add(('billingHeartbeat', st(status: 'ended', bal: 0, reserved: 0, endReason: 'balance')));
      r.engine.tick();
      async.flushMicrotasks();
      expect(r.t.calls.last, 'billingHeartbeat');
      expect(r.ev.exhausted, ['balance']);
      r.engine.dispose();
    });
  });

  test('roll reports success, failure, and does nothing without a session', () {
    fakeAsync((async) {
      final r = rig(async);
      bool? idle;
      r.engine.rollSegment().then((v) => idle = v);
      async.flushMicrotasks();
      expect(idle, true);
      begin(async, r);
      r.t.script.add(('rollBillingSegment', st(extra: {'segmentSecondsUsed': 40})));
      bool? ok;
      r.engine.rollSegment().then((v) => ok = v);
      async.flushMicrotasks();
      expect(ok, true);
      r.t.script.add(('rollBillingSegment', down()));
      bool? bad;
      r.engine.rollSegment().then((v) => bad = v);
      async.flushMicrotasks();
      expect(bad, false);
      r.engine.dispose();
    });
  });

  test('end calls the server once, survives a failure, and goes idle', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('endBillingSession', down()));
      r.engine.end();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.idle);
      async.elapse(const Duration(minutes: 2));
      expect(r.t.calls.where((c) => c == 'billingHeartbeat'), isEmpty, reason: 'timers stopped');
      r.engine.dispose();
    });
  });

  test('a tier change opens a new session with the new tier', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.addAll([
        ('endBillingSession', st(status: 'ended', endReason: 'normal')),
        ('startBillingSession', st(id: 's2', rate: 0.5, extra: {'resumeToken': 't2'})),
      ]);
      r.engine.changeTier('basic');
      async.flushMicrotasks();
      expect(r.t.payloads.last['tier'], 'basic');
      expect(r.engine.rate, 0.5);
      r.engine.dispose();
    });
  });

  test('identifiers are forwarded to the next signal', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.engine.setIdentifiers(roomId: 'room-A', historyId: 'h-A');
      r.t.script.add(('billingHeartbeat', st()));
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      expect(r.t.payloads.last['roomId'], 'room-A');
      r.engine.dispose();
    });
  });

  // ── 경합: 진행 중인 요청과 정지·재개·종료 ────────────────────────────────
  test('pause while a heartbeat is in flight: the app stays paused and the server is paused after it', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      async.elapse(const Duration(seconds: 30)); // 하트비트가 나가 붙잡혀 있다
      expect(r.t.calls.last, 'billingHeartbeat');
      r.t.script.addAll([
        ('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)),
        ('pauseBillingSession', st(status: 'paused', bal: 568, reserved: 0, now: 71000)),
      ]);
      r.engine.pause();
      expect(r.engine.phase, BillingEnginePhase.paused, reason: 'the display freezes at once');
      hold.complete(); // 늦게 도착한 하트비트 응답(active)
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.paused, reason: 'a stale active response must not undo the pause');
      expect(r.t.calls.last, 'pauseBillingSession', reason: 'the pause is sent after the heartbeat finished');
      // 정지가 서버에 반영된 뒤 재개도 정상 동작한다(서버는 정지, 앱은 이용 중인 어긋남이 없다)
      r.t.script.add(('resumeBillingSession', st(bal: 508, reserved: 60, now: 90000)));
      r.engine.resume();
      async.flushMicrotasks();
      expect(r.t.calls.last, 'resumeBillingSession');
      expect(r.engine.phase, BillingEnginePhase.active);
      r.engine.dispose();
    });
  });

  test('end while a heartbeat is in flight: the engine stays ended and the server gets the end', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      async.elapse(const Duration(seconds: 30));
      r.t.script.addAll([
        ('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)),
        ('endBillingSession', st(status: 'ended', endReason: 'normal')),
      ]);
      r.engine.end();
      hold.complete();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.idle, reason: 'a late response must not revive the engine');
      expect(r.t.calls.last, 'endBillingSession');
      final shown = r.ev.remaining.length;
      async.elapse(const Duration(minutes: 2));
      expect(r.ev.remaining.length, shown, reason: 'nothing is reported after the end');
      expect(r.t.calls.where((c) => c == 'billingHeartbeat').length, 1);
      r.engine.dispose();
    });
  });

  test('resume while a pause is in flight: both reach the server in order and the app ends active', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      r.t.script.addAll([
        ('pauseBillingSession', st(status: 'paused', bal: 590, reserved: 0, now: 41000)),
        ('resumeBillingSession', st(bal: 530, reserved: 60, now: 42000)),
      ]);
      r.engine.pause();
      async.flushMicrotasks();
      r.engine.resume(); // 정지 요청이 아직 서버에 가 있는 동안 재개 요청
      hold.complete();
      async.flushMicrotasks();
      expect(r.t.calls.sublist(1), ['pauseBillingSession', 'resumeBillingSession']);
      expect(r.engine.phase, BillingEnginePhase.active);
      r.engine.dispose();
    });
  });

  test('pause during the start request: the session ends up paused on the server', () {
    fakeAsync((async) {
      final r = rig(async);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      r.t.script.addAll([
        ('startBillingSession', st(extra: {'resumeToken': 'tok'})),
        ('pauseBillingSession', st(status: 'paused', bal: 600, reserved: 0)),
      ]);
      EngineStartOutcome? outcome;
      r.engine.start(mode: 'circle_talk', tier: 'premium').then((o) => outcome = o);
      async.flushMicrotasks();
      r.engine.pause();
      hold.complete();
      async.flushMicrotasks();
      expect(outcome, EngineStartOutcome.started);
      expect(r.t.calls, ['startBillingSession', 'pauseBillingSession']);
      expect(r.engine.phase, BillingEnginePhase.paused);
      r.engine.dispose();
    });
  });

  test('end during the start request: nothing is left running and the server session is closed', () {
    fakeAsync((async) {
      final r = rig(async);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      r.t.script.addAll([
        ('startBillingSession', st(extra: {'resumeToken': 'tok'})),
        ('endBillingSession', st(status: 'ended', endReason: 'normal')),
      ]);
      EngineStartOutcome? outcome;
      r.engine.start(mode: 'circle_talk', tier: 'premium').then((o) => outcome = o);
      async.flushMicrotasks();
      r.engine.end();
      hold.complete();
      async.flushMicrotasks();
      expect(outcome, EngineStartOutcome.cancelled);
      expect(r.engine.phase, BillingEnginePhase.idle);
      expect(r.t.calls, ['startBillingSession', 'endBillingSession']);
      async.elapse(const Duration(minutes: 2));
      expect(r.t.calls.where((c) => c == 'billingHeartbeat'), isEmpty);
      r.engine.dispose();
    });
  });

  test('a silent restart whose request is still in flight does not revive a session the user left', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      final gate = Completer<void>();
      r.t.holds['startBillingSession'] = gate; // 재시작의 시작 요청이 나가 붙잡힌다
      r.t.script.addAll([
        ('billingHeartbeat', st(status: 'ended', endReason: 'max_duration')),
        ('startBillingSession', st(id: 's2', extra: {'resumeToken': 'tok2'})),
        ('endBillingSession', st(status: 'ended', endReason: 'normal')),
      ]);
      async.elapse(const Duration(seconds: 30));
      expect(r.t.calls, ['startBillingSession', 'billingHeartbeat', 'startBillingSession']);
      r.engine.end(); // 사용자가 방을 나간다
      gate.complete();
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.idle);
      expect(r.t.calls.last, 'endBillingSession', reason: 'the session opened by the stale restart is closed');
      async.elapse(const Duration(minutes: 2));
      expect(r.t.calls.where((c) => c == 'billingHeartbeat').length, 1);
      r.engine.dispose();
    });
  });

  // ── 정지된 세션에 다시 붙기 ───────────────────────────────────────────────
  test('reconnecting to a paused session resumes it and goes active only after the server says so', () {
    fakeAsync((async) {
      final r = rig(async);
      final gate = Completer<void>();
      r.t.holds['resumeBillingSession'] = gate;
      r.t.script.addAll([
        ('startBillingSession', st(status: 'paused', bal: 600, reserved: 0, extra: {'resumeToken': 'tok', 'reconnected': true})),
        ('resumeBillingSession', st(bal: 540, reserved: 60, now: 50000)),
      ]);
      EngineStartOutcome? outcome;
      r.engine.start(mode: 'circle_talk', tier: 'premium').then((o) => outcome = o);
      async.flushMicrotasks();
      // 재개 응답을 기다리는 동안: 서버가 정지라고 했으므로 앱도 active가 아니다
      expect(r.t.calls, ['startBillingSession', 'resumeBillingSession']);
      expect(r.engine.phase, BillingEnginePhase.paused);
      expect(outcome, isNull);
      gate.complete();
      async.flushMicrotasks();
      expect(outcome, EngineStartOutcome.started);
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.remaining.last, 600);
      r.engine.dispose();
    });
  });

  // ── 시작 실패의 원인 ──────────────────────────────────────────────────────
  test('start errors are told apart; permanent ones are not retried', () {
    fakeAsync((async) {
      final cases = <(BillingClientException, EngineStartOutcome)>[
        (BillingClientException('unauthenticated', 'Unauthenticated', transient: false), EngineStartOutcome.needsLogin),
        (BillingClientException('permission-denied', 'This account is restricted.', transient: false), EngineStartOutcome.blocked),
        (BillingClientException('permission-denied', 'nope', transient: false), EngineStartOutcome.denied),
        (BillingClientException('failed-precondition', 'App Check', transient: false), EngineStartOutcome.denied),
        (BillingClientException('unavailable', 'down', transient: true), EngineStartOutcome.failed),
      ];
      for (final (error, expected) in cases) {
        final t = ScriptedTransport()..script.add(('startBillingSession', error));
        final client = BillingSessionClient(
          transport: t,
          store: MemStore(),
          uid: 'u1',
          retryDelays: const [],
          startRetryDelays: const [Duration(milliseconds: 300), Duration(milliseconds: 800)],
          delay: (_) async {},
        );
        final engine = ServerBillingEngine(client: client, callbacks: Events().callbacks, nowMs: () => async.elapsed.inMilliseconds);
        EngineStartOutcome? got;
        if (error.transient) {
          // 일시 오류는 정해진 횟수만 다시 시도한다(총 3번)
          t.script.addAll([
            ('startBillingSession', error),
            ('startBillingSession', error),
          ]);
        }
        engine.start(mode: 'circle_talk', tier: 'premium').then((o) => got = o);
        async.flushMicrotasks();
        expect(got, expected, reason: error.code + ' ' + error.message);
        expect(t.calls.length, error.transient ? 3 : 1, reason: 'permanent errors are tried once');
        engine.dispose();
      }
    });
  });

  // ── 오프라인 2단계 ────────────────────────────────────────────────────────
  test('offline stage 1 blocks new AI at once; recovery inside 2 minutes unblocks and keeps the session', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 30));
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 31));
      r.engine.tick();
      expect(r.engine.phase, BillingEnginePhase.offline);
      expect(r.ev.aiBlocked.last, true, reason: 'new AI requests stop as soon as the lease is over');
      // 1분 뒤 복구
      r.t.script.addAll([('billingHeartbeat', down()), ('billingHeartbeat', down()), ('billingHeartbeat', down())]);
      async.elapse(const Duration(seconds: 15));
      r.t.script.add(('billingHeartbeat', st(bal: 450, reserved: 60, now: 200000)));
      async.elapse(const Duration(seconds: 60));
      async.flushMicrotasks();
      expect(r.engine.phase, BillingEnginePhase.active);
      expect(r.ev.aiBlocked.last, false);
      expect(r.ev.terminated, isEmpty);
      r.engine.dispose();
    });
  });

  test('offline stage 2: after 2 minutes without recovery the session is closed and AI stays unblocked for the next start', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 30));
      r.t.script.add(('billingHeartbeat', down()));
      async.elapse(const Duration(seconds: 31));
      r.engine.tick();
      expect(r.engine.phase, BillingEnginePhase.offline);
      for (var i = 0; i < 30; i++) {
        r.t.script.add(('billingHeartbeat', down()));
      }
      async.elapse(const Duration(minutes: 2, seconds: 1));
      async.flushMicrotasks();
      expect(r.ev.terminated, ['offline_timeout']);
      expect(r.engine.phase, BillingEnginePhase.ended);
      expect(r.ev.aiBlocked.last, false, reason: 'the block ends with the session so a new room can start');
      r.engine.dispose();
    });
  });

  // ── 로그아웃: 늦게 도착한 이전 계정 응답 ──────────────────────────────────
  test('detaching for sign-out silences a late heartbeat response and forgets the ticket', () {
    fakeAsync((async) {
      final r = rig(async);
      begin(async, r);
      r.t.holdNext = Completer<void>();
      final hold = r.t.holdNext!;
      async.elapse(const Duration(seconds: 30));
      final seen = r.ev.remaining.length;
      r.t.script.add(('billingHeartbeat', st(bal: 500, reserved: 60, now: 70000)));
      r.engine.detachAndForget();
      hold.complete();
      async.flushMicrotasks();
      expect(r.ev.remaining.length, seen, reason: 'the previous account must not reach the screen');
      expect(r.store.data.isEmpty, true);
      expect(r.engine.phase, BillingEnginePhase.idle);
      r.engine.dispose();
    });
  });
}
