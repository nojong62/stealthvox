import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/billing_session_client.dart';

class FakeTransport implements BillingTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  final script = <Object>[]; // Map 응답 또는 BillingClientException
  final timeouts = <Duration?>[];
  Duration? hold;

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> data, {Duration? timeout}) async {
    calls.add((function, Map<String, dynamic>.from(data)));
    timeouts.add(timeout);
    if (hold != null) await Future<void>.delayed(hold!);
    if (script.isEmpty) throw StateError('no scripted response for $function');
    final next = script.removeAt(0);
    if (next is BillingClientException) throw next;
    return Map<String, dynamic>.from(next as Map);
  }
}

class MemoryStore implements BillingTicketStore {
  final data = <String, ResumeTicket>{};
  @override
  Future<ResumeTicket?> load(String uid) async => data[uid];
  @override
  Future<void> save(String uid, ResumeTicket t) async => data[uid] = t;
  @override
  Future<void> clear(String uid) async => data.remove(uid);
}

Map<String, dynamic> ok({
  String id = 's1',
  String status = 'active',
  int bal = 540,
  int reserved = 60,
  int lastSeq = 0,
  Map<String, dynamic> extra = const {},
}) =>
    {
      'ok': true,
      'sessionId': id,
      'status': status,
      'rate': 1,
      'leaseUntilMs': 100000,
      'serverNowMs': 40000,
      'remainingTime': bal,
      'reservedPremium': reserved,
      'lastSeq': lastSeq,
      ...extra,
    };

BillingClientException transient() =>
    BillingClientException('unavailable', 'down', transient: true);

BillingSessionClient make(FakeTransport t, MemoryStore s) => BillingSessionClient(
      transport: t,
      store: s,
      uid: 'u1',
      appVersion: '1.0.999',
      deviceId: 'dev',
      retryDelays: const [Duration.zero, Duration.zero, Duration.zero],
      startRetryDelays: const [Duration.zero, Duration.zero],
      delay: (_) async {},
    );

void main() {
  test('state exposes the display balance and the remaining lease', () {
    final state = BillingServerState.fromMap(ok());
    expect(state.displayPremium, 600);
    expect(state.leaseRemainingMs, 60000);
    expect(state.isEnded, false);
  });

  test('start sends mode, tier, version and stores the resume ticket', () async {
    final t = FakeTransport()..script.add(ok(extra: {'resumeToken': 'tok-1'}));
    final store = MemoryStore();
    final c = make(t, store);
    final r = await c.start(mode: 'circle_talk', tier: 'premium');
    expect(r.ok, true);
    final (fn, data) = t.calls.single;
    expect(fn, 'startBillingSession');
    expect(data['mode'], 'circle_talk');
    expect(data['tier'], 'premium');
    expect(data['appVersion'], '1.0.999');
    expect(data['requestId'], startsWith('start_'));
    expect(data.containsKey('resumeToken'), false);
    expect(store.data['u1']!.sessionId, 's1');
    expect(store.data['u1']!.token, 'tok-1');
  });

  test('a stored ticket is sent and numbering continues after the server lastSeq', () async {
    final store = MemoryStore()..data['u1'] = const ResumeTicket('s1', 'old-token');
    final t = FakeTransport()
      ..script.add(ok(lastSeq: 7, extra: {'resumeToken': 'new', 'reconnected': true}))
      ..script.add(ok(lastSeq: 8));
    final c = make(t, store);
    final r = await c.start(mode: 'circle_talk', tier: 'premium');
    expect(r.reconnected, true);
    expect(t.calls.first.$2['resumeSessionId'], 's1');
    expect(t.calls.first.$2['resumeToken'], 'old-token');
    expect(store.data['u1']!.token, 'new', reason: 'the token rotates on every reconnect');
    await c.heartbeat();
    expect(t.calls.last.$2['seq'], 8);
  });

  test('seq increases per operation; retries reuse the same seq', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        transient(),
        transient(),
        ok(lastSeq: 1),
        ok(lastSeq: 2),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    await c.heartbeat();
    final hbCalls = t.calls.where((e) => e.$1 == 'billingHeartbeat').toList();
    expect(hbCalls.map((e) => e.$2['seq']), [1, 1, 1], reason: 'three tries, one number');
    await c.pause();
    expect(t.calls.last.$2['seq'], 2);
  });

  test('a permanent error is not retried', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        BillingClientException('failed-precondition', 'app check', transient: false),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    await expectLater(c.heartbeat(), throwsA(isA<BillingClientException>()));
    expect(t.calls.where((e) => e.$1 == 'billingHeartbeat').length, 1);
  });

  test('retries stop after the last delay and surface a transient error', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        transient(), transient(), transient(), transient(),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    await expectLater(
      c.heartbeat(),
      throwsA(isA<BillingClientException>().having((e) => e.transient, 'transient', true)),
    );
    expect(t.calls.where((e) => e.$1 == 'billingHeartbeat').length, 4);
  });

  test('end sends no seq and forgets the ticket', () async {
    final store = MemoryStore();
    final t = FakeTransport()
      ..script.addAll([ok(extra: {'resumeToken': 'tok'}), ok(status: 'ended')]);
    final c = make(t, store);
    await c.start(mode: 'circle_talk', tier: 'premium');
    await c.end();
    final end = t.calls.last;
    expect(end.$1, 'endBillingSession');
    expect(end.$2.containsKey('seq'), false);
    expect(store.data.containsKey('u1'), false);
    expect(c.hasSession, false);
  });

  test('an ended or unknown session clears the stored ticket', () async {
    final store = MemoryStore();
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        ok(status: 'expired', extra: {'endReason': 'lease_expired'}),
      ]);
    final c = make(t, store);
    await c.start(mode: 'circle_talk', tier: 'premium');
    final hb = await c.heartbeat();
    expect(hb.isEnded, true);
    expect(store.data.isEmpty, true);
    final none = await c.heartbeat();
    expect(none.reason, 'no_session');
    expect(t.calls.where((e) => e.$1 == 'billingHeartbeat').length, 1, reason: 'no call without a session');
  });

  test('room and history ids ride on the next signal once, then stop repeating', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        ok(lastSeq: 1),
        ok(lastSeq: 2),
        ok(lastSeq: 3),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    await c.heartbeat();
    expect(t.calls.last.$2.containsKey('roomId'), false, reason: 'unchanged');
    c.setContext(roomId: 'room-A', historyId: 'h-A');
    await c.heartbeat();
    expect(t.calls.last.$2['roomId'], 'room-A');
    expect(t.calls.last.$2['historyId'], 'h-A');
    await c.heartbeat();
    expect(t.calls.last.$2.containsKey('roomId'), false, reason: 'already sent');
    c.clearContext();
    await c.pause().catchError((_) => const BillingServerState(ok: false));
  });

  test('a failed send keeps the context pending for the retry', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        transient(), transient(), transient(), transient(),
        ok(lastSeq: 2),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    c.setContext(roomId: 'room-A');
    await c.heartbeat().catchError((_) => const BillingServerState(ok: false));
    await c.heartbeat();
    expect(t.calls.last.$2['roomId'], 'room-A', reason: 'not marked sent after a failure');
  });

  test('concurrent calls are sent one at a time in call order', () async {
    final t = FakeTransport()
      ..hold = const Duration(milliseconds: 5)
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        ok(lastSeq: 1),
        ok(status: 'paused', lastSeq: 2),
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    final a = c.heartbeat();
    final b = c.pause();
    await Future.wait([a, b]);
    final signals = t.calls.skip(1).toList();
    expect(signals.map((e) => e.$1), ['billingHeartbeat', 'pauseBillingSession']);
    expect(signals.map((e) => e.$2['seq']), [1, 2]);
  });

  test('roll reports success for duplicates and failure for refusals', () async {
    final t = FakeTransport()
      ..script.addAll([
        ok(extra: {'resumeToken': 'tok'}),
        ok(lastSeq: 1, extra: {'segmentSecondsUsed': 40}),
        ok(lastSeq: 1, extra: {'duplicate': true}),
        {'ok': false, 'reason': 'no_session'},
      ]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    expect(await c.roll(), true);
    expect(await c.roll(), true);
    expect(await c.roll(), false);
  });

  test('a refused start keeps no session and stores nothing', () async {
    final store = MemoryStore();
    final t = FakeTransport()
      ..script.add({'ok': false, 'reason': 'session_active', 'retryAfterMs': 42000});
    final c = make(t, store);
    final r = await c.start(mode: 'circle_talk', tier: 'premium');
    expect(r.ok, false);
    expect(r.reason, 'session_active');
    expect(r.retryAfterMs, 42000);
    expect(c.hasSession, false);
    expect(store.data.isEmpty, true);
  });

  test('the start call has a short timeout; signals get a longer one', () async {
    final t = FakeTransport()
      ..script.addAll([ok(extra: {'resumeToken': 'tok'}), ok(lastSeq: 1)]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium');
    await c.heartbeat();
    expect(t.timeouts[0], const Duration(seconds: 6));
    expect(t.timeouts[1], const Duration(seconds: 8));
  });

  test('start retries transient errors at most twice with short waits; the whole wait stays under 20s', () async {
    final waits = <Duration>[];
    final t = FakeTransport()
      ..script.addAll([transient(), transient(), transient()]);
    final c = BillingSessionClient(
      transport: t,
      store: MemoryStore(),
      uid: 'u1',
      retryDelays: const [],
      delay: (d) async => waits.add(d),
    );
    await expectLater(c.start(mode: 'circle_talk', tier: 'premium'), throwsA(isA<BillingClientException>()));
    expect(t.calls.length, 3);
    expect(waits, [const Duration(milliseconds: 300), const Duration(milliseconds: 800)]);
    final worst = t.timeouts.fold<Duration>(Duration.zero, (a, b) => a + (b ?? Duration.zero)) +
        waits.fold<Duration>(Duration.zero, (a, b) => a + b);
    expect(worst, lessThan(const Duration(seconds: 20)));
  });

  test('a permanent start error is thrown at once, never retried', () async {
    final t = FakeTransport()
      ..script.add(BillingClientException('permission-denied', 'This account is restricted.', transient: false));
    final c = make(t, MemoryStore());
    await expectLater(c.start(mode: 'circle_talk', tier: 'premium'), throwsA(isA<BillingClientException>()));
    expect(t.calls.length, 1);
  });

  test('an id set while the start request is in flight still reaches the server on the next signal', () async {
    final t = FakeTransport()
      ..hold = const Duration(milliseconds: 20)
      ..script.addAll([ok(extra: {'resumeToken': 'tok'}), ok(lastSeq: 1)]);
    final c = make(t, MemoryStore());
    final start = c.start(mode: 'circle_talk', tier: 'premium'); // 콜드 스타트로 느린 시작 요청
    await Future<void>.delayed(const Duration(milliseconds: 5));
    c.setContext(roomId: 'room-A', historyId: 'hist-A'); // 그 사이 방 문서가 만들어졌다
    await start;
    t.hold = null;
    await c.heartbeat();
    expect(t.calls.first.$2.containsKey('roomId'), false, reason: 'the start request left before the room existed');
    expect(t.calls.last.$2['roomId'], 'room-A', reason: 'the id must not be swallowed by the start response');
    expect(t.calls.last.$2['historyId'], 'hist-A');
  });

  test('ids that were in the start request are not sent again', () async {
    final t = FakeTransport()
      ..script.addAll([ok(extra: {'resumeToken': 'tok'}), ok(lastSeq: 1)]);
    final c = make(t, MemoryStore());
    await c.start(mode: 'circle_talk', tier: 'premium', roomId: 'room-A', historyId: 'hist-A');
    expect(t.calls.first.$2['roomId'], 'room-A');
    await c.heartbeat();
    expect(t.calls.last.$2.containsKey('roomId'), false);
    expect(t.calls.last.$2.containsKey('historyId'), false);
  });
}
