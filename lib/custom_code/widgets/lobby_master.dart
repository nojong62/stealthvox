// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/services/voice_ids.dart';

import 'index.dart'; // Imports other custom widgets

// 📦 [Box 1: Imports 및 패키지]
import '/auth/firebase_auth/auth_util.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account_sheet.dart';
import '/custom_code/actions/billing_ticker.dart';
import 'dart:async';
import '/custom_code/services/guest_funnel.dart';
import '/custom_code/services/duo_invite_deferral.dart'; // unawaited
import 'routine_mode_scenario_talk.dart' show TtsCache; // 캐시 정리 진입점
import '/custom_code/services/ai_style.dart';
import '/custom_code/services/real_member_registry.dart';
import '/custom_code/services/taste_trial.dart';
import '/custom_code/services/guide_ui_localization.dart';
import '/custom_code/services/history_finalize.dart';
import '/custom_code/services/origin_pcm_store.dart';
import '/custom_code/services/origin_surface_localization.dart';
import '/custom_code/services/system_ui_language.dart';
import '/custom_code/services/duo_board_push_service.dart';
import '/custom_code/services/duo_board_host_presence.dart';
import 'duo_board_sheet.dart';
import '/custom_code/services/ai_board_invite.dart';
import '/custom_code/services/duo_board_human_preference.dart';
import '/custom_code/services/duo_board_service.dart';
import 'duo_web_match_entry.dart';

import 'package:purchases_flutter/purchases_flutter.dart';
import 'dart:io' show Platform;
import '../services/voice_tier.dart';
import '../services/other_chat_language.dart';

// ============================================================================
// 🎨 [Lobby 색] 화면 전체가 쓰는 색을 한곳에 모은다. 예전에는 같은 파랑이
//   0xFF3B82F6으로 열몇 군데 흩어져 있어서, 강조색 하나 바꾸려면 전부 찾아야
//   했다. **여기 있는 건 색뿐이다 — 어떤 값도 상태가 아니다.**
// ============================================================================
const Color _kLobbyBgTop = Color(0xFF05070D);
const Color _kLobbyBgMid = Color(0xFF0B1120);
const Color _kLobbySurface = Color(0xFF12151D);
const Color _kLobbySurfaceHi = Color(0xFF1A1F2A);
const Color _kLobbyBorder = Color(0x14FFFFFF);
const Color _kLobbyCyan = Color(0xFF22D3EE);
const Color _kLobbyBlue = Color(0xFF3B82F6);
const Color _kLobbyBlueLine = Color(0xFF60A5FA);
const Color _kLobbyViolet = Color(0xFFA78BFA);
const Color _kLobbyTextHi = Color(0xFFF1F5F9);
const Color _kLobbyTextMid = Color(0xFF94A3B8);
const Color _kLobbyTextLow = Color(0xFF64748B);
const Color _kLobbyDanger = Color(0xFFFF453A);

/// 넓은 화면(태블릿·웹)에서 본문이 끝없이 늘어나지 않게 잡는 상한.
/// 폰에서는 화면 폭이 이보다 좁아 아무 영향이 없다.
const double _kLobbyMaxContentWidth = 560;

/// ENTER와 하단 줄을 고정한 채로 그릴 수 있는 최소 높이.
/// 이보다 짧으면 화면째 스크롤로 넘어간다(실제 폰에서는 닿지 않는 값이다).
const double _kLobbyMinPinnedHeight = 380;

/// AI STYLE 선택지. **영어 전용 설정이라 언제나 이 넷뿐이다.**
/// 비영어 TARGET에서는 선택지를 줄이는 게 아니라 영역째 감춘다
/// ([_kAiStyleTargetLang] 참고).
///
/// 목록도 스타일의 뜻도 `services/ai_style.dart`가 혼자 들고 있다. 로비에
/// 따로 적어 두면 화면이 보여 주는 넷과 프롬프트가 아는 넷이 어긋난다.
const List<String> _kAiStyles = kAiStyles;

/// AI STYLE을 보여 주는 유일한 TARGET 언어.
const String _kAiStyleTargetLang = kAiStyleTargetLanguage;

/// 📦 [Box 2: 클래스 선언부]
class LobbyMaster extends StatefulWidget {
  const LobbyMaster({Key? key, this.width, this.height}) : super(key: key);
  final double? width;
  final double? height;

  @override
  _LobbyMasterState createState() => _LobbyMasterState();
}

class _LobbyMasterState extends State<LobbyMaster> with WidgetsBindingObserver {
  // 📦 [Box 3: 상태 변수 및 잠금장치]
  final List<String> languages = [
    'English',
    'Japanese',
    'Chinese',
    'Spanish',
    'French',
    'German',
    'Korean',
    'Hindi',
    'Russian',
    'Portuguese',
    'Italian',
    'Dutch',
    'Vietnamese',
    'Indonesian',
  ];

  OriginSurfaceCopy get _surfaceCopy => OriginSurfaceCopy.forSystemLocale();

  bool isLoading = false;

  // 💡 [핵심 뼈대] 버튼 연속 클릭 방지용 잠금장치
  bool _isActionLocked = false;

  // Install Referrer와 AppsFlyer가 같은 초대를 동시에 전달해도 한 번만 라우팅한다.
  bool _routingDuoInvite = false;

  // 🧭 Duo 초대 pending 상태 시 Lobby UI 차단용
  bool get _isDuoInvitePending =>
      FFAppState().isGuestSession &&
      FFAppState().pendingInviteType == 'duo' &&
      FFAppState().duoRoomId.isNotEmpty;

  // 📦 [Box 4: 라이프사이클 및 초기화 (LobbyBrain 분리)]
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppsFlyerManager.duoInviteSignal.addListener(_onDuoInviteSignal);
    AppsFlyerManager.duoBoardSignal.addListener(_onDuoBoardSignal);
    // TTS 캐시는 상한 없이 쌓이기만 했다. 앱 실행당 한 번 정리한다.
    // (모드별 TtsCache가 같은 tts_cache 폴더를 공유하므로 한 번이면 된다.)
    unawaited(TtsCache.cleanupOnce());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeEntry());
    });
  }

  /// Lobby가 첫 화면인 기존 회원도 다른 Lobby 초기화보다 먼저 referrer를 복구한다.
  Future<void> _initializeEntry() async {
    await AppsFlyerManager.recoverPlayInstallInvite();
    if (!mounted) return;
    if (_routeToPendingDuoBoard() || await _routeToPendingDuoInvite()) return;

    // 잔여시간·Remote Config·RevenueCat보다 먼저 콜백을 등록한다.
    await AppsFlyerManager.initialize(
      devKey: 'SQUmDTB2VzuPjrJGiy5SSC',
      appId: 'com.aienglishpractice.stealthvox',
    );
    if (!mounted || _routeToPendingDuoBoard() || await _routeToPendingDuoInvite()) return;
    _initAppState();
    unawaited(_initializeLobbyData());
  }

  /// Install Referrer와 AppsFlyer 콜백 양쪽에서 호출해도 한 번만 이동한다.
  Future<bool> _routeToPendingDuoInvite() async {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent == false ||
        _routingDuoInvite ||
        !_isDuoInvitePending) {
      return false;
    }
    _routingDuoInvite = true;
    final roomId = FFAppState().duoRoomId;
    final valid = await AppsFlyerManager.validatePendingDuoInvite();
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent == false ||
        !valid ||
        FFAppState().pendingInviteType != 'duo' ||
        FFAppState().duoRoomId != roomId) {
      _routingDuoInvite = false;
      return false;
    }
    debugPrint('[Lobby] routing to StealthRoom for Duo invite');
    context.pushReplacementNamed('StealthRoom');
    return true;
  }

  bool _routeToPendingDuoBoard() {
    if (!mounted || !AppsFlyerManager.hasPendingDuoBoard ||
        ModalRoute.of(context)?.isCurrent != true ||
        _routingDuoBoard) return false;
    _routingDuoBoard = true;
    unawaited(context.pushNamed<void>('Intro').whenComplete(() {
      _routingDuoBoard = false;
      if (mounted) {
        _initAppState();
        unawaited(_initializeLobbyData());
      }
    }));
    return true;
  }

  bool _routingDuoBoard = false;

  void _onDuoBoardSignal() {
    _routeToPendingDuoBoard();
  }

  void _onDuoInviteSignal() {
    if (!mounted) return;
    unawaited(_routeToPendingDuoInvite());
  }

  void _initAppState() {
    // 처음 들어온 사람의 기본값은 Standard · Formal이다. 배우는 자리라
    // 격식 있는 쪽에서 시작하고, 편하게 바꾸는 건 유저가 고른다.
    if (FFAppState().tone == null || FFAppState().tone.isEmpty)
      setState(() => FFAppState().tone = "Formal");
    // ⚠️ TARGET과 무관하게 4개 전부를 유효값으로 본다. 비영어 TARGET으로
    //   앱을 껐다 켜도 마지막 영어 선택값(American 등)이 살아남아야 한다.
    if (!_kAiStyles.contains(FFAppState().aiStyle)) {
      setState(() => FFAppState().aiStyle = "Standard");
    }
    // 저장된 Chat Language가 있으면 로그인 상태와 앱 재시작 뒤에도 그대로
    // 유지한다. 처음이거나 저장값이 깨진 경우에만 폰 시스템 언어를 기본값으로
    // 잡는다. 시스템 언어가 지원 12개 밖이면 systemUiLanguageName()이
    // English를 돌려준다. 이후에는 사용자가 풀다운에서 언제든 바꿀 수 있다.
    if (!languages.contains(FFAppState().chatLangRaw) &&
        FFAppState().chatLangRaw != kOtherChatLanguage) {
      setState(() => FFAppState().chatLang = systemUiLanguageName());
      unawaited(DuoBoardPushService.refreshChatLanguageForCurrentMember());
    }
    // 로비에서 음성을 선택하지 않는다. 사용자 역할 음성이 필요한 기존
    // 화면(Duo/History Practice)은 항상 남자 목소리(male)를 사용한다.
    if (FFAppState().aiVoice != kVoiceMale) {
      setState(() => FFAppState().aiVoice = kVoiceMale);
    }
  }

  Future<void> _initializeLobbyData() async {
    unawaited(RealMemberRegistry.syncCurrentMember());
    // 🍬 [TASTE] 회원이 쓰는 폰을 기록해 그 폰에서 맛보기가 안 열리게 한다.
    unawaited(TasteTrial.recordMemberDevice());
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final isSameAccountAsLastSync =
        currentUid != null && currentUid == LobbyBrain.lastSyncedUid;
    final alreadyLoaded = FFAppState().remainingTimeLoaded;
    debugPrint(
      '[Lobby] _initializeLobbyData enter, alreadyLoaded=$alreadyLoaded, sameAccount=$isSameAccountAsLastSync, remainingTime=${FFAppState().remainingTime}',
    );
    setState(() {
      isLoading = true;
      _timeLoadFailed = false;
      // 계정이 바뀐 경우(다른 uid 또는 최초 동기화)에만 로딩 상태로 되돌린다.
      // 같은 계정으로 재진입한 경우에는 이미 세팅된 값을 그대로 유지한다.
      if (!isSameAccountAsLastSync) {
        FFAppState().remainingTimeLoaded = false;
      }
    });
    try {
      // 1. DB 통신 분리: 서버 시간 및 남은 시간 동기화
      int? serverRemainingTime = await LobbyBrain.getRemainingTime(
        FirebaseAuth.instance.currentUser,
      );
      debugPrint('[Lobby] Firestore remainingTime=$serverRemainingTime');
      // 읽기에 실패했는데 "불러오기 완료"로 두면, 계정을 바꾼 직후 화면의 0이
      // "확정된 0"이 되어 결제한 회원도 막힌다. 실패하면 이전에 확인한 값이
      // 있을 때만(같은 계정 재진입) 그대로 두고, 아니면 로딩 상태를 유지한다.
      final bool fetchFailed =
          serverRemainingTime == null && LobbyBrain.lastFetchFailed;
      if (mounted) {
        setState(() {
          if (serverRemainingTime != null) {
            FFAppState().remainingTime = serverRemainingTime;
          }
          if (fetchFailed) {
            FFAppState().remainingTimeLoaded =
                isSameAccountAsLastSync && alreadyLoaded;
          } else {
            FFAppState().remainingTimeLoaded = true;
          }
        });
      }
      if (fetchFailed) _scheduleRemainingTimeRetry();
      if (currentUid != null && !fetchFailed) {
        LobbyBrain.lastSyncedUid = currentUid;
      }
      if (serverRemainingTime != null) {
        BillingTicker.instance.remainingSecondsNotifier.value =
            serverRemainingTime;
        BillingTicker.instance.start();
        BillingTicker.instance.pause(); // 로비는 과금 없음
      }

      // 2. Remote Config: 공개 가능한 런타임 설정만 로드
      // 앱 버전 정책은 모든 진입 경로에 공통 적용되는 AppUpdateGate가 맡는다.
      Map<String, dynamic> configData = await LobbyBrain.fetchRemoteConfig();

      // 3. RevenueCat 초기화
      final rcKey = configData['revenueCatAndroidKey'] ?? '';
      if (rcKey.isNotEmpty && Platform.isAndroid) {
        await Purchases.setLogLevel(LogLevel.error);
        await Purchases.configure(PurchasesConfiguration(rcKey));
        debugPrint('[Lobby] RevenueCat configured');
      }

      // 3. AppsFlyer SDK 초기화 (전역 딥링크 핸들러 사용)
      await AppsFlyerManager.initialize(
        devKey: 'SQUmDTB2VzuPjrJGiy5SSC',
        appId: 'com.aienglishpractice.stealthvox',
      );
      if (!mounted) return;
    } catch (e) {
      debugPrint("Init Error: $e");
      if (mounted) {
        // 시간 읽기 자체는 위에서 끝났거나 실패했다. 초기화(RevenueCat 등) 오류가
        // 잔여 시간 판정을 바꾸지 않게, 값이 한 번도 확인되지 않았다면 그대로 둔다.
        setState(() {
          if (LobbyBrain.lastSyncedUid == currentUid && currentUid != null) {
            FFAppState().remainingTimeLoaded = true;
          }
        });
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  int _remainingRetryCount = 0;

  /// 재시도까지 모두 실패해 안내와 "다시 시도" 버튼을 보여야 하는가.
  bool _timeLoadFailed = false;

  void _retryRemainingTimeLoad() {
    setState(() => _timeLoadFailed = false);
    _remainingRetryCount = 0;
    unawaited(_initializeLobbyData());
  }

  /// 잔여 시간 읽기에 실패했을 때 몇 초 뒤 다시 읽는다(최대 3번).
  void _scheduleRemainingTimeRetry() {
    if (_remainingRetryCount >= 3) {
      if (mounted && !FFAppState().remainingTimeLoaded) {
        setState(() => _timeLoadFailed = true);
      }
      return;
    }
    _remainingRetryCount++;
    Future<void>.delayed(Duration(seconds: 2 * _remainingRetryCount), () async {
      if (!mounted || FFAppState().remainingTimeLoaded) return;
      final user = FirebaseAuth.instance.currentUser;
      final value = await LobbyBrain.getRemainingTime(user);
      if (!mounted) return;
      if (value != null) {
        _remainingRetryCount = 0;
        setState(() {
          FFAppState().remainingTime = value;
          FFAppState().remainingTimeLoaded = true;
        });
        if (user != null) LobbyBrain.lastSyncedUid = user.uid;
        BillingTicker.instance.remainingSecondsNotifier.value = value;
      } else if (LobbyBrain.lastFetchFailed) {
        _scheduleRemainingTimeRetry();
      }
    });
  }

  @override
  void dispose() {
    AppsFlyerManager.duoInviteSignal.removeListener(_onDuoInviteSignal);
    AppsFlyerManager.duoBoardSignal.removeListener(_onDuoBoardSignal);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      BillingTicker.instance.flushNow();
    }
  }

  // 📦 [Box 5: 룸 입장 관리 (Mutex Lock 적용)]
  void _handleEnterRoom(BuildContext context) async {
    if (_isActionLocked) return;
    _isActionLocked = true;
    try {
      FocusScope.of(context).unfocus();
      final missingLanguages = <String>[
        if (!languages.contains(FFAppState().chatLangRaw) &&
            FFAppState().chatLangRaw != kOtherChatLanguage)
          _surfaceCopy['languageLabelOrigin'],
        if (!languages.contains(FFAppState().targetLang))
          _surfaceCopy['languageLabelLearning'],
      ];
      if (missingLanguages.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${_surfaceCopy['languageSettingsRequired']} ${missingLanguages.join(' / ')}',
              ),
            ),
          );
        return;
      }
      if (!guardBillingEntry(context)) return;
      if (currentUserReference == null) return;

      // DB 통신 분리: 대화방 히스토리 문서 생성
      final newHistoryRef = await LobbyBrain.createHistoryDoc(
        currentUserReference!,
      );
      if (mounted) {
        context.pushNamed(
          'StealthRoom',
          queryParameters: {
            'historyRef': serializeParam(
              newHistoryRef,
              ParamType.DocumentReference,
            ),
          }.withoutNulls,
        );
      }
    } finally {
      _isActionLocked = false;
    }
  }

  // 📦 [Box 6: 시스템 알림 팝업]
  void _showUsageGuideDialog(BuildContext context) {
    final guideCopy = GuideUiCopy.forSystemLocale();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1C1C1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(Icons.menu_book_outlined, color: Color(0xFF0A84FF)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  guideCopy['lobbyTitle'],
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Text(
              guideCopy['lobbyBody'],
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                guideCopy['confirm'],
                style: TextStyle(
                  color: Color(0xFF0A84FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    // The builder below receives a dialog context that is disposed as soon as
    // the dialog is popped. Keep the Lobby context for post-delete navigation.
    final lobbyContext = context;
    showDialog(
      context: lobbyContext,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFFF453A)),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                _surfaceCopy['deleteAccount'],
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          _surfaceCopy['deleteAccountQuestion'],
          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _surfaceCopy['cancel'],
              style: TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (_isActionLocked) return;
              _isActionLocked = true;
              try {
                Navigator.pop(dialogContext);
                try {
                  await FirebaseAuth.instance.currentUser?.delete();
                } on FirebaseAuthException {
                  if (!mounted || !lobbyContext.mounted) return;
                  ScaffoldMessenger.of(lobbyContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        _surfaceCopy['securityRelogin'],
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: Color(0xFFFF453A),
                    ),
                  );
                  return;
                }

                if (!mounted || !lobbyContext.mounted) return;
                FFAppState().remainingTime = 0;
                FFAppState().remainingTimeLoaded = false;
                FFAppState().lastAuthProvider = '';
                FFAppState().hasLinkedAccount = false;
                LobbyBrain.lastSyncedUid = null;
                lobbyContext.goNamed('Intro');
              } finally {
                _isActionLocked = false;
              }
            },
            child: Text(
              _surfaceCopy['delete'],
              style: TextStyle(
                color: Color(0xFFFF453A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 📦 [Box 7: UI 컴포넌트 헬퍼]
  //
  // 여기 아래는 **그리는 코드만** 있다. 상태·콜백·이동은 Box 3~6이 그대로
  // 쥐고 있고, 이 아래에서는 그것들을 부르기만 한다. 새 상태를 만들거나
  // 기존 상태를 복제하지 않는다.

  /// 카드 한 장.
  ///
  /// 예전 `_buildGlassContainer`의 `BackdropFilter`를 걷어냈다. 카드가 겹칠
  /// 때마다 블러가 한 겹씩 더 도는 구조였는데, 그 값이 웹과 저사양 안드로이드에서
  /// 비쌌다. 어두운 배경 위 어두운 면이라 블러가 만들던 차이도 거의 없었다.
  Widget _buildSurfaceCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
    Color? borderColor,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: _kLobbySurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? _kLobbyBorder),
      ),
      child: child,
    );
  }

  /// 섹션 제목(LANGUAGE / AI STYLE / AI TONE).
  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 9),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _kLobbyTextMid,
          fontSize: 11,
          letterSpacing: 1.6,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /// SR / Duo Board / Store.
  ///
  /// ⚠️ 모양만 세그먼트 컨트롤을 빌렸을 뿐, **토글이 아니다.** 누르면 그 자리에서
  /// 선택이 바뀌는 게 아니라 각자 다른 화면으로 넘어간다. 지금 화면이 로비이므로
  /// 강조는 로비에서 이어지는 Study Room 쪽에 둔다(기존 화면과 같다).
  Widget _buildTopSegments() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kLobbySurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kLobbyBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegment(
              label: 'SR',
              highlighted: true,
              onTap: () => context.pushNamed('ChatHistory'),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _buildSegment(
              label: 'Duo Board',
              highlighted: false,
              onTap: _openDuoBoard,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _buildSegment(
              label: 'Store',
              highlighted: false,
              onTap: () => context.pushNamed('Store'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required String label,
    required bool highlighted,
    required VoidCallback onTap,
  }) {
    const radius = BorderRadius.all(Radius.circular(12));
    return SizedBox(
      height: 42,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: highlighted
                ? const [Color(0x2922D3EE), Color(0x1F3B82F6)]
                : const [Color(0x0FFFFFFF), Color(0x05000000)],
          ),
          border: Border.all(
            color: highlighted ? _kLobbyCyan : const Color(0x2EFFFFFF),
            width: highlighted ? 1.3 : 1,
          ),
          boxShadow: highlighted
              ? const [
                  BoxShadow(
                    color: Color(0x2922D3EE),
                    blurRadius: 10,
                    spreadRadius: -3,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashColor: const Color(0x2422D3EE),
            highlightColor: const Color(0x12FFFFFF),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: highlighted ? _kLobbyTextHi : const Color(0xFFB6C1D1),
                  fontSize: 12,
                  fontWeight: highlighted ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: highlighted ? .2 : .1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 남은 시간.
  ///
  /// 값과 규칙은 예전 그대로다 — `remainingTime`을 **시:분**으로 읽고,
  /// 아직 Firestore에서 못 받았으면 숫자 대신 스피너를, 60초 이하이면 빨강을
  /// 쓴다. 바뀐 건 숫자에 입힌 그라디언트뿐이다(경고 색일 때는 입히지 않는다).
  ///
  /// 📐 한때 라벨과 숫자를 한 줄에 뉘었다 — 쌓으면 세로를 너무 먹어서 글꼴
  ///   배율이 큰 기기에서 첫 화면에 이 카드와 드롭다운 하나밖에 안 들어왔다.
  ///   지금은 다시 쌓는다. AI 설정이 톱니 뒤로 들어가면서 세로가 남았다.
  ///
  /// 📏 값은 **시:분**이다(271:37 = 271시간 37분). 한때 아래에
  ///   `HOURS : MINUTES` 캡션을 달았지만 자리를 먹어 지웠다 — 단위를 적을
  ///   자리가 다시 필요하면 `TIME LEFT` 라벨 쪽에 붙이는 편이 낫다.
  Widget _buildTimeLeftCard(FFAppState appState, String displayTime) {
    final bool isLow = appState.remainingTime <= 60;

    Widget numberText(Color color) => Text(
          displayTime,
          maxLines: 1,
          style: GoogleFonts.orbitron(
            color: color,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        );

    Widget value;
    if (!appState.remainingTimeLoaded && _timeLoadFailed && !isLoading) {
      value = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _surfaceCopy['timeLoadFailed'],
            textAlign: TextAlign.center,
            style: const TextStyle(color: _kLobbyDanger, fontSize: 13),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _retryRemainingTimeLoad,
            child: Text(_surfaceCopy['timeLoadRetry']),
          ),
        ],
      );
    } else if (!appState.remainingTimeLoaded) {
      value = const SizedBox(
        height: 30,
        width: 30,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _kLobbyCyan,
            ),
          ),
        ),
      );
    } else if (isLow) {
      value = numberText(_kLobbyDanger);
    } else {
      value = ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          colors: [_kLobbyCyan, Color(0xFFBFDBFE), _kLobbyViolet],
        ).createShader(rect),
        blendMode: BlendMode.srcIn,
        child: numberText(Colors.white),
      );
    }

    return _buildSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _surfaceCopy['timeLeft'].toUpperCase(),
              maxLines: 1,
              style: GoogleFonts.orbitron(
                color: _kLobbyTextMid,
                fontSize: 11,
                letterSpacing: 2.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(fit: BoxFit.scaleDown, child: value),
          if (lobbyVoiceTier == VoiceTier.basic) ...[
            const SizedBox(height: 6),
            Text(
              _surfaceCopy['timeLeftBasicNote'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _kLobbyTextMid, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  /// ORIGIN / TARGET 한 칸. **전체 폭을 쓴다.**
  ///
  /// 선택지(`languages`)도 저장 위치(`FFAppState`)도 예전 그대로다.
  ///
  /// 👆 [터치 영역] **칸 전체가 버튼이다.** 예전에는 드롭다운이 아랫줄만
  ///   차지해서, 라벨이나 칸 가장자리를 누르면 아무 일도 일어나지 않았다 —
  ///   눌리는 자리가 눈에 보이는 상자보다 작았다.
  ///   라벨을 `selectedItemBuilder` 안으로 넣어 상자와 버튼을 같은 크기로
  ///   맞춘다. 이제 어디를 눌러도 목록이 열린다.
  ///
  /// 아직 고르지 않았으면 언어 이름 자리에 선택 안내 문구를 보여 준다.
  Widget _buildLangField(
    String label,
    String placeholder,
    String value,
    ValueChanged<String?> onChanged, {
    bool includeOther = false,
  }) {
    // 🌍 [OTHER-LANG] 대화 언어에만 "기타 언어"가 붙는다. 배울 언어는 14개뿐.
    final List<String> options =
        includeOther ? [...languages, kOtherChatLanguage] : languages;
    String display(String lang) {
      if (lang != kOtherChatLanguage) return lang;
      final found = FFAppState().otherChatLang;
      final base = _surfaceCopy['otherLanguage'];
      return found.isEmpty ? base : '$base ($found)';
    }
    Widget labelRow() => Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            color: _kLobbyTextMid,
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w800,
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: _kLobbySurfaceHi,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kLobbyBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: options.contains(value) ? value : null,
          dropdownColor: _kLobbySurfaceHi,
          isExpanded: true,
          hint: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                labelRow(),
                const SizedBox(height: 2),
                Text(
                  placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kLobbyTextLow,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // 닫혀 있을 때 상자 안에 그릴 것 — 라벨과 고른 언어를 함께 둔다.
          // 이 위젯이 곧 버튼의 크기라, 라벨까지 누르는 자리가 된다.
          selectedItemBuilder: (context) => options
              .map(
                (String lang) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      labelRow(),
                      const SizedBox(height: 2),
                      Text(
                        display(lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kLobbyTextHi,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          icon: const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _kLobbyTextMid,
              size: 22,
            ),
          ),
          // 목록 쪽 글자. 닫힌 상자는 위 builder가 그리므로 여기 값은
          // 펼친 목록에만 쓰인다.
          style: const TextStyle(
            color: _kLobbyTextHi,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          // 📐 [높이] 예전에는 52로 못 박았다. 닫힌 상자 안에는 라벨줄과
          //   언어 이름이 위아래로 쌓이는데, 기기 글자 크기를 키우면 그 둘이
          //   52를 넘어 상자 바닥을 뚫었다(실기기 확인, 2026-08-27).
          //   null로 두면 상자도 목록도 내용만큼 높아진다. 대신 목록 줄은
          //   손가락이 짚을 수 있게 아래 minHeight로 따로 받쳐 준다.
          itemHeight: null,
          borderRadius: BorderRadius.circular(16),
          items: options
              .map(
                (String lang) => DropdownMenuItem<String>(
                  value: lang,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      display(lang),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  /// ⚙️ AI 설정 — STYLE과 TONE.
  ///
  /// 로비 본문에 늘어놓았더니 ENTER 아래로 밀려 **화면에서 사라졌다**
  /// (실기기 확인, 2026-08-27). 자주 바꾸는 값이 아니라 톱니 뒤로 옮긴다.
  /// 생김새는 로비와 같은 알약 그대로다 — 다른 화면처럼 보이면 안 된다.
  void _openAiSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final appState = FFAppState();
          void apply(VoidCallback change) {
            setState(change);
            setSheetState(() {});
          }

          return Container(
            // 제스처 바만큼 더 띄운다. 안 띄우면 마지막 알약(Casual)이
            // 화면 밑에 잘린다(실기기 확인, 2026-08-27).
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              28 + MediaQuery.of(sheetContext).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: _kLobbySurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        _surfaceCopy['aiSettings'].toUpperCase(),
                        style: TextStyle(
                          color: _kLobbyTextHi,
                          fontSize: 16,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _kLobbyTextMid,
                      ),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 18),
                  child: Text(
                    _surfaceCopy['languageSettingsHint'],
                    style: TextStyle(
                      color: _kLobbyTextLow,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
                // AI STYLE은 영어 대화에만 쓰는 설정이다. TARGET이 영어가
                // 아니면 영역째 감춘다(선택지를 줄이지 않는다).
                if (appState.targetLang == _kAiStyleTargetLang) ...[
                  _buildSectionLabel('AI STYLE'),
                  _buildAiStyleSelector(
                    _kAiStyles,
                    appState.aiStyle,
                    (style) => apply(() => appState.aiStyle = style),
                  ),
                  const SizedBox(height: 22),
                ],
                _buildSectionLabel('AI TONE'),
                _buildAiToneSelector(
                  appState.tone,
                  (tone) => apply(() => appState.tone = tone),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 고른 것 하나만 은은하게 빛난다.
  Widget _buildPill(String label, bool isSelected, VoidCallback onTap) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isSelected ? _kLobbyBlue : _kLobbySurfaceHi,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isSelected ? _kLobbyBlueLine : _kLobbyBorder),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: _kLobbyBlue.withValues(alpha: 0.32),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
            child: Center(
              // 360dp에서 한 줄에 세 칸이 들어가야 한다. 폭이 모자라면
              // 잘라내지 말고 글자를 줄인다 — "American"이 기준이다.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected ? Colors.white : _kLobbyTextMid,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 🎙️ [VOICE-TIER] 기본 / 프리미엄. 다음에 들어가는 방부터 적용된다.
  Widget _buildVoiceTierSelector() {
    Widget pill(VoiceTier tier, String label) => Expanded(
          child: _buildPill(
            label,
            lobbyVoiceTier == tier,
            () => setState(() => lobbyVoiceTier = tier),
          ),
        );
    return Row(
      children: [
        pill(VoiceTier.premium, _surfaceCopy['voiceTierPremium']),
        const SizedBox(width: 10),
        pill(VoiceTier.basic, _surfaceCopy['voiceTierBasic']),
      ],
    );
  }

  /// AI STYLE 배치.
  ///
  /// **선택지는 언제나 [_kAiStyles] 넷이다**(영어에서만 보이는 설정이라
  /// 언어별로 갈릴 일이 없다). 여기서는 줄만 나눈다 — 첫 줄에 셋,
  /// 둘째 줄에 Native 하나가 전체 폭. 폭에 맡겨 흘려 담지 않는다.
  /// 개수가 넷이 아니게 되더라도 화면이 깨지지 않도록 2열로 담는 길은
  /// 남겨 둔다.
  Widget _buildAiStyleSelector(
    List<String> options,
    String selectedValue,
    ValueChanged<String> onSelected,
  ) {
    Widget pill(String option) =>
        _buildPill(option, selectedValue == option, () => onSelected(option));

    if (options.length == 4) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: pill(options[0])),
              const SizedBox(width: 10),
              Expanded(child: pill(options[1])),
              const SizedBox(width: 10),
              Expanded(child: pill(options[2])),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: pill(options[3])),
        ],
      );
    }
    return Column(
      children: [
        for (int i = 0; i < options.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: pill(options[i])),
              const SizedBox(width: 10),
              if (i + 1 < options.length)
                Expanded(child: pill(options[i + 1]))
              else
                const Spacer(),
            ],
          ),
        ],
      ],
    );
  }

  /// AI TONE — 언제나 둘, 같은 폭.
  Widget _buildAiToneSelector(
    String selectedValue,
    ValueChanged<String> onSelected,
  ) {
    const List<String> options = ['Formal', 'Casual'];
    return Row(
      children: [
        Expanded(
          child: _buildPill(
            options[0],
            selectedValue == options[0],
            () => onSelected(options[0]),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildPill(
            options[1],
            selectedValue == options[1],
            () => onSelected(options[1]),
          ),
        ),
      ],
    );
  }

  /// 이 화면에서 가장 중요한 버튼. 누르면 기존 `_handleEnterRoom`이 그대로 돈다
  /// (중복탭 잠금 → 잔여시간 확인 → 히스토리 문서 생성 → StealthRoom).
  Widget _buildEnterButton() {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_kLobbyCyan, _kLobbyBlue, _kLobbyViolet],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _kLobbyBlue.withValues(alpha: 0.35),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleEnterRoom(context),
            borderRadius: BorderRadius.circular(18),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _surfaceCopy['enter'].toUpperCase(),
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.login_rounded, color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 화면 맨 아래 고정 줄.
  ///
  /// 기능은 예전 푸터 링크 셋과 **완전히 같다** — 다이얼로그 둘과 로그아웃
  /// 클로저를 그대로 부른다. 제스처 바 영역은 여기서 직접 피한다(본문 쪽
  /// `SafeArea`는 `bottom: false`라 아래를 비워 두지 않는다).
  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: _kLobbySurface,
        border: Border(top: BorderSide(color: _kLobbyBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(
                child: _buildBottomBarItem(
                  Icons.help_outline_rounded,
                  _surfaceCopy['userGuide'],
                  () => _showUsageGuideDialog(context),
                ),
              ),
              _bottomBarDivider(),
              Expanded(
                child: _buildBottomBarItem(
                  Icons.logout_rounded,
                  _surfaceCopy['logOut'],
                  () async {
                    FFAppState().remainingTime = 0;
                    FFAppState().remainingTimeLoaded = false;
                    LobbyBrain.lastSyncedUid = null;
                    await authManager.signOut();
                    if (!mounted) return;
                    context.goNamed('Intro');
                  },
                ),
              ),
              _bottomBarDivider(),
              Expanded(
                child: _buildBottomBarItem(
                  Icons.person_remove_alt_1_outlined,
                  _surfaceCopy['deleteAccount'],
                  () => _showDeleteAccountDialog(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 하단 줄 사이의 얇은 세로 선. 셋이 서로 다른 일을 한다는 표시다.
  Widget _bottomBarDivider() =>
      Container(width: 1, height: 18, color: _kLobbyBorder);

  Widget _buildBottomBarItem(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: _kLobbyTextMid),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(color: _kLobbyTextMid, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 📦 [Box 8: 메인 화면 빌더]
  //
  // 세로 구성은 위에서부터 **워드마크 → 탭 → 스크롤 본문 → ENTER → 하단 줄**이다.
  // ENTER와 하단 줄은 고정이고, 그 위 본문만 스크롤한다. 그래서 화면이 아무리
  // 짧아도 ENTER가 하단 줄에 가리거나 스크롤 밖으로 밀려나지 않는다.
  @override
  Widget build(BuildContext context) {
    var appState = FFAppState();
    // 🎙️ [VOICE-TIER] 잔액은 프리미엄 기준 초다. 기본 음성을 골랐으면 그
    //   등급으로 쓸 수 있는 시간(2배)을 보여 준다.
    final int _lobbyTotalSec = secondsUsableAt(
            appState.remainingTime.toInt().clamp(0, 999999), lobbyVoiceTier)
        .clamp(0, 9999999);
    final int _lobbyH = _lobbyTotalSec ~/ 3600;
    final int _lobbyM = (_lobbyTotalSec % 3600) ~/ 60;
    final String displayTime =
        '${_lobbyH.toString().padLeft(2, '0')}:${_lobbyM.toString().padLeft(2, '0')}';

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kLobbyBgTop, _kLobbyBgMid, _kLobbyBgTop],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          // 아래는 하단 줄이 직접 피한다 — 그래야 줄의 배경이 제스처 바까지
          // 이어지고, 그 위 콘텐츠는 줄에 가리지 않는다.
          bottom: false,
          child: (isLoading || _isDuoInvitePending)
              ? const Center(
                  child: CircularProgressIndicator(color: _kLobbyCyan),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _kLobbyMaxContentWidth,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final Widget content = _buildLobbyBody(
                          appState,
                          displayTime,
                        );
                        // 세로가 아주 짧으면(창을 줄인 웹, 분할 화면) 고정
                        // 영역만으로도 화면을 넘긴다. 그때는 고정을 포기하고
                        // 화면째 스크롤한다 — ENTER가 잘려 보이는 것보다
                        // 스크롤해서라도 온전히 닿는 편이 낫다.
                        if (constraints.maxHeight >= _kLobbyMinPinnedHeight) {
                          return content;
                        }
                        return SingleChildScrollView(
                          child: SizedBox(
                            height: _kLobbyMinPinnedHeight,
                            child: content,
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  bool _duoBoardOpen = false;

  Future<void> _openDuoBoard() async {
    if (_duoBoardOpen) return;
    _duoBoardOpen = true;
    try {
      while (mounted) {
        final claim = await showDuoBoardSheet(
          context,
          showInactivePosts: true,
          funnelSource: GuestFunnelSource.inApp,
          // Lobby already owns the language settings. The server checks
          // everyone's remaining time when publishing an invitation.
          beforeGuestWrite: () async => true,
        );
        if (!mounted || claim == null) return;
        if (claim.openLogin) {
          context.goNamed('Intro');
          return;
        }
        final ai = claim.aiSession;
        if (ai != null) {
          AiBoardLaunch.set(ai);
          await context.pushNamed('StealthRoom');
          return;
        }
        final app = FFAppState();
        if (claim.startGuestHost) {
          DuoGuestHostLaunch.request(origin: DuoBoardWriteOrigin.lobby);
          app.isGuestSession = false;
          app.inviterUid = '';
          app.duoRoomId = '';
          app.pendingInviteType = '';
          app.update(() {});
          final fromComposer = await context.pushNamed<bool>('StealthRoom');
          if (!mounted || fromComposer != true) return;
          continue;
        }
        await DuoBoardHostPresence.instance.prepareForIncomingInvite(claim.roomId);
        if (!mounted) return;
        if (claim.humanInviteLanguage != null) {
          DuoBoardHumanPreference.arm(roomId: claim.roomId, language: claim.humanInviteLanguage!);
        }
        app.isGuestSession = true;
        app.inviterUid = claim.ownerUid;
        app.duoRoomId = claim.roomId;
        app.pendingInviteType = 'duo';
        app.update(() {});
        context.pushReplacementNamed('StealthRoom');
        return;
      }
    } finally {
      _duoBoardOpen = false;
    }
  }

  /// 로비 본문 한 벌. 세로가 짧을 때 통째로 스크롤에 담기 위해 갈라 뒀다.
  Widget _buildLobbyBody(FFAppState appState, String displayTime) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(
            children: [
              ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  colors: [_kLobbyCyan, _kLobbyViolet],
                ).createShader(rect),
                blendMode: BlendMode.srcIn,
                child: Text(
                  'StealthVox',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const Spacer(),
              // 👤 등록 정보 — 스텔스룸 아래 줄에 있는 것과 같은 시트다.
              Material(
                color: _kLobbySurfaceHi,
                shape: const CircleBorder(
                  side: BorderSide(color: _kLobbyBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showAccountSheet(context),
                  child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: _kLobbyTextMid,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: _buildTopSegments(),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTimeLeftCard(appState, displayTime),
                const SizedBox(height: 22),
                _buildSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: _buildSectionLabel(_surfaceCopy['languageSection'])),
                          // ⚙️ AI STYLE·TONE은 이 뒤에 있다. 로비 본문에
                          //   두었더니 ENTER 아래로 밀려 안 보였다.
                          //
                          // 👆 [터치 영역] 34×34이라 눌리는 자리가 아이콘보다
                          //   겨우 컸다. 안드로이드 권장 최소가 48이고, 이
                          //   뒤에 있는 설정으로 가는 유일한 문이라 넓힌다.
                          //   옅은 원도 깐다 — 아이콘만 떠 있으면 눌러도 되는
                          //   곳인지 알기 어렵다(Duo 초대 버튼과 같은 처방).
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: _surfaceCopy['aiSettings'],
                            icon: const Icon(
                              Icons.settings_outlined,
                              color: _kLobbyTextMid,
                              size: 20,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: _kLobbySurfaceHi,
                              shape: const CircleBorder(
                                side: BorderSide(color: _kLobbyBorder),
                              ),
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _openAiSettingsSheet,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // 📐 위아래로 쌓는다. 좌우로 나란히 뒀더니 폭이 절반이라
                      //   "(Chat L…"·"Ko…"처럼 라벨도 언어 이름도 잘렸다
                      //   (실기기 확인, 2026-08-27). 방향은 가운데 화살표가
                      //   말한다 — 아래를 가리키면 원어 → 배울 말이다.
                      _buildLangField(
                        _surfaceCopy['languageLabelOrigin'],
                        'Select',
                        appState.chatLangRaw,
                        (val) {
                          setState(() => appState.chatLang = val!);
                          unawaited(DuoBoardPushService
                              .refreshChatLanguageForCurrentMember());
                        },
                        includeOther: true,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Icon(
                          Icons.arrow_downward_rounded,
                          color: _kLobbyTextMid,
                          size: 18,
                        ),
                      ),
                      _buildLangField(
                        _surfaceCopy['languageLabelLearning'],
                        'Select',
                        appState.targetLang,
                        // ⚠️ AI STYLE은 여기서 건드리지 않는다. 비영어로 가면
                        //   그 칸이 시트에서 사라지지만, 저장값은 마지막 영어
                        //   선택 그대로 남겨 뒀다가 English로 돌아왔을 때
                        //   복원한다.
                        (val) => setState(() => appState.targetLang = val!),
                      ),
                      const SizedBox(height: 14),
                      _buildSectionLabel(_surfaceCopy['voiceSection']),
                      const SizedBox(height: 4),
                      _buildVoiceTierSelector(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 12),
          child: _buildEnterButton(),
        ),
        DuoWebMatchEntry(
          openOnArrival: true,
          onOpenRoom: (room) async {
            await context.pushNamed(
              'StealthRoom',
              queryParameters: {
                (room.isHost ? 'hostRoomId' : 'roomId'):
                    serializeParam(room.id, ParamType.String)!,
              },
            );
          },
        ),
        _buildBottomBar(),
      ],
    );
  }
}

// =======================================================
// 📦 [Box 9: DB 매니저 (LobbyBrain) - UI 로직 완벽 분리]
// =======================================================
class LobbyBrain {
  // 💡 마지막으로 remainingTime을 동기화한 사용자 uid (계정 전환 감지용)
  static String? lastSyncedUid;

  // 💡 서버 남은 시간 동기화
  /// 마지막 읽기가 "실패"였는가(문서·필드가 없는 것은 실패가 아니다).
  static bool lastFetchFailed = false;

  static Future<int?> getRemainingTime(User? user) async {
    lastFetchFailed = false;
    if (user == null) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final v = data['remainingTime'];
        if (v is num) return v.toInt();
      }
    } catch (e) {
      lastFetchFailed = true;
      debugPrint("DB Fetch Error: $e");
    }
    return null;
  }

  // 💡 파이어베이스 원격 구성 및 키 호출
  static Future<Map<String, dynamic>> fetchRemoteConfig() async {
    Map<String, dynamic> result = {'apiKey': ''};
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: const Duration(seconds: 0),
        ),
      );
      await remoteConfig.fetchAndActivate();

      result['revenueCatAndroidKey'] = remoteConfig.getString(
        'RevenueCatAndroidKey',
      );
    } catch (e) {
      debugPrint("Remote Config Error: $e");
    }
    return result;
  }

  // 💡 대화방(History) 문서 신규 생성
  static Future<DocumentReference> createHistoryDoc(
    DocumentReference userRef,
  ) async {
    final newHistoryRef = userRef.collection('chat_history').doc();
    await newHistoryRef.set({
      'created_at': FieldValue.serverTimestamp(),
      'is_pinned': false,
      // 세션 생성 당시 언어 식별값 보존(History 동일 언어 판정용)
      'native_lang': FFAppState().chatLang,
      'target_lang': FFAppState().targetLang,
      // 📝 새 방은 검수 대기다(`history_finalize.dart`).
      ...historyDraftSeed(),
    });
    return newHistoryRef;
  }

  // 💡 Duo 초대용 OneLink URL 생성
  static String createDuoInviteLink({
    required String roomId,
    required String inviterId,
    String? customCampaign,
  }) {
    const String baseUrl = 'https://stealthvox.onelink.me/31o1/fipsp75p';
    final Map<String, String> params = {
      'deep_link_value': 'duo_chat',
      'deep_link_sub1': inviterId,
      'deep_link_sub2': roomId,
      'inviter_id': inviterId,
      'room_id': roomId,
      'pid': 'friend_invite',
      'c': customCampaign ?? 'duo_share',
      'af_dp': 'stealthvox://',
      'af_force_deeplink': 'true',
    };
    final Uri uri = Uri.parse(baseUrl).replace(queryParameters: params);
    return uri.toString();
  }

  static Future<String?> generateInviteLinkForCurrentRoom(String roomId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return createDuoInviteLink(
      roomId: roomId,
      inviterId: user.uid,
      customCampaign: 'in_app_share',
    );
  }
}

// =======================================================
// 📦 [Box 10: AppsFlyerManager — Global Deep Link Handler]
// 화면 mounted 여부에 의존하지 않고 Duo 초대 딥링크를 전역 처리한다.
// FFAppState 세팅 후 duoInviteSignal을 발동해 현재 활성 화면이 라우팅한다.
// =======================================================
class AppsFlyerManager {
  static AppsflyerSdk? _instance;
  static bool _isInitialized = false;
  static const MethodChannel _installReferrerChannel = MethodChannel(
    'stealthvox/install_referrer',
  );
  static const String _consumedReferrerKey =
      'duo_consumed_play_install_referrer';
  static const String _completedDuoRoomsKey = 'duo_completed_guest_room_ids';

  /// Duo 초대 딥링크 처리 완료 후 증가하는 신호.
  static final ValueNotifier<int> duoInviteSignal = ValueNotifier<int>(0);
  static final ValueNotifier<int> duoBoardSignal = ValueNotifier<int>(0);
  static const String duoBoardLinkValue = 'duo_board';
  static bool _duoBoardPending = false;
  static const MethodChannel _duoBoardChannel =
      MethodChannel('stealthvox/duo_board_link');
  static bool _duoBoardNativeListening = false;

  static Future<bool> _takeNativeDuoBoardLink({bool emitSignal = true}) async {
    if (!Platform.isAndroid) return false;
    try {
      if (!_duoBoardNativeListening) {
        _duoBoardNativeListening = true;
        _duoBoardChannel.setMethodCallHandler((call) async {
          if (call.method == 'boardLinkAvailable') {
            await _takeNativeDuoBoardLink();
          }
        });
      }
      if (await _duoBoardChannel.invokeMethod<bool>('takeBoardLink') != true) {
        return false;
      }
      return _applyDuoBoardLink(emitSignal: emitSignal);
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint('[DuoBoard] Android direct link: ' + error.code);
      return false;
    }
  }
  static DateTime? _lastDuoBoardLink;

  static bool get hasPendingDuoBoard => _duoBoardPending;

  static bool consumeDuoBoardLink() {
    if (!_duoBoardPending) return false;
    _duoBoardPending = false;
    return true;
  }

  static bool _applyDuoBoardLink({required bool emitSignal}) {
    final now = DateTime.now();
    final previous = _lastDuoBoardLink;
    // The Play callback and AppsFlyer can both report a first launch.
    if (_duoBoardPending ||
        (previous != null && now.difference(previous).inSeconds < 8)) {
      return true;
    }
    _lastDuoBoardLink = now;
    _duoBoardPending = true;
    if (emitSignal) duoBoardSignal.value++;
    return true;
  }

  static final _duoInviteDeferral = DuoInviteDeferral();

  static Object retainDuoInviteOwner({String? roomId}) =>
      _duoInviteDeferral.retain(roomId: roomId);

  static bool get hasDeferredDuoInvite => _duoInviteDeferral.hasWaiting;

  static Future<void> releaseDuoInviteOwner(Object token) async {
    final next = _duoInviteDeferral.release(token);
    if (next == null) return;
    // Let the old widget and any route replacement finish this frame.
    await Future<void>.delayed(Duration.zero);
    await handleDuoDeepLink(next.params);
  }

  /// Google Play가 이번 설치에 기록한 초대를 AppsFlyer/Android 백업 상태보다
  /// 먼저 적용한다. 동일 referrer는 한 번만 소비해 일반 실행 때 재입장하지 않는다.
  static Future<bool> recoverPlayInstallInvite() async {
    if (!Platform.isAndroid) return false;
    if (await _takeNativeDuoBoardLink(emitSignal: false)) return true;
    try {
      // Play Store 서비스가 응답하지 않아도 첫 화면 진입을 영구히 막지 않는다.
      final String? referrer = await _installReferrerChannel
          .invokeMethod<String>('getInstallReferrer')
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
      return await applyPlayInstallInviteReferrer(referrer);
    } catch (e) {
      debugPrint('[AppsFlyerManager] install referrer error: $e');
      return false;
    }
  }

  @visibleForTesting
  static Future<bool> applyPlayInstallInviteReferrer(String? referrer) async {
    if (referrer == null || referrer.isEmpty) return false;
    final params = Uri.splitQueryString(referrer);
    final destination = params['deep_link_value'];
    if (destination != 'duo_chat' && destination != duoBoardLinkValue) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_consumedReferrerKey) == referrer) return false;
    if (!await handleDuoDeepLink(params, emitSignal: false)) return false;
    await prefs.setString(_consumedReferrerKey, referrer);
    debugPrint('[AppsFlyerManager] Play install referrer applied: $destination');
    return true;
  }

  /// 저장/복원된 초대가 아직 서버에 존재하는 활성 방인지 확인한다.
  /// 네트워크 오류는 입장 화면의 기존 재시도 경로에 맡기기 위해 유효로 취급한다.
  static Future<bool> validatePendingDuoInvite() async {
    if (FFAppState().pendingInviteType != 'duo' ||
        FFAppState().duoRoomId.isEmpty) return false;
    final roomId = FFAppState().duoRoomId;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('duo_sessions')
          .doc(roomId)
          .get(const GetOptions(source: Source.server));
      final data = snap.data();
      final valid = snap.exists && data?['isDuoEnabled'] == true;
      if (!valid && FFAppState().duoRoomId == roomId) {
        clearPendingDuoInvite();
        debugPrint(
          '[AppsFlyerManager] stale Duo invite cleared - roomId: $roomId',
        );
      }
      return valid;
    } catch (e) {
      debugPrint('[AppsFlyerManager] invite validation deferred: $e');
      return true;
    }
  }

  static void clearPendingDuoInvite() {
    FFAppState().isGuestSession = false;
    FFAppState().inviterUid = '';
    FFAppState().duoRoomId = '';
    FFAppState().pendingInviteType = '';
    FFAppState().update(() {});
  }

  /// 게스트가 실제로 소비했거나 종료한 Duo 방을 기록한다.
  /// AppsFlyer가 동일 초대를 재전달하더라도 Intro에서 다시 열리지 않게 한다.
  static Future<void> markDuoInviteCompleted(String? roomId) async {
    if (roomId == null || roomId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final completedRoomIds = List<String>.from(
        prefs.getStringList(_completedDuoRoomsKey) ?? [],
      );
      completedRoomIds.remove(roomId);
      completedRoomIds.add(roomId);
      if (completedRoomIds.length > 20) {
        completedRoomIds.removeRange(0, completedRoomIds.length - 20);
      }
      await prefs.setStringList(_completedDuoRoomsKey, completedRoomIds);
      debugPrint(
        '[AppsFlyerManager] completed Duo room recorded - roomId: $roomId',
      );
    } catch (e) {
      debugPrint('[AppsFlyerManager] failed to record completed Duo room: $e');
    }
  }

  static Future<void> initialize({
    required String devKey,
    required String appId,
  }) async {
    if (_isInitialized) return;
    try {
      final AppsFlyerOptions options = AppsFlyerOptions(
        afDevKey: devKey,
        appId: appId,
        showDebug: false,
        timeToWaitForATTUserAuthorization: 60,
      );

      _instance = AppsflyerSdk(options);

      _instance!.onInstallConversionData((res) => _routeCallback(res, isInstall: true));
      _instance!.onAppOpenAttribution((res) => _routeCallback(res));

      _instance!.onDeepLinking((DeepLinkResult dp) {
        if (dp.status == Status.FOUND) {
          try {
            final clickEvent = dp.deepLink?.clickEvent;
            final params = clickEvent == null
                ? <String, dynamic>{}
                : Map<String, dynamic>.from(clickEvent);
            if (dp.deepLink?.deepLinkValue != null) {
              params['deep_link_value'] = dp.deepLink!.deepLinkValue!;
            }
            handleDuoDeepLink(params);
          } catch (e) {
            debugPrint('[AppsFlyerManager] onDeepLinking error: $e');
          }
        }
      });

      await _instance!.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );

      _isInitialized = true;
    } catch (e) {
      debugPrint('[AppsFlyerManager] init error: $e');
    }
  }

  static void _routeCallback(dynamic res, {bool isInstall = false}) {
    try {
      if (res == null) return;
      final Map<dynamic, dynamic> raw = res as Map<dynamic, dynamic>;
      if ((raw['status']?.toString() ?? '') != 'success') return;
      final dynamic payload = raw['data'] ?? raw;
      if (payload == null) return;
      final params = Map<String, dynamic>.from(payload as Map);
      if (isInstall &&
          params['deep_link_value'] == duoBoardLinkValue &&
          params['is_first_launch'].toString().toLowerCase() != 'true') {
        return;
      }
      handleDuoDeepLink(params);
    } catch (e) {
      debugPrint('[AppsFlyerManager] callback error: $e');
    }
  }

  /// Duo 초대 딥링크를 전역 처리한다.
  static Future<bool> handleDuoDeepLink(
    Map<String, dynamic> params, {
    bool emitSignal = true,
  }) async {
    Map<String, dynamic> deepLinkData = {};
    if (params['deepLink'] is String) {
      try {
        deepLinkData =
            jsonDecode(params['deepLink'] as String) as Map<String, dynamic>;
      } catch (_) {}
    } else if (params['deepLink'] is Map) {
      deepLinkData = Map<String, dynamic>.from(params['deepLink'] as Map);
    }

    final String? deepLinkValue = params['deep_link_value']?.toString() ??
        deepLinkData['deep_link_value']?.toString();
    if (deepLinkValue == duoBoardLinkValue) {
      return _applyDuoBoardLink(emitSignal: emitSignal);
    }
    if (deepLinkValue != 'duo_chat') return false;

    final String? inviterId = params['deep_link_sub1']?.toString() ??
        deepLinkData['deep_link_sub1']?.toString() ??
        params['inviter_id']?.toString() ??
        deepLinkData['inviter_id']?.toString() ??
        params['inviterId']?.toString() ??
        params['af_sub1']?.toString();

    final String? roomId = params['deep_link_sub2']?.toString() ??
        deepLinkData['deep_link_sub2']?.toString() ??
        params['room_id']?.toString() ??
        deepLinkData['room_id']?.toString() ??
        params['duo_room_id']?.toString() ??
        deepLinkData['duo_room_id']?.toString() ??
        params['duoRoomId']?.toString() ??
        deepLinkData['duoRoomId']?.toString() ??
        params['roomId']?.toString() ??
        params['af_sub2']?.toString();

    if (inviterId == null ||
        inviterId.isEmpty ||
        roomId == null ||
        roomId.isEmpty) {
      debugPrint('[AppsFlyerManager] handleDuoDeepLink: missing params');
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final completedRoomIds =
          prefs.getStringList(_completedDuoRoomsKey) ?? const <String>[];

      if (completedRoomIds.contains(roomId)) {
        debugPrint(
          '[AppsFlyerManager] replayed completed Duo invite ignored - roomId: $roomId',
        );
        return false;
      }

      if (FFAppState().isGuestSession &&
          FFAppState().pendingInviteType == 'duo' &&
          FFAppState().duoRoomId == roomId) {
        debugPrint(
          '[AppsFlyerManager] duplicate pending Duo invite ignored - roomId: $roomId',
        );
        return true;
      }

      final invite = DeferredDuoInvite(inviterId: inviterId, roomId: roomId);
      if (_duoInviteDeferral.deferIfBusy(invite)) return true;
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      if (_duoInviteDeferral.deferIfBusy(invite)) return true;
      await DuoBoardHostPresence.instance.prepareForIncomingInvite(roomId);
      // A Duo screen may have opened while auth or board work was awaiting.
      if (_duoInviteDeferral.deferIfBusy(invite)) return true;
      FFAppState().isGuestSession = true;
      FFAppState().inviterUid = inviterId;
      FFAppState().duoRoomId = roomId;
      FFAppState().pendingInviteType = 'duo';
      FFAppState().update(() {});
      debugPrint(
        '[AppsFlyerManager] Duo invite ready - roomId: $roomId, signal++',
      );
      if (emitSignal) duoInviteSignal.value++;
      return true;
    } catch (e) {
      debugPrint('[AppsFlyerManager] handleDuoDeepLink error: $e');
      return false;
    }
  }
}
