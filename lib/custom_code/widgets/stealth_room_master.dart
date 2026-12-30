import '/custom_code/services/duo_board_push_service.dart';
import '/custom_code/services/secure_ai_gateway.dart';
// Automatic FlutterFlow imports
import '/custom_code/services/taste_trial.dart';
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
import 'pronunciation_practice.dart';
import '../services/practice_ui_copy.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'index.dart'; // Imports other custom widgets

import '/custom_code/actions/index.dart';
// Imports custom actions

import 'dart:ui';
import 'dart:async';
import 'package:flutter/services.dart'; // 쇼츠 링크 클립보드
import '/custom_code/services/shorts_scenario_service.dart';
import '/custom_code/services/debug_stt_inject.dart';
import '/custom_code/services/recording_picker.dart';
import 'recording_import_dialog.dart';
import 'dart:convert';
import 'dart:math'; // 서클 분야 순서 셔플
import 'package:shared_preferences/shared_preferences.dart'; // 분야 순회 커서
import 'package:firebase_auth/firebase_auth.dart'; // 회원별 커서 분리
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'usage_sheet.dart';
import 'account_sheet.dart';
import '/custom_code/actions/billing_ticker.dart';
import '/custom_code/services/other_chat_language.dart';
import '/custom_code/services/origin_language_session.dart';
import 'first_utterance_context_judge.dart' show resolveNativeLanguageName;
import '/custom_code/services/deepgram_prewarm_session.dart';
import '/custom_code/services/dialog_brain_model.dart';
import '/custom_code/services/recent_recommendation_history.dart';
import '/custom_code/services/talk_ui_localization.dart';
import '/custom_code/services/free_talk.dart';
import '/custom_code/services/origin_surface_localization.dart';
import '/custom_code/services/guide_ui_localization.dart';
import '/custom_code/services/openai_connection_pool.dart';
import '/custom_code/services/openai_streaming_transcribe_prewarm.dart';
import '/custom_code/services/openai_streaming_transcribe_session.dart';
import '/custom_code/services/duo_board_service.dart';
import '/custom_code/services/ai_board_invite.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'circle_talk_guide.dart';
import 'scenario_talk_guide.dart';
import 'duo_web_match_entry.dart';

class StealthRoomMaster extends StatefulWidget {
  const StealthRoomMaster({
    Key? key,
    this.width,
    this.height,
    this.guestRoomId,
    this.hostRoomId,
    this.hostHistoryPath,
  }) : super(key: key);
  final double? width;
  final double? height;
  final String? guestRoomId;
  final String? hostRoomId;
  final String? hostHistoryPath;

  static void Function()? exitCurrentMode;

  /// 지금 열려 있는 모드의 저장·정리 경로(`_handleAutoSaveAndExit`).
  ///
  /// [exitCurrentMode]는 화면만 메뉴로 되돌린다 — 그것만 부르면 방을 강제로
  /// 닫을 때 히스토리 저장과 빈 방 삭제가 통째로 빠진다. 잔여시간 소진처럼
  /// 바깥에서 방을 닫아야 할 때는 각 모드가 스스로 등록해 둔 이 경로를 쓴다.
  static Future<void> Function()? saveAndExitCurrentMode;
  static Future<void> Function(DuoBoardHostMatch match)? openBoardHostMatch;

  @override
  _StealthRoomMasterState createState() => _StealthRoomMasterState();
}

class _StealthRoomMasterState extends State<StealthRoomMaster>
    with WidgetsBindingObserver {
  // ============================================================================
  // 📦 [1. 상태 변수 및 모드 제어 (STATE & MODE CONTROL)]
  // 현재 선택된 모드(Duo, Clone, Roleplay, Expand)를 기억하고 전환하는 역할
  // ============================================================================
  // 0: 메뉴 화면, 1: Duo, 2: Circle Talk, 3: Roleplay, 4: Expand
  int? _currentMode;
  late final VoidCallback _exitCurrentModeHandler;
  bool _circleSetupOpen = false;
  bool _isRecommendingCircle = false;
  int _circleRecommendationRetries = 0;
  String? _selectedCircleDescription;
  final TextEditingController _circleController = TextEditingController();

  // 🎬 Scenario Talk 설정 — 써클톡과 같은 앞 페이지 구조.
  //   예전에는 방 안에 초록 박스로 상황을 띄웠는데, 들어가기 전에 정하고
  //   확인하는 편이 자연스러워 앞 페이지로 뺐다.
  bool _scenarioSetupOpen = false;
  bool _isRecommendingScenario = false;
  final TextEditingController _situationController = TextEditingController();
  final TextEditingController _aiRoleController = TextEditingController();
  final TextEditingController _userRoleController = TextEditingController();

  // 🎞️ 쇼츠 링크 — 모드 선택 화면 맨 위 아이콘에서 팝업으로 연다(11-07).
  //   예전에는 시나리오톡 설정 안에 있었다.
  final TextEditingController _shortsUrlController = TextEditingController();

  /// 설정 화면과 추천 결과는 로비 Chat Lang 하나만 따른다.
  String get _chatLanguage => FFAppState().chatLang.trim().isEmpty
      ? 'English'
      : FFAppState().chatLang.trim();
  TalkUiCopy get _setupCopy => TalkUiCopy.forSystemLocale();
  OriginSurfaceCopy get _surfaceCopy => OriginSurfaceCopy.forSystemLocale();

  final AudioRecorder _circleAudioRecorder = AudioRecorder();
  late Future<void> _circleAudioReady;
  DateTime? _circleMicInputAt;
  AiBoardSession? _aiBoardSession;
  // 🎤 [ENTRY-GATE] Circle Talk은 서클 선택 후 입장하고, 준비가 끝나는 즉시
  //   유저 음성 청취와 AI 첫 마디를 시작한다.
  // 초대 링크에서 소비한 roomId (1회용 — build에서 Duo 생성자에 전달)
  String? _pendingDuoRoomId;
  String? _boardHostRoomId;
  String? _boardHostHistoryPath;
  bool _openingBoardMatch = false;
  Timer? _debugRoomInject; // 🧪 디버그 전용(릴리스는 null)

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _debugRoomInject = startDebugStudyRoomInject(
      originLanguage: () => _chatLanguage,
      targetLanguage: () {
        final t = FFAppState().targetLang.trim();
        return t.isEmpty ? 'English' : t;
      },
    );
    _exitCurrentModeHandler = () {
      if (!mounted) return;
      setState(() {
        _pendingDuoRoomId = null;
        _boardHostRoomId = null;
        _boardHostHistoryPath = null;
        _currentMode = null;
        _pendingDuoRoomId = null;
        _boardHostRoomId = null;
        _boardHostHistoryPath = null;
        _circleSetupOpen = false;
        _scenarioSetupOpen = false;
        _selectedCircleDescription = null;
        _aiBoardSession = null;
      });
      unawaited(_refreshCirclePrewarmAfterExit());
    };
    StealthRoomMaster.exitCurrentMode = _exitCurrentModeHandler;
    StealthRoomMaster.openBoardHostMatch = _openBoardHostMatch;
    AppsFlyerManager.duoInviteSignal.addListener(_onDuoInviteSignal);
    BillingTicker.instance.balanceExhausted.addListener(_onBalanceExhausted);
    BillingTicker.instance.serverSessionTerminated
        .addListener(_onServerSessionTerminated);
    final aiInvite = AiBoardLaunch.take();
    _circleAudioReady = aiInvite == null ? _prepareCircleAudioInput() : Future<void>.value();
    if (aiInvite == null) unawaited(_prepareFirstUserResponse());
    if (aiInvite != null && !aiInvite.expired &&
        (widget.guestRoomId ?? '').isEmpty &&
        !DuoGuestHostLaunch.pending &&
        (widget.hostRoomId ?? '').isEmpty &&
        !(FFAppState().isGuestSession && FFAppState().duoRoomId.isNotEmpty)) {
      _aiBoardSession = aiInvite;
      _currentMode = 1;
    } else if (aiInvite != null) {
      unawaited(AiBoardInvites.finish(aiInvite));
    }
    _pendingDuoRoomId = widget.guestRoomId;
    _boardHostRoomId = widget.hostRoomId;
    _boardHostHistoryPath = widget.hostHistoryPath;
    if ((_pendingDuoRoomId ?? '').isNotEmpty) {
      _currentMode = 1;
    }

    // Duo 초대 링크 자동 진입 처리
    // FFAppState 초대 상태는 여기서 지우지 않음 — _joinAsGuest 성공 후에만 삭제
    if (FFAppState().isGuestSession && FFAppState().duoRoomId.isNotEmpty) {
      final String consumedRoomId = FFAppState().duoRoomId;
      debugPrint('[StealthRoom] Duo invite detected — roomId: $consumedRoomId');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _pendingDuoRoomId = consumedRoomId;
            _currentMode = 1;
          });
        }
      });
    }

    // 비회원 초대(Intro 게시판): 메뉴를 거치지 않고 Duo 호스트로 바로 연다.
    // 표는 Duo 방이 읽고 지운다.
    if ((widget.hostRoomId ?? '').isNotEmpty || DuoGuestHostLaunch.pending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _currentMode = 1);
      });
    }
  }

  Future<void> _refreshCirclePrewarmAfterExit() async {
    // 이전 Anyone의 recorder/소켓 정리가 끝난 뒤 다음 입장을 다시 준비한다.
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted || _currentMode != null) return;
    _circleAudioReady = _prepareCircleAudioInput();
    unawaited(_prepareFirstUserResponse());
  }

  Future<void> _openBoardHostMatch(DuoBoardHostMatch match) async {
    if (!mounted || _openingBoardMatch) return;
    _openingBoardMatch = true;
    try {
      // The board post belongs to the Duo room that is already open. Closing
      // that room before accepting would invalidate the match we just made.
      if (_currentMode == 1 && _aiBoardSession == null &&
          (!match.privateInvite || DuoBoardPushService.activePrivateRoomId == match.roomId)) {
        dismissRoutesAbove(context);
        return;
      }
      if (_currentMode != null) {
        final saveAndExit = StealthRoomMaster.saveAndExitCurrentMode;
        if (saveAndExit != null) await saveAndExit();
      }
      if (!mounted) return;
      dismissRoutesAbove(context);
      setState(() {
        _pendingDuoRoomId = null;
        _boardHostRoomId = match.roomId;
        _boardHostHistoryPath = match.historyPath;
        _circleSetupOpen = false;
        _scenarioSetupOpen = false;
        _currentMode = 1;
      });
    } finally {
      _openingBoardMatch = false;
    }
  }

  /// StealthRoom 메뉴를 보는 동안 첫 유저 번역/TTS용 OpenAI 연결을 준비한다.
  /// UI나 모드 진입을 막지 않으며, 준비 실패 시 각 모드의 기존 요청이 동작한다.
  Future<void> _prepareFirstUserResponse() async {
    String openAiKey = '';
    String deepgramKey = '';
    try {
      openAiKey = await SecureAiGateway.gatewayToken();
      deepgramKey = await SecureAiGateway.deepgramToken();
    } catch (error) {
      debugPrint('[ROOM-PREWARM] secure session unavailable: ${error.runtimeType}');
    }

    // 🔥 [STT-PREWARM] 켜진 엔진 **하나만** 예열한다. 둘 다 열면 소켓도 비용도
    //   이중이 된다 (Circle Talk의 전사 경로는 한 턴에 하나뿐이다).
    final nativeLanguage =
        FFAppState().chatLang.isNotEmpty ? FFAppState().chatLang : 'English';
    if (kFreeTalkUseStreamingStt) {
      if (openAiKey.isNotEmpty) {
        unawaited(
          OpenAiStreamingTranscribePrewarm.instance.prepare(
            apiKey: openAiKey,
            // 방의 `_nativeLangCode()`와 같은 값으로 예열한다. Free Talk 방은 말하는
            // 언어가 달라 이 소켓을 버리고 새로 연다.
            languageCode: isOtherChatLanguageSelected
                ? ''
                : deepgramLanguageCode(
                    resolveNativeLanguageName(nativeLanguage)),
            onLog: (tag, msg) => debugPrint('$tag $msg'),
          ),
        );
      }
    } else if (deepgramKey.isNotEmpty) {
      unawaited(
        DeepgramPrewarmSession.instance.prepare(
          apiKey: deepgramKey,
          languageCode: deepgramLanguageCode(nativeLanguage),
          onLog: debugPrint,
        ),
      );
    }
    if (openAiKey.isNotEmpty) {
      await OpenAiConnectionPool.instance.warmUp(openAiKey, onLog: debugPrint);
    }
  }

  /// 메뉴 진입 시 권한 요청과 record 플러그인 채널 초기화를 끝낸다.
  Future<void> _prepareCircleAudioInput() async {
    final stopwatch = Stopwatch()..start();
    try {
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        debugPrint('[ANY-INPUT-PREWARM] permission_denied');
        return;
      }
      await _circleAudioRecorder.hasPermission();
      await _circleAudioRecorder.isRecording();
      debugPrint(
        '[ANY-INPUT-PREWARM] ready elapsedMs=${stopwatch.elapsedMilliseconds}',
      );
    } catch (error) {
      debugPrint(
        '[ANY-INPUT-PREWARM] failed reason=${error.runtimeType} elapsedMs=${stopwatch.elapsedMilliseconds}',
      );
    } finally {
      stopwatch.stop();
    }
  }

  /// 저장이 몇 초 걸리는 사이에 신호가 또 와서 두 번 나가는 것을 막는다.
  bool _handlingExhaustion = false;

  /// 방 안에서 잔여시간이 0이 됐을 때 — 네 모드 전부 여기서 닫는다.
  ///
  /// 모드마다 따로 붙이지 않는 이유는 나가는 순서 때문이다. 모드가 스스로
  /// 스토어로 이동하면 방이 그 아래 살아남아 마이크와 소켓이 물려 있고, 반대로
  /// 여기서 화면만 메뉴로 되돌리면 히스토리 저장이 빠진다. 모드가 등록해 둔
  /// 저장 경로를 **먼저 끝내고** 그 다음에 스토어로 보낸다.
  Future<void> _onBalanceExhausted() async {
    if (!BillingTicker.instance.balanceExhausted.value) return;
    // 메뉴·설정 화면은 과금하지 않으니 내보낼 이유가 없다.
    if (_currentMode == null) return;
    if (_handlingExhaustion) return;
    _handlingExhaustion = true;
    debugPrint('[StealthRoom] balance exhausted — closing mode $_currentMode');
    try {
      final saveAndExit = StealthRoomMaster.saveAndExitCurrentMode;
      if (saveAndExit != null) {
        await saveAndExit();
      } else {
        // 등록이 없는 모드는 없지만, 남아 있으면 무료로 계속 도는 쪽이 더
        // 나쁘다. 저장은 포기하더라도 방은 닫는다.
        BillingTicker.instance.pause();
        StealthRoomMaster.exitCurrentMode?.call();
      }
      if (!mounted) return;
      dismissRoutesAbove(context);
      showBillingBlockedNotice(
        context,
        message: _surfaceCopy['timeExhaustedRoom'],
        offerStore: false,
      );
      context.pushNamed('Store');
    } finally {
      _handlingExhaustion = false;
    }
  }

  bool _handlingServerTermination = false;

  /// 서버가 세션을 닫아 이어갈 수 없을 때(다른 기기·차단·시작 실패). 소진과 달리
  /// 스토어로 보내지 않고 안내만 한다. 대화는 지금의 저장 경로로 마친다.
  Future<void> _onServerSessionTerminated() async {
    final reason = BillingTicker.instance.serverSessionTerminated.value;
    if (reason.isEmpty || !mounted || _currentMode == null) return;
    if (_handlingServerTermination) return;
    _handlingServerTermination = true;
    BillingTicker.instance.acknowledgeServerTermination();
    debugPrint('[StealthRoom] server session terminated ($reason) — closing mode $_currentMode');
    try {
      final saveAndExit = StealthRoomMaster.saveAndExitCurrentMode;
      if (saveAndExit != null) {
        await saveAndExit();
      } else {
        StealthRoomMaster.exitCurrentMode?.call();
      }
      if (!mounted) return;
      // A trial Duo exit can push the Study Room while saving. Do not dismiss
      // the newly opened route as if it were an overlay over the old call.
      if (reason == 'trial_talk_used') {
        final notice = TasteTrial.quotaNotice(reason);
        if (notice != null) TasteTrial.showNotice(context, notice);
        return;
      }
      dismissRoutesAbove(context);
      showBillingBlockedNotice(
        context,
        message: TasteTrial.quotaNotice(reason) ?? _surfaceCopy[serverTerminationMessageKey(reason)],
        offerStore: false,
      );
    } finally {
      _handlingServerTermination = false;
    }
  }

  /// 딥링크 신호 수신 후 StealthRoom 메뉴에서 Duo로 진입한다.
  void _onDuoInviteSignal() {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent == false ||
        _currentMode == 1) {
      return;
    }
    if (FFAppState().isGuestSession &&
        FFAppState().pendingInviteType == 'duo' &&
        FFAppState().duoRoomId.isNotEmpty) {
      debugPrint('[StealthRoom] duoInviteSignal - entering Duo mode');
      setState(() {
        _pendingDuoRoomId = FFAppState().duoRoomId;
        _currentMode = 1;
      });
    }
  }

  @override
  void dispose() {
    _debugRoomInject?.cancel();
    AppsFlyerManager.duoInviteSignal.removeListener(_onDuoInviteSignal);
    BillingTicker.instance.balanceExhausted.removeListener(_onBalanceExhausted);
    BillingTicker.instance.serverSessionTerminated
        .removeListener(_onServerSessionTerminated);
    WidgetsBinding.instance.removeObserver(this);
    if (identical(
        StealthRoomMaster.exitCurrentMode, _exitCurrentModeHandler)) {
      StealthRoomMaster.exitCurrentMode = null;
    }
    if (StealthRoomMaster.openBoardHostMatch == _openBoardHostMatch) {
      StealthRoomMaster.openBoardHostMatch = null;
    }
    _circleController.dispose();
    _situationController.dispose();
    _shortsUrlController.dispose();
    _aiRoleController.dispose();
    _userRoleController.dispose();
    unawaited(DeepgramPrewarmSession.instance.discard(reason: 'room_dispose'));
    unawaited(
      OpenAiStreamingTranscribePrewarm.instance.discard(reason: 'room_dispose'),
    );
    unawaited(_circleAudioRecorder.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      BillingTicker.instance.flushNow();
    }
  }

  void _switchMode(int newMode) {
    // 모드 진입 = 과금 시작이다. 카드를 누르는 지점에서 막아, 서클·시나리오를
    // 다 채워 넣은 뒤에 되돌려보내는 일이 없게 한다.
    if (!guardBillingEntry(context)) return;
    if (newMode == 2) {
      unawaited(_chooseCircleStart());
      return;
    }
    if (newMode == 3) {
      setState(() => _scenarioSetupOpen = true);
      // 비어 있으면 첫 제안을 미리 받아 둔다.
      if (_situationController.text.trim().isEmpty) _recommendScenario();
      return;
    }
    if (_currentMode == newMode) return;
    setState(() {
      _currentMode = newMode;
    });
  }

  /// 🗣️ 서클톡 카드를 누르면 먼저 시작 방식을 고른다.
  ///   · 서클 추천 → 지금까지의 설정 화면(추천 + 시작 버튼)
  ///   · 내가 할 말이 있어 → 서클 없이 바로 대화방, 유저가 먼저 말한다
  ///   창을 닫으면 대화 모드 화면에 그대로 남는다.
  Future<void> _chooseCircleStart() async {
    const accent = Color(0xFF9333EA);
    final copy = _setupCopy;
    final surface = _surfaceCopy;
    final target = FFAppState().targetLang.trim();
    final originName =
        isOtherChatLanguageSelected && FFAppState().otherChatLang.isEmpty
            ? surface['otherLanguage']
            : surface.languageName(_chatLanguage);
    final choice = await showModalBottomSheet<String>(
      context: context,
      // 일본어처럼 설명 글이 긴 언어에서 기본 높이(화면의 9/16)를 넘쳐 아래가
      // 잘렸다. 높이 제한을 풀고, 그래도 넘치면 스크롤되게 한다.
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17171A),
      barrierColor: Colors.black.withValues(alpha: 0.6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                copy['circleStartChoiceTitle'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 20,
                runSpacing: 6,
                children: [
                  for (final (label, name, color) in [
                    (
                      surface['languageLabelOrigin'],
                      originName,
                      const Color(0xFF70DFD0)
                    ),
                    (
                      surface['languageLabelLearning'],
                      surface.languageName(target.isEmpty ? 'English' : target),
                      const Color(0xFFC4ADFF)
                    ),
                  ])
                    Text.rich(
                      TextSpan(
                        text: '$label  ',
                        children: [
                          TextSpan(
                            text: name,
                            style: TextStyle(
                                color: color, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14, height: 1.4),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _buildFreeTalkChoice(
                accent: accent,
                highlighted: false,
                title: copy['circleRecommend'],
                desc: copy['circleRecommendDesc'],
                onTap: () => Navigator.pop(sheetContext, 'recommend'),
              ),
              const SizedBox(height: 10),
              _buildFreeTalkChoice(
                accent: accent,
                highlighted: true,
                title: copy['circleMyTalk'],
                desc: copy['circleMyTalkDesc'],
                onTap: () => Navigator.pop(sheetContext, 'my_talk'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'my_talk') {
      await _enterCircleTalk('', userOpens: true);
      return;
    }
    setState(() => _circleSetupOpen = true);
    // 비어 있으면 첫 제안을 미리 받아 둔다. (Scenario Talk과 같은 규칙)
    if (_circleController.text.trim().isEmpty) _recommendCircle();
  }

  /// 🗣️ 지금 들어가는 방이 Free Talk인가. 들어갈 때마다 [_askFreeTalk]로
  ///   새로 정하고, 모드 위젯 인자로 넘긴다(`free_talk.dart`).
  bool _freeTalkRoom = false;

  /// 🗣️ "내가 할 말이 있어"로 들어간 방인가. 서클 얘기 대신 유저가 먼저
  ///   말을 꺼내고 AI는 들어 주는 친구가 된다(AI 첫 마디 없음).
  bool _circleUserOpens = false;

  Future<void> _enterCircleTalk(String description,
      {bool userOpens = false}) async {
    // 설정 화면을 열어 둔 사이에 시간이 바닥날 수 있다(다른 기기에서 소진 등).
    // 실제로 과금이 시작되는 이 문에서 한 번 더 본다.
    if (!guardBillingEntry(context)) return;
    // 서클 이름 없이 들어간다. 방 이름·요약 문맥에는 버튼 글자가 서클 자리에 선다.
    if (userOpens) description = _setupCopy['circleMyTalk'];
    final clean = description.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_setupCopy['circleRequired'])));
      return;
    }
    final freeTalk = await _askFreeTalk(const Color(0xFF9333EA));
    if (freeTalk == null || !mounted) return;
    _freeTalkRoom = freeTalk;
    _circleMicInputAt = DateTime.now();
    debugPrint(
      '[FIRST-SPEECH] event=MIC_INPUT at=${_circleMicInputAt!.toIso8601String()} deltaMs=0',
    );
    setState(() {
      _circleUserOpens = userOpens;
      _selectedCircleDescription =
          clean.length > 200 ? clean.substring(0, 200) : clean;
      _circleSetupOpen = false;
      _currentMode = 2;
    });
  }

  /// 🎯 서클 분야 200개. 20~50대가 실제로 속해 있을 법한 곳만 담는다.
  ///   모델에게 "평범한 서클 하나 만들어"라고만 하면 카페·회사 같은 확률 높은
  ///   답 몇 개로 수렴한다. 온도를 올리면 이번엔 기괴한 게 나온다. 그래서
  ///   분야를 여기서 정해 던지고, 모델은 그 안에서만 이름을 짓게 한다.
  ///   다양성은 이 목록이, 색깔은 분야의 구체성이 만든다.
  static const List<String> _circleDomains = [
    // ── 직장·업종 (100) ──
    '무역회사', '물류센터', '택배 대리점', '제조 공장', '자동차 정비소', '건설 현장',
    '인테리어 시공팀', '부동산 중개사무소', '회계사무소', '세무사사무소', '법무사사무소',
    '보험 설계사', '은행 지점', '증권사 영업점', '광고 대행사', '디자인 스튜디오',
    '인쇄소', '출판사', '방송 제작팀', '신문사 편집국', 'IT 스타트업', '소프트웨어 개발팀',
    '고객센터 상담팀', '병원 간호팀', '약국', '치과', '한의원', '동물병원',
    '물리치료실', '요양원', '어린이집', '유치원', '초등학교 교무실', '학원 강사실',
    '대학 연구실', '도서관', '박물관', '미술관', '호텔 프런트', '여행사',
    '항공사 지상직', '렌터카 영업소', '카페', '베이커리', '정육점', '반찬가게',
    '청과상', '수산시장', '편의점', '대형마트', '백화점 매장', '옷가게',
    '신발가게', '안경점', '꽃집', '문구점', '서점', '미용실', '네일숍', '세탁소',
    '반도체 공장', '조선소', '화학 플랜트', '발전소 정비팀', '철도 정비창',
    '시내버스 회사', '택시 회사', '화물 운송 기사들', '항만 하역팀', '식품 가공 공장',
    '양조장', '커피 로스터리', '프랜차이즈 본사', '치킨집', '국밥집', '삼겹살집',
    '횟집', '중국집', '분식집', '이자카야', '와인바', '배달 라이더들',
    '이사 업체', '청소 용역팀', '아파트 관리사무소', '소방서', '파출소', '우체국',
    '주민센터', '시청 민원실', '농협 지점', '축산 농가', '딸기 농장', '어촌계',
    '목공소', '철물점', '자전거 수리점', '사진 스튜디오', '웨딩 플래너 사무실',
    '인력 파견 사무소',
    // ── 동호회·취미 (55) ──
    '축구 동호회', '풋살팀', '배드민턴 동호회', '탁구 동호회', '테니스 동호회',
    '볼링 동호회', '야구 동호회', '농구 동호회', '등산 모임', '자전거 동호회',
    '러닝 크루', '마라톤 모임', '수영 동호회', '골프 모임', '낚시 동호회',
    '캠핑 동호회', '백패킹 모임', '클라이밍 동호회', '요가 모임', '필라테스 수강생',
    '헬스장 회원', '복싱 체육관', '검도 도장', '태권도장', '독서 모임',
    '사진 동호회', '영화 감상 모임', '보드게임 모임', '합창단', '직장인 밴드',
    '통기타 모임', '댄스 동아리', '서예 교실', '도예 공방', '베이킹 클래스',
    '스쿠버다이빙 동호회', '서핑 모임', '스키 동호회', '스노보드 모임', '배구 동호회',
    '족구 모임', '당구 동호회', '다트 동호회', '바둑 모임', '장기 동호회',
    '캘리그라피 교실', '수채화 교실', '뜨개질 모임', '가죽공예 공방', '향수 공방',
    '와인 동호회', '위스키 모임', '요리 교실', '국궁 활터', '승마 클럽',
    // ── 지역·생활 (45) ──
    '아파트 입주민 모임', '아파트 부녀회', '반상회', '학부모회', '어린이집 학부모 모임',
    '통학 도우미 모임', '반려견 산책 모임', '고양이 집사 모임', '텃밭 가꾸기 모임',
    '봉사 동아리', '헌혈 동호회', '재활용 캠페인 모임', '동네 청소 모임', '육아 품앗이',
    '신혼부부 모임', '자취생 모임', '기숙사 룸메이트들', '향우회', '동창회',
    '사내 동호회', '동네 맘카페 모임', '계모임', '종교 소모임', '복지관 사회복지사들',
    '청년 창업 모임',
    '귀농 귀촌 모임', '전원주택 이웃들', '원룸 이웃들', '재건축 조합', '상가 번영회',
    '전통시장 상인회', '소상공인 모임', '프리랜서 모임', '대학원생 모임', '워킹맘 모임',
    '아빠 육아 모임', '다둥이 부모 모임', '유기견 봉사팀', '지역 축제 준비위',
    '마을 방범대', '이직 준비 모임', '재테크 스터디', '자격증 준비 모임',
    '집수리 품앗이 모임', '캠핑카 오너 모임',
  ];

  /// 🎨 분야에 얹는 변형 축 14개.
  ///   분야 200개를 다 돌아도 모델이 짓는 이름은 "OO 동호회 초보반",
  ///   "동네 OO 단골들" 같은 몇 가지 틀로 수렴한다. 분야가 한 바퀴 돌 때마다
  ///   이 결을 바꿔 던지면 같은 분야가 다시 와도 다른 서클이 나온다.
  ///   200 × 14 = 2,800가지. 첫 칸이 빈 문자열인 건 1회차는 분야 그대로
  ///   보여주기 위해서다.
  static const List<String> _circleFlavors = [
    '',
    '새로 만들어진 지 얼마 안 된',
    '오래돼서 사람들이 서로 다 아는',
    '신입과 막내가 많은',
    '10년 넘은 베테랑이 많은',
    '20대가 주축인',
    '30대가 주축인',
    '40~50대가 주축인',
    '주말에만 모이는',
    '퇴근 후 저녁에 모이는',
    '지방 소도시에 있는',
    '사람이 몇 명 안 되는 작은',
    '사람이 아주 많은 큰',
    '평소엔 온라인으로 만나는',
  ];

  static const String _circleDomainCursorKey = 'circle_domain_cursor_';

  Future<void> _recommendScenario() async {
    if (_isRecommendingScenario) return;
    setState(() => _isRecommendingScenario = true);
    try {
      final apiKey = await SecureAiGateway.gatewayToken();

      final result = await ScenarioBrain.generateDramaticScenario(
        apiKey,
        languageName: _chatLanguage,
      );
      if (result == null) throw const FormatException('empty scenario');
      if (!mounted) return;
      setState(() {
        _situationController.text = result['situation'] ?? '';
        _aiRoleController.text = result['ai_role'] ?? '';
        _userRoleController.text = result['user_role'] ?? '';
      });
    } catch (error) {
      final code = error is ScenarioRecommendationException
          ? error.code
          : error is TimeoutException
              ? 'REMOTE_CONFIG_TIMEOUT'
              : error is StateError
                  ? 'API_KEY_UNAVAILABLE'
                  : 'UNKNOWN';
      debugPrint(
        '[SCENARIO-RECOMMEND] failed code=$code '
        'reason=${error.runtimeType}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_setupCopy['scenarioRecommendError']),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRecommendingScenario = false);
    }
  }

  /// 🎞️ 쇼츠 링크 팝업 — 링크 칸과 '쇼츠 대화 생성' 버튼. 만들면 공부방을
  /// 새로 만들고 바로 그 방(검수 단계, 최종 수정 완료 버튼이 있는 화면)으로
  /// 들어간다. 대화방은 거치지 않는다.
  ///
  /// 예전 팝업(AlertDialog)은 자판에 밀려 깨졌다(11-05 실기기). 내용 전체를
  /// 스크롤 안에 넣어 자판이 떠도 넘치지 않게 한다. 실패는 팝업 안에 적는다
  /// — 팝업 뒤 스낵바는 가려 보이지 않는다.
  Future<void> _openShortsDialog() async {
    // 열 때마다 빈 칸으로 시작한다 — 전에 넣었다가 닫은 링크가 남지 않게.
    // (클립보드 자동 채움도 뺐다: 옛 링크가 복사돼 있으면 남은 것처럼 보인다.)
    _shortsUrlController.clear();
    // 로고(빨강)와 겹치지 않는 인디고 — 입력칸 포커스와 생성 버튼에 쓴다.
    const action = Color(0xFF6366F1);
    final copy = _setupCopy;
    final roomRef = await showDialog<DocumentReference>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var busy = false;
        String? errorText;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> create() async {
              final url = _shortsUrlController.text.trim();
              if (!looksLikeYoutubeLink(url)) {
                setDialogState(
                    () => errorText = copy['shortsError_notYoutube']);
                return;
              }
              FocusScope.of(dialogContext).unfocus();
              setDialogState(() {
                busy = true;
                errorText = null;
              });
              try {
                final target = FFAppState().targetLang.trim();
                final room = await ShortsScenarioService.createStudyRoom(
                  url: url,
                  originLanguage: _chatLanguage,
                  targetLanguage: target.isEmpty ? 'English' : target,
                );
                // 서버가 링크 한 번에 시간을 뺐다면 로비·과금 시계의 남은
                // 시간을 그 값에 맞춘다.
                final left = room.remainingSeconds;
                if (left != null) {
                  FFAppState().remainingTime = left;
                  BillingTicker.instance.remainingSecondsNotifier.value = left;
                }
                _shortsUrlController.clear();
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(room.ref);
                }
              } on ShortsScenarioException catch (error) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    busy = false;
                    errorText = copy['shortsError_${error.code}'];
                  });
                }
              }
            }

            return PopScope(
              canPop: !busy,
              child: Dialog(
                backgroundColor: const Color(0xFF1E1E1E),
                insetPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0x1FFFFFFF)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 22,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF0000),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.play_arrow,
                                color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              copy['shortsLink'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: busy
                                ? null
                                : () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close,
                                color: Colors.white54),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _shortsUrlController,
                        enabled: !busy,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) {
                          if (!busy) create();
                        },
                        style:
                            const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: copy['shortsLinkTitle'],
                          hintStyle: const TextStyle(
                              color: Colors.white30, fontSize: 14),
                          filled: true,
                          fillColor: const Color(0xFF121212),
                          contentPadding:
                              const EdgeInsets.fromLTRB(16, 16, 8, 16),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: Color(0x1FFFFFFF)),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: Color(0x14FFFFFF)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: action, width: 1.5),
                          ),
                        ),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorText!,
                          style: const TextStyle(
                              color: Color(0xFFF87171),
                              fontSize: 13,
                              height: 1.4),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: busy ? null : create,
                        style: FilledButton.styleFrom(
                          backgroundColor: action,
                          disabledBackgroundColor:
                              action.withValues(alpha: 0.5),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.2, color: Colors.white),
                              )
                            : Text(
                                copy['shortsCreate'],
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                      ),
                      // 유의 사항 — 만 18세 이상, 공개 영상, 개인 연습용(Gemini API 약관).
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                        child: Text(
                          copy['shortsLinkNotice'],
                          style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11.5,
                              height: 1.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    // 팝업을 닫으면(만들기 성공·취소 모두) 칸을 비운다.
    _shortsUrlController.clear();
    if (roomRef == null || !mounted) return;
    // 공부방 안은 과금 구간이다(목록 첫 페이지만 무과금).
    if (!guardBillingEntry(context)) return;
    context.pushNamed(
      'ChatDetail',
      queryParameters: {
        'historyRef': serializeParam(roomRef, ParamType.DocumentReference),
      }.withoutNulls,
    );
  }

  /// 🎙️ 녹음 가져오기 — 팝업에서 만들면 쇼츠 링크처럼 새 공부방으로 들어간다.
  Future<void> _openRecordingDialog() async {
    final target = FFAppState().targetLang.trim();
    final roomRef = await showRecordingImportDialog(
      context,
      copy: _setupCopy,
      originLanguage: _chatLanguage,
      targetLanguage: target.isEmpty ? 'English' : target,
      onRemainingSeconds: (left) {
        FFAppState().remainingTime = left;
        BillingTicker.instance.remainingSecondsNotifier.value = left;
      },
    );
    if (roomRef == null || !mounted) return;
    // 공부방 안은 과금 구간이다(목록 첫 페이지만 무과금).
    if (!guardBillingEntry(context)) return;
    context.pushNamed(
      'ChatDetail',
      queryParameters: {
        'historyRef': serializeParam(roomRef, ParamType.DocumentReference),
      }.withoutNulls,
    );
  }

  /// 모드 선택 제목 위 쇼츠 링크 아이콘.
  Widget _buildShortsLinkEntry() {
    const accent = Color(0xFFDC2626);
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: const Color(0xFF2A1010),
        shape: StadiumBorder(
          side: BorderSide(color: accent.withValues(alpha: 0.6)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: _openShortsDialog,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 유튜브 모양 — 빨간 둥근 사각형 안에 흰 재생 삼각형.
                Container(
                  width: 24,
                  height: 17,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF0000),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Icon(Icons.play_arrow,
                      color: Colors.white, size: 14),
                ),
                const SizedBox(width: 7),
                Text(
                  _setupCopy['shortsLink'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _enterScenarioTalk() async {
    if (!guardBillingEntry(context)) return;
    final situation = _situationController.text.trim();
    final aiRole = _aiRoleController.text.trim();
    final userRole = _userRoleController.text.trim();
    if (situation.isEmpty || aiRole.isEmpty || userRole.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_setupCopy['scenarioRequired'])));
      return;
    }
    final freeTalk = await _askFreeTalk(const Color(0xFF16A34A));
    if (freeTalk == null || !mounted) return;
    _freeTalkRoom = freeTalk;
    // 방은 이 홀더를 읽어 시나리오를 세팅한다(재진입 보존과 같은 경로).
    ScenarioStore.situation = situation;
    ScenarioStore.aiRole = aiRole;
    ScenarioStore.userRole = userRole;
    setState(() {
      _scenarioSetupOpen = false;
      _currentMode = 3;
    });
  }

  Future<void> _recommendCircle() async {
    if (_isRecommendingCircle) return;
    setState(() => _isRecommendingCircle = true);
    try {
      final apiKey = await SecureAiGateway.gatewayToken();
      final recommendationLanguage = _chatLanguage;

      // 🔁 회원별 순차 배분. 무작위로 뽑으면 200개를 다 보기 전에 같은 분야가
      //   계속 겹친다. 커서를 하나씩 밀어 한 바퀴 안에는 분야가 안 겹치게 하고,
      //   두 바퀴째부터는 순서를 새로 섞는다. 바퀴마다 결(flavor)도 한 칸씩
      //   밀어, 같은 분야가 다시 와도 다른 서클이 된다.
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      final prefs = await SharedPreferences.getInstance();
      final cursorKey = '$_circleDomainCursorKey$uid';
      // 🎲 [시작점 무작위] 시나리오톡과 같은 이유. 커서가 없으면 0이 아니라
      //   아무 자리에서 시작한다. 순서는 uid로 고정이라 커서만 0으로 돌아가면
      //   재설치 때마다 같은 분야가 또 첫 추천으로 나온다.
      var cursor = prefs.getInt(cursorKey);
      if (cursor == null) {
        cursor = Random().nextInt(_circleDomains.length);
        await prefs.setInt(cursorKey, cursor);
      }
      final round = cursor ~/ _circleDomains.length;
      final order = List<int>.generate(_circleDomains.length, (i) => i)
        ..shuffle(Random(uid.hashCode ^ (round * 0x9E3779B9)));
      final domain = _circleDomains[order[cursor % _circleDomains.length]];
      final flavor = _circleFlavors[round % _circleFlavors.length];
      // 모델에게는 결까지 붙인 한 덩어리로 던진다. 1회차는 flavor가 비어
      // 있어 예전과 똑같이 분야만 간다.
      final seed = flavor.isEmpty ? domain : '$flavor $domain';

      debugPrint('[CIRCLE-RECOMMEND] seed=$seed round=$round');

      final response = await OpenAiConnectionPool.instance.client
          .post(
            SecureAiGateway.openAiUri('/v1/chat/completions'),
            headers: <String, String>{
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(<String, dynamic>{
              // 서클을 고르는 판단이라 대화 두뇌와 같은 모델을 쓴다. 분야는
              // 시드로 이미 고정돼 있어 모델이 흔들 수 있는 건 "그 분야 안에서
              // 어떤 서클이냐"뿐이다.
              'model': kDialogBrainModel,
              'reasoning_effort': kDialogBrainReasoningEffort,
              'response_format': <String, String>{'type': 'json_object'},
              // Give the reasoning model enough room to emit the JSON body.
              'max_completion_tokens': 400,
              'messages': <Map<String, String>>[
                <String, String>{
                  'role': 'system',
                  'content':
                      '''Name ONE real circle that matches this seed: "$seed".
The seed is written in Korean. Understand its meaning, but write the returned
name naturally in $recommendationLanguage only.
A circle is a workplace team, a shop and its regulars, a club, or a local community.
Its members are ordinary adults between their 20s and their 50s.
Return ONLY valid JSON: {"name":"..."}.
- Every character in "name" must belong naturally in $recommendationLanguage.
  Do not append the Korean source, a translation, romanization, or explanation.
- Stay inside "$domain". Do not drift to another field.
- Reflect the whole seed, not just the field. If the seed describes who they are
  or when they meet, let the name carry that.
- Give it the flavour of that field: who these people are and what they deal with.
- Vary the shape of the name. Name the people, the place, the shift, or the thing
  they gather around instead of repeating the same generic club template.
- It must be a group that really exists and that ordinary people join or visit.
  Concrete is good. Weird is not.
- Use one concise, natural name. No quotes and no explanation.
- Do not create a classroom, AI chat, language-learning group, or generic casual-chat group.''',
                },
                <String, String>{
                  'role': 'user',
                  'content':
                      'Recommend one circle for "$seed". Return its name in $recommendationLanguage.',
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        // 폴백 없이 거절 본문을 그대로 남긴다.
        debugPrint(
          '[AI-HTTP] recommend status=${response.statusCode} '
          'body=${utf8.decode(response.bodyBytes)}',
        );
        throw http.ClientException('status=${response.statusCode}');
      }
      final envelope = jsonDecode(utf8.decode(response.bodyBytes));
      debugPrint(
        '[AI-HTTP] recommend status=200 model=$kDialogBrainModel '
        'reasoning=$kDialogBrainReasoningEffort stream=false '
        'finish_reason=${envelope['choices']?[0]?['finish_reason']} '
        'usage=${envelope['usage']}',
      );
      final content = envelope['choices'][0]['message']['content'].toString();
      final recommendation = jsonDecode(content) as Map<String, dynamic>;
      final name = (recommendation['name'] ?? '').toString().trim();
      if (name.isEmpty) {
        throw const FormatException('empty recommendation');
      }

      if (!await RecentRecommendationHistory.rememberIfNew('circle', name)) {
        await prefs.setInt(cursorKey, cursor + 1);
        throw const FormatException('duplicate circle recommendation');
      }
      _circleRecommendationRetries = 0;
      await prefs.setInt(cursorKey, cursor + 1);

      if (!mounted) return;
      _circleController.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );
    } catch (error) {
      final retryable = error is FormatException ||
          error is TimeoutException ||
          error is http.ClientException;
      debugPrint(
        '[CIRCLE-RECOMMEND] failed attempt=' +
            (_circleRecommendationRetries + 1).toString() +
            ' retryable=' +
            retryable.toString() +
            ' reason=' +
            error.runtimeType.toString(),
      );
      if (retryable && _circleRecommendationRetries < 2 && mounted) {
        _circleRecommendationRetries += 1;
        await Future<void>.delayed(
          Duration(milliseconds: 700 * _circleRecommendationRetries),
        );
        if (mounted) {
          setState(() => _isRecommendingCircle = false);
          await _recommendCircle();
        }
        return;
      }
      _circleRecommendationRetries = 0;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_setupCopy['circleRecommendError'])),
        );
      }
    } finally {
      if (mounted) setState(() => _isRecommendingCircle = false);
    }
  }

  // ============================================================================
  // 📦 [2. 도움말 및 팝업 (MANUAL & DIALOGS)]
  // 스텔스 훈련소 가이드 팝업창 및 설명 텍스트 렌더링
  // ============================================================================
  void _showManualDialog() {
    final copy = GuideUiCopy.forSystemLocale();
    final modeBody = copy.talkModeBody;
    // Last block is the billing legend (title plus two status lines).
    final legendStart = modeBody.lastIndexOf('\n\n');
    final legendLines = legendStart >= 0
        ? modeBody
            .substring(legendStart + 2)
            .split('\n')
            .where((line) => line.trim().isNotEmpty)
            .toList()
        : const <String>[];
    final hasBillingLegend = legendLines.length == 3;
    final manualBody = hasBillingLegend
        ? modeBody.substring(0, legendStart).trimRight()
        : modeBody;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Dialog(
          backgroundColor: const Color(0xFF1C1C1E),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.help_outline_rounded,
                        color: Colors.amberAccent, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(copy['modeTitle'],
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18))),
                  ]),
                  const SizedBox(height: 24),
                  Flexible(
                      child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(manualBody,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.55)),
                        if (hasBillingLegend) ...[
                          const SizedBox(height: 22),
                          _buildBillingLegend(
                            title: legendLines[0],
                            activeLabel: legendLines[1],
                            pausedLabel: legendLines[2],
                          ),
                        ],
                      ],
                    ),
                  )),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(copy['confirm'],
                          style: const TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManualItem(String title, String label, String desc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 💡 [수술 핵심] 좁은 화면에서 배지가 잘리지 않게 Row 대신 Wrap으로 변경
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8, // 가로 간격
          runSpacing: 4, // 줄바꿈 시 세로 간격
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          desc,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  /// 10분 세션 안내. "끊긴다"가 아니라 "저장된다"로 읽히게 쓴다 — 실제로도
  /// 방에서 나가지 않고 같은 화면에서 대화가 이어진다.
  Widget _buildSessionLegend({required bool english}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          english ? 'Conversation Session (10 minutes)' : '대화 세션 (10분)',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          english
              ? 'Circle Talk and Scenario Talk save the conversation every 10 minutes. You can continue on the same screen using the recent conversation and a short summary. You may also leave earlier, and everything up to that point is saved.'
              : 'Circle Talk와 Scenario Talk에서는 10분 단위로 대화 기록이 저장됩니다. '
                  '저장 후에도 같은 화면에서 최근 대화와 짧은 요약을 바탕으로 '
                  '이야기를 이어갈 수 있습니다. 10분을 다 채워야 하는 것은 아닙니다 — '
                  '하고 싶은 만큼 이야기하고 나가면 그때까지의 대화가 기록에 저장됩니다.',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          english
              ? 'If time runs out while someone is speaking, saving waits until the current speech and AI response finish, so one exchange is never split.'
              : 'Circle Talk와 Scenario Talk에서는 말하는 도중에 10분이 되어도 '
                  '하던 말과 AI의 답변이 끝난 뒤에 저장되므로, '
                  '한 번의 대화가 둘로 잘리지 않습니다.',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        // 세 대화 모드가 같은 신호를 쓴다(`BillingSessionDot`·`BillingTimeLabel`).
        Text(
          english
              ? 'The top timer counts down from 30 seconds before the session ends. During the final 10 seconds, the billing dot flashes orange.'
              : '세션이 끝나기 30초 전부터 상단 시간 표시가 남은 초를 세고, '
                  '10초 전부터는 점이 주황으로 깜빡입니다.',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '30',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                english
                    ? 'The remaining-time display shows the final 30 seconds. During the last 10 seconds, the billing indicator flashes orange. After saving, the normal remaining-time display returns.'
                    : '세션이 끝나기 30초 전부터 잔여시간 자리에 남은 초가 표시되고, '
                        '마지막 10초에는 과금 표시등이 주황색으로 깜박입니다. 저장이 '
                        '끝나면 잔여시간 표시로 돌아옵니다.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          english
              ? 'Remaining time continues to be charged normally during these 30 seconds.'
              : '이 30초 동안에도 잔여시간은 평소와 똑같이 차감됩니다.',
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBillingLegend({
    required String title,
    required String activeLabel,
    required String pausedLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        _buildBillingDotRow(2, activeLabel),
        const SizedBox(height: 10),
        _buildBillingDotRow(0, pausedLabel),
      ],
    );
  }

  Widget _buildBillingDotRow(int state, String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 28,
          height: 28,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CustomPaint(painter: BillingDotPainter(state)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // 📦 [3. 메인 화면 라우터 (MAIN BUILDER / ROUTER)]
  // 선택된 모드(_currentMode)에 따라 각 훈련 위젯을 화면에 띄워주는 역할
  // ============================================================================
  @override
  Widget build(BuildContext context) {
    if (_currentMode == 2) {
      return RoutineModeCircleTalk(
        key: const ValueKey('RoutineModeCircleTalk'),
        width: widget.width,
        height: widget.height,
        preparedAudioRecorder: _circleAudioRecorder,
        audioPreparation: _circleAudioReady,
        micInputAt: _circleMicInputAt,
        circleDescription: _selectedCircleDescription ?? '편안한 일상 대화 커뮤니티',
        freeTalk: _freeTalkRoom,
        userOpens: _circleUserOpens,
      );
    }
    if (_currentMode == 1) {
      return RoutineModeDuo(
        key: const ValueKey('RoutineModeDuo'),
        aiBoardSession: _aiBoardSession,
        width: widget.width,
        height: widget.height,
        roomId: _pendingDuoRoomId,
        hostRoomId:
            _pendingDuoRoomId == null ? _boardHostRoomId ?? widget.hostRoomId : null,
        hostHistoryPath: _pendingDuoRoomId == null
            ? _boardHostHistoryPath ?? widget.hostHistoryPath
            : null,
      );
    } else if (_currentMode == 3) {
      return RoutineModeScenarioTalk(
        key: const ValueKey('RoutineModeScenarioTalk'),
        width: widget.width,
        height: widget.height,
        freeTalk: _freeTalkRoom,
      );
    }

    if (_circleSetupOpen) return _buildCircleSetup();
    if (_scenarioSetupOpen) return _buildScenarioSetup();

    return Container(
      width: widget.width,
      height: widget.height,
      color: const Color(0xFF121212),
      child: _buildMenu(),
    );
  }

  // ============================================================================
  // 📦 [4. 메뉴 UI 빌더 (MENU UI BUILDERS)]
  // 초기 메뉴 화면과 3가지 모드 선택 카드 렌더링
  // ============================================================================

  Widget _buildMenu() {
    return SafeArea(
      // 아래는 하단 줄이 직접 피한다 — 그래야 줄의 배경이 제스처 바까지
      // 이어지고, 그 위 카드가 줄에 가리지 않는다(로비와 같은 처방).
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 상단 줄은 좌우 여백 바깥에 둔다 — 아래 구분선이 화면 끝까지
          // 이어져야 본문과 갈라져 보인다.
          _buildMenuTopBar(),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (kRecordingImportEnabled)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        RecordingImportEntry(
                          copy: _setupCopy,
                          onTap: _openRecordingDialog,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: _buildShortsLinkEntry()),
                      ],
                    )
                  else
                    _buildShortsLinkEntry(),
                  const SizedBox(height: 12),
                  Text(
                    _setupCopy['modesTitle'],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildMenuCard(
                    1,
                    "Duo Call",
                    _setupCopy['duoMenuSubtitle'],
                    Icons.person,
                    const Color(0xFF3B82F6),
                  ),
                  DuoWebMatchEntry(
                    onOpenRoom: (room) async {
                      if (!mounted || _currentMode != null) return;
                      setState(() {
                        _pendingDuoRoomId = room.isHost ? null : room.id;
                        _boardHostRoomId = room.isHost ? room.id : null;
                        _boardHostHistoryPath = null;
                        _currentMode = 1;
                      });
                    },
                  ),
                  _buildMenuCard(
                    2,
                    "Circle Talk",
                    _setupCopy['circleMenuSubtitle'],
                    Icons.groups_rounded,
                    const Color(0xFFA855F7),
                  ),
                  _buildMenuCard(
                    3,
                    "Scenario Talk",
                    _setupCopy['scenarioMenuSubtitle'],
                    Icons.chat,
                    const Color(0xFF22C55E),
                  ),
                  _buildMenuCard(
                    4, 'Pronunciation Practice', practiceUi(context, 'subtitle'),
                    Icons.graphic_eq, const Color(0xFF2DD4BF),
                  ),
                ],
              ),
            ),
          ),
          _buildBottomNav(),
        ],
      ),
    );
  }

  /// 🧭 아래 줄 — 이 앱에서 자주 가는 네 곳.
  ///
  ///   모드 · 스토어 · 사용 내역 · 등록 정보
  ///
  /// 첫 칸은 지금 보고 있는 화면이라 켜진 채로 둔다. 나머지 셋은 스토어
  /// 안에 흩어져 있던 것을 꺼내 왔다 — 시간을 사고, 얼마나 썼는지 보고,
  /// 어떤 계정인지 확인하는 일은 대화를 고르는 것만큼 자주 한다.
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0E0F12),
        border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: _buildBottomNavItem(
                  Icons.grid_view_rounded,
                  _setupCopy['navModes'],
                  active: true,
                ),
              ),
              Expanded(
                child: _buildBottomNavItem(
                  Icons.storefront_rounded,
                  _setupCopy['navStore'],
                  onTap: () => context.pushNamed('Store'),
                ),
              ),
              Expanded(
                child: _buildBottomNavItem(
                  Icons.history_rounded,
                  _setupCopy['navUsage'],
                  onTap: () => showUsageSheet(context),
                ),
              ),
              Expanded(
                child: _buildBottomNavItem(
                  Icons.person_outline_rounded,
                  _setupCopy['navAccount'],
                  onTap: () => showAccountSheet(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem(
    IconData icon,
    String label, {
    bool active = false,
    VoidCallback? onTap,
  }) {
    final Color color =
        active ? const Color(0xFF3B82F6) : const Color(0xFF8C93A1);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 홈·뒤로 / Study Room / 사용설명서.
  ///
  /// 옮긴 것은 자리뿐이다 — 가는 곳(`Lobby`·`pop`·`ChatHistory`)도, 도움말
  /// 팝업(`_showManualDialog`)도 예전에 쓰던 것 그대로다. 도움말만 제목 옆에서
  /// 이 줄 오른쪽 끝으로 자리를 옮겼다.
  Widget _buildMenuTopBar() {
    // 📏 이 줄에서 폭이 늘어나는 건 "STUDY ROOM" 알약 하나뿐이다. 아이콘 셋은
    //   크기가 고정이라, 폰 글꼴을 크게 써 두면 알약만 부풀어 오른쪽 사용설명서
    //   버튼을 화면 밖으로 밀어낸다(실기기 S25에서 RIGHT OVERFLOWED BY 14 PIXELS).
    //
    //   고치는 방향은 **글자를 줄이는 것이 아니라 자리를 만드는 것**이다.
    //   "STUDY ROOM"은 줄여 적을 이유가 없는 이름이고, `STUDY R…`로 잘리면
    //   그게 더 고장 나 보인다. 그래서 두 가지를 한다.
    //     1. 배율에 천장을 씌운다(§chat_history_list_master 필터 바와 같은 처방).
    //     2. IconButton 셋의 기본 여백을 걷어 40여 px을 되찾는다. 기본
    //        IconButton은 48x48 터치 영역을 잡는데 이 줄에는 그만큼이 필요 없다.
    //   둘을 합치면 알약은 어떤 배율에서도 제 글자를 다 적을 자리를 갖는다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0x14FFFFFF))),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.home_outlined,
                color: Color(0xFF22D3EE),
                size: 26,
              ),
              tooltip: _setupCopy['lobby'],
              padding: const EdgeInsets.symmetric(horizontal: 8),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => context.pushNamed('Lobby'),
            ),
            const Spacer(),
            // 이름은 통째로 적힌다. 잘리지도, 줄임표가 붙지도 않는다.
            GestureDetector(
              onTap: () => context.pushNamed('ChatHistory'),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Text(
                  _surfaceCopy['studyRoom'].toUpperCase(),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: Color(0xFFE7E9EE),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: _showManualDialog,
              tooltip: _setupCopy['guide'],
              padding: const EdgeInsets.only(left: 8),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(
                Icons.help_outline,
                color: Colors.amberAccent,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 🏫 [SR] 설정 페이지에서 곧장 공부방으로.
  ///
  /// 모드 메뉴의 "STUDY ROOM" 알약과 같은 문이다 — 가는 곳도 같다. 설정 줄은
  /// 뒤로가기와 사용설명서가 이미 양끝을 잡고 있어 자리가 좁아, 글자만 줄인다.
  Widget _buildStudyRoomChip() {
    return Tooltip(
      message: _surfaceCopy['studyRoom'],
      child: GestureDetector(
        onTap: () => context.pushNamed('ChatHistory'),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: const Text(
            "SR",
            maxLines: 1,
            style: TextStyle(
              color: Color(0xFFE7E9EE),
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  /// 설정 페이지 두 곳이 함께 쓰는 자판 대응 높이.
  ///   키보드가 올라온 만큼 높이를 줄인다. 그래야 스크롤 뷰포트가 자판 위쪽으로
  ///   한정돼, 입력란을 탭했을 때 Flutter가 그 칸을 위로 밀어 올린다.
  ///   widget.height가 비어 있어도 화면 높이를 기준으로 삼아야 한다. 기준이
  ///   없으면 스크롤 뷰가 콘텐츠 높이를 그대로 요구해서, 자판이 차지한 만큼
  ///   부모를 넘겨 노란 줄무늬가 떴다.
  double _setupVisibleHeight(double keyboardInset) {
    final base = widget.height ?? MediaQuery.of(context).size.height;
    return (base - keyboardInset).clamp(0.0, base);
  }

  /// Scenario Talk 설정 페이지 — 써클톡과 같은 구조/여백/자판 처리.
  // ══════════════════════════════════════════════════════════════════
  // 🎛️ [SETUP] 두 대화방의 설정 화면.
  //
  //   뼈대는 하나다 — 머리줄 · 제목 · 안내 · 추천 알약 · 입력칸 · 시작 버튼.
  //   갈리는 것은 **색과 칸 수**뿐이다(서클톡 보라 1칸, 시나리오톡 초록 3칸).
  //   두 화면이 다르게 생기면 같은 앱에서 두 제품을 쓰는 것처럼 보인다.
  //
  //   📐 시작 버튼은 스크롤에 딸려 가지 않고 **바닥에 붙는다.** 예전에는
  //     입력칸 다음에 그냥 이어 붙였는데, 자판이 올라오면 화면 밖으로
  //     밀려 "시작"이 안 보였다.
  // ══════════════════════════════════════════════════════════════════

  /// 설정 화면 한 벌. [fields]와 색만 갈아 끼우면 다른 모드가 된다.
  Widget _buildSetupScaffold({
    required Color accent,
    required VoidCallback onBack,
    required String backTooltip,
    required VoidCallback onGuide,
    required String title,
    required String subtitle,
    required String recommendLabel,
    required bool recommending,
    required VoidCallback? onRecommend,
    required List<Widget> fields,
    required String startLabel,
    required VoidCallback onStart,
    Widget? actionArea,
    bool showStart = true,
  }) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final visibleHeight = _setupVisibleHeight(keyboardInset);
    return Container(
      width: widget.width,
      height: visibleHeight,
      color: const Color(0xFF121212),
      // 자판이 떠 있으면 하단 안전영역은 자판에 가려 보이지도 않는다.
      // 그 패딩을 그대로 두면 좁아진 화면을 더 밀어낸다.
      child: SafeArea(
        bottom: keyboardInset == 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 머리줄 ──
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 22,
                    ),
                    tooltip: backTooltip,
                  ),
                  const Spacer(),
                  _buildStudyRoomChip(),
                  const Spacer(),
                  // 📖 아이콘 대신 글자로 적는다. 이 줄에서 유일하게 색이
                  //   있는 자리라, 그림보다 이름이 무엇을 여는지 분명하다.
                  TextButton(
                    onPressed: onGuide,
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 48),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: Text(
                      _surfaceCopy['guide'],
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 30,
                        height: 1.25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 26),
                    // 추천 알약은 글자 폭만 쓴다 — 전체 폭을 채우면 아래
                    // 시작 버튼과 무게가 같아져 무엇이 결론인지 흐려진다.
                    actionArea ??
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: recommending ? null : onRecommend,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent, width: 1.4),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 13,
                          ),
                        ),
                        child: recommending
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: accent,
                                ),
                              )
                            : Text(
                                recommendLabel,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    ...fields,
                  ],
                ),
              ),
            ),
            // ── 결론 ── 바닥에 붙어 자판 위로 밀린다.
            if (showStart)
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                6,
                24,
                keyboardInset > 0 ? 12 : 24,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.32),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: FilledButton(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    startLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScenarioSetup() {
    const accent = Color(0xFF16A34A);
    final copy = _setupCopy;
    return _buildSetupScaffold(
      accent: accent,
      onBack: () => setState(() => _scenarioSetupOpen = false),
      backTooltip: copy['back'],
      onGuide: () => showScenarioTalkGuide(context),
      title: copy['scenarioTitle'],
      subtitle: copy['scenarioSubtitle'],
      recommendLabel: copy['scenarioRecommend'],
      recommending: _isRecommendingScenario,
      onRecommend: _recommendScenario,
      fields: [
        _setupField(_situationController, accent, copy['situation'],
            copy['situationHint']),
        const SizedBox(height: 18),
        _setupField(
            _aiRoleController, accent, copy['aiRole'], copy['aiRoleHint']),
        const SizedBox(height: 18),
        _setupField(_userRoleController, accent, copy['userRole'],
            copy['userRoleHint']),
      ],
      startLabel: copy['scenarioStart'],
      onStart: _enterScenarioTalk,
    );
  }

  Widget _buildCircleSetup() {
    const accent = Color(0xFF9333EA);
    final copy = _setupCopy;
    return _buildSetupScaffold(
      accent: accent,
      onBack: () => setState(() => _circleSetupOpen = false),
      backTooltip: copy['back'],
      onGuide: () => showCircleTalkGuide(context),
      title: copy['circleTitle'],
      subtitle: copy['circleSubtitle'],
      recommendLabel: copy['circleRecommend'],
      recommending: _isRecommendingCircle,
      onRecommend: _recommendCircle,
      fields: [
        _setupField(
            _circleController, accent, copy['circle'], copy['circleHint']),
      ],
      startLabel: copy['circleStart'],
      onStart: () => _enterCircleTalk(_circleController.text),
    );
  }

  /// 🗣️ 들어가기 직전에 **매번** 묻는다 — Free Talk이면 로비 Target으로
  /// 처음부터 대화하고, 기본이면 로비 설정 그대로다(`free_talk.dart`).
  ///
  /// 창을 닫으면(null) 들어가지 않고 시작 화면에 남는다. 로비 두 언어가
  /// 같으면 Free Talk이 기본과 똑같아 묻지 않는다.
  Future<bool?> _askFreeTalk(Color accent) async {
    final String origin = FFAppState().chatLang.trim();
    final String target = FFAppState().targetLang.trim();
    if (origin.isEmpty || target.isEmpty || origin == target) return false;
    final copy = FreeTalkChoiceCopy.forSystemLocale();
    String lang(String name) =>
        _surfaceCopy.languageName(name);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17171A),
      barrierColor: Colors.black.withValues(alpha: 0.6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _surfaceCopy['spokenChoice'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildFreeTalkChoice(
                accent: accent,
                highlighted: true,
                title: 'Free Talk',
                desc: copy.freeTalkDesc.replaceAll('{lang}', lang(target)),
                onTap: () => Navigator.pop(sheetContext, true),
              ),
              const SizedBox(height: 10),
              _buildFreeTalkChoice(
                accent: accent,
                highlighted: false,
                title: copy.standard,
                desc: copy.standardDesc.replaceAll('{lang}', lang(origin)),
                onTap: () => Navigator.pop(sheetContext, false),
              ),
              const SizedBox(height: 12),
              Text(
                _surfaceCopy['replyHint'],
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 고르는 칸 하나. 칸 전체가 버튼이다.
  Widget _buildFreeTalkChoice({
    required Color accent,
    required bool highlighted,
    required String title,
    required String desc,
    required VoidCallback onTap,
  }) {
    const radius = BorderRadius.all(Radius.circular(16));
    return Material(
      color: highlighted
          ? accent.withValues(alpha: 0.14)
          : const Color(0xFF222226),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: highlighted ? accent : const Color(0x1FFFFFFF),
          width: highlighted ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: accent.withValues(alpha: 0.18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight:
                              highlighted ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: highlighted ? accent : Colors.white38,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 입력칸 한 줄. 라벨은 칸 **위**에 둔다 — placeholder 안에 넣으면
  /// 입력하는 순간 무엇을 적는 칸이었는지 사라진다.
  Widget _setupField(
    TextEditingController controller,
    Color accent,
    String label,
    String hint,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLength: 60,
          maxLines: 1,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white30, fontSize: 15),
            filled: true,
            fillColor: const Color(0xFF1A1A1A),
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0x1FFFFFFF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCard(
    int mode,
    String title,
    String desc,
    IconData icon,
    Color color,
  ) {
    void openMode() {
      if (mode == 4) {
        openPronunciation(context);
        return;
      }
      _switchMode(mode);
    }

    if (mode == 4) {
      return PronunciationEntryCard(onTap: openMode);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF16181D),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: openMode,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
            // 🧭 아이콘은 왼쪽, 제목과 설명은 그 오른쪽에 위아래로 놓는다.
            //   예전에는 아이콘이 제목 위에 얹혀 카드 하나가 세로로 길었고,
            //   세 모드를 한 화면에서 나란히 견주기가 어려웠다.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: 0.45)),
                  ),
                  child: Icon(icon, color: color, size: 23),
                ),
                const SizedBox(width: 16),
                // 남는 폭을 전부 글에 준다. 안 그러면 두 줄짜리 설명이
                // 아이콘 옆에서 넘쳐 잘린다.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: const TextStyle(
                          color: Color(0xFF8C93A1),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right,
                    color: Color(0xFF8C93A1), size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
