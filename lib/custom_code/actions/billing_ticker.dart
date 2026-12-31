// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'index.dart'; // Imports other custom actions

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/custom_code/services/study_access.dart';
import '/custom_code/services/taste_trial.dart';
import '/custom_code/services/origin_surface_localization.dart';
import '/custom_code/services/billing_session_client.dart';
import '/custom_code/services/secure_ai_gateway.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:android_id/android_id.dart';
import 'server_billing_engine.dart';

/// FlutterFlow Custom Action 등록용 더미 함수.
Future billingTicker() async {}

// =============================================================================
// BillingRate (과금 배율 enum)
// =============================================================================

/// 과금 배율. 잔액은 "프리미엄 기준 초"이고 배율이 차감 속도를 정한다.
///
/// 2026-11-09 정책(실장님): 기본 음성(WaveNet)은 프리미엄의 1/2(같은 시간으로 2배, 2026-11-22 확정), 통역 통화는
/// 초대자가 양쪽 몫(2배), Duo 직접통화는 음성 합성이 없어 1/2.
/// 등급과 배율의 짝은 `voice_tier.dart`의 [billingRateFor]가 정한다.
/// 새 배율을 넣기 전에 먼저 정책을 확인할 것.
enum BillingRate {
  full, // 1.0x — 프리미엄 음성, 1초 사용 시 1초 차감
  basic, // 1/2x — 기본 음성
  interpPremium, // 2.0x — 통역 통화 프리미엄(초대자가 양쪽 몫)
  interpBasic, // 1.0x — 통역 통화 기본(1/2 × 양쪽 몫 2)
  direct, // 0.5x — Duo 직접통화(음성 합성 없음)
}

extension BillingRateMultiplier on BillingRate {
  double get multiplier {
    switch (this) {
      case BillingRate.full:
        return 1.0;
      case BillingRate.basic:
        return 1 / 2;
      case BillingRate.interpPremium:
        return 2.0;
      case BillingRate.interpBasic:
        return 1.0;
      case BillingRate.direct:
        return 0.5;
    }
  }
}

// =============================================================================
// BillingTicker (전역 과금 타이머 싱글톤)
// =============================================================================

const String _kBillingRegion = 'us-central1';

/// deductRemainingTime이 한 번에 받는 최대 초 (서버 검증과 같은 값).
const int _kMaxDeductSecondsPerCall = 600;

/// Parses the Firebase callable response used by [BillingTicker.flushNow].
///
/// A non-200 response must throw. [flushNow] keeps the batch pending (same
/// seconds, same request id) only when this throws. Returning normally on an
/// HTTP error clears the batch and silently forgives the
/// whole interval even though the server balance was never reduced.
int parseDeductRemainingTimeResponse(http.Response response) {
  if (response.statusCode != 200) {
    throw StateError('deductRemainingTime HTTP ${response.statusCode}');
  }

  dynamic decoded;
  try {
    decoded = jsonDecode(response.body);
  } catch (_) {
    throw StateError('deductRemainingTime returned invalid JSON');
  }
  if (decoded is! Map) {
    throw StateError('deductRemainingTime response is not an object');
  }
  final result = decoded['result'];
  if (result is! Map) {
    throw StateError('deductRemainingTime result is missing');
  }
  final remaining = result['remainingTime'];
  if (remaining is! num ||
      !remaining.isFinite ||
      remaining < 0 ||
      remaining != remaining.roundToDouble()) {
    throw StateError('deductRemainingTime remainingTime is invalid');
  }
  return remaining.toInt();
}

/// 서버 세션 방식 스위치(Remote Config `billing_server_session`, 기본 꺼짐).
/// 방에 들어갈 때마다 평가한다. 진행 중인 방은 시작할 때의 방식을 끝까지 쓴다.
/// 설계: docs/billing_app_integration_design.md §8.
class BillingServerFlag {
  BillingServerFlag._();
  static const String remoteConfigKey = 'billing_server_session';

  /// 시험에서 값을 강제한다(null이면 Remote Config를 읽는다).
  static bool? debugOverride;

  static bool get enabled {
    final forced = debugOverride;
    if (forced != null) return forced;
    try {
      final value = FirebaseRemoteConfig.instance.getBool(remoteConfigKey);
      _logInstallationOnce(value);
      return value;
    } catch (_) {
      return false;
    }
  }

  static bool _loggedInstallation = false;

  /// 시험 기기만 골라 켜려면 Remote Config 조건에 이 설치 ID를 넣는다. 한 번만 기록한다
  /// (기기 로그에만 남고 서버로 보내지 않는다).
  static void _logInstallationOnce(bool enabled) {
    if (_loggedInstallation) return;
    _loggedInstallation = true;
    try {
      unawaited(FirebaseInstallations.instance.getId().then((id) {
        // 릴리스 빌드는 debugPrint를 꺼 두므로 print를 쓴다(시험 기기의 설치 ID 확인용, 한 번만).
        // ignore: avoid_print
        print('[BILLING-FLAG] installationId=$id $remoteConfigKey=$enabled');
      }).catchError((Object _) {}));
    } catch (_) {}
  }
}

/// 서버가 세션을 닫았을 때 사용자에게 보일 문구 키([OriginSurfaceCopy]).
String serverTerminationMessageKey(String reason) {
  switch (reason) {
    case 'other_device':
      return 'billingOtherDevice';
    case 'superseded':
      return 'billingSessionTakenOver';
    case 'blocked':
      return 'billingBlocked';
    case 'login_required':
      return 'billingLoginRequired';
    case 'access_denied':
      return 'billingAccessDenied';
    case 'offline_timeout':
      return 'billingOfflineEnded';
    default: // start_failed, restart_failed
      return 'billingStartFailed';
  }
}

/// 앱의 모드 이름 → 서버 세션 모드. null이면 서버가 받지 않는 모드(Duo 등)로
/// 지금 방식(앱이 계산·보고)을 그대로 쓴다.
String? serverBillingModeFor(String appMode) {
  switch (appMode) {
    case 'circle_talk':
      return 'circle_talk';
    case 'scenario_talk':
      return 'scenario_talk';
    case 'history':
      return 'history';
    case 'history_list': // Keepers
      return 'history_keepers';
    case 'duo':
      return 'duo';
  }
  return null;
}

/// 닫는 중에 들어온 "새 구간 열기" 요청(닫기가 끝난 뒤 이 시각 기준으로 연다).
class _DeferredOpen {
  const _DeferredOpen(
      {required this.reason, required this.before, required this.at});
  final String reason;
  final int before;
  final DateTime at;
}

/// 닫기 시작 시점에 복사해 둔 구간 값.
class _ClosingSegment {
  const _ClosingSegment({
    required this.before,
    required this.after,
    required this.startedAt,
    required this.requestId,
    required this.mode,
    required this.rate,
    required this.roomId,
    required this.sessionDocId,
  });
  final int before;
  final int after;
  final DateTime startedAt;
  final String requestId;
  final String mode;
  final double rate;
  final String roomId;
  final String sessionDocId;
}

class BillingTicker with WidgetsBindingObserver {
  static final BillingTicker instance = BillingTicker._();
  BillingTicker._() {
    WidgetsBinding.instance.addObserver(this);
  }

  final ValueNotifier<int> remainingSecondsNotifier = ValueNotifier<int>(0);

  /// 과금 상태 인디케이터 (0=차감 안 함, 2=차감 중)
  /// 1은 예전 quarter 배율 자리였다. 배율이 하나로 합쳐져 더 이상 쓰지 않는다.
  ///
  /// ⚠️ 이 계약에 값을 추가하지 말 것. 7개 화면이 구독하는데 그중 다섯(히스토리·
  /// 히스토리 목록·스토어·스텔스룸 등)은 10분 대화 세션 자체가 없다. 세션 임박
  /// 표시는 [sessionRemainingNotifier]로 따로 내보낸다.
  final ValueNotifier<int> billingState = ValueNotifier<int>(0);

  // ── 10분 대화 세션 ────────────────────────────────────────────────────────
  // 과금 구간(usage_logs)과 다른 축이다. 과금 구간은 백그라운드·idle마다 이미
  // 쪼개지지만, 대화 세션은 10분 롤오버에서만 끊긴다. 둘을 같은 값으로 묶으면
  // 잠깐 앱을 내렸다 올린 것만으로 10분 시계가 되감긴다.
  //
  // ⚠️ **보유 이용시간과 아무 상관이 없다.** 1시간을 산 사람은 여전히 1시간을
  //   쓴다 — 그 1시간이 10분짜리 기록 여섯 개로 나뉠 뿐이다. 상품의 `seconds`
  //   (store_master)는 이 값을 보지 않는다.
  /// 🧪 디버그 빌드에서만 세션 길이를 줄여 롤오버를 실제로 밟아 볼 수 있게 한다.
  /// 10분을 그대로 두면 경합(롤오버 × 백그라운드 × idle) 검증이 사실상 불가능하다.
  ///   flutter run --dart-define=SESSION_SECONDS=45
  /// 릴리스 빌드는 이 값을 무시하고 항상 10분이다.
  static const int _kDebugSessionSecondsOverride =
      int.fromEnvironment('SESSION_SECONDS');

  static int get kSessionSeconds =>
      (kDebugMode && _kDebugSessionSecondsOverride > 0)
          ? _kDebugSessionSecondsOverride
          : 10 * 60;

  /// 현재 10분 세션의 잔여 초. 실제로 차감이 일어난 초에만 줄어든다
  /// (idle·백그라운드로 멈춘 동안은 그대로) — 그래야 "10분 과금분"과 세션이
  /// 일치한다. 대화방 2곳만 구독한다.
  final ValueNotifier<int> sessionRemainingNotifier =
      ValueNotifier<int>(kSessionSeconds);

  /// 10분 경계에 도달했다는 신호. 엔진은 신호만 세우고 롤오버는 하지 않는다 —
  /// "진행 중인 발화·답변이 끝날 때까지 기다림"은 모드만 아는 상태이고, 엔진에
  /// UI·파이프라인을 넣지 않는다는 원칙을 지킨다.
  final ValueNotifier<bool> sessionRolloverDue = ValueNotifier<bool>(false);

  int _sessionElapsedSeconds = 0;
  DateTime? _lastRolloverAttemptAt;

  /// 정산 실패로 롤오버가 튕겼을 때 매 초 재시도하지 않도록 두는 간격.
  static const Duration _kRolloverRetryCooldown = Duration(seconds: 30);
  // ─────────────────────────────────────────────────────────────────────────

  /// 앱이 포그라운드에 있는가.
  ///
  /// 엔진이 이미 생명주기를 관찰하므로 여기서 한 번만 판정하고 필요한 곳이
  /// 읽어 간다 — 관찰자를 여러 개 두면 콜백 순서가 엇갈린다.
  ///
  /// 대화방이 이 값을 보고 백그라운드에서는 STT 재연결을 시도하지 않는다.
  /// 백그라운드에서는 소켓이 절대 안 붙는데도 재시도 5회를 15초 만에 전부
  /// 소모하고 포기해, 돌아왔을 때 마이크가 죽어 있었다.
  final ValueNotifier<bool> appInForeground = ValueNotifier<bool>(true);

  /// 직전 [_closeSegment]가 저장에 실패했는가. 실패했다면 기준선을 옮기면
  /// 안 된다 — 그 구간이 영영 사라진다.
  bool _lastCloseFailed = false;

  /// 지금 이 순간 실제로 차감이 도는가.
  /// [_onTick]의 차감 조건과 **같은 식**을 쓴다. 표시등이 따로 판단하면
  /// 갈린다 — 예전에는 `!_paused`만 봐서, 잔여시간이 0이거나 아직 로딩되지
  /// 않아 한 푼도 안 나가는 동안에도 초록불이 켜져 있었다.
  bool get _isActuallyBilling {
    if (_billingSuppressed || !FFAppState().remainingTimeLoaded) return false;
    if (_serverModeActive) {
      // A failed/uncertain pause can still consume its existing lease.
      return _engine?.serverMayBeCharging == true;
    }
    return !_paused && !freePracticeActive && !FFAppState().hasConfirmedZeroTime;
  }

  /// 지금이 **의도된 무료 구간**인가(Duo 게스트).
  ///
  /// 식은 `services/study_access.dart`에 한 벌만 둔다. 공부방 버튼이 열리는
  /// 조건과 차감이 도는 조건이 갈리면, 버튼만 열린 구간이 통째로 무료 API
  /// 호출이 된다. 두 화면이 같은 자리를 보게 하는 것이 요점이다.
  bool get _billingSuppressed => isDuoBillingSuppressed(
        isDuoGuest: FFAppState().isGuestSession && !DuoPartnerPays.active,
        isStudyTrial: StudyTrialSession.active,
      );

  /// 잔여시간이 0으로 **확정된** 유료 회원인가.
  ///
  /// 문 앞에서 막는 [guardBillingEntry]와 방 안에서 내보내는
  /// [balanceExhausted]가 이 하나를 같이 본다 — 판정이 두 벌이면 한쪽만
  /// 고쳐져 문이 열린다. [_isActuallyBilling]이 표시등과 차감을 묶어 둔 것과
  /// 같은 이유다.
  ///
  /// 아래 둘은 애초에 차감 대상이 아니라 여기서 빠진다. 막아 봐야 갈 곳이
  /// 없고 정상 흐름만 끊긴다.
  ///   · 진행 중인 체험 — Duo 10분과 연결 공부방 5분은 잔여시간과 무관하다
  ///   · Duo 게스트 — 회원이든 아니든 초대한 호스트만 부담한다
  ///
  /// "익명이면 전부 통과"로 넓히지 않는다. 체험이 끝났거나 시작도 안 한 익명
  /// 유저까지 열어 주면 잔여 0으로 방에 들어가 무료로 쓰게 된다.
  bool get isBillingBlocked {
    if (_currentUid() == null) return false;
    if (_billingSuppressed) return false;
    return FFAppState().hasConfirmedZeroTime;
  }

  /// 잔여시간이 0으로 떨어졌다는 신호. 과금 화면이 이걸 보고 스스로 정리하고
  /// 나간다.
  ///
  /// 차감을 멈추는 것만으로는 부족하다 — [_isActuallyBilling]이 false가 되어도
  /// STT·LLM·TTS는 그대로 돌아, 0을 찍은 뒤부터는 무제한 무료 이용이 된다.
  /// 매 초 [_updateBillingState]에서 갱신되므로 다른 기기에서 시간을 다 쓴
  /// 경우(서버 응답으로 값이 내려오는 경우)도 같이 잡힌다.
  final ValueNotifier<bool> balanceExhausted = ValueNotifier<bool>(false);

  /// 📌 [빌드 도중 알림 금지] 이 두 notifier는 화면이 듣고 있다
  ///   (`ValueListenableBuilder`). 프레임을 그리는 중에 값을 바꾸면 그걸
  ///   듣는 위젯이 "setState() called during build"로 터진다. 방에 들어갈
  ///   때(`initState` → resume)도, 나올 때(`dispose` → pause)도 났다
  ///   (실기기 로그, 2026-08-27). 호출부마다 프레임을 미루는 대신 여기서
  ///   한 번 막는다 — 새 화면이 늘어도 같은 실수를 되풀이하지 않는다.
  ///
  ///   미루는 건 **표시등 갱신뿐**이다. 차감 계산은 이미 끝나 있고 값도
  ///   그대로다. 늦어야 한 프레임(≈16ms)이다.
  void _setNotifier<T>(ValueNotifier<T> notifier, T next, String log) {
    if (notifier.value == next) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    final midFrame = phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks;
    if (midFrame) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (notifier.value != next) notifier.value = next;
      });
      // 프레임이 예약돼 있지 않으면 이 콜백이 영영 안 돈다(서버 응답은 프레임과 무관하게 온다).
      SchedulerBinding.instance.ensureVisualUpdate();
    } else {
      notifier.value = next;
    }
    _addBillingLog(log);
  }

  /// 이용 중에 잔여시간이 0이 되면 바로 닫지 않고 이만큼 더 쓰게 한다.
  /// 0 이후에는 차감하지 않는다 — 유예는 무료다.
  static const Duration kExhaustionGrace = Duration(minutes: 3);
  Timer? _exhaustionGraceTimer;

  /// 0 도달 후 유예가 도는 중인가. 유예가 끝나면 [balanceExhausted]가 켜지고
  /// 화면들은 기존 소진 경로(저장 → 종료 → 스토어)를 그대로 탄다.
  final ValueNotifier<bool> balanceGraceActive = ValueNotifier<bool>(false);

  /// 서버가 세션을 닫았고 이어갈 수 없을 때의 사유('' = 없음). 값: superseded |
  /// blocked | other_device | start_failed | restart_failed. 방을 내보내는 쪽
  /// (StealthRoom)이 구독한다. 소진은 [balanceExhausted]가 따로 맡는다.
  final ValueNotifier<String> serverSessionTerminated =
      ValueNotifier<String>('');

  /// 서버와 연락이 안 되는 중인가(표시용).
  final ValueNotifier<bool> serverOffline = ValueNotifier<bool>(false);

  /// 새 AI 요청을 막는 중인가(서버 임대가 끝났는데 연락이 안 될 때).
  final ValueNotifier<bool> aiBlocked = ValueNotifier<bool>(false);

  void _applyExhaustion(bool blocked) {
    if (!blocked) {
      if (_exhaustionGraceTimer != null) {
        _exhaustionGraceTimer!.cancel();
        _exhaustionGraceTimer = null;
      }
      _setNotifier(balanceGraceActive, false, '[BILLING] grace=off');
      _setNotifier(balanceExhausted, false, '[BILLING] balance=ok');
      return;
    }
    if (balanceExhausted.value || _exhaustionGraceTimer != null) return;
    // 차감이 돌던 중(= 서비스 이용 중)에 0이 된 경우만 유예한다. 로비나
    // idle 정지 중에 0이 확인된 경우는 진행 중인 서비스가 없다.
    if (_paused || _sessionMode.isEmpty) {
      _setNotifier(balanceExhausted, true, '[BILLING] balance=exhausted');
      return;
    }
    _setNotifier(balanceGraceActive, true,
        '[BILLING] grace=on ${kExhaustionGrace.inSeconds}s mode=$_sessionMode');
    _exhaustionGraceTimer = Timer(kExhaustionGrace, () {
      _exhaustionGraceTimer = null;
      _setNotifier(balanceGraceActive, false, '[BILLING] grace=end');
      _setNotifier(
          balanceExhausted, true, '[BILLING] balance=exhausted after_grace');
    });
    _showExhaustionGraceNotice();
  }

  /// 빌드 중에 불려도 터지지 않게 다음 프레임에 띄운다 ([_setNotifier]와
  /// 같은 이유).
  void _showExhaustionGraceNotice() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!balanceGraceActive.value) return;
      _openExhaustionGraceDialog();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _openExhaustionGraceDialog() {
    final context = appNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final copy = OriginSurfaceCopy.forSystemLocale();
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        content: Text(
          copy['timeExhaustedGrace'],
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(copy['close']),
          ),
        ],
      ),
    );
  }

  void _updateBillingState() {
    // ⚠️ 아래 early return보다 먼저 갱신한다. 표시등은 이미 꺼져 있는데
    //   (로비에서 pause된 채 0이 되는 경우) 소진 신호만 안 나가면, 방에
    //   들어가 있는 화면이 영영 못 나온다.
    // 서버 방식에서는 소진·유예를 서버 응답이 정한다(앱의 3분 타이머를 쓰지 않는다).
    if (!_serverModeActive) _applyExhaustion(isBillingBlocked);

    final next = _isActuallyBilling ? 2 : 0;
    _setNotifier(
        billingState, next, '[BILLING] indicator=${next == 2 ? 'on' : 'off'}');
  }

  Timer? _tickTimer;
  BillingRate _rate = BillingRate.full;
  bool _paused = true;
  int _freePracticeHolds = 0;
  bool _freePracticeWasRunning = false;
  String _freePracticePreviousMode = '';
  DateTime? _freePracticePreviousStart;
  String? _freePracticePreviousHistory;
  String? _freePracticePreviousRoom;
  String? _freePracticePreviousUid;
  bool _freePracticeRestorePending = false;

  bool get _sameFreePracticeSession =>
      _sessionMode == _freePracticePreviousMode &&
      _sessionStartTime == _freePracticePreviousStart &&
      _sessionDocIdForUsage == _freePracticePreviousHistory &&
      _roomIdForUsage == _freePracticePreviousRoom &&
      (_freePracticePreviousMode.isEmpty || _currentUid() == _freePracticePreviousUid);

  bool ownsBillingMode(String mode) => _sessionMode == mode;
  bool get freePracticeActive => _freePracticeHolds > 0;

  /// Free reference listening, local recording and comparison must never
  /// restart the normal room billing timer. Only the assessment callable debits.
  Future<bool> beginFreePractice() async {
    if (_freePracticeHolds++ != 0) return true;
    _freePracticeWasRunning = !_paused ||
        (_freePracticeRestorePending && _sameFreePracticeSession);
    _freePracticeRestorePending = false;
    _freePracticePreviousMode = _sessionMode;
    _freePracticePreviousStart = _sessionStartTime;
    _freePracticePreviousHistory = _sessionDocIdForUsage;
    _freePracticePreviousRoom = _roomIdForUsage;
    _freePracticePreviousUid = _sessionMode.isEmpty ? null : _currentUid();
    _cancelLifecyclePause('free_practice');
    if (!_paused) pause();
    // Wait for any pending server pause/end before showing the free surface.
    if (_serverModeActive) {
      try {
        await _serverChain;
        final engine = _engine;
        if (engine != null && !engine.serverPauseConfirmed) {
          await _serverOp(() => engine.pause());
          if (!engine.serverPauseConfirmed) return false;
        }
      } catch (_) {
        return false;
      }
    } else if (unflushedDeducted > 0) {
      await flushNow();
    }
    return true;
  }

  /// The evaluation callable has already deducted the returned balance.
  /// Updating the display here must not send another deduction request.
  void applyPronunciationBalance(int serverRemaining) {
    if (!freePracticeActive || serverRemaining < 0) return;
    final available = (serverRemaining - unflushedDeducted).clamp(0, 1 << 31);
    FFAppState().remainingTime = available;
    remainingSecondsNotifier.value = available;
  }

  // A paid study assessment can consume the exact remaining balance.
  // Let the already-paid result be read while holding ordinary billing, then
  // close the study room using the same exhaustion signal as other features.
  bool get pronunciationStudyExhausted =>
      freePracticeActive && _sameFreePracticeSession &&
      FFAppState().hasConfirmedZeroTime;

  void finishPronunciationStudyExhaustion() {
    if (!pronunciationStudyExhausted) return;
    _freePracticeWasRunning = false;
    _freePracticeRestorePending = false;
    if (_serverModeActive) {
      final engine = _engine;
      if (engine != null) _serverFire(() => engine.end());
      _onServerExhausted('pronunciation_balance');
    } else {
      _applyExhaustion(isBillingBlocked);
    }
  }

  void endFreePractice({bool resumePrevious = false}) {
    if (_freePracticeHolds <= 0 || --_freePracticeHolds != 0) return;
    _freePracticeRestorePending = resumePrevious &&
        _freePracticeWasRunning && _sameFreePracticeSession &&
        _canResumeFromActivity;
    _freePracticeWasRunning = false;
    _restoreFreePracticeIfReady();
  }

  bool _restoreFreePracticeIfReady() {
    if (!_freePracticeRestorePending) return false;
    if (!_sameFreePracticeSession || !_canResumeFromActivity) {
      _freePracticeRestorePending = false;
      return false;
    }
    if (!appInForeground.value || freePracticeActive) return false;
    _freePracticeRestorePending = false;
    if (!_serverModeActive) _openSegment('free_practice_return');
    resume();
    return true;
  }

  bool _wasRunningBeforeBackground = false;
  bool _recoverableLifecyclePause = false;
  Timer? _lifecyclePauseTimer;
  double _fractionalDebt = 0.0;
  int _unflushedDeducted = 0;
  DateTime _lastFlushAt = DateTime.now();
  String? _lastFlushResult;
  final List<Map<String, dynamic>> _history = [];
  static const int _kMaxHistory = 10;

  // ── Session Tracking (usage_logs 저장용) ──────────────────────────────────
  String _sessionMode = '';
  double _sessionRateValue = 1.0;
  int _sessionBeforeSeconds = 0;
  DateTime? _sessionStartTime;
  bool _usageLogSaved = false;
  _DeferredOpen? _deferredOpen;
  int _usageLogSequence = 0;
  String _usageLogRequestId = '';
  String? _sessionDocIdForUsage;
  String? _roomIdForUsage;
  // ─────────────────────────────────────────────────────────────────────────

  void _addBillingLog(String msg) {
    debugPrint(msg);
    if (!msg.contains('tick before=')) {
      AppLogLedger.instance.add('BILLING', msg);
    }
  }

  BillingRate get currentRate => _rate;
  bool get isPaused => _paused;
  double get fractionalDebt => _fractionalDebt;
  int get unflushedDeducted => _unflushedDeducted + _pendingFlushSeconds;
  DateTime get lastFlushAt => _lastFlushAt;
  String? get lastFlushResult => _lastFlushResult;
  List<Map<String, dynamic>> get history => List.unmodifiable(_history);

  /// usage_logs 식별자 연결. mode 진입 시 null로 초기화하고,
  /// Firestore 세션/방 문서가 확정되면 각 모드에서 다시 설정한다.
  void setSessionIdentifiers({String? sessionDocId, String? roomId}) {
    final normalizedSessionDocId = sessionDocId?.trim();
    final normalizedRoomId = roomId?.trim();
    _sessionDocIdForUsage =
        normalizedSessionDocId != null && normalizedSessionDocId.isNotEmpty
            ? normalizedSessionDocId
            : null;
    _roomIdForUsage = normalizedRoomId != null && normalizedRoomId.isNotEmpty
        ? normalizedRoomId
        : null;
    _addBillingLog(
        '[BILLING] identifiers session=${_sessionDocIdForUsage ?? ''} room=${_roomIdForUsage ?? ''}');
    // 서버 방식: 방 id는 세션 도중에 정해지므로 다음 신호에 실어 보낸다.
    _engine?.setIdentifiers(
      roomId: _roomIdForUsage ?? '',
      historyId: _sessionDocIdForUsage ?? '',
    );
  }

  // ── Foreground / Background Lifecycle ─────────────────────────────────────
  /// 앱이 백그라운드로 가면 billing 정지 → 포그라운드 복귀 시 이전 상태로 재개
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      appInForeground.value = false;
      _lifecyclePauseTimer?.cancel();
      if (!_paused) {
        _wasRunningBeforeBackground = true;
        _addBillingLog('[BILLING] lifecycle pause pending: 3s grace started');
        _lifecyclePauseTimer = Timer(const Duration(seconds: 3), () {
          _lifecyclePauseTimer = null;
          if (_wasRunningBeforeBackground && !_paused) {
            _addBillingLog('[BILLING] lifecycle pause confirmed');
            _pauseFromLifecycle();
          }
        });
      } else {
        // billing이 이미 정지 상태이면 flush만 안전하게 시도
        flushNow();
      }
    } else if (state == AppLifecycleState.resumed) {
      // ⚠️ _cancelLifecyclePause가 이 플래그를 지우므로 **먼저 읽는다.**
      //   예전에는 지운 뒤에 읽어서 아래 분기가 한 번도 실행된 적이 없고,
      //   백그라운드에서 돌아와도 과금이 스스로 재개되지 않았다.
      final wasRunning = _wasRunningBeforeBackground;
      _cancelLifecyclePause('lifecycle_resumed');
      appInForeground.value = true;
      _addBillingLog('[BILLING] foreground resumed wasRunning=$wasRunning');
      if (_restoreFreePracticeIfReady()) return;
      if (wasRunning) {
        // 포그라운드 복귀: 과금 구간만 새로 연다. 10분 시계는 그대로 둔다 —
        // 앱을 잠깐 내렸다 올린 것으로 세션이 되감기면 안 된다.
        //
        // 단, 직전 종료가 저장에 실패했다면 기준선을 붙잡아 둔다. 백그라운드로
        // 갈 때 소켓이 끊겨 logUsageSession이 실패하는 일이 실제로 있었고,
        // 여기서 기준선을 옮기면 그 구간이 영영 사라진다.
        if (!_serverModeActive &&
            _sessionMode.isNotEmpty &&
            !_lastCloseFailed) {
          _openSegment('foreground');
          _addBillingLog(
              '[BILLING] session resumed from bg, new before=$_sessionBeforeSeconds');
        } else if (!_serverModeActive && _lastCloseFailed) {
          _addBillingLog(
              '[BILLING-SEG] baseline held reason=previous_close_failed '
              'before=$_sessionBeforeSeconds');
        }
        resume();
      }
    }
  }
  // ──────────────────────────────────────────────────────────────────────────

  // ══ 서버 세션 방식 (설계: docs/billing_app_integration_design.md) ═════════
  // 차감량·배율·유예·종료는 서버가 정한다. 앱은 세션을 요청하고 응답을 표시한다.
  // 서버 방식이 아닌 모든 경로는 위의 옛 방식 그대로다.
  ServerBillingEngine? _engine;
  String? _engineUid;
  bool _serverModeActive = false;
  String _serverTier = 'premium';
  Future<void> _serverChain = Future<void>.value();

  /// 지금 이 방이 서버 세션 방식으로 과금되는가.
  bool get serverModeActive => _serverModeActive;

  /// Duo: 서버가 정한 내 몫('' 아직 모름 | none | own | both). 방 화면이 지켜본다.
  final ValueNotifier<String> duoShare = ValueNotifier<String>('');

  /// Duo 통화를 서버 세션으로 과금할 수 있는가(스위치 켜짐 + 로그인 + 체험 아님).
  /// 회원 여부는 화면이 따로 거른다(비회원은 몫이 없어 옛 경로로 둔다).
  bool get duoServerAvailable =>
      (BillingServerFlag.enabled || TasteTrial.splitActive) &&
      _currentUid() != null &&
      !StudyTrialSession.active;

  /// Duo: 방이 바뀌었다 — 세션이 있으면 몫·배율을 다시 맞추고, 없으면(무료였다가
  /// 몫이 생긴 경우 등) 다시 시작을 시도한다.
  DateTime? _lastDuoSyncAt;

  void duoSync(String reason, {bool preservePause = false}) {
    if (_sessionMode != 'duo' || !duoServerAvailable) return;
    // 방 문서는 자주 바뀐다. 일반 변화는 10초에 한 번만 서버에 묻는다(놓친 것은
    // 하트비트의 needsRefresh 힌트가 알려 준다). 대신 내기 같은 확정 사건은 바로 보낸다.
    final now = DateTime.now();
    if (reason == 'room_changed' &&
        _lastDuoSyncAt != null &&
        now.difference(_lastDuoSyncAt!) < const Duration(seconds: 10)) {
      return;
    }
    _lastDuoSyncAt = now;
    _addBillingLog('[BILLING] duo sync reason=$reason');
    _serverFire(() async {
      final engine = await _ensureEngine();
      if (engine == null) return;
      if (engine.isRunning && engine.mode == 'duo') {
        await engine.refresh();
      } else {
        if (preservePause || !appInForeground.value) return;
        _serverModeActive = true;
        _paused = false;
        await _serverEnter('duo', false);
      }
    });
  }

  /// Duo: 호스트가 게스트 몫까지 대신 내기로 승인한다(서버가 조건을 확인하고 방에 기록).
  Future<bool> approveDuoCover(String roomId) async {
    try {
      final result = await FirebaseBillingTransport().call(
        'approveDuoCover',
        {'roomId': roomId},
        timeout: const Duration(seconds: 8),
      );
      _addBillingLog(
          '[BILLING] duo cover approve ok=${result['ok']} reason=${result['reason']}');
      return result['ok'] == true;
    } catch (e) {
      _addBillingLog('[BILLING] duo cover approve failed: $e');
      return false;
    }
  }

  /// 서버 방식을 쓸 조건: 스위치 켜짐 + 과금 대상(게스트·체험 아님) + 로그인.
  bool _shouldUseServer() =>
      (BillingServerFlag.enabled || TasteTrial.splitActive) &&
      !_billingSuppressed &&
      _currentUid() != null;

  /// 시험에서 로그인 계정·엔진·서버 보고 통로를 바꿔 끼운다(운영에서는 쓰지 않는다).
  @visibleForTesting
  static Future<void> Function(Map<String, dynamic> data)? debugUsageLogSender;
  @visibleForTesting
  static Future<void> Function(int seconds, String requestId)?
      debugDeductSender;
  @visibleForTesting
  static String? Function()? debugUidProvider;
  @visibleForTesting
  static ServerBillingEngine Function(
      String uid, ServerBillingCallbacks callbacks)? debugEngineFactory;

  String? _currentUid() => debugUidProvider != null
      ? debugUidProvider!()
      : FirebaseAuth.instance.currentUser?.uid;

  /// 서버 호출은 모두 한 줄로 세운다 — 시작·정지·재개·종료가 서로 앞서지 않게.
  Future<T> _serverOp<T>(Future<T> Function() job) {
    final done = Completer<T>();
    _serverChain = _serverChain.then((_) async {
      try {
        done.complete(await job());
      } catch (e, st) {
        done.completeError(e, st);
      }
    });
    return done.future;
  }

  void _serverFire(Future<void> Function() job) {
    unawaited(_serverOp(job).then<void>((_) {}, onError: (Object e) {
      _addBillingLog('[BILLING-SERVER] op error: $e');
    }));
  }

  Future<ServerBillingEngine?> _ensureEngine() async {
    final uid = _currentUid();
    if (uid == null) return null;
    if (_engine != null && _engineUid == uid) return _engine;
    _engine?.dispose(); // 다른 계정이었다: 옛 세션은 서버가 임대 만료로 정리한다
    final callbacks = ServerBillingCallbacks(
      onRemaining: _onServerRemaining,
      onGrace: _onServerGrace,
      onExhausted: _onServerExhausted,
      onTerminated: _onServerTerminated,
      onOffline: _onServerOffline,
      onAiBlocked: _onServerAiBlocked,
      onShare: (share) => duoShare.value = share,
      onShareEnded: (reason) {
        _addBillingLog('[BILLING] duo share ended: $reason');
        _serverModeActive = false;
        _paused = true;
        _updateBillingState();
        duoShare.value = 'none';
      },
      log: _addBillingLog,
    );
    final factory = debugEngineFactory;
    if (factory != null) {
      _engineUid = uid;
      return _engine = factory(uid, callbacks);
    }
    var version = '';
    var device = '';
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    try {
      device = await const AndroidId().getId() ?? '';
    } catch (_) {}
    _engineUid = uid;
    return _engine = ServerBillingEngine(
      client: BillingSessionClient(
        transport: FirebaseBillingTransport(),
        store: PrefsBillingTicketStore(),
        uid: uid,
        appVersion: version,
        deviceId: device,
      ),
      callbacks: callbacks,
    );
  }

  /// 시험용: 싱글톤을 처음 상태로 되돌린다.
  @visibleForTesting
  void debugReset() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _engine?.dispose();
    _engine = null;
    _engineUid = null;
    _serverModeActive = false;
    _serverTier = 'premium';
    _serverChain = Future<void>.value();
    _paused = true;
    _freePracticeHolds = 0;
    _freePracticeWasRunning = false;
    _freePracticeRestorePending = false;
    _sessionMode = '';
    _fractionalDebt = 0;
    _sessionElapsedSeconds = 0;
    // 옛 엔진의 구간·보고 상태(시험이 서로 새지 않게)
    _deferredOpen = null;
    _segmentClosing = false;
    _usageLogSaved = false;
    _lastCloseFailed = false;
    _sessionStartTime = null;
    _unflushedDeducted = 0;
    _pendingFlushSeconds = 0;
    _pendingFlushRequestId = '';
    _flushInFlight = null;
    _recoverableLifecyclePause = false;
    _wasRunningBeforeBackground = false;
    _lifecyclePauseTimer?.cancel();
    _lifecyclePauseTimer = null;
    balanceExhausted.value = false;
    balanceGraceActive.value = false;
    serverSessionTerminated.value = '';
    serverOffline.value = false;
    aiBlocked.value = false;
    SecureAiGateway.billingBlock = false;
    billingState.value = 0;
  }

  void _onServerRemaining(int premiumSeconds) {
    FFAppState().remainingTime = TasteTrial.updateQuotaPresentation(
            _engine?.mode ?? _sessionMode, premiumSeconds) ??
        premiumSeconds;
    remainingSecondsNotifier.value = premiumSeconds;
  }

  void _onServerGrace(bool active, DateTime? until) {
    print('[BILLING-DIAG] onServerGrace active=$active until=$until');
    _setNotifier(balanceGraceActive, active,
        '[BILLING] grace=${active ? 'on' : 'off'} (server)');
    if (active) _showExhaustionGraceNotice();
  }

  void _onServerExhausted(String reason) {
    final mode = _engine?.mode ?? _sessionMode;
    final trialTotal = TasteTrial.updateQuotaPresentation(mode, 0);
    if (trialTotal != null) {
      FFAppState().remainingTime = trialTotal;
      remainingSecondsNotifier.value = trialTotal;
      _onServerTerminated('trial_${TasteTrial.bucketForMode(mode)}_used');
      return;
    }
    _serverModeActive = false;
    _paused = true;
    // 서버가 "잔액 없음"을 확정했다. 화면에 남은 옛 값이 소진 판정을 되돌리지 않게 맞춘다.
    FFAppState().remainingTime = 0;
    remainingSecondsNotifier.value = 0;
    _setNotifier(balanceGraceActive, false, '[BILLING] grace=off');
    _setNotifier(balanceExhausted, true,
        '[BILLING] balance=exhausted ($reason, server)');
    _updateBillingState();
  }

  void _onServerTerminated(String reason) {
    _serverModeActive = false;
    _paused = true;
    _setNotifier(balanceGraceActive, false, '[BILLING] grace=off');
    _setNotifier(serverSessionTerminated, reason,
        '[BILLING] server session terminated: $reason');
    _updateBillingState();
  }

  /// 임대가 끝났는데 서버와 연락이 안 된다: 새 AI 토큰·연결을 내주지 않는다.
  /// 이미 열린 연결과 이미 받은 토큰은 여기서 끊지 못한다(서버가 사용권을 세션에
  /// 묶는 후속 작업 전까지의 한계) — 2분이 지나면 방이 닫힌다.
  void _onServerAiBlocked(bool blocked) {
    SecureAiGateway.billingBlock = blocked;
    _setNotifier(
        aiBlocked, blocked, '[BILLING] ai blocked=$blocked (server offline)');
  }

  void _onServerOffline(bool offline) {
    _setNotifier(serverOffline, offline,
        '[BILLING] server offline=${offline ? 'on' : 'off'}');
    _updateBillingState();
  }

  /// 방에서 서버 종료 사유를 처리하고 나면 지운다(같은 사유가 다시 와도 알림이 가도록).
  void acknowledgeServerTermination() {
    if (serverSessionTerminated.value.isNotEmpty)
      serverSessionTerminated.value = '';
  }

  void _enterServerMode(String appMode, String serverMode, bool startNew) {
    final alreadyOurs = _serverModeActive && _sessionMode == appMode;
    _serverModeActive = true;
    if (!alreadyOurs || startNew) {
      _sessionMode = appMode;
      _sessionRateValue = _serverTier == 'basic' ? 0.5 : 1.0;
      _sessionStartTime = DateTime.now();
    }
    if (startNew) resetConversationSession();
    _addBillingLog(
        '[BILLING] server mode=$serverMode tier=$_serverTier newConv=$startNew');
    _serverFire(() => _serverEnter(serverMode, startNew));
  }

  Future<void> _serverEnter(String serverMode, bool startNew) async {
    final engine = await _ensureEngine();
    if (engine == null) {
      _fallBackToLegacy();
      return;
    }
    if (engine.isRunning) {
      // 유휴 복귀가 부른 logMode다 — 이미 이어지는 세션이라 새로 열지 않는다.
      if (!startNew && engine.mode == serverMode) return;
      await engine.end();
    }
    final outcome = await engine.start(
      mode: serverMode,
      tier: _serverTier,
      roomId: _roomIdForUsage,
      historyId: _sessionDocIdForUsage,
    );
    switch (outcome) {
      case EngineStartOutcome.started:
        _updateBillingState();
        break;
      case EngineStartOutcome.insufficientBalance:
        _onServerExhausted('balance');
        break;
      case EngineStartOutcome.otherDeviceActive:
        _onServerTerminated('other_device');
        break;
      case EngineStartOutcome.blocked:
        _onServerTerminated('blocked');
        break;
      case EngineStartOutcome.needsLogin:
        _onServerTerminated('login_required');
        break;
      case EngineStartOutcome.denied:
        _onServerTerminated('access_denied');
        break;
      case EngineStartOutcome.failed:
        _onServerTerminated('start_failed');
        break;
      case EngineStartOutcome.cancelled:
        break; // 시작 도중 종료됐다 — 알릴 것이 없다
      case EngineStartOutcome.notBillable:
        // Duo: 내가 낼 몫이 없다(무료 구간). 서버 세션이 없으므로 서버 방식 표시를 끈다.
        _serverModeActive = false;
        _paused = true;
        _addBillingLog('[BILLING] duo not billable share=${engine.share}');
        _updateBillingState();
        break;
      case EngineStartOutcome.roomNotReady:
        _addBillingLog(
            '[BILLING] duo room not ready — will retry on room change');
        break;
      case EngineStartOutcome.unsupported:
        _fallBackToLegacy();
        break;
    }
  }

  /// 서버가 이 모드를 받지 않거나 엔진을 만들 수 없다. 세션이 없으므로 옛 방식으로
  /// 넘어가도 이중 과금이 없다.
  void _fallBackToLegacy() {
    if (TasteTrial.splitActive) {
      _onServerTerminated('start_failed');
      return;
    }
    _addBillingLog('[BILLING] server unavailable → legacy engine');
    _serverModeActive = false;
    _openSegment('server_fallback');
  }

  void _leaveServerMode() {
    if (!_serverModeActive) return;
    _serverModeActive = false;
    final engine = _engine;
    if (engine != null) _serverFire(() => engine.end());
  }

  void _pauseServerMode() {
    _cancelLifecyclePause('manual_pause');
    _recoverableLifecyclePause = false;
    _paused = true;
    _addBillingLog('[BILLING] pause (server)');
    _updateBillingState();
    _serverFire(() async {
      await _engine?.pause();
      _updateBillingState();
    });
  }

  void _resumeServerMode() {
    _cancelLifecyclePause('manual_resume');
    _recoverableLifecyclePause = false;
    _paused = false;
    if (_tickTimer == null) start();
    _addBillingLog('[BILLING] resume (server)');
    _updateBillingState();
    _serverFire(() async {
      await _engine?.resume();
      _updateBillingState();
    });
  }

  void _onServerTick() {
    _updateBillingState();
    final engine = _engine;
    if (engine == null || _paused || freePracticeActive) return;
    engine.tick();
    // 10분 대화 시계: 유예(무료) 중에는 세지 않는다. 서버 방식에서는 로컬 틱이 센다.
    if (engine.phase == BillingEnginePhase.active && !engine.inGrace) {
      _fractionalDebt += engine.rate;
      final whole = _fractionalDebt.floor();
      if (whole >= 1) {
        _fractionalDebt -= whole;
        _advanceConversationSession(whole);
      }
    }
  }

  /// 로그아웃·계정 전환 직전에 부른다(인증이 살아 있을 때). 서버 세션 종료를 짧게
  /// 시도하고, 못 보내도 로그아웃이 막히지 않는다(서버가 임대 만료로 정리한다).
  /// 이후 이 엔진의 늦은 응답은 화면에 반영되지 않고 재연결 표는 지워진다.
  Future<void> endForSignOut() async {
    _freePracticeRestorePending = false;
    _freePracticeWasRunning = false;
    _serverModeActive = false;
    _paused = true;
    final engine = _engine;
    _engine = null;
    _engineUid = null;
    _serverChain = Future<void>.value();
    SecureAiGateway.billingBlock = false;
    if (engine == null) {
      _updateBillingState();
      return;
    }
    try {
      await engine.end().timeout(const Duration(seconds: 3));
    } catch (e) {
      _addBillingLog('[BILLING-SERVER] sign-out end skipped: $e');
    }
    try {
      await engine.detachAndForget();
    } catch (_) {}
    _setNotifier(aiBlocked, false, '[BILLING] ai blocked=false');
    _setNotifier(balanceGraceActive, false, '[BILLING] grace=off');
    _updateBillingState();
  }

  /// 방을 나갈 때(퇴장) 부른다. 서버 방식이면 세션을 끝내 미사용 예약을 돌려받고,
  /// 아니면 지금처럼 정지한다. 호출을 못 보내도 서버가 임대 만료로 정리한다.
  Future<void> endSession() async {
    _freePracticeRestorePending = false;
    _freePracticeWasRunning = false;
    if (!_serverModeActive) {
      pause();
      return;
    }
    _serverModeActive = false;
    _paused = true;
    _updateBillingState();
    final engine = _engine;
    if (engine == null) return;
    try {
      await _serverOp(() => engine.end());
    } catch (e) {
      _addBillingLog('[BILLING-SERVER] end error: $e');
    }
  }

  void start() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  /// 과금 배율 설정. 변경 시 로그 자동 기록.
  void setRate(BillingRate rate) {
    _rate = rate;
    _addBillingLog('[BILLING] rate=${rate.name}');
    // 서버 방식은 배율을 보내지 않고 음성 등급만 알린다(배율은 서버가 정한다).
    _serverTier = (rate == BillingRate.basic || rate == BillingRate.interpBasic)
        ? 'basic'
        : 'premium';
    final engine = _engine;
    if (_serverModeActive &&
        engine != null &&
        engine.isRunning &&
        engine.tier != _serverTier) {
      final tier = _serverTier;
      _serverFire(() => engine.changeTier(tier));
    }
    _updateBillingState();
  }

  /// 현재 모드 로그 기록 + 세션 시작 상태 캡처
  /// 반드시 setRate() 이후에 호출해야 rate가 정확히 기록됨
  ///
  /// [startNewConversation]은 10분 시계를 처음으로 되돌릴지다. 방에 새로 들어올
  /// 때만 true다. **idle 복귀에서도 이 함수가 불리므로**(대화방 두 곳이 그렇다)
  /// 거기서는 반드시 false를 넘겨야 한다 — 60초 쉬었다 돌아올 때마다 10분이
  /// 되감기면 롤오버가 영영 오지 않는다.
  void logMode(String mode, {bool startNewConversation = true}) {
    if (freePracticeActive) return;
    if (startNewConversation || mode != _sessionMode) {
      _freePracticeRestorePending = false;
    }
    AppLogLedger.instance.onSessionStart(mode);
    final serverMode = serverBillingModeFor(mode);
    if (serverMode != null && _shouldUseServer()) {
      _enterServerMode(mode, serverMode, startNewConversation);
      return;
    }
    _leaveServerMode(); // 서버 방식이던 방에서 옛 방식 모드(예: Duo)로 넘어왔다
    _sessionMode = mode;
    _sessionRateValue = _rate.multiplier;
    _openSegment(startNewConversation ? 'mode_enter' : 'idle_resume');
    if (startNewConversation) resetConversationSession();
    _addBillingLog(
        '[BILLING] mode=$mode (session start before=$_sessionBeforeSeconds rate=$_sessionRateValue newConv=$startNewConversation)');
  }

  // ── 과금 구간 단일 진입/종료 경로 ─────────────────────────────────────────
  // 불변식 두 개로 중복 정산과 누락을 동시에 막는다.
  //   ① usage_logs에 쓰는 곳은 [_closeSegment] 하나뿐이다.
  //   ② 기준선([_sessionBeforeSeconds])은 저장이 성공한 뒤에만 앞으로 간다.
  //
  // ②가 없으면 이렇게 샌다 — 기준선을 먼저 옮기면 secondsUsed가 0이 되어
  // saveUsageLog가 조용히 반환하고(구간 증발), 저장 실패인데 기준선만 옮기면
  // 재시도해도 지나간 구간을 계산할 수 없다(이력 손실).
  bool _segmentClosing = false;

  /// 새 과금 구간을 연다. **구간을 닫는 중이면 기준선을 덮어쓰지 않는다.**
  ///
  /// 닫기([_closeSegment])는 서버 보고(flush)를 기다리는 동안 이전 구간의 기준선이
  /// 필요하다. 그 사이 정지 직후 재개(무반응 복귀·앱 복귀)가 이 함수를 부르면 기준선이
  /// 현재 잔액으로 덮여 직전 구간이 "차감 0"으로 판정되어 사용 기록이 사라졌다.
  /// 닫는 중의 요청은 그 시각의 잔액·시각과 함께 보류했다가, 닫기가 끝나면 그 기준으로
  /// 연다(그 사이의 초가 어느 구간에도 안 들어가는 일이 없다).
  void _openSegment(String reason) {
    if (_segmentClosing) {
      _deferredOpen = _DeferredOpen(
        reason: reason,
        before: FFAppState().remainingTime,
        at: DateTime.now(),
      );
      _addBillingLog(
          '[BILLING-SEG] open deferred reason=$reason (previous segment is closing)');
      return;
    }
    _beginSegment(
      reason,
      before: FFAppState().remainingTime,
      startedAt: DateTime.now(),
    );
  }

  void _beginSegment(
    String reason, {
    required int before,
    required DateTime startedAt,
  }) {
    _sessionBeforeSeconds = before;
    _sessionStartTime = startedAt;
    _usageLogRequestId =
        'segment_${startedAt.microsecondsSinceEpoch}_${++_usageLogSequence}';
    _usageLogSaved = false;
    _addBillingLog(
        '[BILLING-SEG] open reason=$reason before=$_sessionBeforeSeconds');
  }

  /// 닫을 구간의 값을 **닫기 시작 시점에** 복사한다. 이후 await 사이에 새 구간이 열리거나
  /// 모드·방 id가 바뀌어도 이 구간의 기록은 이 값으로 나간다.
  _ClosingSegment? _captureClosingSegment() {
    if (_usageLogSaved) return null;
    final started = _sessionStartTime;
    if (_sessionMode.isEmpty || started == null) return null;
    return _ClosingSegment(
      before: _sessionBeforeSeconds,
      after: FFAppState().remainingTime,
      startedAt: started,
      requestId: _usageLogRequestId,
      mode: _sessionMode,
      rate: _sessionRateValue,
      roomId: _roomIdForUsage ?? '',
      sessionDocId: _sessionDocIdForUsage ?? '',
    );
  }

  /// 과금 구간 하나를 닫는다. usage_logs에 쓰는 유일한 경로.
  ///
  /// [reopen]이 true면 과금을 멈추지 않고 구간만 교체한다(10분 롤오버).
  /// 반환값이 false면 정산이 실패한 것이다 — 호출부는 History를 교체하면 안 된다.
  Future<bool> _closeSegment(String reason, {required bool reopen}) async {
    if (_segmentClosing) {
      _addBillingLog('[BILLING-SEG] close skipped reason=$reason busy=true');
      return false;
    }
    _segmentClosing = true;
    _deferredOpen = null;
    final closing = _captureClosingSegment(); // await 전에, 동기로
    bool persisted;
    try {
      await flushNow();
      persisted = await _persistSegment(closing);
      _lastCloseFailed = !persisted;
      _addBillingLog(
          '[BILLING-SEG] close reason=$reason persisted=$persisted reopen=$reopen');
    } finally {
      _segmentClosing = false;
    }
    final deferred = _deferredOpen;
    _deferredOpen = null;
    if (!persisted) {
      // 저장에 실패했다: 기준선을 그대로 붙잡아 둔다(다음 닫기가 이 구간까지 합쳐
      // 같은 요청 id로 다시 시도한다). 닫는 중에 보류된 새 구간 요청도 여기에 합쳐진다.
      return false;
    }
    if (deferred != null) {
      _beginSegment(deferred.reason,
          before: deferred.before, startedAt: deferred.at);
    } else if (reopen) {
      _openSegment(reason);
    }
    return true;
  }

  /// 이 구간을 usage_logs에 남긴다.
  ///
  /// 반환값은 "기준선을 앞으로 옮겨도 안전한가"다. 저장할 것이 애초에 없던
  /// 경우(차감 0, 비로그인, 이미 저장됨)도 true다 — 잃을 것이 없다. 저장을
  /// 시도했다가 실패한 경우에만 false를 돌려 기준선을 붙잡아 둔다.
  Future<bool> _persistSegment(_ClosingSegment? closing) async {
    if (closing == null) return true;

    if (_currentUid() == null) {
      _addBillingLog('[USAGE_LOG] skip: no user');
      return true;
    }

    final afterSeconds = closing.after;
    final beforeSeconds = closing.before;
    final secondsUsed = beforeSeconds - afterSeconds;

    if (secondsUsed <= 0 || beforeSeconds <= afterSeconds) {
      _addBillingLog(
          '[USAGE_LOG] skip: no deduction before=$beforeSeconds after=$afterSeconds');
      return true;
    }

    final actualSeconds =
        DateTime.now().difference(closing.startedAt).inSeconds;

    // 중복 저장 방지: 이 플래그는 await 이전에 true로 설정
    _usageLogSaved = true;

    try {
      // [B-BILLING] Remove direct client write; server callable owns the log.
      await _callLogUsageSession(
        secondsUsed: secondsUsed,
        actualSeconds: actualSeconds,
        closing: closing,
      );
      _addBillingLog(
          '[USAGE_LOG] saved mode=${closing.mode} seconds_used=${secondsUsed}s actual=${actualSeconds}s before=$beforeSeconds after=$afterSeconds');
      return true;
    } catch (e) {
      // 저장 실패 시 플래그 초기화 → 다음 호출에서 재시도 가능.
      // 기준선은 옮기지 않는다(false 반환) — 옮기면 이 구간이 영영 사라진다.
      _usageLogSaved = false;
      _addBillingLog('[USAGE_LOG] error: $e');
      debugPrint('[BillingTicker] saveUsageLog failed: $e');
      return false;
    }
  }

  /// 10분 시계를 처음으로 되돌린다. 방 진입과 롤오버 성공에서만 부른다.
  void resetConversationSession() {
    _sessionElapsedSeconds = 0;
    _lastRolloverAttemptAt = null;
    if (sessionRemainingNotifier.value != kSessionSeconds) {
      sessionRemainingNotifier.value = kSessionSeconds;
    }
    if (sessionRolloverDue.value) sessionRolloverDue.value = false;
  }

  /// 10분 경계에서 모드가 부른다. 과금을 멈추지 않고 구간만 교체한다.
  ///
  /// false면 정산이 실패했거나 재시도 대기 중이다. 그때 호출부는 History를
  /// 새로 만들면 안 된다 — 직전 10분 이력이 새 방 id로 붙어 버린다.
  Future<bool> rollSegment() async {
    if (_serverModeActive) {
      final last = _lastRolloverAttemptAt;
      if (last != null &&
          DateTime.now().difference(last) < _kRolloverRetryCooldown) {
        return false;
      }
      _lastRolloverAttemptAt = DateTime.now();
      final ok = await _serverOp(
        () async => await (_engine?.rollSegment() ?? Future<bool>.value(true)),
      );
      if (ok) resetConversationSession();
      return ok;
    }
    final lastAttempt = _lastRolloverAttemptAt;
    if (lastAttempt != null &&
        DateTime.now().difference(lastAttempt) < _kRolloverRetryCooldown) {
      return false;
    }
    _lastRolloverAttemptAt = DateTime.now();
    final ok = await _closeSegment('rollover_30m', reopen: true);
    if (ok) resetConversationSession();
    return ok;
  }
  // ─────────────────────────────────────────────────────────────────────────

  void pause() {
    if (_paused) return; // 이중 호출 방지
    print('[BILLING-DIAG] pause() server=$_serverModeActive caller=' +
        StackTrace.current
            .toString()
            .split(String.fromCharCode(10))
            .skip(1)
            .take(4)
            .join(' | '));
    if (_serverModeActive) {
      _pauseServerMode();
      return;
    }
    _cancelLifecyclePause('manual_pause');
    _recoverableLifecyclePause = false;
    _paused = true;
    _addBillingLog('[BILLING] pause');
    _updateBillingState();
    // void 함수라 await할 수 없다. 종료 경로는 하나로 묶여 있으므로 순서
    // (flush → 저장 → 기준선)는 _closeSegment 안에서 지켜진다.
    unawaited(_closeSegment('pause', reopen: false));
  }

  /// 세션 종료 시 users/{uid}/usage_logs에 사용시간 이력 1회 저장.
  ///
  /// 실제 저장은 [_closeSegment]가 소유한다 — 저장과 기준선 이동이 갈라지면
  /// 중복 정산이나 구간 증발이 생기기 때문이다. 이 이름은 외부 호환용으로만
  /// 남긴다.
  Future<void> saveUsageLog() => _serverModeActive
      ? Future<void>.value()
      : _closeSegment('manual', reopen: false);

  void resume() {
    if (freePracticeActive) return;
    if (_serverModeActive) {
      _resumeServerMode();
      return;
    }
    _cancelLifecyclePause('manual_resume');
    _recoverableLifecyclePause = false;
    _paused = false;
    if (_tickTimer == null) start();
    _addBillingLog('[BILLING] resume');
    _updateBillingState();
  }

  void resumeFromActivity(String reason) {
    if (freePracticeActive || !appInForeground.value) return;
    if (_restoreFreePracticeIfReady()) return;
    final hadPendingLifecyclePause = _lifecyclePauseTimer?.isActive == true;
    _cancelLifecyclePause(reason);

    if (!_canResumeFromActivity ||
        (_paused && !_recoverableLifecyclePause && !hadPendingLifecyclePause)) {
      _addBillingLog('[BILLING-RECOVER-SKIP] reason=$reason');
      return;
    }

    if (!_paused) {
      if (hadPendingLifecyclePause) {
        _addBillingLog('[BILLING-RECOVER] reason=$reason');
      }
      return;
    }

    // 과금 구간만 새로 연다. 10분 시계는 건드리지 않는다 — idle로 잠깐 멈춘
    // 것이 10분 세션을 되감으면 안 된다.
    if (!_serverModeActive) _openSegment(reason);
    _addBillingLog('[BILLING-RECOVER] reason=$reason');
    resume();
  }

  bool get _canResumeFromActivity =>
      _sessionMode.isNotEmpty &&
      _sessionStartTime != null &&
      FFAppState().hasConfirmedPositiveTime;

  void _pauseFromLifecycle() {
    if (_paused) return;
    _recoverableLifecyclePause = true;
    _paused = true;
    _addBillingLog('[BILLING] pause');
    _updateBillingState();
    if (_serverModeActive) {
      _serverFire(() async => _engine?.pause());
      return;
    }
    unawaited(_closeSegment('lifecycle', reopen: false));
  }

  void _cancelLifecyclePause(String reason) {
    if (_lifecyclePauseTimer?.isActive == true) {
      _lifecyclePauseTimer?.cancel();
      _addBillingLog('[BILLING] lifecycle pause canceled by $reason');
    }
    _lifecyclePauseTimer = null;
    _wasRunningBeforeBackground = false;
  }

  void _onTick() {
    if (_serverModeActive) {
      _onServerTick();
      return;
    }
    // 잔여시간 로딩 완료·소진은 pause/resume과 무관하게 일어나므로 매 초
    // 다시 판정한다. 아래 차감 조건과 같은 식이라 표시등이 어긋날 수 없다.
    _updateBillingState();
    if (!_isActuallyBilling) return;

    _fractionalDebt += _rate.multiplier;
    final whole = _fractionalDebt.floor();
    if (whole >= 1) {
      final before = FFAppState().remainingTime;
      _fractionalDebt -= whole;
      final next = (before - whole).clamp(0, 1 << 31);
      FFAppState().remainingTime = next;
      _unflushedDeducted += whole;
      remainingSecondsNotifier.value = next;
      _addBillingLog('[BILLING] tick before=$before after=$next');
      _addHistory({
        'time': DateTime.now().toIso8601String().substring(11, 19),
        'rate': _rate.name,
        'deducted': whole,
        'remaining': next,
      });
      // 10분 시계는 실제로 차감된 초만 센다. 벽시계로 재면 idle·백그라운드로
      // 멈춘 시간까지 흘러가서 "10분 과금분"과 세션이 어긋난다.
      _advanceConversationSession(whole);
    }

    if (DateTime.now().difference(_lastFlushAt).inSeconds >= 60) {
      flushNow();
    }
  }

  void _advanceConversationSession(int seconds) {
    if (seconds <= 0) return;
    _sessionElapsedSeconds += seconds;
    final remaining =
        (kSessionSeconds - _sessionElapsedSeconds).clamp(0, kSessionSeconds);
    if (sessionRemainingNotifier.value != remaining) {
      sessionRemainingNotifier.value = remaining;
    }
    if (remaining <= 0 && !sessionRolloverDue.value) {
      sessionRolloverDue.value = true;
      _addBillingLog(
          '[BILLING-SEG] rollover_due elapsed=$_sessionElapsedSeconds');
    }
  }

  /// 응답을 못 받은 차감 묶음. 서버는 이미 깎았을 수 있으므로 **같은 초,
  /// 같은 request_id**로만 다시 보낸다. 새로 쌓인 초와 합치면 id가 달라져
  /// 서버가 중복을 알아보지 못하고 두 번 깎는다.
  int _pendingFlushSeconds = 0;
  String _pendingFlushRequestId = '';
  int _flushSequence = 0;
  Future<void>? _flushInFlight;

  Future<void> flushNow() {
    // 서버 방식은 앱이 차감을 보고하지 않는다(보고할 미전송 초가 없다).
    if (_serverModeActive) return Future<void>.value();
    final running = _flushInFlight;
    if (running != null) return running;
    final future = _flushPendingThenNew();
    _flushInFlight = future;
    return future.whenComplete(() {
      if (identical(_flushInFlight, future)) _flushInFlight = null;
    });
  }

  Future<void> _flushPendingThenNew() async {
    // 밀린 묶음을 재전송하는 경우에만 그 사이 쌓인 초를 한 번 더 보낸다.
    // 매번 이어 보내면 요청 1초 동안 틱이 1초 쌓여 매 초 서버를 부른다
    // (실기기 2026-10-13: firestore save success가 1초마다 찍힘).
    final retryingBacklog = _pendingFlushSeconds > 0;
    if (_pendingFlushSeconds <= 0) {
      if (_unflushedDeducted <= 0) return;
      // 서버는 한 번에 600초까지만 받는다. 오래 실패해 밀린 초는 나눠 보낸다.
      final batch = _unflushedDeducted.clamp(1, _kMaxDeductSecondsPerCall);
      _pendingFlushSeconds = batch;
      _unflushedDeducted -= batch;
      _pendingFlushRequestId =
          'flush_${DateTime.now().microsecondsSinceEpoch}_${++_flushSequence}';
    }
    _lastFlushAt = DateTime.now();
    try {
      await _callDeductTime(_pendingFlushSeconds, _pendingFlushRequestId);
      _pendingFlushSeconds = 0;
      _pendingFlushRequestId = '';
    } catch (e) {
      _addBillingLog('[BILLING] firestore save error: $e '
          'pending=${_pendingFlushSeconds}s id=$_pendingFlushRequestId');
      debugPrint('[BillingTicker] flush failed: $e');
      _lastFlushResult =
          'FAIL: $e @ ${DateTime.now().toIso8601String().substring(11, 19)}';
      return;
    }
    // 밀린 묶음이 정리됐으면 그 사이 쌓인 초도 한 번만 이어서 보낸다.
    if (retryingBacklog && _unflushedDeducted > 0) {
      await _flushPendingThenNew();
    }
  }

  Future<void> disposeTicker() async {
    _lifecyclePauseTimer?.cancel();
    _lifecyclePauseTimer = null;
    _tickTimer?.cancel();
    _tickTimer = null;
    // 타이머를 끄면 차감도 멈춘다. 표시등을 같이 끄지 않으면 초록불만
    // 남는다. 지금은 호출하는 곳이 없지만 나중에 쓸 때 걸리지 않게 막아둔다.
    _paused = true;
    _updateBillingState();
    await flushNow();
  }

  void _addHistory(Map<String, dynamic> entry) {
    _history.insert(0, entry);
    if (_history.length > _kMaxHistory) {
      _history.removeRange(_kMaxHistory, _history.length);
    }
  }

  Future<void> _callDeductTime(int seconds, String requestId) async {
    final deductSender = debugDeductSender;
    if (deductSender != null) {
      await deductSender(seconds, requestId);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final idToken = await user.getIdToken();
    final projectId = FirebaseFirestore.instance.app.options.projectId;

    final response = await http
        .post(
          Uri.parse(
              'https://$_kBillingRegion-$projectId.cloudfunctions.net/deductRemainingTime'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'data': {'seconds': seconds, 'request_id': requestId}
          }),
        )
        .timeout(const Duration(seconds: 10));

    final updated = parseDeductRemainingTimeResponse(response);
    FFAppState().remainingTime = updated;
    remainingSecondsNotifier.value = updated;
    _addBillingLog('[BILLING] firestore save success');
    _lastFlushResult =
        'OK (-${seconds}s) @ ${DateTime.now().toIso8601String().substring(11, 19)}';
  }

  /// [B-BILLING] Calls the server-owned usage_logs writer.
  /// created_at/after_seconds/before_seconds are derived on the server.
  /// room_id/session_id are supplied when the current mode has resolved them.
  Future<void> _callLogUsageSession({
    required int secondsUsed,
    required int actualSeconds,
    required _ClosingSegment closing,
  }) async {
    // 요청 본문은 await **전에** 만든다 — 토큰을 기다리는 사이 새 구간이 열려도
    // 이 구간의 요청 id·모드·방 id가 그대로 나간다.
    final data = <String, dynamic>{
      'mode': closing.mode,
      'rate': closing.rate,
      'seconds_used': secondsUsed,
      'actual_seconds': actualSeconds,
      'room_id': closing.roomId,
      'session_id': closing.sessionDocId,
      // Stable for every retry of this billing segment. The server
      // hashes it with uid and uses that as the Firestore document id.
      'request_id': closing.requestId,
    };
    final sender = debugUsageLogSender;
    if (sender != null) {
      await sender(data);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final idToken = await user.getIdToken();
    final projectId = FirebaseFirestore.instance.app.options.projectId;

    final response = await http
        .post(
          Uri.parse(
              'https://$_kBillingRegion-$projectId.cloudfunctions.net/logUsageSession'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
          'logUsageSession HTTP ${response.statusCode}: ${response.body}');
    }
  }
}

// =============================================================================
// 과금 화면 진입 관문
// =============================================================================

/// 과금 화면 문턱에서 잔여시간을 확인한다. 통과하면 true.
///
/// 막을 때는 스토어로 보내고 false를 돌려주므로, 호출부는 `if
/// (!guardBillingEntry(context)) return;` 한 줄이면 된다.
///
/// 과금이 시작되는 지점마다 이 함수를 통과하게 한다 — 예전에는 로비 ENTER와
/// 공부방 ENTER 두 곳에만 검사가 있어서, 공부방 목록의 스텔스룸 아이콘·대화
/// 상세·Keepers로 들어가면 잔여 0인 회원이 그대로 통과했다. 들어간 뒤엔 차감이
/// 안 되니 결과는 무료 이용이었다.
bool guardBillingEntry(BuildContext context) {
  if (BillingTicker.instance.freePracticeActive) return false;
  if (!BillingTicker.instance.isBillingBlocked) return true;
  context.pushNamed('Store');
  return false;
}

/// 이 화면 위에 떠 있는 다이얼로그·바텀시트를 걷어낸다.
///
/// 소진으로 화면을 닫을 때 이걸 빼먹으면, 스토어가 시트 위에 얹히고 방은 그
/// 아래에 살아남는다(Keepers 튜터링 시트·공부방 다이얼로그가 실제로 그렇다).
/// 화면만 바뀌고 마이크와 요청은 계속 도는 상태가 된다.
///
/// 라우터가 이미 버린 화면(교체·이동 직후, 다음 프레임 전)은 건드리지 않는다.
/// 그걸 닫으면 GoRouter가 자기 목록에서 못 찾아 RangeError가 난다(1.0.271 실측).
void dismissRoutesAbove(BuildContext context) {
  final self = ModalRoute.of(context);
  // 이 화면 자체가 이미 나가는 중이면 `popUntil`이 멈출 곳이 없어 전부 닫는다.
  if (self == null || !self.isActive) return;
  final router = GoRouter.maybeOf(context);
  Navigator.of(context).popUntil((route) {
    if (route == self) return true;
    final page = route.settings;
    // 다이얼로그·바텀시트·Navigator.push 화면은 라우터와 무관하게 닫는다.
    if (page is! Page || router == null) return false;
    final matches = router.routerDelegate.currentConfiguration.matches;
    return matches.length <= 1 || !matches.any((m) => m.pageKey == page.key);
  });
}

/// 잔여시간이 없어 막혔다는 안내.
///
/// [offerStore]는 그 자리에서 막기만 할 때(공부방 목록의 Keepers 탭) 켠다 —
/// 무료 화면에 있던 사람을 갑자기 스토어로 밀어내지 않고 버튼만 준다. 이미
/// 스토어로 보내는 길목에서는 꺼서 같은 버튼이 두 번 나오지 않게 한다.
void showBillingBlockedNotice(
  BuildContext context, {
  String? message,
  bool offerStore = true,
}) {
  final copy = OriginSurfaceCopy.forSystemLocale();
  final effectiveMessage = message ?? copy['remainingTimeExhausted'];
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: const Color(0xFF1C1C1E),
      content:
          Text(effectiveMessage, style: const TextStyle(color: Colors.white)),
      action: offerStore
          ? SnackBarAction(
              label: copy['charge'],
              textColor: const Color(0xFF60A5FA),
              onPressed: () => context.pushNamed('Store'),
            )
          : null,
    ),
  );
}

// =============================================================================
// BillingDotPainter (과금 상태 인디케이터 아이콘)
// =============================================================================
// state 0: paused - hollow green outline
// state 1: billing active - solid green
// state 2: billing active - solid green

class BillingDotPainter extends CustomPainter {
  final int state;

  /// 10분 세션 종료 임박(10초 이하). 차감 중인 점만 주황으로 바꾼다.
  ///
  /// 기본값이 false라 이 값을 넘기지 않는 화면(히스토리·목록·스토어·스텔스룸)은
  /// 그대로다. 10분 세션이 없는 화면에 주황이 새면 안 되므로 billingState에
  /// 값을 더하는 대신 이 플래그로 받는다.
  final bool warning;

  const BillingDotPainter(this.state, {this.warning = false});

  static const _green = Color(0xFF34D399);
  static const _amber = Color(0xFFF59E0B);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;

    switch (state) {
      case 1:
      case 2:
        canvas.drawCircle(c, r, Paint()..color = warning ? _amber : _green);
        break;
      default:
        canvas.drawCircle(
          c,
          r * 0.85,
          Paint()
            ..color = _green
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.3,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(BillingDotPainter oldDelegate) =>
      oldDelegate.state != state || oldDelegate.warning != warning;
}

// =============================================================================
// 10분 세션 표시 (대화방 전용)
// =============================================================================
// 기존 HH:MM은 전체 보유시간이라 의미가 다르다. 그 자리를 덮지 않고 옆에 붙는다.
// 10분 세션이 없는 화면(히스토리·목록·스토어·스텔스룸)은 이 위젯을 쓰지 않으므로
// 아무 영향이 없다.

/// 마지막 10초 동안 주황으로 깜박이는 과금 점.
///
/// 점멸은 AnimationController 없이 [BillingTicker.sessionRemainingNotifier]가
/// 매초 바뀌는 것에 얹는다 — 1초 주기로 흐려졌다 진해진다. 컨트롤러를 두면
/// dispose 경로가 하나 늘고 방을 빠르게 드나들 때 새는 자리가 된다.
class BillingSessionDot extends StatelessWidget {
  const BillingSessionDot({
    super.key,
    this.size = 14,
    this.onTapWhenPaused,
    this.warnAtSeconds = 10,
  });

  final double size;
  final VoidCallback? onTapWhenPaused;
  final int warnAtSeconds;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: BillingTicker.instance.billingState,
      builder: (_, state, __) => ValueListenableBuilder<int>(
        valueListenable: BillingTicker.instance.sessionRemainingNotifier,
        builder: (_, remaining, __) {
          final warning = state != 0 && remaining <= warnAtSeconds;
          final dot = CustomPaint(
            size: Size(size, size),
            painter: BillingDotPainter(state, warning: warning),
          );
          return GestureDetector(
            onTap: state == 0 ? onTapWhenPaused : null,
            child: warning
                ? Opacity(opacity: remaining.isEven ? 1.0 : 0.35, child: dot)
                : dot,
          );
        },
      ),
    );
  }
}

/// 과금 배지의 시간 칸 하나. 새 요소를 옆에 붙이지 않고 이 칸을 나눠 쓴다 —
/// 상단 바가 좁아 배지를 하나 더 달면 큰 글꼴에서 바로 넘친다.
///
/// 평소에는 전체 보유시간(HH:MM). 10분 세션이 30초 남으면 그 30초 동안만
/// 카운트다운 숫자로 바뀌고, 새 세션이 시작되면 곧바로 보유시간으로 돌아온다.
/// 보유시간의 의미는 그대로다 — 잠깐 자리를 빌려줄 뿐이다.
class BillingTimeLabel extends StatelessWidget {
  const BillingTimeLabel({
    super.key,
    this.style,
    this.countdownAtSeconds = 30,
  });

  final TextStyle? style;
  final int countdownAtSeconds;

  static const TextStyle _defaultStyle =
      TextStyle(color: Colors.white, fontWeight: FontWeight.bold);

  @override
  Widget build(BuildContext context) {
    final base = style ?? _defaultStyle;
    return ValueListenableBuilder<int>(
      valueListenable: BillingTicker.instance.billingState,
      builder: (_, state, __) => ValueListenableBuilder<int>(
        valueListenable: BillingTicker.instance.sessionRemainingNotifier,
        builder: (_, sessionRemaining, __) {
          final counting = state != 0 &&
              sessionRemaining > 0 &&
              sessionRemaining <= countdownAtSeconds;
          if (counting) {
            return Text(
              '$sessionRemaining',
              style: base.copyWith(color: const Color(0xFFF59E0B)),
            );
          }
          return ValueListenableBuilder<int>(
            valueListenable: BillingTicker.instance.remainingSecondsNotifier,
            builder: (_, remaining, __) {
              final int s = remaining.clamp(0, 999999);
              final int h = s ~/ 3600;
              final int m = (s % 3600) ~/ 60;
              return Text(
                '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
                style: base,
              );
            },
          );
        },
      ),
    );
  }
}

/// "대화가 저장되었습니다" — 종료가 아니라 저장이라는 신호.
class SessionSavedNotice extends StatelessWidget {
  const SessionSavedNotice({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 220),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            OriginSurfaceCopy.forSystemLocale()['sessionSaved'],
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// 10분 대화 세션의 마지막 구간에 보여 주는 종료 준비 안내.
///
/// 세션 카운트다운과 같은 notifier를 구독한다. 별도 타이머를 두면 idle·백그라운드
/// 복귀 때 안내 시점이 실제 세션 시계와 어긋날 수 있다.
class SessionEndingSoonNotice extends StatelessWidget {
  const SessionEndingSoonNotice({
    super.key,
    required this.message,
    this.showAtSeconds = 30,
  });

  final String message;
  final int showAtSeconds;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<int>(
        valueListenable: BillingTicker.instance.sessionRemainingNotifier,
        builder: (_, remaining, __) {
          final visible = remaining > 0 && remaining <= showAtSeconds;
          return AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF92400E).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// AppLogLedger (global debug log collector for admin-only inspection)
// =============================================================================
class AppLogLedger {
  static final AppLogLedger instance = AppLogLedger._();
  AppLogLedger._();

  static const int _kMax = 300;
  final List<String> _lines = [];

  void onSessionStart(String mode) {
    _lines.clear();
    add('SYSTEM', '---- session start: $mode ----');
  }

  void add(String tag, String message) {
    final ts = DateTime.now().toIso8601String().substring(11, 23);
    _lines.add('[$ts] [$tag] $message');
    if (_lines.length > _kMax) {
      _lines.removeRange(0, _lines.length - _kMax);
    }
  }

  List<String> get lines => List.unmodifiable(_lines);

  String get joined => _lines.join('\n');

  void clear() => _lines.clear();
}
