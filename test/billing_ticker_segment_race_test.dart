// 옛 방식 엔진: 구간을 닫는 중(서버 보고를 기다리는 동안)에 재개가 들어와도
// 직전 구간의 사용 기록이 사라지지 않는다.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stealth_vox/app_state.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';
import 'package:stealth_vox/custom_code/services/study_access.dart';

final ticker = BillingTicker.instance;
late List<Map<String, dynamic>> logs; // 서버에 나간 사용 기록 요청
late List<int> deducts; // 서버에 나간 차감 보고(초)
Completer<void>? deductGate; // 차감 보고를 붙잡아 "서버를 기다리는 중"을 흉내 낸다
int failLogs = 0; // 앞의 N번은 사용 기록 전송이 실패한다

void configure() {
  logs = [];
  deducts = [];
  deductGate = null;
  failLogs = 0;
  BillingTicker.debugUidProvider = () => 'u1';
  BillingTicker.debugEngineFactory = null;
  BillingTicker.debugUsageLogSender = (data) async {
    if (failLogs > 0) {
      failLogs--;
      throw StateError('network down');
    }
    logs.add(Map<String, dynamic>.from(data));
  };
  BillingTicker.debugDeductSender = (seconds, requestId) async {
    deducts.add(seconds);
    final gate = deductGate;
    if (gate != null) await gate.future;
  };
  BillingServerFlag.debugOverride = false; // 옛 엔진
  StudyTrialSession.active = false;
  DuoPartnerPays.active = false;
  FFAppState().isGuestSession = false;
  FFAppState().remainingTimeLoaded = true;
  FFAppState().remainingTime = 600;
}

void scenario(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    ticker.debugReset();
    try {
      await body(tester);
    } finally {
      ticker.debugReset();
    }
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 5));
  }
}

Future<void> pass(WidgetTester tester, int seconds) async {
  await tester.pump(Duration(seconds: seconds));
  await settle(tester);
}

/// 방 입장 순서(setRate → resume → logMode)와 같다.
Future<void> enter(WidgetTester tester, String mode) async {
  ticker.setRate(BillingRate.full);
  ticker.resume();
  ticker.logMode(mode);
  await settle(tester);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await FFAppState().initializePersistedState();
  });
  setUp(configure);
  tearDown(() {
    BillingTicker.debugUsageLogSender = null;
    BillingTicker.debugDeductSender = null;
    BillingTicker.debugUidProvider = null;
    BillingServerFlag.debugOverride = null;
  });

  scenario('free pronunciation holds the legacy timer and restores only the previous study session', (tester) async {
    await enter(tester, 'history');
    await pass(tester, 2);
    final before = FFAppState().remainingTime;
    final opened = ticker.beginFreePractice();
    await settle(tester);
    expect(await opened, true);
    ticker.resumeFromActivity('history_user_action');
    ticker.resume();
    ticker.logMode('history', startNewConversation: false);
    await pass(tester, 30);
    expect(ticker.freePracticeActive, true);
    expect(ticker.isPaused, true);
    expect(FFAppState().remainingTime, before);
    // Simulate a separate successful Azure assessment returning the server balance.
    final reportsBefore = deducts.length;
    ticker.applyPronunciationBalance(before - 4);
    await pass(tester, 10);
    expect(FFAppState().remainingTime, before - 4);
    expect(deducts.length, reportsBefore, reason: 'no second debit for the assessment');
    ticker.endFreePractice(resumePrevious: true);
    await pass(tester, 2);
    expect(ticker.freePracticeActive, false);
    expect(FFAppState().remainingTime, before - 6);
  });

  scenario('free pronunciation from an already paused menu does not start billing on close', (tester) async {
    expect(await ticker.beginFreePractice(), true);
    ticker.resume();
    await pass(tester, 30);
    ticker.endFreePractice();
    expect(ticker.isPaused, true);
    expect(FFAppState().remainingTime, 600);
  });

  scenario('baseline: a plain idle pause logs the seconds used', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 60);
    ticker.pause();
    await settle(tester);
    expect(logs.length, 1);
    expect(logs[0]['seconds_used'], 60);
    expect(logs[0]['mode'], 'circle_talk');
  });

  scenario('idle pause, then activity while the server report is still in flight: the previous segment is still logged', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 60); // 60초 사용(잔액 600 → 540), 아직 서버에 보고 안 됨
    expect(FFAppState().remainingTime, 540);
    deductGate = Completer<void>();
    ticker.pause(); // 무반응 정지: 구간을 닫으며 서버 보고를 기다린다
    await settle(tester);
    expect(deducts, [60], reason: 'the report is in flight');
    // 정지 직후 활동이 시작된다(BillingIdleMixin.resetBillingIdle이 하는 일과 같다)
    ticker.resume();
    ticker.logMode('circle_talk', startNewConversation: false);
    final gate = deductGate!;
    deductGate = null;
    gate.complete();
    await settle(tester);
    expect(logs.length, 1, reason: 'the 60 seconds must not be lost');
    expect(logs[0]['seconds_used'], 60);
    // 이어지는 새 구간도 따로 정확히 기록된다
    await pass(tester, 10);
    ticker.pause();
    await settle(tester);
    expect(logs.length, 2);
    expect(logs[1]['seconds_used'], 10);
    expect(logs[1]['request_id'], isNot(logs[0]['request_id']));
    expect(logs.fold<int>(0, (a, l) => a + (l['seconds_used'] as int)), 70, reason: 'logs add up to the seconds actually deducted');
  });

  scenario('seconds ticked after the resume are not counted in the previous segment', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 30);
    deductGate = Completer<void>();
    ticker.pause();
    await settle(tester);
    ticker.resume();
    ticker.logMode('circle_talk', startNewConversation: false);
    await pass(tester, 5); // 서버 보고를 기다리는 사이 5초가 더 흐른다
    final gate = deductGate!;
    deductGate = null;
    gate.complete();
    await settle(tester);
    expect(logs.length, 1);
    expect(logs[0]['seconds_used'], 30, reason: 'the 5 seconds belong to the new segment, not this one');
    ticker.pause();
    await settle(tester);
    expect(logs.length, 2);
    expect(logs[1]['seconds_used'], 5, reason: 'and they are not lost either');
  });

  scenario('background longer than 3s, return while the server report hangs: the segment is logged', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 20);
    deductGate = Completer<void>(); // 백그라운드에서 네트워크가 막혀 보고가 걸려 있다
    ticker.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pass(tester, 4); // 3초 뒤 정지가 걸리고 구간 닫기가 서버를 기다린다
    final atPause = FFAppState().remainingTime;
    expect(deducts, isNotEmpty);
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed); // 보고가 끝나기 전에 복귀
    final gate = deductGate!;
    deductGate = null;
    gate.complete();
    await settle(tester);
    expect(logs.length, 1);
    expect(logs[0]['seconds_used'], 600 - atPause);
  });

  scenario('the request fields of the closing segment are fixed when it starts closing', (tester) async {
    await enter(tester, 'circle_talk');
    ticker.setSessionIdentifiers(sessionDocId: 'sess-A', roomId: 'room-A');
    await pass(tester, 30);
    deductGate = Completer<void>();
    ticker.pause();
    await settle(tester);
    // 닫는 사이 다른 모드·다른 방으로 넘어간다
    ticker.setSessionIdentifiers(sessionDocId: 'sess-B', roomId: 'room-B');
    ticker.setRate(BillingRate.full);
    ticker.resume();
    ticker.logMode('history');
    final gate = deductGate!;
    deductGate = null;
    gate.complete();
    await settle(tester);
    expect(logs.length, 1);
    expect(logs[0]['mode'], 'circle_talk');
    expect(logs[0]['room_id'], 'room-A');
    expect(logs[0]['session_id'], 'sess-A');
    // 새 구간은 새 모드로 열렸다
    await pass(tester, 7);
    ticker.pause();
    await settle(tester);
    expect(logs.length, 2);
    expect(logs[1]['mode'], 'history');
    expect(logs[1]['room_id'], 'room-B');
    expect(logs[1]['seconds_used'], 7);
  });

  scenario('a failed log upload keeps the baseline and is retried with the same request id (existing behavior kept)', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 20);
    failLogs = 1;
    ticker.didChangeAppLifecycleState(AppLifecycleState.paused);
    await pass(tester, 4); // 정지 → 기록 전송 실패
    expect(logs, isEmpty);
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed); // 기준선을 붙잡은 채 복귀
    await pass(tester, 10);
    ticker.pause(); // 다음 닫기가 실패했던 구간까지 합쳐 다시 보낸다
    await settle(tester);
    expect(logs.length, 1);
    final total = 600 - FFAppState().remainingTime;
    expect(logs[0]['seconds_used'], total, reason: 'the failed segment is not lost');
  });

  scenario('rollover still closes and reopens in order', (tester) async {
    await enter(tester, 'circle_talk');
    await pass(tester, 40);
    expect(await ticker.rollSegment(), true);
    await pass(tester, 15);
    ticker.pause();
    await settle(tester);
    expect(logs.map((l) => l['seconds_used']).toList(), [40, 15]);
  });
}
