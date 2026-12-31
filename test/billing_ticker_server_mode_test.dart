import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stealth_vox/app_state.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';
import 'package:stealth_vox/custom_code/actions/server_billing_engine.dart';
import 'package:stealth_vox/custom_code/services/billing_session_client.dart';
import 'package:stealth_vox/custom_code/services/secure_ai_gateway.dart';
import 'package:stealth_vox/custom_code/services/study_access.dart';

class ScriptedTransport implements BillingTransport {
  final calls = <String>[];
  final payloads = <Map<String, dynamic>>[];
  final script = <(String, Object)>[];
  Completer<void>? holdNext;

  @override
  Future<Map<String, dynamic>> call(String function, Map<String, dynamic> data, {Duration? timeout}) async {
    calls.add(function);
    payloads.add(Map<String, dynamic>.from(data));
    final hold = holdNext;
    holdNext = null;
    if (hold != null) await hold.future;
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
      'sessionId': 's1',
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

late ScriptedTransport t;
int clock = 0;
final ticker = BillingTicker.instance;

void configure() {
  t = ScriptedTransport();
  clock = 0;
  BillingTicker.debugUidProvider = () => 'u1';
  BillingTicker.debugEngineFactory = (uid, cb) => ServerBillingEngine(
        client: BillingSessionClient(
          transport: t,
          store: MemStore(),
          uid: uid,
          retryDelays: const [],
    startRetryDelays: const [],
          delay: (_) async {},
        ),
        callbacks: cb,
        nowMs: () => clock,
      );
  BillingServerFlag.debugOverride = true;
  StudyTrialSession.active = false;
  DuoPartnerPays.active = false;
  FFAppState().isGuestSession = false;
  FFAppState().remainingTimeLoaded = true;
  FFAppState().remainingTime = 600;
  ticker.debugReset();
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 5));
  }
}

/// 방 입장 순서와 같다: setRate → resume → logMode.
Future<void> enterRoom(WidgetTester tester, String mode, {BillingRate rate = BillingRate.full}) async {
  ticker.setRate(rate);
  ticker.resume();
  ticker.logMode(mode);
  await settle(tester);
}

Future<void> passSeconds(WidgetTester tester, int seconds) async {
  clock += seconds * 1000;
  await tester.pump(Duration(seconds: seconds));
  await settle(tester);
}

/// 싱글톤을 시험 본문(가짜 시계 영역) 안에서 초기화한다. 밖에서 만든 Future가
/// 섞이면 서버 호출 줄이 가짜 시계와 따로 놀아 멈춘다.
void scenario(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    ticker.debugReset();
    try {
      await body(tester);
    } finally {
      ticker.debugReset(); // 남은 타이머를 본문 안에서 치운다
    }
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await FFAppState().initializePersistedState();
  });
  setUp(configure);
  tearDown(() {
    ticker.debugReset();
    BillingTicker.debugUidProvider = null;
    BillingTicker.debugEngineFactory = null;
    BillingServerFlag.debugOverride = null;
  });

  test('mode mapping: only the five supported app modes go to the server', () {
    expect(serverBillingModeFor('circle_talk'), 'circle_talk');
    expect(serverBillingModeFor('scenario_talk'), 'scenario_talk');
    expect(serverBillingModeFor('history'), 'history');
    expect(serverBillingModeFor('history_list'), 'history_keepers');
    expect(serverBillingModeFor('duo'), 'duo');
    expect(serverBillingModeFor('anything_else'), isNull);
  });

  scenario('switch off: nothing goes to the server and the old engine runs', (tester) async {
    BillingServerFlag.debugOverride = false;
    ticker.logMode('circle_talk');
    await settle(tester);
    expect(ticker.serverModeActive, false);
    expect(t.calls, isEmpty);
  });

  scenario('switch on: entering a room opens a server session and shows balance plus reservation', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    expect(ticker.serverModeActive, true);
    expect(t.calls, ['startBillingSession']);
    expect(t.payloads.single['mode'], 'circle_talk');
    expect(t.payloads.single['tier'], 'premium');
    expect(FFAppState().remainingTime, 600, reason: '540 + 60 reserved, no jump at start');
    expect(ticker.remainingSecondsNotifier.value, 600);
  });

  scenario('free pronunciation stops server billing and resists activity resume until closed', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'history');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 600, reserved: 0)));
    final opened = ticker.beginFreePractice();
    await settle(tester);
    expect(await opened, true);
    expect(ticker.isPaused, true);
    final before = FFAppState().remainingTime;
    ticker.resumeFromActivity('history_user_action');
    ticker.resume();
    ticker.logMode('history', startNewConversation: false);
    await passSeconds(tester, 30);
    expect(FFAppState().remainingTime, before);
    expect(t.calls, ['startBillingSession', 'pauseBillingSession']);
    t.script.add(('resumeBillingSession', st()));
    ticker.endFreePractice(resumePrevious: true);
    await settle(tester);
    expect(t.calls.last, 'resumeBillingSession');
    expect(ticker.isPaused, false);
  });

  scenario('study assessment restores billing on foreground return', (tester) async {
    ticker.appInForeground.value = true;
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'history');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 600, reserved: 0)));
    final opened = ticker.beginFreePractice();
    await settle(tester);
    expect(await opened, true);
    ticker.didChangeAppLifecycleState(AppLifecycleState.paused);
    ticker.applyPronunciationBalance(590);
    ticker.endFreePractice(resumePrevious: true);
    await settle(tester);
    expect(ticker.isPaused, true);
    expect(t.calls.last, 'pauseBillingSession');
    t.script.add(('resumeBillingSession', st(bal: 530)));
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settle(tester);
    expect(t.calls.last, 'resumeBillingSession');
    expect(ticker.isPaused, false);
  });

  scenario('exact zero after assessment ends study, never resumes', (tester) async {
    ticker.appInForeground.value = true;
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'history');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 10, reserved: 0)));
    final opened = ticker.beginFreePractice();
    await settle(tester);
    expect(await opened, true);
    ticker.applyPronunciationBalance(0);
    expect(ticker.pronunciationStudyExhausted, true);
    t.script.add(('endBillingSession', st(status: 'ended', bal: 0, reserved: 0, endReason: 'normal')));
    ticker.finishPronunciationStudyExhaustion();
    ticker.endFreePractice(resumePrevious: true);
    await settle(tester);
    expect(ticker.balanceExhausted.value, true);
    expect(ticker.isPaused, true);
    expect(t.calls.last, 'endBillingSession');
    expect(t.calls.contains('resumeBillingSession'), false);
  });

  scenario('deferred assessment restoration is discarded on room end', (tester) async {
    ticker.appInForeground.value = true;
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'history');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 600, reserved: 0)));
    final opened = ticker.beginFreePractice();
    await settle(tester);
    expect(await opened, true);
    ticker.didChangeAppLifecycleState(AppLifecycleState.paused);
    ticker.endFreePractice(resumePrevious: true);
    t.script.add(('endBillingSession', st(status: 'ended', endReason: 'normal')));
    final ended = ticker.endSession();
    await settle(tester);
    await ended;
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await settle(tester);
    expect(ticker.isPaused, true);
    expect(t.calls.contains('resumeBillingSession'), false);
  });

  scenario('the display eases down with the clock and is corrected by the heartbeat', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    await passSeconds(tester, 10);
    expect(FFAppState().remainingTime, 590);
    t.script.add(('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)));
    await passSeconds(tester, 20);
    expect(t.calls.last, 'billingHeartbeat');
    expect(FFAppState().remainingTime, 570);
  });

  scenario('the basic voice tier is sent as a tier, not as a rate', (tester) async {
    t.script.add(('startBillingSession', st(rate: 0.5, extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'scenario_talk', rate: BillingRate.basic);
    expect(t.payloads.single['mode'], 'scenario_talk');
    expect(t.payloads.single['tier'], 'basic');
    expect(t.payloads.single.containsKey('rate'), false);
  });

  scenario('Keepers (history_list) is sent as history_keepers', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'history_list');
    expect(t.payloads.single['mode'], 'history_keepers');
  });

  scenario('a free context (study trial / Duo guest) never opens a server session', (tester) async {
    StudyTrialSession.active = true;
    ticker.logMode('circle_talk');
    await settle(tester);
    expect(ticker.serverModeActive, false);
    expect(t.calls, isEmpty);
  });

  scenario('Duo opens its own server session (mode duo) after ending the running one', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('endBillingSession', st(status: 'ended', endReason: 'normal')));
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok2', 'share': 'own'})));
    ticker.logMode('duo');
    await settle(tester);
    expect(ticker.serverModeActive, true);
    expect(t.calls, ['startBillingSession', 'endBillingSession', 'startBillingSession']);
    expect(t.payloads.last['mode'], 'duo');
    expect(ticker.duoShare.value, 'own');
  });

  scenario('Duo with nothing to pay (billable:false) leaves server mode without ending anything', (tester) async {
    t.script.add(('startBillingSession', {'ok': true, 'billable': false, 'share': 'none', 'remainingTime': 500, 'serverNowMs': 1}));
    ticker.logMode('duo');
    await settle(tester);
    expect(ticker.serverModeActive, false);
    expect(ticker.duoShare.value, 'none');
    expect(t.calls, ['startBillingSession']);
  });

  scenario('pause and resume go to the server; idle resume does not open a new session', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 588, reserved: 0)));
    ticker.pause();
    await settle(tester);
    expect(t.calls.last, 'pauseBillingSession');
    t.script.add(('resumeBillingSession', st(bal: 528, reserved: 60)));
    ticker.resume();
    ticker.logMode('circle_talk', startNewConversation: false); // BillingIdleMixin이 같이 부른다
    await settle(tester);
    expect(t.calls, ['startBillingSession', 'pauseBillingSession', 'resumeBillingSession']);
  });

  scenario('Duo room document refresh preserves intentional idle pause', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok', 'share': 'own'})));
    await enterRoom(tester, 'duo');
    t.script.add(('pauseBillingSession', st(status: 'paused', bal: 580, reserved: 0, extra: {'share': 'own'})));
    ticker.pause();
    await settle(tester);
    t.script.add(('refreshBillingSession', st(status: 'paused', bal: 580, reserved: 0, extra: {'share': 'own'})));
    ticker.duoSync('room_changed', preservePause: true);
    await settle(tester);
    expect(ticker.isPaused, true);
    expect(ticker.billingState.value, 0);
    expect(t.calls, ['startBillingSession', 'pauseBillingSession', 'refreshBillingSession']);
  });

  scenario('endSession ends the server session once; without a server session it only pauses', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('endBillingSession', st(status: 'ended', endReason: 'normal')));
    await ticker.endSession();
    await settle(tester);
    expect(t.calls.last, 'endBillingSession');
    expect(ticker.serverModeActive, false);
    await ticker.endSession(); // 이미 끝났다 — 서버를 다시 부르지 않는다
    expect(t.calls.where((c) => c == 'endBillingSession').length, 1);
  });

  scenario('server exhaustion reaches balanceExhausted without the old 3-minute timer', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('billingHeartbeat', st(status: 'ended', bal: 0, reserved: 0, endReason: 'grace_end')));
    await passSeconds(tester, 30);
    expect(ticker.balanceExhausted.value, true);
    expect(ticker.balanceGraceActive.value, false);
    expect(ticker.serverModeActive, false);
    await tester.pump(const Duration(minutes: 4)); // 옛 유예 타이머가 있었다면 여기서 흔적이 남는다
    expect(ticker.balanceGraceActive.value, false);
  });

  scenario('server grace turns on balanceGraceActive', (tester) async {
    t.script.add(('startBillingSession', st(bal: 0, reserved: 20, lease: 60000, grace: 240000, extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('billingHeartbeat', st(status: 'grace', bal: 0, reserved: 0, grace: 240000, now: 70000)));
    await passSeconds(tester, 30);
    expect(ticker.balanceGraceActive.value, true);
    expect(ticker.balanceExhausted.value, false);
  });

  scenario('another device took over: the terminated notifier carries the reason', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('billingHeartbeat', st(status: 'ended', endReason: 'superseded')));
    await passSeconds(tester, 30);
    expect(ticker.serverSessionTerminated.value, 'superseded');
    ticker.acknowledgeServerTermination();
    expect(ticker.serverSessionTerminated.value, '');
  });

  scenario('entering while another device is active is reported, not billed', (tester) async {
    t.script.add(('startBillingSession', {'ok': false, 'reason': 'session_active', 'retryAfterMs': 30000}));
    await enterRoom(tester, 'circle_talk');
    expect(ticker.serverSessionTerminated.value, 'other_device');
    expect(ticker.serverModeActive, false);
  });

  scenario('no balance at entry is the exhausted path', (tester) async {
    t.script.add(('startBillingSession', {'ok': false, 'reason': 'insufficient_balance'}));
    await enterRoom(tester, 'circle_talk');
    expect(ticker.balanceExhausted.value, true);
  });

  scenario('a network failure at entry is reported; no fallback to the old engine', (tester) async {
    t.script.add(('startBillingSession', BillingClientException('unavailable', 'down', transient: true)));
    await enterRoom(tester, 'circle_talk');
    expect(ticker.serverSessionTerminated.value, 'start_failed');
    expect(ticker.serverModeActive, false);
  });

  scenario('segment roll goes to the server; a failed roll waits out the retry cooldown', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('rollBillingSegment', st(extra: {'segmentSecondsUsed': 40})));
    expect(await ticker.rollSegment(), true);
    expect(t.calls.last, 'rollBillingSegment');
    // 실패하면 30초 동안은 서버를 다시 부르지 않는다(History 교체 금지 규칙 유지).
    t.script.add(('rollBillingSegment', BillingClientException('unavailable', 'down', transient: true)));
    expect(await ticker.rollSegment(), false);
    final callsAfterFailure = t.calls.length;
    expect(await ticker.rollSegment(), false, reason: 'within the cooldown');
    expect(t.calls.length, callsAfterFailure, reason: 'no extra server call during the cooldown');
  });

  scenario('room ids set mid-session ride on the next heartbeat', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    ticker.setSessionIdentifiers(sessionDocId: 'hist-1', roomId: 'room-1');
    t.script.add(('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)));
    await passSeconds(tester, 30);
    expect(t.payloads.last['roomId'], 'room-1');
    expect(t.payloads.last['historyId'], 'hist-1');
  });

  scenario('a voice tier change mid-session opens a new session with the new tier', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.addAll([
      ('endBillingSession', st(status: 'ended', endReason: 'normal')),
      ('startBillingSession', st(rate: 0.5, extra: {'resumeToken': 't2'})),
    ]);
    ticker.setRate(BillingRate.basic);
    await settle(tester);
    expect(t.payloads.last['tier'], 'basic');
  });

  // ── 시작 실패의 원인과 사용자 안내 ───────────────────────────────────────
  for (final c in <(String, BillingClientException, String)>[
    ('login', BillingClientException('unauthenticated', 'Unauthenticated', transient: false), 'login_required'),
    ('blocked', BillingClientException('permission-denied', 'This account is restricted.', transient: false), 'blocked'),
    ('denied', BillingClientException('permission-denied', 'no', transient: false), 'access_denied'),
    ('app check', BillingClientException('failed-precondition', 'App Check', transient: false), 'access_denied'),
  ]) {
    scenario('start error ${c.$1} is reported as ${c.$3} and never retried', (tester) async {
      t.script.add(('startBillingSession', c.$2));
      await enterRoom(tester, 'circle_talk');
      expect(ticker.serverSessionTerminated.value, c.$3);
      expect(t.calls.length, 1);
      expect(ticker.serverModeActive, false);
    });
  }

  test('every termination reason has a user message in the copy', () {
    for (final reason in [
      'other_device', 'superseded', 'blocked', 'login_required',
      'access_denied', 'offline_timeout', 'start_failed', 'restart_failed',
    ]) {
      final key = serverTerminationMessageKey(reason);
      expect(key, startsWith('billing'), reason: reason);
    }
    expect(serverTerminationMessageKey('login_required'), 'billingLoginRequired');
    expect(serverTerminationMessageKey('access_denied'), 'billingAccessDenied');
    expect(serverTerminationMessageKey('offline_timeout'), 'billingOfflineEnded');
  });

  // ── 오프라인: AI 이용 중단과 방 종료 ─────────────────────────────────────
  scenario('lease over and no server: new AI tokens are refused at once; recovery inside 2 minutes lifts it', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    expect(SecureAiGateway.billingBlock, false);
    t.script.add(('billingHeartbeat', BillingClientException('unavailable', 'down', transient: true)));
    await passSeconds(tester, 30);
    for (var i = 0; i < 40; i++) {
      t.script.add(('billingHeartbeat', BillingClientException('unavailable', 'down', transient: true)));
    }
    await passSeconds(tester, 31);
    expect(ticker.aiBlocked.value, true);
    expect(SecureAiGateway.billingBlock, true);
    await expectLater(SecureAiGateway.gatewayToken(), throwsA(isA<StateError>()));
    await expectLater(SecureAiGateway.deepgramToken(), throwsA(isA<StateError>()));
    await expectLater(SecureAiGateway.openAiRealtimeToken(), throwsA(isA<StateError>()));
    // 40초 뒤 복구
    await passSeconds(tester, 40);
    t.script.clear();
    t.script.add(('billingHeartbeat', st(bal: 400, reserved: 60, now: 200000)));
    await passSeconds(tester, 10);
    expect(SecureAiGateway.billingBlock, false);
    expect(ticker.aiBlocked.value, false);
    expect(ticker.serverSessionTerminated.value, '');
  });

  scenario('offline for 2 minutes closes the room path with offline_timeout and lifts the AI block', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('billingHeartbeat', BillingClientException('unavailable', 'down', transient: true)));
    await passSeconds(tester, 30);
    for (var i = 0; i < 60; i++) {
      t.script.add(('billingHeartbeat', BillingClientException('unavailable', 'down', transient: true)));
    }
    await passSeconds(tester, 31);
    expect(SecureAiGateway.billingBlock, true);
    await passSeconds(tester, 125);
    expect(ticker.serverSessionTerminated.value, 'offline_timeout');
    expect(SecureAiGateway.billingBlock, false, reason: 'a new room must be able to start');
    expect(ticker.serverModeActive, false);
  });

  // ── 로그아웃·계정 전환 ───────────────────────────────────────────────────
  scenario('sign-out ends the server session before the login is dropped', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.script.add(('endBillingSession', st(status: 'ended', endReason: 'normal')));
    await ticker.endForSignOut();
    await settle(tester);
    expect(t.calls.last, 'endBillingSession');
    expect(ticker.serverModeActive, false);
    expect(SecureAiGateway.billingBlock, false);
    // 이제 새 계정이 들어와도 옛 엔진은 없다
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok9'})));
    BillingTicker.debugUidProvider = () => 'u2';
    ticker.resume();
    ticker.logMode('circle_talk');
    await settle(tester);
    expect(t.calls.last, 'startBillingSession');
  });

  scenario('sign-out is not blocked by a slow server and a late answer of the old account never reaches the screen', (tester) async {
    t.script.add(('startBillingSession', st(extra: {'resumeToken': 'tok'})));
    await enterRoom(tester, 'circle_talk');
    t.holdNext = Completer<void>(); // 진행 중인 하트비트가 응답을 못 받는다
    final hold = t.holdNext!;
    await passSeconds(tester, 30);
    expect(t.calls.last, 'billingHeartbeat');
    t.script.add(('billingHeartbeat', st(bal: 500, reserved: 60, now: 70000)));
    var done = false;
    ticker.endForSignOut().then((_) => done = true);
    await tester.pump(const Duration(seconds: 4)); // 종료 요청 제한 시간(3초)이 지난다
    await settle(tester);
    expect(done, true, reason: 'sign-out must not wait for the stuck server');
    FFAppState().remainingTime = 0; // 로그아웃이 비운다
    ticker.remainingSecondsNotifier.value = 0;
    hold.complete();
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(FFAppState().remainingTime, 0, reason: 'the previous account must not repaint the balance');
    expect(ticker.remainingSecondsNotifier.value, 0);
  });

  scenario('a room created while the slow start request is in flight is still sent (real cold-start case)', (tester) async {
    t.holdNext = Completer<void>();
    final hold = t.holdNext!;
    t.script.addAll([
      ('startBillingSession', st(extra: {'resumeToken': 'tok'})),
      ('billingHeartbeat', st(bal: 510, reserved: 60, now: 70000)),
    ]);
    ticker.setSessionIdentifiers();
    ticker.setRate(BillingRate.full);
    ticker.resume();
    ticker.logMode('circle_talk');
    await settle(tester); // 시작 요청이 서버에서 붙잡혀 있다
    // 대화 방 문서가 만들어져 앱이 ID를 알린다(옛 로그의 room_id가 비던 바로 그 순간)
    ticker.setSessionIdentifiers(sessionDocId: 'hist-1', roomId: 'room-1');
    hold.complete();
    await settle(tester);
    await passSeconds(tester, 30);
    expect(t.payloads.last['roomId'], 'room-1');
    expect(t.payloads.last['historyId'], 'hist-1');
  });
}
