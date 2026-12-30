import '/custom_code/services/secure_ai_gateway.dart';
import '/custom_code/services/practice_match.dart';
// Automatic FlutterFlow imports
import '/custom_code/services/taste_trial.dart';
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import '/custom_code/services/debug_stt_inject.dart';
import 'package:flutter/material.dart';
import 'pronunciation_practice.dart';
import '../services/practice_ui_copy.dart';
import '../services/study_practice_audio.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// 📦 [Box 1: Imports 및 패키지]
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:record/record.dart';
import '/custom_code/services/completion_budget.dart';
import '/custom_code/services/transcript_text_clean.dart';
import '/custom_code/services/mic_record_config.dart';
import 'package:audioplayers/audioplayers.dart' hide Source;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/rendering.dart'; // RenderAbstractViewport (읽기 스크롤)
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import '/custom_code/services/practice_speech_endpoint.dart';
import '/custom_code/services/practice_turn_preparation.dart';
import 'routine_mode_scenario_talk.dart' show TtsCache;
import '/custom_code/actions/billing_ticker.dart';
import '/custom_code/actions/billing_idle_mixin.dart';
import '/custom_code/services/ai_style.dart';
import '/custom_code/services/origin_restoration.dart';
import '/custom_code/services/origin_restoration_runner.dart';
import '/custom_code/services/origin_language_session.dart'
    show detectOriginScript, koreanLanguageDisplayName, textContradictsLanguage;
import '/custom_code/services/history_finalize.dart';
import 'history_guidance.dart';
import '/custom_code/services/free_talk_history_flip.dart';
import '/custom_code/services/openai_transcribe_service.dart';
import '/custom_code/services/tts_model_policy.dart';
import '/custom_code/services/voice_ids.dart';
import '/custom_code/services/deepgram_prewarm_session.dart'
    show deepgramLanguageCode;
import '/custom_code/services/transcript_repair_guard.dart';
import 'alt_style_popup.dart';
import 'native_expression_popup.dart';
import 'practice_partner_voice_dialog.dart';
import '/custom_code/services/system_ui_language.dart';
import '/custom_code/services/native_expression.dart';
import '/custom_code/services/alt_style.dart';
import '/custom_code/services/study_trial.dart';
import '/custom_code/services/study_trial_audio.dart';
import '/custom_code/services/audio_silence_analyzer.dart';
import '/custom_code/services/chirp_pause_markup.dart';
import '/custom_code/services/snap_echo_voice.dart';
import '/custom_code/services/breath_echoing_engine.dart';
import '/custom_code/services/breath_segment.dart';
import '/custom_code/services/p2_voice_styles.dart';
import '/custom_code/services/speech_reconstruction.dart';
import '/custom_code/services/duo_study_state.dart';
import '/custom_code/services/duo_original_voice.dart';
import '/custom_code/services/azure_practice_locale.dart';
import '/custom_code/services/history_text_model.dart';
import '/custom_code/services/talk_ui_localization.dart';
import '/custom_code/services/origin_surface_localization.dart';
import '/custom_code/services/voice_tier.dart';
import '/custom_code/services/step2_native_render.dart';
import '/custom_code/services/duo_final_transcription.dart';
import '/custom_code/services/duo_final_transcription_runner.dart';
import '/custom_code/services/duo_canonical.dart';
import '/custom_code/services/duo_segment_split.dart';
import '/custom_code/services/study_access.dart';
import 'package:url_launcher/url_launcher.dart'; // 쇼츠 방 출처 링크
import '/custom_code/services/pcm_audio_utils.dart'
    show kStealthVoxSttSampleRate, pcm16DurationMs, pcm16ToWav;

// ════════════════════════════════════════════════════════════════════
// 🌬️ [P3-BREATH] Breath Echoing이 쓰는 값. **한곳에만 둔다.**
// ════════════════════════════════════════════════════════════════════

/// P3가 처음 열릴 때의 보이스. 에코잉이 기본 모드라 그 목록의 첫 칸을 든다 —
/// 목록에 없는 값을 들고 열면 어느 칸도 켜지지 않은 채 소리만 난다.
const String _kBreathVoice = _kP3FemaleVoice;

/// 🎵 낭독 패턴. Voice Lab의 Smooth Jazz 한 벌과 달리 **훈련 모드마다**
/// 갈린다.
///   · 에코잉  — Sing-Song Flow (호흡마다 끊어 따라 읽기)
///   · 쉐도잉  — Story Melody  (이야기하듯 이어 읽어 얹어 말하기)
/// id가 다르므로 캐시 칸도 따로 선다. 모드를 오가도 이미 받은 소리는 남는다.
P2VoiceStyle _p3StyleFor(P3PracticeMode mode) =>
    mode == P3PracticeMode.echoing ? kP3SpeakingStyle : kP3ShadowingStyle;

/// 훈련 전용 캐시 칸. 스타일 id가 달라 Lab이 만들어 둔 소리와도, 두 모드끼리도
/// 섞이지 않는다.
String _p3CacheNamespaceFor(P3PracticeMode mode, String voice) =>
    TtsModelPolicy.cacheNamespace(
      TtsWorkload.expressiveStudy,
      'p2_wav_${_p3StyleFor(mode).id}_${kP2StyleInstructionVersion}_$voice',
    );

String get _historyListenTtsModel => TtsModelPolicy.conversation.model;
const String _historyListenTtsVoice = kVoiceFemale;
String get _historyPracticeTtsModel => TtsModelPolicy.expressiveStudy.model;
const String _historyPracticeAiVoice = kVoiceFemale;
const String _historyPracticeUserVoice = kVoiceMale;
const Color _p3ShadowingAccentColor = Color(0xFF818CF8);
const Color _p3PracticeSurfaceColor = Color(0xFF1C1C1C);
const Color _p3PracticeBorderColor = Color(0x22FFFFFF);
const Color _p3BreathAccentColor = Color(0xFF7DD3FC);

/// ⚡ [SNAP-ECHO] Snap Echoing의 호흡. 글자를 쪼개지 않고 TTS가 쉬는 자리
/// (문장부호·줄 끝, 영어 Gemini는 프롬프트의 호흡 단위)를 소리의 무음으로
/// 찾아 자른다. 단위 안의 자연스러운 짧은 틈은 자르지 않는다.
/// [maxBreathMs]는 쉼이 드물 때의 안전판이다. 실기기에서 조정할 값이다.
const BreathAnalysisConfig _kSnapEchoBreathConfig = BreathAnalysisConfig(
  minBreathMs: 600,
  maxBreathMs: 5000,
  minSplitSilenceMs: 60,
);

/// 🗣️ [P3-VOICE] 에코잉·쉐도잉은 어느 언어든 Chirp 3 HD 대표 목소리 둘 중에서
/// 고른다. OpenAI 음성 이름을 빌리지 않고 Gateway 전용 ID를 보낸다 — 서버가
/// 배울 언어의 Leda(여성) / Charon(남성)으로 바꾼다.
const String _kP3FemaleVoice = 'google-female';
const String _kP3MaleVoice = 'google-male';
const List<String> _kP3Voices = <String>[_kP3FemaleVoice, _kP3MaleVoice];

/// 의미단위 낭독의 공통 뼈대. 무엇을 한 덩어리로 볼지, 덩어리 안을 어떻게
/// 붙일지까지만 정한다. **덩어리 사이를 어떻게 다룰지는 아래 두 낭독 방식이
/// 갈라서 정한다.**
///
/// 속도는 목표가 아니라 결과라서 배속 숫자를 지시하지 않는다. 숫자를 앞에 두면
/// 모델이 느리게 읽기부터 집행해 밋밋하게 늘어지고 리듬이 뒤로 밀린다.

/// 학습용 — 구간을 **의도적으로 벌려** 따라 하기 쉽게 만든다.

enum _HistoryPreparationStage {
  idle,
  pending,
  canonicalBuilding,
  canonicalApplied,
  restoring,
  ready,
  failed,
  timedOut,
}

/// 원어민식 — 중요하지 않은 곳은 **흘려 붙이고** 핵심만 세운다.

/// 📦 [Box 2: 위젯 클래스 선언부]
class ChatHistoryMaster extends StatefulWidget {
  const ChatHistoryMaster({
    Key? key,
    this.width,
    this.height,
    required this.historyDoc,
    this.allowDuoGuestStudyPreview = false,
    this.studyTrial = false,
  }) : super(key: key);

  final double? width;
  final double? height;
  final DocumentReference historyDoc;

  /// 초대받은 익명 게스트가 통화 직후 받는 5분 공부방 체험.
  /// 일반 History 진입에는 전달하지 않으므로 무료 권한이 다른 방으로 새지 않는다.
  final bool allowDuoGuestStudyPreview;

  /// 🎟️ 인트로 "공부방 체험"으로 받은 사본. 이 방 하나만 5분간 연다 —
  /// 다른 대화로 옮기는 앞뒤 버튼과 방 지우기는 그리지 않는다.
  final bool studyTrial;

  @override
  _ChatHistoryMasterState createState() => _ChatHistoryMasterState();
}

class _ChatHistoryMasterState extends State<ChatHistoryMaster>
    with SingleTickerProviderStateMixin, BillingIdleMixin<ChatHistoryMaster> {
  // 📦 [Box 3: 상태 변수 - 기본 UI 및 로딩]
  OriginSurfaceCopy get _surfaceCopy => OriginSurfaceCopy.forSystemLocale();

  bool isPracticeMode = false;
  bool isPaused = false;
  double _fontScale = 1.0;

  /// 🌐 언어 표시 모드. 숫자가 가리키는 것은 **언어 이름이 아니라 필드**다.
  ///   0 = 배울글(`translated_text`) + 원문(`original_text`)
  ///   1 = 배울글만  (LearnLang = 방 문서 `target_lang`)
  ///   2 = 원문만    (ChatLang  = 방 문서 `native_lang`)
  /// 예전 주석은 "0=영어+한글, 1=영어만, 2=한글만"이었는데, 그건 ChatLang이
  /// 한국어이고 LearnLang이 영어인 사람만 맞는 말이다.
  int _langDisplayMode = 0;

  /// 이 History 세션 생성 당시 저장된 언어 식별값.
  /// 레거시(구버전) 문서엔 없으므로 null → 텍스트 동일성 fallback으로 판정한다.
  /// 전역 FFAppState 값을 쓰지 않으므로, 이후 언어 설정을 바꿔도 과거 기록은 안전하다.
  String? _sessionNativeLang;
  String? _sessionTargetLang;

  /// 언어 식별값 정규화: 대소문자·앞뒤 공백 차이를 흡수한다.
  String _normLangCode(String v) => v.trim().toLowerCase();

  /// 텍스트 정규화(레거시 fallback 비교용): 대소문자·연속 공백 차이를 흡수한다.
  String _normLangText(String v) =>
      v.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// 🏷️ [LANG-LABEL] 언어 토글 버튼의 툴팁.
  ///
  /// 방 문서에 저장된 ChatLang(`native_lang`)·LearnLang(`target_lang`)으로
  /// 짓는다. 표는 `koreanLanguageDisplayName` 하나뿐이다.
  ///
  /// 옛 기록에는 두 필드가 없다. 그때는 언어 이름 대신 필드가 무엇인지로
  /// 적는다 — 없는 언어 이름을 지어내는 것보다 낫다.
  String _langToggleTooltip() {
    final String chat = (_sessionNativeLang ?? '').trim();
    final String learn = (_sessionTargetLang ?? '').trim();
    if (chat.isEmpty || learn.isEmpty) {
      return _langDisplayMode == 0
          ? '배울글만 보기'
          : _langDisplayMode == 1
              ? '원문만 보기'
              : '원문+배울글 보기';
    }
    final String chatName = koreanLanguageDisplayName(chat);
    final String learnName = koreanLanguageDisplayName(learn);
    return _langDisplayMode == 0
        ? '$learnName만 보기'
        : _langDisplayMode == 1
            ? '$chatName만 보기'
            : '$chatName+$learnName 보기';
  }

  /// 이 세션이 동일 언어(Origin=Target)인지 — 기록별 언어값 기준.
  /// 기록에 Origin/Target 언어값이 모두 있으면 그것으로 판정하고,
  /// 없으면 null을 반환해 호출부가 텍스트 동일성 fallback으로 위임하게 한다.
  bool? get _recordSameLang {
    final n = _sessionNativeLang;
    final t = _sessionTargetLang;
    if (n != null && n.trim().isNotEmpty && t != null && t.trim().isNotEmpty) {
      return _normLangCode(n) == _normLangCode(t);
    }
    return null;
  }

  bool isLoadingRoom = true;
  String roomName = "";
  late Stream<QuerySnapshot> _messagesStream;
  Timer? _messageSnapshotFallbackTimer;
  List<DocumentSnapshot>? _messageFallbackDocs;
  bool _messageSnapshotSeen = false;
  bool _messageFallbackBusy = false;
  String? _messageLoadError;
  _HistoryPreparationStage _duoPreparationStage = _HistoryPreparationStage.idle;
  String _duoPreparationDetail = '';
  int _duoPreparationGeneration = 0;
  static const Duration _duoPreparationTimeout = Duration(minutes: 4);

  /// 🔎 [계측 전용] 이 State 한 벌을 가리키는 값. 화면이 갈아 끼워지면
  ///   달라진다 — `!mounted` 탈출이 "죽은 판"에서 난 것인지 가리는 열쇠다.
  late final String _instanceId = identityHashCode(this).toRadixString(16);

  /// 🔎 [계측 전용] dispose 뒤에는 `widget`을 건드리지 않으려고 미리 잡아 둔다.
  String _historyId = '';

  /// 상단 제목에 쓸 표시명. **저장값은 절대 건드리지 않는다** — `room_name`은
  /// 과거 문서의 분류 키라, 히스토리 필터와 모드 추론(`_inferHistoryMode`)이
  /// 이 문자열을 그대로 읽는다. 바꾸면 옛 대화가 미분류로 떨어진다.
  ///
  /// 표시명은 Free Talk → Anyone → Circle Talk, Roleplay → Scenario Talk으로
  /// 바뀌어 왔는데 저장된 이름은 그대로라, 옛 방을 열면 옛 이름이 떴다.
  /// "Anyone · 회사 동료"처럼 뒤에 붙은 설명은 살린다.
  /// 🎞️ 쇼츠 링크로 만든 방. room_name은 시나리오톡과 같아(모드 분기가 그
  ///   이름을 본다) `source`로 가른다. 목록의 Shorts 칩과 같은 기준이다.
  bool get _isShortsRoom => _cachedRoomData?['source'] == 'shorts';

  String _displayRoomTitle(String raw) {
    if (_isShortsRoom) return 'Shorts';
    final name = raw.trim();
    if (name.isEmpty) return name;

    var head = name;
    var suffix = '';
    final sep = name.indexOf('·');
    if (sep >= 0) {
      head = name.substring(0, sep).trim();
      suffix = name.substring(sep + 1).trim();
    }

    final String display;
    if (head.contains('Anyone') ||
        head.contains('Free Talk') ||
        head.contains('Circle Talk')) {
      display = 'Circle Talk';
    } else if (head.contains('Roleplay') || head.contains('Scenario')) {
      display = 'Scenario Talk';
    } else {
      display = head.replaceAll(' Mode', '');
    }
    return suffix.isEmpty ? display : '$display · $suffix';
  }

  bool _isEnteringPractice = false;
  bool _isOpeningAdjacentHistory = false;
  int _openingHistoryOffset = 0;
  Map<String, dynamic>? _cachedRoomData;

  // 📦 [Box 4: 상태 변수 - Shadowing 상태 머신]
  ShadowingPhase _phase = ShadowingPhase.idle;
  SentenceVariant _selectedVariant = SentenceVariant.mySpeech;

  /// 🗣️ [MY-ENGLISH] 대화 소재로 지은 말하기 연습용 확장 스피치 한 벌.
  String _mySpeech = "";

  /// 🇺🇸 [NATIVE-ENGLISH] 같은 의미를 미국식 사고 배열로 다시 세운 한 벌.
  String _nativeEnglish = "";

  /// Native English 자리에 한글이 남아 있으면 만들다 만 값이다.
  static final RegExp _hangul = RegExp(r'[가-힣ᄀ-ᇿ㄰-㆏]');
  // 🔧 [STAMPEDE-FIX] 같은 청크에 대한 동시 API 호출 방지
  // key: chunk index, value: 진행 중인 audio fetch Future
  final Map<int, Future<Uint8List?>> _inFlightChunkFetch = {};
  final Map<String, Future<Uint8List?>> _breathPcmInFlight = {};
  // 모든 연속 TTS 요청은 동일한 요청 키로 하나의 네트워크 Future를 공유한다.
  final Map<String, Future<Uint8List?>> _openAiTtsInFlight = {};
  List<PracticeChunk> _chunks = [];
  int _currentChunkIdx = 0;
  bool _isPlayingFullUser = false;
  int _fullUserPlayIdx = 0;
  final Map<String, Uint8List> _fullAIAudioCache = {};
  bool _isListening = false;
  Timer? _utteranceSafetyTimer;

  // 🆕 [TUTOR] 양측 대화 자동 재생 모드 상태 변수
  bool _isTutorPlaying = false;
  List<Map<String, dynamic>> _tutorLines = [];
  AudioPlayer? _tutorAudioPlayer;

  // 🆕 [BOX-30] 시작 화면 표시 여부 (true이면 You/AI 선택 화면, false이면 진행 중)
  bool _tutorAwaitingStart = true;
  // 🆕 [BOX-32] 역할 스왑 플래그 (true이면 HOST↔USER 동적 반전)
  bool _swapRoles = false;
  bool _preferOriginalVoice = false;
  bool _partnerVoicePromptInProgress = false;
  Future<void>? _originalVoiceGrantReady;
  Map<String, dynamic>? _originalVoiceGrant;
  StreamSubscription? _originalVoiceGrantSub;
  String? _originalVoiceOwner;
  bool _originalVoiceBlocked = false;
  DateTime? _savedOriginalVoiceUntil;
  Timer? _originalVoiceExpiryTimer;
  AppLifecycleListener? _originalVoiceLifecycle;
  final _savedOriginalClips = <String>{};
  final _originalClipDownloads = <String, Future<Uint8List?>>{};
  File? _practiceOriginalPlaybackFile;
  int _practicePlaybackRequest = 0;
  // 🆕 [BOX-31] AI 청크 발화 중 (헤더 인디케이터용)
  bool _tutorAiSpeaking = false;
  // 🆕 [BOX-31] 유저 녹음 중 (헤더 인디케이터용)
  bool _tutorUserRecording = false;
  // 🆕 [BOX-34] 완료 후 전체 통합 재생 중 여부
  bool _tutorPlayingFullback = false;
  Completer<void>? _practiceFullbackCancellation;
  AudioPlayer? _practiceRetryPlayer;
  // 역할 선택 말풍선
  bool _showRoleBubble = false;
  Timer? _roleBubbleTimer;
  // 아이콘 선택 유도 깜박 애니메이션
  late AnimationController _blinkController;
  late Animation<double> _blinkOpacity;

  // 에코링 팝업 오버레이
  Timer? _echoingOverlayTimer;

  // 📦 [Box 4-B: 양방향 턴제 연습 엔진 상태]
  int currentIndex = 0;

  bool _isAutoRecording = false;
  Timer? _silenceTimer;
  bool _autoVadPollBusy = false;
  (int, int)? _practicePrefetchedPartner;
  static const _roleDiagnosticsEnabled =
      bool.fromEnvironment('ROLE_PRACTICE_DIAGNOSTICS');
  final _roleDiagClock = Stopwatch();
  final _roleDiagEvents = <String>[];
  int? _roleDiagLastVoiceMs;

  void _roleDiag(String event, {int? value}) {
    if (!_roleDiagnosticsEnabled) return;
    final row = '${_roleDiagClock.elapsedMilliseconds}ms turn=${currentIndex + 1}'
        ' $event${value == null ? "" : " ms=$value"}';
    if (_roleDiagEvents.length == 80) _roleDiagEvents.removeAt(0);
    _roleDiagEvents.add(row);
    debugPrint('[RolePracticeDiag] $row');
  }

  Future<void> _copyRoleDiag() async {
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    if (_roleDiagEvents.isEmpty) {
      _showRoomEntryToast(ko ? '먼저 한 줄을 연습해 주세요.' : 'Practice a line first.');
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(
        text: ['StealthVox 285 | Role Practice Timing | no audio or text',
          ..._roleDiagEvents].join('\n'),
      ));
      if (mounted) _showRoomEntryToast(ko ? '진단 로그를 복사했어요.' : 'Diagnostics copied.');
    } catch (_) {
      if (mounted) _showRoomEntryToast(ko ? '복사하지 못했어요.' : 'Could not copy diagnostics.');
    }
  }
  bool _hasSpoken = false;

  // The phone mic is used when Bluetooth SCO management is disabled. The old
  // -25 dBFS threshold could miss normal speech when the phone was farther away.

  /// 못 만든 이유. null이면 실패한 적이 없다. 카드에 그대로 뜬다.
  String? _mySpeechError;
  // 다시 읽어 달라는 힌트
  bool _showRetryHint = false;
  bool _practiceMicStarting = false;
  bool _practiceRetrying = false;

  bool _samePracticeTurn(int index, int request) =>
      mounted &&
      isPracticeMode &&
      !isPaused &&
      _phase == ShadowingPhase.turnPractice &&
      !_tutorAwaitingStart &&
      currentIndex == index &&
      index < _tutorLines.length &&
      _practicePlaybackRequest == request &&
      !_isAiTurn(_tutorLines[index]);

  // 🆕 [P2-INDICATOR] AI 청크 발화 중 여부 (인디케이터 빛남용)
  bool _aiChunkPlaying = false;
  // AI TTS 로딩 중 (재생 전 Thinking... 표시용)
  bool _aiChunkLoading = false;
  // 🆕 [P2-INDICATOR] AI 다시 듣기 모드 (true이면 끝나도 마이크 자동 ON 안 함)
  bool _isReplayMode = false;

  // P3 한 문장 의미단위 쉐도잉 상태.
  /// 📜 [P3-READ-SCROLL] 본문 패널의 자리를 재는 데 쓴다.
  final GlobalKey _p3SentenceKey = GlobalKey();

  /// 📜 [P3-READ-SCROLL] 본문 **아래** 컨트롤 묶음([AI]·[ECHO]·[SHADOW]
  /// 듣기와 Stop). 다 읽었을 때 여기까지 화면에 들어와야 한다.
  final GlobalKey _p3ControlsKey = GlobalKey();

  /// 손으로 스크롤한 뒤에는 자동으로 밀지 않는다. 읽는 자리를 직접 잡은
  /// 사람과 싸우면 안 된다. 다음 Start에서 다시 열린다.
  bool _p3AutoScrollBlocked = false;
  StreamSubscription<Duration>? _p3ShadowPositionSub;
  StreamSubscription<Duration>? _p3ShadowDurationSub;

  // 🆕 [CHUNK-PRACTICE] 의미단위 연습 모드 상태
  bool _practicingNativeEnglish =
      false; // false = My English, true = Native English
  bool _isBuildingMySpeech = false; // 🗣️ [MY-ENGLISH] 만드는 중
  bool _isBuildingNativeEnglish = false; // 🇺🇸 [NATIVE-ENGLISH] 만드는 중
  /// 이 방의 저장 모드. 학습 경로 카드를 무엇까지 띄울지 여기서 가른다.
  String _cachedRoomMode = '';
  bool _isPlayingFullAI = false; // 전체 AI 듣기 진행 중
  Timer? _nativeEnglishRevealTimer;
  final ScrollController _chunkScrollController = ScrollController();
  final Map<int, GlobalKey> _itemKeys = {};
  // 🆕 [BOX-34-SCROLL] Practice 화면 스크롤 컨트롤러 & 아이템 키
  final ScrollController _practiceScrollController = ScrollController();
  final Map<int, GlobalKey> _practiceItemKeys = {};
  final Map<int, GlobalKey> _nativeEnglishItemKeys = {};

  // 🆕 [NATIVE-UNITS] Native English 문장의 의미단위 콜앤리스폰 연습
  List<String> _nativeEnglishUnits = [];
  int _nativeEnglishUnitIdx = -1;
  bool _nativeEnglishUnitAIPlaying = false;

  // 📦 [Box 5: 상태 변수 - 오디오 플레이어 및 마이크]
  late AudioPlayer audioPlayer;
  bool isPlaying = false;
  late AudioRecorder appAudioRecorder;
  BytesBuilder _pcmBuffer = BytesBuilder();

  // 📦 [Box 5-3: Deepgram 웹소켓 (utterance_end 감지 전용)]
  WebSocket? _dgSocket;
  StreamSubscription? _dgSubscription;
  StreamSubscription? _micStreamSub;

  // 🔧 Subscription 누수 방지용 변수
  StreamSubscription? _playerStateSub;
  StreamSubscription? _playerCompleteSub;

  // 📦 [Box 6: 상태 변수 - DB 캐시 및 튜터링 팝업]
  List<DocumentSnapshot> _cachedDocs = [];

  /// 📚 [SOURCE / CANONICAL] 공부방이 그리는 줄만 남긴다.
  ///
  /// 듀오 정리가 추려낸 줄은 **지워지지 않고** `study_state`만 바뀐 채
  /// 컬렉션에 남아 있다(2026-08-28부터). 화면·연습·배울글·교정 문맥이 모두
  /// 이 목록 하나를 보므로, 들어오는 입구에서 한 번만 거른다.
  ///
  /// 값이 없는 옛 문서는 그대로 보인다 — 마이그레이션이 필요 없다.
  List<DocumentSnapshot> _visibleMessages(List<DocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data();
      if (data is! Map<String, dynamic>) return true;
      return isStudyVisible(data[kStudyStateField]);
    }).toList();
  }

  final Map<String, Future<bool>> _targetTranslationInFlight =
      <String, Future<bool>>{};

  /// 배울글 요청은 한 번에 이만큼만 나간다. 확정 직후 빈 줄이 100개면
  /// 100개가 한꺼번에 나가 429·타임아웃으로 줄줄이 실패했다. 나머지는 줄을
  /// 서고, 화면에는 그대로 "번역 중"으로 보인다.
  static const int _kTargetConcurrency = 4;
  int _targetSlotsBusy = 0;
  final List<Completer<void>> _targetSlotWaiters = <Completer<void>>[];

  Future<bool> _runInTargetSlot(Future<bool> Function() task) async {
    if (_targetSlotsBusy < _kTargetConcurrency) {
      _targetSlotsBusy++;
    } else {
      final waiter = Completer<void>();
      _targetSlotWaiters.add(waiter);
      await waiter.future; // 자리는 내놓는 쪽이 넘겨준다
    }
    try {
      if (!mounted) return false; // 줄 서 있는 사이 화면을 떠났다
      return await task();
    } finally {
      if (_targetSlotWaiters.isNotEmpty) {
        _targetSlotWaiters.removeAt(0).complete();
      } else {
        _targetSlotsBusy--;
      }
    }
  }

  /// 요청을 보냈다가 실패한 종류. 자동 재시도 중에도 이 값은 남겨, StreamBuilder
  /// 재빌드가 즉시 같은 요청을 다시 보내는 고리를 막는다.
  /// `no_key`·`locked`는 요청 전에 찍힌 것이라 조건이 풀리면 저절로 다시 돈다.
  static const Set<String> _kRequestFailureKinds = <String>{
    'auth',
    'quota',
    'server',
    'http',
    'network',
    'empty',
  };

  /// 일시적인 네트워크·서버·요청량 실패만 세 번까지 천천히 재시도한다.
  /// 인증 오류와 빈 응답은 기다려도 나아질 근거가 없어 사용자의 명시적 재시도만
  /// 받는다. 5초 → 20초 → 60초 뒤에도 안 되면 실패 배지에 남는다.
  static const Set<String> _kRetryableTargetFailureKinds = <String>{
    'quota',
    'server',
    'http',
    'network',
  };
  static const List<Duration> _kTargetRetryDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 20),
    Duration(minutes: 1),
  ];
  final Map<String, int> _targetRetryAttempts = <String, int>{};
  final Map<String, Timer> _targetRetryTimers = <String, Timer>{};

  /// 타겟 문장을 끝내 못 만든 줄. docId → 실패 종류(`_targetFailureLabel` 참고).
  ///
  /// 예전에는 실패가 아무 데도 남지 않았다. 화면에서는 원문만 있는 줄이 정상인
  /// 줄과 똑같이 보였고, 연습에 들어가면 그 줄은 말없이 빠졌다(`_enterShadowingFromRoom`).
  /// 어느 쪽도 사용자에게 이유를 알려주지 않았다. 여기 남겨서 말풍선에 배지를
  /// 띄우고 다시 시도할 수 있게 한다.
  final Map<String, String> _targetFailures = <String, String>{};

  // ── ✏️ [HISTORY-EDIT] 최종 원고 검수 ────────────────────────────────────
  //   대화가 끝나면 이 화면이 **공부할 대화를 마지막으로 정리하는 자리**다.
  //   확정(`history_finalize.dart`) 전까지 원문을 고치고 지울 수 있고, 확정한
  //   원문 하나만이 그 뒤 모든 학습 자료의 재료가 된다.

  /// 지금 편집 중인 줄. **한 번에 한 줄만 연다** — 여러 줄을 동시에 열면
  /// 저장 안 한 글이 화면 곳곳에 남는다.
  String? _editingDocId;
  final TextEditingController _editController = TextEditingController();
  bool _isSavingEdit = false;
  bool _isFinalizing = false;

  /// 이 방이 아직 검수 중인가. 편집이 열리고 AI 생성은 전부 막힌다.
  bool get _historyIsDraft => historyEditAllowed(_cachedRoomData);

  String _apiKey = "";
  // 화면을 오래 열어 두면 토큰이 만료돼 401이 난다 — 주기적으로 새로 받는다.
  late final GatewayTokenKeeper _gatewayKeeper = GatewayTokenKeeper((token) {
    if (mounted && token.isNotEmpty && token != _apiKey) {
      setState(() => _apiKey = token);
    }
  });
  String _deepgramKey = "";
  Future<void>? _remoteConfigFuture;
  String? activeAppDocId;
  bool isGeneratingApp = false;
  String appOriginalText = "";
  String appCorrectedText = "";
  StateSetter? _dialogSetState;
  bool _appIsRecording = false;
  String _appAnswerTarget = "";
  String _appCorrection = "";
  String _appUsageTip = ""; // 🆕 활용가치 있는 구문/관용구 팁 (있을 때만)
  Uint8List? _appCorrectedAudio;
  bool _isPlayingAppAudio = false;
  String _appTranscript = "";
  // 🆕 Another Sentence 중복 회피: 최근 생성한 한국어 문장(최대 6개) 기억
  final List<String> _appRecentPromptSentences = [];

  // ── Idle Timeout (무반응 과금 정지, History: 자동 이동 없음) ──────────────
  // 🔧 틱 방식: 1초마다 활동 여부 확인. 튜터링/녹음/오디오 재생 중엔 카운터 0 유지.
  @override
  String get billingModeName => 'history';

  /// 💰 [DRAFT-BILLING] 대화 직후 원문을 살피고 고치는 동안(검수 중)은
  ///   차감하지 않는다. `최종 수정 완료`를 누른 순간부터 차감한다.
  ///   이미 확정된 방(배울글이 나온 방)은 들어오자마자 차감한다.
  bool _billingHeldForDraft = false;

  @override
  bool get isBillingEnabled => !_billingHeldForDraft && !_voicePracticeOpen;
  TalkUiCopy get _uiCopy => TalkUiCopy.forSystemLocale();

  @override
  bool get isBillingBusy {
    return _isTutorPlaying ||
        isPlaying ||
        _appIsRecording ||
        _isPlayingAppAudio ||
        _isAutoRecording ||
        _tutorUserRecording ||
        _tutorAiSpeaking ||
        _aiChunkPlaying ||
        _aiChunkLoading ||
        _isPlayingFullAI ||
        _isPlayingFullUser ||
        _nativeEnglishUnitAIPlaying ||
        // 🎤 [P3-SPEAK] PCM 준비·Breath Echo·Full Echo·Shadow·재생 중에
        //   유휴로 잘못 판정해 과금이 멈추지 않게 한다.
        _p3Busy;
  }

  bool _handlingExhaustion = false;

  /// 공부방에서 잔여시간이 0이 됐을 때. 차감만 멈추면 STT·LLM·TTS가 그대로
  /// 돌아 무료 이용이 되므로 화면 자체를 닫는다.
  ///
  /// 정산과 usage_logs 저장은 [BillingTicker.pause]가 소유한다 — 여기서 따로
  /// 저장하지 않는다. 나머지 정리는 [dispose]가 한다.
  void _onBalanceExhausted() {
    if (!BillingTicker.instance.balanceExhausted.value) return;
    if (!mounted || _handlingExhaustion) return;
    _handlingExhaustion = true;
    BillingTicker.instance.pause();
    dismissRoutesAbove(context);
    showBillingBlockedNotice(
      context,
      message: _surfaceCopy['timeExhaustedStudy'],
      offerStore: false,
    );
    context.pushReplacementNamed('Store');
  }

  bool _handlingServerTermination = false;

  /// 서버가 세션을 닫아 이어갈 수 없을 때(다른 기기·차단·시작 실패). 소진과 달리
  /// 스토어로 보내지 않고 안내 후 이 화면에서 나간다.
  void _onServerSessionTerminated() {
    final reason = BillingTicker.instance.serverSessionTerminated.value;
    if (reason.isEmpty || !mounted || _handlingServerTermination) return;
    _handlingServerTermination = true;
    BillingTicker.instance.acknowledgeServerTermination();
    dismissRoutesAbove(context);
    showBillingBlockedNotice(
      context,
      message: TasteTrial.quotaNotice(reason) ?? _surfaceCopy[serverTerminationMessageKey(reason)],
      offerStore: false,
    );
    if (context.canPop()) context.pop();
  }

  // 사용자 실제 활동 시작 시 오토포즈 즉시 해제 (중복 방지 포함)
  void _resumeHistoryFromUserAction() {
    resetBillingIdle();
    BillingTicker.instance.resumeFromActivity('history_user_action');
  }

  // ─────────────────────────────────────────────────────────────────────────

  // 📦 [Box 7: 라이프사이클 - initState]
  @override
  void initState() {
    super.initState();
    _originalVoiceLifecycle = AppLifecycleListener(
      onResume: _scheduleOriginalVoiceExpiry,
    );
    _historyId = widget.historyDoc.id;
    _gatewayKeeper.start();
    // 🎙️ [VOICE-TIER] 공부방은 **어디로 들어오든 로비 음성 등급**을 따른다
    //   (실장님, 2026-11-27). 예전에는 목록으로 들어와 등급을 아직 안 고른
    //   방이 글만 보는 동안 기본 배율로 시작해, 로비가 HD여도 0.5로 깎였다.
    //   공부방 안에서 등급 팝업으로 **새로 고른** 방만 그 등급을 방 문서에
    //   기억해(`voice_tier_chosen`) 그때부터 그 등급을 쓴다.
    //   대화 직후 바로 넘어왔으면 그 대화의 등급(= 들어갈 때의 로비 등급)이고,
    //   그 방은 다음에 등급을 다시 묻지 않는다([_saveRoomVoiceTier]).
    //   체험·게스트 미리보기는 무료라 묻지도 저장하지도 않는다.
    final carriedTier = VoiceTierSession.takeHandoff(widget.historyDoc.path);
    if (widget.studyTrial || widget.allowDuoGuestStudyPreview) {
      VoiceTierSession.activate(VoiceTier.premium, reason: 'study_free');
      _voiceTierChosen = true;
      _roomVoiceTierLoad = Future<void>.value();
    } else if (carriedTier) {
      _voiceTierChosen = true;
      _roomVoiceTierLoad = Future<void>.value();
      _saveRoomVoiceTier(VoiceTierSession.active);
      debugPrint('[VOICE-TIER] study carried=${VoiceTierSession.active.name}');
    } else {
      VoiceTierSession.activate(lobbyVoiceTier, reason: 'study_lobby');
      _roomVoiceTierLoad = _loadRoomVoiceTier();
    }
    debugPrint('[HISTORY-LIFECYCLE] init instance=$_instanceId '
        'history=$_historyId');
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _blinkOpacity = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );
    audioPlayer = AudioPlayer();
    appAudioRecorder = AudioRecorder();
    // 같은 query라도 snapshots()를 build 안에서 다시 부르면 매번 다른 Stream
    // 객체가 생긴다. 종료 직후 복원/canonical setState가 이어지는 동안
    // StreamBuilder가 계속 재구독해 첫 이벤트를 놓치던 실기기 사례가 있었다.
    // 방 하나가 살아 있는 동안 구독도 한 벌만 유지한다.
    _messagesStream = _newMessagesStream();
    _remoteConfigFuture = _fetchRemoteConfig();
    _fetchRoomData();
    unawaited(isStudyTrialAuthor().then((author) {
      if (author && mounted) setState(() => _isTrialAuthor = true);
    }));
    _initPermissions();
    BillingTicker.instance.balanceExhausted.addListener(_onBalanceExhausted);
    BillingTicker.instance.serverSessionTerminated
        .addListener(_onServerSessionTerminated);
    // 💰 [BILLING-IDLE] 입장 즉시 과금 + 60초 유휴 감시. 규칙은 공용이다.
    //   첫 프레임 뒤로 미룬다 — initState에서 바로 부르면 resume()이
    //   billingState(ValueNotifier)를 빌드 도중에 고쳐서, 그걸 듣는
    //   ValueListenableBuilder가 "setState during build"로 터졌다
    //   (실기기 로그, 2026-08-27). 한 프레임(≈16ms) 늦어질 뿐이다.
    //   startBillingRoom()이 안에서 resetBillingIdle()을 부르므로,
    //   여기서 따로 부르던 것도 같이 정리한다.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // 🎙️ [VOICE-TIER] 입장 때는 묻지 않는다. 저장된 등급을 읽은 뒤 그
      //   배율로 시작한다(없으면 기본 배율, 고르는 순간 바뀐다).
      await _roomVoiceTierLoad;
      // 💰 [DRAFT-BILLING] 검수 중인 방이면 확정 전까지 차감을 미룬다.
      Map<String, dynamic>? roomData = _cachedRoomData;
      if (roomData == null) {
        try {
          final snap = await widget.historyDoc.get();
          final data = snap.data();
          if (data is Map<String, dynamic>) roomData = data;
        } catch (e) {
          debugPrint('[DRAFT-BILLING] room read failed: $e');
        }
      }
      if (!mounted) return;
      _billingHeldForDraft = historyEditAllowed(roomData);
      if (_billingHeldForDraft) {
        BillingTicker.instance.pause();
        debugPrint('[DRAFT-BILLING] hold room=$_historyId');
      }
      startBillingRoom(rate: billingRateFor(VoiceTierSession.active));
    });

    _playerStateSub = audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => isPlaying = state == PlayerState.playing);
    });
    _playerCompleteSub = audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      _onAudioComplete();
    });
  }

  // 📦 [Box 8: 라이프사이클 - dispose]
  @override
  void dispose() {
    debugPrint('[HISTORY-LIFECYCLE] dispose instance=$_instanceId '
        'history=$_historyId stage=${_duoPreparationStage.name} '
        'generation=$_duoPreparationGeneration');
    _gatewayKeeper.dispose();
    BillingTicker.instance.balanceExhausted.removeListener(_onBalanceExhausted);
    BillingTicker.instance.serverSessionTerminated
        .removeListener(_onServerSessionTerminated);
    clearBillingIdle();
    _utteranceSafetyTimer?.cancel();
    _silenceTimer?.cancel();
    _roleBubbleTimer?.cancel();
    _blinkController.dispose();
    _editController.dispose();
    _echoingOverlayTimer?.cancel();
    _nativeEnglishRevealTimer?.cancel();
    _messageSnapshotFallbackTimer?.cancel();
    _originalVoiceGrantSub?.cancel();
    _originalVoiceExpiryTimer?.cancel();
    _originalVoiceLifecycle?.dispose();
    unawaited(releaseDuoOriginalVoiceFile(_practiceOriginalPlaybackFile));
    for (final timer in _targetRetryTimers.values) {
      timer.cancel();
    }
    _targetRetryTimers.clear();
    // 🎤 [P3-SPEAK] dispose에서 async setState가 나오지 않게 회차를 먼저
    //   무효화하고, 소유한 재생·타이머·임시 녹음을 직접 접는다.
    _p3Generation++;
    _p3SilenceTimer?.cancel();
    _p3ReturnTimer?.cancel();
    _p3PageScrollController.dispose();
    _p3PlayerSub?.cancel();
    _p3Player?.stop();
    _p3Player?.dispose();
    _p3Engine?.stop();
    _deleteP3Recordings();
    _chunkScrollController.dispose();
    _practiceScrollController.dispose();
    _p3ShadowPositionSub?.cancel();
    _p3ShadowDurationSub?.cancel();
    _playerStateSub?.cancel();
    _playerCompleteSub?.cancel();
    _dgSubscription?.cancel();
    _micStreamSub?.cancel();
    try {
      _dgSocket?.close();
    } catch (_) {}
    _dialogSetState = null;
    unawaited(BillingTicker.instance.endSession()); // 퇴장: 서버 세션을 끝낸다
    audioPlayer.dispose();
    _cancelPracticeAudio();
    _appCorrectedAudio = null;
    if (_appIsRecording || _p3Recording) {
      _p3Recording = false;
      appAudioRecorder.stop().ignore();
    }
    appAudioRecorder.dispose();
    super.dispose();
  }

  // 📦 [Box 8-B: 대화방 전체 삭제]
  Future<void> _deleteHistoryRoom() async {
    // 🎟️ 공부방 체험 원본은 지우지 않는다(규칙도 막는다).
    if (_isTrialMasterRoom) {
      _showRoomEntryToast('공부방 체험 원본 대화는 지울 수 없습니다');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: Text(_surfaceCopy['delete'],
            style: const TextStyle(color: Colors.white)),
        content: Text(_surfaceCopy['deleteConversationQuestion'],
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_surfaceCopy['cancel'],
                style: const TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_surfaceCopy['delete'],
                style: const TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final msgSnap = await widget.historyDoc.collection('messages').get();
      for (final doc in msgSnap.docs) {
        await doc.reference.delete();
      }
      await widget.historyDoc.delete();
      _disableOriginalVoice(clearFiles: false);
      await _AudioDiskCache.clearRoom(widget.historyDoc.id);
      final uid = widget.historyDoc.parent.parent?.id;
      if (uid != null) await clearSavedDuoOriginalVoice(uid, widget.historyDoc.id);
    } catch (e) {
      debugPrint('[deleteHistoryRoom] $e');
    }
    if (!mounted) return;
    context.pushReplacementNamed('ChatHistory');
  }

  Future<void> _openAdjacentHistoryInSameMode(int offset) async {
    if (_isOpeningAdjacentHistory || (offset != -1 && offset != 1)) return;
    _resumeHistoryFromUserAction();
    setState(() {
      _isOpeningAdjacentHistory = true;
      _openingHistoryOffset = offset;
    });
    try {
      var currentData = _cachedRoomData;
      if (currentData == null) {
        final currentSnapshot = await widget.historyDoc.get();
        currentData = currentSnapshot.data() as Map<String, dynamic>?;
      }
      final currentModeKey = _historyModeKey(currentData);
      final snapshot = await widget.historyDoc.parent
          .orderBy('is_pinned', descending: true)
          .orderBy('created_at', descending: true)
          .get();

      final sameModeDocs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        return data?['last_message'] != null &&
            _historyModeKey(data) == currentModeKey;
      }).toList();
      final currentIndex =
          sameModeDocs.indexWhere((doc) => doc.id == widget.historyDoc.id);
      final adjacentIndex = currentIndex + offset;
      final DocumentSnapshot? adjacentDoc = currentIndex >= 0 &&
              adjacentIndex >= 0 &&
              adjacentIndex < sameModeDocs.length
          ? sameModeDocs[adjacentIndex]
          : null;

      if (!mounted) return;
      if (adjacentDoc == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              offset < 0 ? '같은 모드의 이전 대화가 없습니다.' : '같은 모드의 다음 대화가 없습니다.',
            ),
            duration: Duration(seconds: 1),
          ),
        );
        return;
      }
      context.pushReplacementNamed(
        'ChatDetail',
        queryParameters: {
          'historyRef': serializeParam(
              adjacentDoc.reference, ParamType.DocumentReference),
        }.withoutNulls,
      );
    } catch (e) {
      debugPrint('[openAdjacentHistoryInSameMode] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              offset < 0 ? '이전 대화를 불러오지 못했습니다.' : '다음 대화를 불러오지 못했습니다.',
            ),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningAdjacentHistory = false;
          _openingHistoryOffset = 0;
        });
      }
    }
  }

  // 📦 [Box 9: 헬퍼 - 룸 데이터 및 원격 키 호출]
  Stream<QuerySnapshot> _newMessagesStream() => widget.historyDoc
      .collection('messages')
      .orderBy('created_at', descending: false)
      .snapshots();

  Query _messagesQuery() => widget.historyDoc
      .collection('messages')
      .orderBy('created_at', descending: false);

  /// Firestore listener가 종료 직후 첫 이벤트를 주지 않는 경우를 위한 안전망.
  /// 방금 저장한 대화는 로컬 Firestore 캐시에 있으므로 먼저 캐시를 읽고,
  /// 캐시가 비었을 때만 서버를 짧게 확인한다. 이 경로는 데이터를 고치지 않는다.
  void _armMessageSnapshotFallback() {
    if (_messageSnapshotSeen ||
        _messageFallbackDocs != null ||
        _messageSnapshotFallbackTimer?.isActive == true ||
        _messageFallbackBusy) {
      return;
    }
    _messageSnapshotFallbackTimer = Timer(const Duration(seconds: 2), () {
      unawaited(_loadMessagesFallback());
    });
  }

  Future<void> _loadMessagesFallback() async {
    if (!mounted || _messageSnapshotSeen || _messageFallbackBusy) return;
    _messageFallbackBusy = true;
    try {
      var snap = await _messagesQuery()
          .get(const GetOptions(source: Source.cache))
          .timeout(const Duration(seconds: 2));
      if (snap.docs.isEmpty) {
        snap =
            await _messagesQuery().get().timeout(const Duration(seconds: 10));
      }
      if (!mounted || _messageSnapshotSeen) return;
      debugPrint(
          '[HISTORY-STREAM] fallback_loaded history=${widget.historyDoc.id} '
          'count=${snap.docs.length}');
      setState(() {
        _messageFallbackDocs = List<DocumentSnapshot>.of(snap.docs);
        _messageLoadError = null;
      });
    } catch (error) {
      if (!mounted || _messageSnapshotSeen) return;
      debugPrint(
          '[HISTORY-STREAM] fallback_failed history=${widget.historyDoc.id} '
          'reason=${error.runtimeType}');
      setState(() => _messageLoadError = '대화 기록을 불러오지 못했습니다.');
    } finally {
      _messageFallbackBusy = false;
    }
  }

  void _retryMessageLoad() {
    _messageSnapshotFallbackTimer?.cancel();
    setState(() {
      _messageSnapshotSeen = false;
      _messageFallbackDocs = null;
      _messageLoadError = null;
      _messagesStream = _newMessagesStream();
    });
    _armMessageSnapshotFallback();
  }

  Future<void> _fetchRoomData() async {
    debugPrint('[HISTORY-PREP] step=fetch_room_data_enter '
        'history=$_historyId instance=$_instanceId '
        'generation=$_duoPreparationGeneration');
    try {
      await _remoteConfigFuture;
      var doc = await widget.historyDoc.get();
      if (doc.exists && doc.data() != null) {
        var data = doc.data() as Map<String, dynamic>;
        _cacheRoomData(data);

        final String duoRoomId =
            (data[kDuoRoomIdField] ?? '').toString().trim();
        if (duoRoomId.isNotEmpty) {
          // Duo 상단의 SR은 통화를 끝내지 않고 공부방을 잠깐 보는 문이다.
          // 진행 중인 세션에는 canonical이 아직 만들어질 수 없으므로 그 완료를
          // 기다리면 timeout만 난다. 이때는 저장된 실시간 대화만 즉시 보여 주고,
          // 실제 종료된 세션에만 아래 preparation을 적용한다.
          final duoSession = await duoSessionRef(duoRoomId).get();
          // 🚪 `ended_at`은 호스트만 쓴다. 게스트가 먼저 나가면 그 값이 아직
          //   없어서 여기가 "통화 중"으로 빠졌고, 게스트 폰은 첫 진입에서
          //   canonical·재전사를 통째로 건너뛰었다(2026-09-16 실기기).
          //   내 flush 표시가 있으면 나는 이미 나온 것이다.
          final String viewerUid = widget.historyDoc.parent.parent?.id ?? '';
          final bool sessionEnded = duoSessionEndedForViewer(
            duoSession.data(),
            viewerUid: viewerUid,
          );
          if (!sessionEnded) {
            _activeDuoPeek = true;
            debugPrint('[HISTORY-PREP] history=${widget.historyDoc.id} '
                'stage=ready reason=active_duo_peek');
            if (mounted) {
              setState(() {
                isLoadingRoom = false;
                _duoPreparationStage = _HistoryPreparationStage.ready;
                _duoPreparationDetail = '';
              });
            }
            _scheduleMissingTargetGeneration(_cachedDocs);
            return;
          }
          if (mounted) {
            setState(() {
              isLoadingRoom = false;
              _duoPreparationStage = _HistoryPreparationStage.pending;
              _duoPreparationDetail = '대화를 정확하게 정리하고 있습니다…';
            });
          }
          unawaited(_prepareDuoHistory(data));
          return;
        }

        // 다른 모드의 기존 복원 순서는 유지하되 runner 대기는 유한하다.
        final bool restorationWasRunning =
            OriginRestorationRunner.instance.isRunning(widget.historyDoc.id);
        await OriginRestorationRunner.instance
            .awaitIfRunning(widget.historyDoc.id);
        // 🔁 Free Talk 방은 평소 방으로 바꾼 뒤에 보여 준다. 대화방이 걸어 둔
        //   판이 못 끝났으면(앱 종료 등) 여기서 마저 한다.
        final bool needsFreeTalkFlip = freeTalkRoomNeedsFlip(data);
        if (needsFreeTalkFlip) {
          await FreeTalkHistoryFlip.instance.ensure(widget.historyDoc, _apiKey);
        }
        if (restorationWasRunning || needsFreeTalkFlip) {
          doc = await widget.historyDoc.get();
          if (doc.exists && doc.data() != null) {
            data = doc.data() as Map<String, dynamic>;
            _cacheRoomData(data);
          }
        }
        _scheduleMissingTargetGeneration(_cachedDocs);
      }
    } catch (e) {
      debugPrint('[fetchRoomData] $e');
    }
    if (mounted) setState(() => isLoadingRoom = false);
  }

  void _setDuoPreparation(
    int generation,
    _HistoryPreparationStage stage,
    String detail,
  ) {
    // 🔎 [계측] 판단보다 먼저 찍는다. 조용히 사라지는 return이 둘이라
    //   어느 쪽이 걸렸는지 로그 없이는 확정할 수 없었다.
    debugPrint('[HISTORY-PREP-CALL] history=$_historyId '
        'requestedStage=${stage.name} argGeneration=$generation '
        'currentGeneration=$_duoPreparationGeneration mounted=$mounted '
        'instance=$_instanceId');
    if (!mounted) {
      debugPrint('[HISTORY-PREP-DROP] reason=unmounted history=$_historyId '
          'requestedStage=${stage.name} argGeneration=$generation '
          'currentGeneration=$_duoPreparationGeneration mounted=false '
          'instance=$_instanceId');
      return;
    }
    if (generation != _duoPreparationGeneration) {
      debugPrint('[HISTORY-PREP-DROP] reason=generation_mismatch '
          'history=$_historyId requestedStage=${stage.name} '
          'argGeneration=$generation '
          'currentGeneration=$_duoPreparationGeneration mounted=true '
          'instance=$_instanceId');
      return;
    }
    setState(() {
      _duoPreparationStage = stage;
      _duoPreparationDetail = detail;
    });
    debugPrint('[HISTORY-PREP] history=${widget.historyDoc.id} '
        'stage=${stage.name} detail=$detail instance=$_instanceId');
  }

  Future<void> _prepareDuoHistory(Map<String, dynamic> initialRoom) async {
    final int previousGeneration = _duoPreparationGeneration;
    final int generation = ++_duoPreparationGeneration;
    debugPrint('[HISTORY-GEN] old=$previousGeneration new=$generation '
        'reason=prepare_duo_history history=$_historyId '
        'instance=$_instanceId');
    final String roomId =
        (initialRoom[kDuoRoomIdField] ?? '').toString().trim();
    if (roomId.isEmpty) return;
    var restorationCompletedByRunner = false;

    try {
      await (() async {
        _setDuoPreparation(
          generation,
          _HistoryPreparationStage.canonicalBuilding,
          '대화 순서와 문맥을 정리하고 있습니다…',
        );
        await _syncDuoCanonical(initialRoom);
        if (!mounted || generation != _duoPreparationGeneration) return;

        _setDuoPreparation(
          generation,
          _HistoryPreparationStage.canonicalApplied,
          '정리된 대화를 원문과 맞추고 있습니다…',
        );
        var refreshed = await widget.historyDoc.get();
        var freshData = refreshed.data();
        if (freshData is Map<String, dynamic>) _cacheRoomData(freshData);
        final Map<String, dynamic>? probeAfterCanonical =
            freshData is Map<String, dynamic> ? freshData : null;
        debugPrint('[HISTORY-PREP-STATE] step=after_canonical '
            'history=$_historyId instance=$_instanceId '
            'generation=$generation '
            'restoreState=${probeAfterCanonical?[kOriginRestoreStateField]} '
            'restoreAttempts=${probeAfterCanonical?[kOriginRestoreAttemptsField]} '
            'canonicalApplied='
            '${probeAfterCanonical?[kDuoCanonicalAppliedAtField] != null} '
            'draft=$_historyIsDraft '
            'shouldRestore=${shouldRunRestoration(probeAfterCanonical)}');

        // 🚫 [DUO-FINAL] 재전사가 이미 원문을 확정했으면 **복원 단계에 들어가지
        //   않는다.** `shouldRunRestoration`은 이 우회를 모른다 — 복원이 한
        //   번도 안 돌았으니 `origin_restore_state`가 비어 있고, 그 눈에는
        //   "아직 할 일이 남은 방"으로 보인다.
        //
        //   그대로 들어가면 러너는 우회로 안 돌고(`reason=duo_final_applied`),
        //   화면은 아무도 쓰지 않을 종료 상태를 3분간 기다린다. 첫 진입이
        //   통째로 뱅글이 된다(2026-09-15 실기기, 호스트·게스트 양쪽).
        final bool duoFinalDone = freshData is Map<String, dynamic> &&
            duoFinalSupersedesRestoration(freshData);
        if (duoFinalDone) {
          debugPrint('[HISTORY-RESTORE-WAIT] restoring skipped '
              'history=$_historyId instance=$_instanceId '
              'reason=duo_final_applied '
              'success=${freshData is Map<String, dynamic> ? freshData[kDuoFinalRoomSuccessField] : null}');
        }

        if (_historyIsDraft &&
            !duoFinalDone &&
            freshData is Map<String, dynamic> &&
            shouldRunRestoration(freshData)) {
          if (_apiKey.isEmpty) {
            throw StateError('origin_restore_api_key_missing');
          }
          _recoverOriginRestoration(caller: 'prepare_restoring');
          _setDuoPreparation(
            generation,
            _HistoryPreparationStage.restoring,
            '원문을 다시 확인하고 있습니다…',
          );
          debugPrint('[HISTORY-RESTORE-WAIT] begin history=$_historyId '
              'instance=$_instanceId generation=$generation '
              'currentGeneration=$_duoPreparationGeneration mounted=$mounted '
              'runnerRunning='
              '${OriginRestorationRunner.instance.isRunning(_historyId)} '
              'restoreState=${freshData[kOriginRestoreStateField]}');
          final wait = await OriginRestorationRunner.instance.awaitIfRunning(
            widget.historyDoc.id,
            timeout: OriginRestorationRunner.waitTimeout,
          );
          debugPrint('[HISTORY-RESTORE-WAIT] completed history=$_historyId '
              'instance=$_instanceId generation=$generation '
              'currentGeneration=$_duoPreparationGeneration mounted=$mounted '
              'result=${wait.name} runnerRunning='
              '${OriginRestorationRunner.instance.isRunning(_historyId)}');
          if (wait == OriginRestorationWaitResult.timedOut) {
            throw TimeoutException('origin restoration wait timed out');
          }
          if (wait == OriginRestorationWaitResult.failed) {
            throw StateError('origin restoration failed');
          }
          if (wait == OriginRestorationWaitResult.completed) {
            // The runner completes only after its Firestore completion write has
            // succeeded. A second get/poll here can itself wait on networking and
            // leave the first visit stuck even though restoration is finished.
            restorationCompletedByRunner = true;
          } else {
            // The runner may have completed between start() and registration.
            // Only that race still needs the persisted terminal-state check.
            await _awaitDuoRestorationTerminal();
          }
        }

        // ⚠️ 나가는 문도 같은 눈으로 본다. 들어가는 문만 막으면 우회한 방은
        //   여기서 `shouldRunRestoration`에 걸려 **반드시** StateError로 끝난다
        //   — 뱅글이 실패 화면으로 바뀔 뿐이다(2026-09-15 실기기, 3회 연속).
        //
        //   복원 상태 칸은 우회한 방에서 영영 비어 있다. 그 칸을 근거로 하는
        //   검사는 이 방에 적용되지 않는다.
        if (!restorationCompletedByRunner && !duoFinalDone) {
          refreshed = await widget.historyDoc.get();
          freshData = refreshed.data();
          if (freshData is Map<String, dynamic>) {
            _cacheRoomData(freshData);
            if (_historyIsDraft &&
                freshData[kOriginRestoreStateField] == kOriginRestoreFailed) {
              throw StateError('origin restoration failed');
            }
            if (_historyIsDraft && shouldRunRestoration(freshData)) {
              throw StateError('origin restoration incomplete');
            }
          }
        }
      }())
          .timeout(_duoPreparationTimeout);

      debugPrint('[HISTORY-RESTORE-WAIT] before-ready history=$_historyId '
          'instance=$_instanceId generation=$generation '
          'currentGeneration=$_duoPreparationGeneration mounted=$mounted '
          'completedByRunner=$restorationCompletedByRunner');
      if (!mounted || generation != _duoPreparationGeneration) return;
      // 🌐 [TWO-LANG] 배울 언어로 말한 줄을 대화 언어로 옮긴 뒤에 연다.
      //   최대 40초. 넘기면 그냥 연다 — 남은 줄은 배울글 생성 때 옮겨진다.
      await _renderDuoTargetLinesToNative()
          .timeout(const Duration(seconds: 40), onTimeout: () {});
      if (!mounted || generation != _duoPreparationGeneration) return;
      _setDuoPreparation(
        generation,
        _HistoryPreparationStage.ready,
        '',
      );
      debugPrint('[HISTORY-RESTORE-WAIT] after-ready history=$_historyId '
          'instance=$_instanceId generation=$generation '
          'stage=${_duoPreparationStage.name}');
      _scheduleMissingTargetGeneration(_cachedDocs);
    } on TimeoutException catch (error) {
      debugPrint('[HISTORY-RESTORE-WAIT] exception kind=timeout '
          'history=$_historyId instance=$_instanceId generation=$generation '
          'currentGeneration=$_duoPreparationGeneration mounted=$mounted');
      debugPrint('[HISTORY-PREP] timeout history=${widget.historyDoc.id} '
          'room=$roomId reason=$error');
      _setDuoPreparation(
        generation,
        _HistoryPreparationStage.timedOut,
        '대화 정리가 예상보다 오래 걸리고 있습니다.',
      );
    } catch (error) {
      debugPrint('[HISTORY-RESTORE-WAIT] exception kind=failed '
          'history=$_historyId instance=$_instanceId generation=$generation '
          'currentGeneration=$_duoPreparationGeneration mounted=$mounted '
          'reason=${error.runtimeType}');
      debugPrint('[HISTORY-PREP] failed history=${widget.historyDoc.id} '
          'room=$roomId reason=${error.runtimeType}');
      _setDuoPreparation(
        generation,
        _HistoryPreparationStage.failed,
        '대화를 정리하지 못했습니다.',
      );
    }
  }

  Future<void> _retryDuoPreparation() async {
    if (_duoPreparationStage != _HistoryPreparationStage.failed &&
        _duoPreparationStage != _HistoryPreparationStage.timedOut) {
      return;
    }
    final doc = await widget.historyDoc.get();
    final data = doc.data();
    if (data is! Map<String, dynamic>) return;
    _cacheRoomData(data);
    _setDuoPreparation(
      _duoPreparationGeneration,
      _HistoryPreparationStage.pending,
      '대화를 정확하게 정리하고 있습니다…',
    );
    unawaited(_prepareDuoHistory(data));
  }

  void _cacheRoomData(Map<String, dynamic> data) {
    _cachedRoomData = data;
    roomName = data['room_name'] ?? 'History Master';
    _sessionNativeLang = data['native_lang'] as String?;
    _sessionTargetLang = data['target_lang'] as String?;
  }

  /// 종료 직후 canonical GPT가 아직 도는 짧은 구간을 기다린다. 실패 상태나
  /// 상한에 닿으면 raw Origin으로 여는 fail-open 동작은 그대로다.
  Future<void> _awaitDuoCanonicalReady(String roomId) async {
    final snap = await duoCanonicalRef(roomId).snapshots().firstWhere((event) {
      final status = (event.data()?['status'] ?? '').toString();
      return status == kCanonicalReady || status == kCanonicalFailed;
    }).timeout(const Duration(seconds: 75));
    final status = (snap.data()?['status'] ?? '').toString();
    if (status != kCanonicalReady) {
      throw StateError('duo canonical $status');
    }
  }

  /// 공유 결과를 내 방에 맞춘다. 옛 방(`duo_room_id` 없음)은 그냥 지나간다.
  Future<void> _awaitDuoRestorationTerminal() async {
    final deadline = DateTime.now().add(OriginRestorationRunner.waitTimeout);
    while (DateTime.now().isBefore(deadline)) {
      final snap = await widget.historyDoc.get();
      final data = snap.data();
      if (data is Map<String, dynamic>) {
        _cacheRoomData(data);
        if (data[kOriginRestoreStateField] == kOriginRestoreFailed) {
          throw StateError('origin restoration failed');
        }
        if (!shouldRunRestoration(data)) return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw TimeoutException('origin restoration terminal state timed out');
  }

  Future<void> _syncDuoCanonical(Map<String, dynamic> room) async {
    final String roomId = (room[kDuoRoomIdField] ?? '').toString().trim();
    if (roomId.isEmpty) return;
    debugPrint('[HISTORY-PREP-STATE] step=canonical_begin history=$_historyId '
        'instance=$_instanceId room=$roomId '
        'canonicalApplied=${room[kDuoCanonicalAppliedAtField] != null} '
        'canonicalVersion=${room[kDuoCanonicalVersionField]}');
    if (room[kDuoCanonicalAppliedAtField] == null) {
      await _awaitDuoCanonicalReady(roomId);
    }
    final int? applied = (room[kDuoCanonicalVersionField] as num?)?.toInt();
    final bool changed = await applyDuoCanonicalToHistory(
      historyRef: widget.historyDoc.withConverter<Map<String, dynamic>>(
        fromFirestore: (snap, _) => snap.data() ?? <String, dynamic>{},
        toFirestore: (value, _) => value,
      ),
      roomId: roomId,
      appliedVersion: applied,
      roomData: room,
    );
    if (changed) {
      debugPrint('[HISTORY] canonical_applied room=$roomId');
    }

    // apply 직후 반드시 서버 문서를 다시 읽는다. 인자로 받은 room은
    // duo_canonical_applied_at=null인 옛 스냅샷이므로 그대로 복원 조건에 쓰면
    // 첫 진입에서는 skip되고 재입장에서만 도는 버그가 생긴다.
    final refreshed = await widget.historyDoc.get();
    final freshData = refreshed.data();
    if (freshData is Map<String, dynamic>) {
      _cacheRoomData(freshData);
    }

    // 🎧 [DUO-FINAL] **여기가 새 본선이다.** canonical이 A/B 순서와 소유자를
    //   확정한 뒤, 각 줄의 `pcm_key`로 원본 소리를 다시 들어 원문을 만든다.
    //
    //   통화 종료 직후가 아니라 이 자리인 이유는 canonical이 개인 기록을
    //   갈아 끼우기 때문이다 — 그 앞에서 고치면 곧 덮일 글을 고치게 된다.
    //
    //   ⏳ 기다린다. 사용자는 이 화면에서 검수를 시작하는데, 실시간 전사를
    //   보여 준 뒤 몇 초 있다가 글자가 바뀌면 그게 더 나쁘다. 기존 원문
    //   복원이 쓰던 대기 자리를 그대로 물려받는다.
    if (mounted && _apiKey.isNotEmpty) {
      DuoFinalTranscriptionRunner.instance.start(
        historyRef: widget.historyDoc,
        apiKey: _apiKey,
        caller: 'sync_canonical',
      );
      final wait = await DuoFinalTranscriptionRunner.instance
          .awaitIfRunning(widget.historyDoc.id);
      debugPrint('[DUO-FINAL] study_wait history=$_historyId '
          'result=${wait.name}');
      final refreshedFinal = await widget.historyDoc.get();
      final finalData = refreshedFinal.data();
      if (finalData is Map<String, dynamic>) _cacheRoomData(finalData);

      // ✂️ [DUO-SEGMENT] 긴 통화를 10분 조각 기록으로 나눈다. 시험 빌드에서만
      //   돈다(`DUO_SEGMENT_SPLIT`). 재전사가 시간 안에 끝난 방만 나눈다 —
      //   진행 중이면 옮긴 줄을 되쓰려다 실패한다.
      if (kDuoSegmentSplit && wait == DuoFinalWaitResult.timedOut) {
        duoSegmentDiag = 'skip final_wait_timed_out';
      }
      if (kDuoSegmentSplit &&
          mounted &&
          wait != DuoFinalWaitResult.timedOut) {
        try {
          await splitDuoHistoryIntoSegments(
            widget.historyDoc.withConverter<Map<String, dynamic>>(
              fromFirestore: (snap, _) => snap.data() ?? <String, dynamic>{},
              toFirestore: (data, _) => data,
            ),
          );
          final afterSplit = await widget.historyDoc.get();
          final splitData = afterSplit.data();
          if (splitData is Map<String, dynamic>) _cacheRoomData(splitData);
        } catch (e) {
          debugPrint('[DUO-SEGMENT] split_failed=${e.runtimeType}');
          final String em = e.toString().replaceAll(RegExp(r'\s+'), ' ');
          duoSegmentDiag =
              'failed ${e.runtimeType} ${em.length > 140 ? em.substring(0, 140) : em}';
        }
      }
    }

    // Duo 복원은 canonical 뒤에서 시작하며, _fetchRoomData가 이 작업을 기다린다.
    debugPrint('[HISTORY-PREP-STATE] step=canonical_end history=$_historyId '
        'instance=$_instanceId room=$roomId mounted=$mounted '
        'generation=$_duoPreparationGeneration');
    if (mounted) _recoverOriginRestoration(caller: 'sync_canonical');
  }

  /// 🔍 [ORIGIN-RESTORE] 대화방에서 끝내지 못한 복원을 이어 받는다.
  ///
  /// 정상 경로는 대화방이 나가면서 시작하고 이 화면이 [awaitIfRunning]으로
  /// 기다리는 것이다. 그런데 대화 직후 앱이 죽거나 네트워크가 끊기면 그 판이
  /// 없다. **그런 방을 여기서 집어 든다.**
  ///
  /// ⚠️ **기다리지 않는다.** 이미 화면이 떠 있는데 10초를 세워 두는 것보다,
  /// 걸어 두고 다음에 열 때 반영되는 편이 낫다. 사용자가 그 사이 확정해
  /// 버리면 그 방은 사람이 검수한 원문으로 남고, 그것도 옳은 결말이다.
  void _recoverOriginRestoration({String caller = 'unknown'}) {
    final data = _cachedRoomData;
    if (data == null || _apiKey.isEmpty) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=${data == null ? 'no_room_data' : 'no_api_key'} '
          'history=$_historyId instance=$_instanceId');
      return;
    }
    if (!_historyIsDraft) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=not_draft history=$_historyId instance=$_instanceId');
      return;
    }
    if (!shouldRunRestoration(data)) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=already_done history=$_historyId instance=$_instanceId '
          'restoreState=${data[kOriginRestoreStateField]}');
      return;
    }
    // 🎧 [DUO-FINAL] **새 경로가 글자를 확정한 방은 복원을 건너뛴다.**
    //
    //   재전사는 그 발화의 원본 소리를 통째로 다시 들은 결과다. 그 위에
    //   "의심 가는 낱말만 다시 듣는" 층을 또 얹으면 앞 단계가 고친 것을 뒤
    //   단계가 되돌릴 수 있다 — 걷어내려던 그 상호작용이다.
    //
    //   ⚠️ **성공이 0줄이면 건너뛰지 않는다.** 그때는 새 경로가 실질적으로
    //   아무 일도 못 한 것이라(소리가 없었거나 전사가 전부 실패), 있던
    //   방어선을 잃으면 안 된다.
    if (duoFinalSupersedesRestoration(data)) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=duo_final_applied history=$_historyId '
          'success=${data[kDuoFinalRoomSuccessField]} '
          'fail=${data[kDuoFinalRoomFailField]}');
      return;
    }
    // 🧩 듀오 방은 공유 정돈이 내 줄에 적용된 뒤에만 손댄다. 아직이면
    //   `_syncDuoCanonical`이 끝나고 다시 부른다.
    if ((data[kDuoRoomIdField] ?? '').toString().trim().isNotEmpty &&
        data[kDuoCanonicalAppliedAtField] == null) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=canonical_not_applied history=$_historyId '
          'instance=$_instanceId');
      return;
    }
    if (OriginRestorationRunner.instance.isRunning(widget.historyDoc.id)) {
      debugPrint('[HISTORY-RESTORE-WAIT] recover skipped caller=$caller '
          'reason=already_running history=$_historyId instance=$_instanceId');
      return;
    }
    debugPrint('[HISTORY-RESTORE-WAIT] recover start caller=$caller '
        'history=$_historyId instance=$_instanceId '
        'generation=$_duoPreparationGeneration');
    OriginRestorationRunner.instance.start(
      roomRef: widget.historyDoc,
      apiKey: _apiKey,
      sourceName: (data['native_lang'] ?? 'English').toString(),
      targetLanguage: (data['target_lang'] ?? 'English').toString(),
      // 임시 Target은 Duo Direct에서만 I/you/제3자·행위자 모순을 찾는다.
      // 이름·문체·숫자 교정기는 아니며 저장되지 않는다.
      targetSubjectOnly: (data[kDuoModeField] ?? '').toString() == 'direct',
      // 대화방에서 판정 전에 앱이 종료됐더라도, Circle Talk History를 다시
      // 열었을 때 같은 Decisions → 기존 복원 순서를 이어 간다.
      useCircleDecisionGate: (data['mode'] ?? '').toString() == 'circle_talk',
      caller: 'history:$caller',
    );
  }

  Future<void> _fetchRemoteConfig({bool force = false}) async {
    // 원격 설정 fetch가 실패해도 토큰은 받는다. 둘을 한 try에 묶어 두었더니
    // fetch 예외 하나로 토큰 받기까지 건너뛰어, 그 화면이 닫힐 때까지 키가
    // 빈 채로 남았다 — 확정 직후 번역·ESSAY가 전부 "API 키 없음"으로 실패
    // (2026-11-02 정식 252, 그동안 게이트웨이 호출 0건). 토큰은 원격 설정
    // 값이 아니라 서버 함수에서 받으므로 fetch 결과와 상관이 없다.
    // 서클톡 `_fetchKeys`와 같은 순서다.
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      if (force) {
        // 사용자가 직접 누른 재시도다. 앱 시작 때 잡아 둔 1시간 캐시 간격에
        // 걸리면 같은 빈 키를 또 받아와서, 재시도 버튼이 아무 일도 안 한다.
        await remoteConfig.setConfigSettings(RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 20),
          minimumFetchInterval: Duration.zero,
        ));
      }
      await remoteConfig
          .fetchAndActivate()
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint("[fetchRemoteConfig] fetch $e");
    }
    // 두 토큰도 따로 받는다. 전사 토큰 실패가 번역·ESSAY 키까지 막지 않게.
    try {
      final gatewayToken = await SecureAiGateway.gatewayToken();
      if (mounted) {
        setState(() => _apiKey = gatewayToken);
        _recoverOriginRestoration(caller: 'remote_config');
        _scheduleMissingTargetGeneration(_cachedDocs);
      }
    } catch (e) {
      debugPrint("[fetchRemoteConfig] gateway $e");
    }
    try {
      final deepgramToken = await SecureAiGateway.deepgramToken();
      if (mounted) setState(() => _deepgramKey = deepgramToken);
    } catch (e) {
      debugPrint("[fetchRemoteConfig] deepgram $e");
    }
  }

  /// 키가 비어 있으면 강제로 다시 받는다. 받았으면 true.
  ///
  /// 화면을 열 때 토큰 받기가 실패하면(네트워크가 잠깐 끊긴 경우 등) 그
  /// 화면에서는 저절로 다시 받지 않는다. 사용자가 누른 동작이 GPT를 부르기
  /// 직전에 여기서 한 번 더 받는다.
  Future<bool> _ensureApiKey() async {
    if (_apiKey.isNotEmpty) return true;
    await _fetchRemoteConfig(force: true);
    return mounted && _apiKey.isNotEmpty;
  }

  /// 이미 다시 쓰인 원문을 되돌린 줄. 한 세션에 한 줄당 한 번이다.
  final Set<String> _originRepairReverted = <String>{};

  /// 📝 [ORIGIN-REPAIR-REVERT] 예전에 모델이 통째로 다시 써 버린 원문을
  /// 전사 원문으로 되돌린다.
  ///
  /// 되돌릴 근거는 `original_text_raw`에 그대로 남아 있다. 교정이라 부를 만한
  /// 작은 손질이면 그대로 두고, 문장이 바뀐 줄만 되돌린다.
  ///
  /// **배울글도 함께 비운다.** 그 번역은 다시 쓰인 문장에서 나온 것이라,
  /// 원문만 되돌리면 두 줄이 서로 다른 이야기를 하게 된다. 비워 두면 아래
  /// 생성기가 되돌린 원문으로 곧바로 다시 만든다.
  void _revertOverreachingOriginRepairs(List<DocumentSnapshot> docs) {
    // 📝 [사용자 확정본 우선] 새 흐름으로 만들어진 방(`history_state`가 있는
    //   방)에서는 이 되돌리기가 돌지 않는다. 확정 전에는 교정 자체가 없고,
    //   확정 뒤의 원문은 **사용자가 직접 고른 글**이다. 이 규칙이 잡으려는
    //   것은 그 전에 쌓인 옛 방의 줄이다.
    if (historyStateIsExplicit(_cachedRoomData)) return;
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      final raw = (data['original_text_raw'] ?? '').toString().trim();
      if (raw.isEmpty) continue;
      // 🧩 [CANONICAL 소유] 통화 정돈이 세운 줄은 여기서 되돌리지 않는다.
      //   그쪽은 토막을 문장으로 세우는 것이 **하는 일**이라, 이 판정이
      //   보기에는 언제나 "너무 많이 고친 줄"이다. 되돌리면 정돈이 매번
      //   무효가 된다. 이 규칙이 잡으려는 것은 공부방 교정 경로가 원문을
      //   통째로 다시 써 버린 옛 줄이다.
      if (data['canonical_version'] != null) continue;
      // 사용자가 직접 고친 줄은 어떤 자동 규칙도 되돌리지 않는다.
      if (data[kMessageUserEditedAtField] != null) continue;
      final current = (data['original_text'] ?? '').toString().trim();
      if (current.isEmpty || current == raw) continue;
      if (isMinimalTranscriptRepair(raw, current)) continue;
      if (!_originRepairReverted.add(doc.id)) continue;
      debugPrint('[ORIGIN-REPAIR] reverted msg=${doc.id} '
          '"$current" → "$raw"');
      unawaited(doc.reference.update(<String, dynamic>{
        'original_text': raw,
        'translated_text': '',
        'origin_repair_reverted_at': FieldValue.serverTimestamp(),
      }).catchError((Object e) {
        debugPrint('[ORIGIN-REPAIR] revert_failed msg=${doc.id} $e');
      }));
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // 🔎 [HISTORY-DIAG] 배울글이 **어디서** 잘못 실렸는지 남긴다.
  //
  //   화면만 보고는 세 가지를 가릴 수 없다.
  //     ① 대화방이 저장할 때 이미 원문이 배울글 자리에 실려 있었다
  //        → `by=none` (공부방이 만든 적이 없다)
  //     ② 공부방이 "번역할 게 없다"고 보고 원문을 복사했다
  //        → `by=copy`
  //     ③ 공부방이 번역을 불렀는데 원문 언어가 돌아왔다
  //        → `by=<생성 모델>` (2026-10-14부터 gpt-6-luna, 옛 줄은 gpt-4o-mini)
  //
  //   본문은 앞 24자까지만 찍는다 — 로그가 대화록이 되면 안 된다.
  // ══════════════════════════════════════════════════════════════════
  final Set<String> _diagLoggedDocs = <String>{};
  bool _diagLoggedRoom = false;

  static String _diagCut(Object? value) {
    final text =
        (value ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return '';
    return text.length <= 24 ? text : '${text.substring(0, 24)}…';
  }

  void _logHistoryDiagnostics(List<DocumentSnapshot> docs) {
    // 방 문서가 아직 안 왔으면 언어 값이 비어 찍힌다. 다음 스냅샷에 다시 본다.
    if (!_diagLoggedRoom && _cachedRoomData != null) {
      _diagLoggedRoom = true;
      debugPrint('[HISTORY-DIAG] room=${widget.historyDoc.id} '
          'mode=${_inferHistoryMode(_cachedRoomData)} '
          'native=${_sessionNativeLang ?? '-'} '
          'target=${_sessionTargetLang ?? '-'} '
          'roomSameLang=$_recordSameLang '
          'deferred=$_usesDeferredHistoryTargets '
          'key=${_apiKey.isEmpty ? 'missing' : 'ok'}');
    }
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      if (!_diagLoggedDocs.add(doc.id)) continue;
      debugPrint('[HISTORY-DIAG] msg=${doc.id} '
          'role=${data['role'] ?? '-'} '
          'duo=${data['duo_mode'] ?? '-'} '
          'src=${data['source_lang'] ?? '-'} '
          'by=${data['target_generated_by'] ?? 'none'} '
          'tgt="${_diagCut(data['translated_text'])}" '
          'org="${_diagCut(data['original_text'])}" '
          'raw="${_diagCut(data['original_text_raw'])}"');
    }
  }

  void _scheduleMissingTargetGeneration(List<DocumentSnapshot> docs) {
    // 📝 [DRAFT-GATE] 확정 전에는 **아무것도 만들지 않는다.** 사용자가 다음
    //   줄을 고치는 순간 버려질 번역이고, 그 사이 화면은 "곧 나온다"고
    //   거짓말을 한다. 실패로도 찍지 않는다 — 실패한 것이 아니라 아직
    //   시작하지 않은 것이다.
    if (_historyIsDraft) return;
    if (!_usesDeferredHistoryTargets || docs.isEmpty) return;
    // 🎫 배울글은 GPT가 만든다 = 새 비용이다. 못 만드는 사람에게는 원문이
    //   그대로 남는다 — 자기가 한 말은 그대로 보인다.
    //
    //   ⚠️ **여기서 그냥 돌아가면 안 된다.** 배지가 실패로 안 찍히면 화면은
    //   `번역 중` 물레방아를 영영 돌린다. 곧 나올 것처럼 보이는데 아무도
    //   만들지 않는 상태다(실기기 게스트 공부방에서 확인, 2026-08-29).
    //   잠긴 것은 잠겼다고 적는다.
    if (!_historyTargetAllowed()) {
      _markMissingTargetsFailed(docs, 'locked');
      return;
    }
    _revertOverreachingOriginRepairs(docs);
    // 키를 아직 못 받았다. 원격 설정이 안 내려온 것뿐이라 곧 풀릴 수도 있지만,
    // 그 사이 화면은 "번역이 없는 줄"을 정상인 것처럼 보여준다. 실패로 표시해
    // 두면 배지가 뜨고, `_fetchRemoteConfig`가 성공하면 다시 이 함수가 불려
    // 저절로 지워진다.
    if (_apiKey.isEmpty) {
      _markMissingTargetsFailed(docs, 'no_key');
      return;
    }
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      if (_kRequestFailureKinds.contains(_targetFailures[doc.id])) continue;
      if (!_historyTargetNeedsWork(doc.id, data)) continue;
      unawaited(_generateAndCacheHistoryTarget(
        doc.reference,
        (data['original_text'] ?? '').toString().trim(),
        _sourceLangForMessage(data),
        renderToNative: _lineRendersToNative(data),
        duoCall: _duoLineSpokenInTarget(data),
      ));
    }
  }

  /// 타겟이 비어 있는 줄을 한꺼번에 실패로 찍는다(요청조차 못 보낸 경우).
  void _markMissingTargetsFailed(List<DocumentSnapshot> docs, String kind) {
    bool changed = false;
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      final original = (data['original_text'] ?? '').toString().trim();
      final translated = (data['translated_text'] ?? '').toString().trim();
      if (original.isEmpty || translated.isNotEmpty) continue;
      if (_targetFailures[doc.id] == kind) continue;
      _targetFailures[doc.id] = kind;
      changed = true;
    }
    if (changed && mounted) setState(() {});
  }

  void _recordTargetFailure(String docId, String kind) {
    if (_targetFailures[docId] == kind) return;
    _targetFailures[docId] = kind;
    if (mounted) setState(() {});
  }

  void _clearTargetFailure(String docId) {
    _targetRetryTimers.remove(docId)?.cancel();
    _targetRetryAttempts.remove(docId);
    if (_targetFailures.remove(docId) != null && mounted) setState(() {});
  }

  /// 실패 직후에는 스트림이 다시 빌드돼도 요청을 재발사하지 않는다. 대신 이
  /// 타이머 하나만 다음 시도를 연다. 앱을 나가면 dispose에서 전부 취소된다.
  void _scheduleTargetRetry(DocumentReference messageRef) {
    final String docId = messageRef.id;
    final String? kind = _targetFailures[docId];
    if (!_kRetryableTargetFailureKinds.contains(kind)) return;
    if (_targetRetryTimers[docId]?.isActive == true) return;

    final int completedAttempts = _targetRetryAttempts[docId] ?? 0;
    if (completedAttempts >= _kTargetRetryDelays.length) return;
    final Duration delay = _kTargetRetryDelays[completedAttempts];
    _targetRetryAttempts[docId] = completedAttempts + 1;
    debugPrint('[HISTORY-TARGET] retry_scheduled msg=$docId '
        'attempt=${completedAttempts + 1}/${_kTargetRetryDelays.length} '
        'delay=${delay.inSeconds}s kind=$kind');

    _targetRetryTimers[docId] = Timer(delay, () {
      _targetRetryTimers.remove(docId);
      if (!mounted || _historyIsDraft || !_historyTargetAllowed()) return;
      unawaited(() async {
        try {
          final snapshot = await messageRef.get();
          if (!mounted || !snapshot.exists) return;
          final data = snapshot.data() as Map<String, dynamic>?;
          if (data == null || !_historyTargetNeedsWork(docId, data)) {
            _clearTargetFailure(docId);
            return;
          }
          await _generateAndCacheHistoryTarget(
            messageRef,
            (data['original_text'] ?? '').toString().trim(),
            _sourceLangForMessage(data),
            renderToNative: _lineRendersToNative(data),
            duoCall: _duoLineSpokenInTarget(data),
          );
        } catch (_) {
          _recordTargetFailure(docId, 'network');
          _scheduleTargetRetry(messageRef);
        }
      }());
    });
  }

  /// HTTP 응답 코드를 사용자에게 설명할 수 있는 실패 종류로 바꾼다.
  /// 401/403과 429는 원인이 다르다 — 하나는 키가 막힌 것, 하나는 한도다.
  String _targetFailureKindForStatus(int status) {
    if (status == 401 || status == 403) return 'auth';
    if (status == 429) return 'quota';
    if (status >= 500) return 'server';
    return 'http';
  }

  String _targetFailureLabel(String kind) {
    switch (kind) {
      // 실패가 아니라 **잠긴 것**이다. 이유는 study_access가 쥐고 있다.
      case 'locked':
        return _studyAccess.gateLabel;
      case 'no_key':
        return '설정을 못 받았어요';
      case 'auth':
        return '번역 사용이 막혔어요';
      case 'quota':
        return '번역 한도를 넘었어요';
      case 'server':
        return '번역 서버가 응답하지 않아요';
      case 'network':
        return '연결이 끊겼어요';
      case 'empty':
        return '번역 결과가 비었어요';
      default:
        return '번역을 만들지 못했어요';
    }
  }

  /// 이 줄의 원문이 무슨 언어인지.
  ///
  /// Duo 직접 대화는 두 사람이 서로 다른 언어로 말하므로 줄마다 `source_lang`이
  /// 실려 온다. 그 값이 없으면 방 단위 Origin, 그것도 없으면 한국어로 본다
  /// (Origin을 저장하지 않던 시절 기록과의 호환).
  ///
  /// ⚠️ **선언보다 글자가 우선이다.** `source_lang`은 말한 사람이 로비에 적어
  /// 둔 값일 뿐이라, 상대가 그 설정과 다른 언어로 말하면 그대로 어긋난다.
  /// 한국어로 말한 줄이 English로 실려 오면 배울언어(English)와 같아져
  /// "번역할 게 없다"로 판정되고, 한국어가 배울글 자리에 복사된다.
  /// 2026-08-28 실기기에서 게스트 줄 하나가 정확히 그렇게 찍혔다
  /// (`model=copy src=English tgt=English`, 본문은 "책 얘기도 하고").
  /// 한글·가나·한자·키릴처럼 글자만으로 확정되는 경우에는 글자를 따르고,
  /// 라틴 문자끼리는 가릴 수 없으므로 선언을 그대로 쓴다.
  String _sourceLangForMessage(Map<String, dynamic>? data) {
    final text = (data?['original_text'] ?? '').toString();
    final verdict = detectOriginScript(text);
    if (verdict.decisive && verdict.language != null) return verdict.language!;
    final perMessage = (data?['source_lang'] ?? '').toString().trim();
    if (perMessage.isNotEmpty) return perMessage;
    final session = (_sessionNativeLang ?? '').trim();
    return session.isNotEmpty ? session : 'English';
  }

  /// 잘못 실린 배울글을 고쳐 쓴 줄. **한 세션에 한 줄당 한 번뿐이다.**
  ///
  /// 고쳐 쓰면 문서가 바뀌고, 바뀐 문서는 StreamBuilder를 다시 돌린다. 그
  /// 자리에서 또 "어긋난다"고 판정하면 무한히 다시 만들게 된다 — 돈이 도는
  /// 자리라 반드시 한 번으로 끊는다.
  final Set<String> _targetRepairAttempted = <String>{};

  /// 이 줄의 배울글을 (다시) 만들어야 하는가.
  ///
  /// 비어 있으면 만든다. **채워져 있어도 그 글자가 배울 언어가 아니면 잘못
  /// 실린 것이다** — 위 선언 문제로 원문이 그대로 복사된 줄이 이미 저장되어
  /// 있다. 고쳐 쓰는 대상은 듀오 줄로 좁힌다(`duo_mode`). 다른 모드의 배울글은
  /// 대화 중에 이미 배울 언어로 만들어졌다.
  bool _historyTargetNeedsWork(String docId, Map<String, dynamic> data) {
    final original = (data['original_text'] ?? '').toString().trim();
    if (original.isEmpty) return false;
    final translated = (data['translated_text'] ?? '').toString().trim();
    if (translated.isEmpty) return true;
    // 🎧 [STEP-2] 배울 언어 줄이 원문 자리에 그대로 복사돼 배울글과 똑같이
    //   남은 방(2026-09-12 실기기, 첫 Step 2 방)은 한 번 다시 만든다.
    if (_isListeningStep2AiLine(data) &&
        step2AiLineNeedsNativeRender(data) &&
        original == translated) {
      return _targetRepairAttempted.add(docId);
    }
    if ((data['duo_mode'] ?? '').toString().trim().isEmpty) return false;
    if (_recordSameLang == true) return false;
    final target = (_sessionTargetLang ?? '').trim();
    if (!textContradictsLanguage(translated, target)) return false;
    return _targetRepairAttempted.add(docId);
  }

  /// 🎧 [STEP-2] AI가 배울 언어로 한 말을 대화 언어로 옮겨 **원문 자리**에 둔다.
  ///
  /// 본체는 `step2_native_render.dart` — 대화방이 나갈 때 먼저 돌린다. 여기는
  /// 그때 실패했거나 옛 빌드로 나간 방을 위한 두 번째 기회다.
  Future<bool> _renderStep2AiLineToNative(
    DocumentReference messageRef,
    String source, {
    bool duoCall = false,
  }) async {
    final String targetLanguage = (_sessionTargetLang ?? 'English').trim();
    final String nativeLanguage = (_sessionNativeLang ?? 'English').trim();
    try {
      final ok = await renderStep2MessageToNative(
        messageRef: messageRef,
        source: source,
        apiKey: _apiKey,
        nativeLang: nativeLanguage,
        targetLang: targetLanguage,
        context: _historyRepairContext(messageRef),
        duoCall: duoCall,
      );
      if (!ok) {
        _recordTargetFailure(messageRef.id, 'network');
        return false;
      }
      debugPrint('[HISTORY-TARGET] generated msg=${messageRef.id} '
          'model=$kHistoryRepairModel step2_native_render '
          'src=$targetLanguage→$nativeLanguage');
      _clearTargetFailure(messageRef.id);
      return true;
    } catch (error) {
      debugPrint('[HISTORY-TARGET] step2_native failed msg=${messageRef.id} '
          'reason=${error.runtimeType}');
      _recordTargetFailure(messageRef.id, 'network');
      return false;
    }
  }

  /// 🎧 [STEP-2] 듣기 연습 구간에서 AI가 **배울 언어로** 말한 줄인가.
  ///   공부방 대사는 전부 대화 언어여야 하므로(실장님, 2026-09-12) 이 줄은
  ///   번역 방향이 반대다 — 배울 언어 원문을 대화 언어로 옮겨 원문 자리에
  ///   두고, AI가 실제로 한 말은 배울글 자리에 그대로 둔다.
  bool _isListeningStep2AiLine(Map<String, dynamic>? data) =>
      isStep2AiLine(data);

  /// 원문을 대화 언어로 옮겨 원문 자리에 둘 줄인가 — Step 2 AI 줄, 또는
  /// Duo 직접 대화에서 배울 언어로 말한 줄.
  bool _lineRendersToNative(Map<String, dynamic>? data) =>
      _isListeningStep2AiLine(data) || _duoLineSpokenInTarget(data);

  /// 🌐 [TWO-LANG] Duo 직접 대화에서 **배울 언어로 말한** 줄인가.
  ///   공부방은 대화 언어로 시작한다(실장님 2026-11-30). 이 줄은 Step 2처럼
  ///   대화 언어로 옮겨 원문 자리에 두고, 실제로 한 말은 배울글 자리에 둔다.
  bool _duoLineSpokenInTarget(Map<String, dynamic>? data) {
    if (data == null) return false;
    // 🌐 [TWO-LANG] 서클톡·시나리오톡의 섞인 유저 줄도 같은 길을 탄다.
    if (data[kTwoLangField] != true &&
        (data['duo_mode'] ?? '').toString().trim() != 'direct') {
      return false;
    }
    if ((data['target_generated_by'] ?? '').toString() ==
        kDuoNativeRenderMarker) {
      return false;
    }
    if (_recordSameLang == true) return false;
    final String native = (_sessionNativeLang ?? '').trim();
    final String target = (_sessionTargetLang ?? '').trim();
    if (native.isEmpty || target.isEmpty) return false;
    final String spoken = _normLangCode(_sourceLangForMessage(data));
    if (spoken == _normLangCode(target) && spoken != _normLangCode(native)) {
      return true;
    }
    // 🌐 대화 언어로 말하다 배울 언어를 **섞은** 줄도 같은 길을 탄다. 공부방은
    //   한 줄 전체가 대화 언어로 보여야 하므로, 섞인 줄도 전체를 대화 언어로
    //   옮기고 배울글은 확정 뒤 그 원문에서 새로 만든다(내가 맞게 말한 배울
    //   언어 구간은 그대로 살린다). 사용자가 이미 고친 줄은 건드리지 않는다.
    if (data[kMessageUserEditedAtField] != null) return false;
    return textMixesTarget(
        (data['original_text'] ?? '').toString(), native, target);
  }

  /// 🌐 [TWO-LANG] 공부방을 열기 전에 배울 언어로 말한 Duo 줄을 대화 언어로
  ///   옮긴다. 확정 전 첫 화면부터 대화 언어로 보여야 유저가 그 문장을
  ///   고쳐 확정할 수 있다. 실패한 줄은 확정 뒤 배울글 생성 때 다시 시도된다.
  Future<void> _renderDuoTargetLinesToNative() async {
    if (_apiKey.isEmpty || !_historyTargetAllowed()) return;
    try {
      final snap = await widget.historyDoc
          .collection('messages')
          .orderBy('created_at')
          .get();
      final pending = snap.docs.where((d) =>
          (d.data()['translated_text'] ?? '').toString().trim().isEmpty &&
          _duoLineSpokenInTarget(d.data()));
      int done = 0;
      int total = 0;
      for (final doc in pending) {
        total++;
        final source = (doc.data()['original_text'] ?? '').toString().trim();
        if (source.isEmpty) continue;
        if (await _renderStep2AiLineToNative(doc.reference, source,
            duoCall: true)) {
          done++;
        }
      }
      if (total > 0) {
        debugPrint('[DUO-NATIVE] history=$_historyId rendered=$done/$total');
      }
    } catch (e) {
      debugPrint('[DUO-NATIVE] failed=${e.runtimeType}');
    }
  }

  Future<bool> _generateAndCacheHistoryTarget(
    DocumentReference messageRef,
    String originalText,
    String sourceLanguage, {
    bool renderToNative = false,
    bool duoCall = false,
  }) {
    final existing = _targetTranslationInFlight[messageRef.id];
    if (existing != null) return existing;
    final future = _runInTargetSlot(() => _performHistoryTargetGeneration(
        messageRef, originalText, sourceLanguage,
        renderToNative: renderToNative, duoCall: duoCall));
    _targetTranslationInFlight[messageRef.id] = future;
    // 진행 중 표시("번역 중")를 띄우고 지우기 위한 rebuild. 이 맵은 원래
    // 중복 요청 방지용이었고 화면에는 전혀 드러나지 않았다.
    if (mounted) setState(() {});
    return future.then((ok) {
      if (!ok) _scheduleTargetRetry(messageRef);
      return ok;
    }).whenComplete(() {
      if (identical(_targetTranslationInFlight[messageRef.id], future)) {
        _targetTranslationInFlight.remove(messageRef.id);
      }
      if (mounted) setState(() {});
    });
  }

  /// 배지의 "다시 시도". 실패 원인에 따라 되짚는 자리가 다르다.
  ///
  /// 키를 못 받아 실패했으면 번역 요청을 다시 보내봐야 소용없다. 원격 설정부터
  /// 강제로 다시 받아야 한다.
  Future<void> _retryHistoryTarget(DocumentSnapshot doc) async {
    // 🎫 배지 자체는 잠긴 사람에게도 보인다(그 줄에 배울글이 없는 것은 사실
    //   이므로). 다만 "다시 시도"는 GPT를 부르는 자리라, 여기서 이유를
    //   말한다 — 눌러 봐야 "만들지 못했습니다"만 나오면 왜인지 알 수 없다.
    if (!_guardPaidStudy()) return;
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return;
    final original = (data['original_text'] ?? '').toString().trim();
    if (original.isEmpty) return;
    _resumeHistoryFromUserAction();
    if (!await _ensureApiKey()) {
      if (!mounted) return;
      _showRoomEntryToast('설정을 아직 받지 못했습니다. 잠시 후 다시 시도해 주세요');
      return;
    }
    _clearTargetFailure(doc.id); // 배지 → "번역 중"으로 바뀐다
    final ok = await _generateAndCacheHistoryTarget(
      doc.reference,
      original,
      _sourceLangForMessage(data),
      renderToNative: _lineRendersToNative(data),
      duoCall: _duoLineSpokenInTarget(data),
    );
    if (!mounted || ok) return;
    _showRoomEntryToast(
        '번역을 다시 만들지 못했습니다 · ${_targetFailureLabel(_targetFailures[doc.id] ?? '')}');
  }

  /// 원문 교정에 쓸 앞뒤 대화.
  ///
  /// 한 줄만 보고는 "우리 병 중에서"가 잘못 적힌 것인지 알 수 없다. 앞뒤에
  /// 총무·작가 이야기가 있어야 "병"이 "반"이었음을 복원할 수 있다.
  /// 지금 줄 자체는 뺀다 — 고쳐야 할 대상이지 근거가 아니다.
  /// 🧭 [SUBJECT-HINT] 이 줄에 붙은 참고 주어. 없으면 빈 문자열이다.
  ///
  /// 3자가 나오는 줄에만 값이 있다 — 두 사람의 통화라 거의 모든 줄은 나
  /// 아니면 너이고, 그런 줄에는 정돈이 아무것도 붙이지 않는다.
  String _subjectHintOf(String docId) {
    for (final doc in _cachedDocs) {
      if (doc.reference.id != docId) continue;
      final data = doc.data() as Map<String, dynamic>?;
      return (data?[kMessageSubjectHintField] ?? '').toString().trim();
    }
    return '';
  }

  String _historyRepairContext(DocumentReference messageRef) {
    final docs = _cachedDocs;
    final idx = docs.indexWhere((d) => d.reference.id == messageRef.id);
    if (idx < 0) return '';
    const int window = 4;
    // 🧭 [CAST] 등장인물은 대화 첫머리에서 정해진다("둘째가 집에 들어와 있어").
    //   창이 뒤로 밀려 그 줄이 빠지면, 주어를 생략한 뒷줄이 전부 말한 사람
    //   얘기로 번역된다("지금 취업 준비 중이야" → "I'm preparing..."). 그래서
    //   앞머리는 창 밖이어도 항상 싣는다.
    const int openingLines = 2;
    final int start = idx - window < 0 ? 0 : idx - window;
    final int end =
        idx + window + 1 > docs.length ? docs.length : idx + window + 1;
    final picked = <int>{};
    for (int i = 0; i < openingLines && i < docs.length; i++) {
      picked.add(i);
    }
    for (int i = start; i < end; i++) {
      picked.add(i);
    }
    final ordered = picked.toList()..sort();
    final buffer = StringBuffer();
    int? previous;
    for (final i in ordered) {
      // 번역할 줄 자체는 빼되, 자리는 이어진 것으로 친다(생략 표시 방지).
      if (i == idx) {
        previous = i;
        continue;
      }
      final data = docs[i].data() as Map<String, dynamic>?;
      if (data == null) continue;
      final text = (data['original_text'] ?? '').toString().trim();
      if (text.isEmpty) continue;
      // 앞머리와 창 사이가 떨어져 있으면 끊긴 자리를 알려 준다.
      if (previous != null && i > previous + 1) buffer.writeln('...');
      final role = (data['role'] ?? '').toString().toUpperCase();
      buffer.writeln('${role == 'HOST' ? 'USER' : 'AI'}: $text');
      previous = i;
    }
    return buffer.toString().trim();
  }

  Future<bool> _performHistoryTargetGeneration(
    DocumentReference messageRef,
    String originalText,
    String sourceLanguage, {
    bool renderToNative = false,
    bool duoCall = false,
  }) async {
    if (!_historyTargetAllowed()) return false;
    final source = originalText.trim();
    if (source.isEmpty) return false;
    if (_apiKey.isEmpty) {
      _recordTargetFailure(messageRef.id, 'no_key');
      return false;
    }
    if (renderToNative) {
      final bool rendered =
          await _renderStep2AiLineToNative(messageRef, source, duoCall: duoCall);
      if (!rendered || !duoCall) return rendered;
      // 🌐 [TWO-LANG] 듀오 줄은 대화 언어로 옮기면 배울글이 비어 있다. 방금
      //   옮긴 원문에서 곧바로 배울글을 만든다. 이 호출은 renderToNative가
      //   아니므로 한 번만 돈다.
      try {
        final fresh = await messageRef.get();
        final freshData = fresh.data() as Map<String, dynamic>?;
        final String nativeText =
            (freshData?['original_text'] ?? '').toString().trim();
        if (nativeText.isEmpty) return false;
        return _performHistoryTargetGeneration(
            messageRef, nativeText, (_sessionNativeLang ?? '').trim());
      } catch (error) {
        debugPrint('[DUO-NATIVE] target chain failed '
            'msg=${messageRef.id} reason=${error.runtimeType}');
        return false;
      }
    }
    // 🩹 [FREE-TALK-LINE-FIX] Free Talk 유저 줄은 대화방에서 이미 유저 낱말을
    //   살린 바른 문장으로 고쳤다. 뜻을 고치지 않았으면 그 문장을 배울글로
    //   그대로 쓴다 — 뜻에서 다시 번역하면 하지 않은 말로 부풀 수 있다.
    DocumentSnapshot? cachedDoc;
    for (final doc in _cachedDocs) {
      if (doc.id == messageRef.id) {
        cachedDoc = doc;
        break;
      }
    }
    final keptTarget = freeTalkKeptTargetLine(
        cachedDoc?.data() as Map<String, dynamic>?, source);
    if (keptTarget != null) {
      try {
        await messageRef.update(<String, dynamic>{
          'translated_text': keptTarget,
          'target_generated_by': 'free_talk_line',
          'target_generated_at': FieldValue.serverTimestamp(),
        });
        debugPrint('[FREE-TALK-LINE-FIX] kept target msg=${messageRef.id}');
        return true;
      } catch (error) {
        debugPrint('[FREE-TALK-LINE-FIX] keep failed msg=${messageRef.id} '
            'reason=${error.runtimeType} → generate');
      }
    }
    try {
      final targetLanguage = (_sessionTargetLang ?? 'English').trim();
      final sourceName =
          sourceLanguage.trim().isEmpty ? 'English' : sourceLanguage.trim();
      // 원문과 타겟이 같은 언어면 번역할 게 없다. Duo 직접 대화는 줄마다 언어가
      // 달라 **그 줄의 언어만** 본다 — 내 설정이 영어·영어여도 상대의 한국어
      // 줄은 번역해야 한다. 다른 모드는 방 단위 판정(_recordSameLang)도 본다.
      final bool directLine =
          ((cachedDoc?.data() as Map<String, dynamic>?)?['duo_mode'] ?? '')
                  .toString()
                  .trim() ==
              'direct';
      final sameLanguage = (!directLine && _recordSameLang == true) ||
          _normLangCode(sourceName) == _normLangCode(targetLanguage);
      String targetText = source;
      // ✨ [SAME-LANG] 영어로 말하며 영어를 배우는 통화다. 그대로 베끼면 서툰
      //   문장이 모범 문장 자리에 앉으므로 배울글만 다듬는다(원문은 그대로).
      final bool polishSameLang =
          directLine && sameLanguage && _recordSameLang == true;
      // 문맥으로 되살린 원문. 교정할 게 없으면 source와 같게 돌아온다.
      String repairedOriginal = '';
      // 🎨 [AI-STYLE] 로비에서 고른 스타일. 영어 타겟이 아니면 빈 문자열이라
      //   프롬프트가 예전과 한 글자도 달라지지 않는다. 교정된 원어 줄에는
      //   절대 걸리면 안 되므로 scope로 번역문만 지목한다.
      final String styleBlock = aiStylePromptBlock(
        targetLang: targetLanguage,
        scope: 'the "target" translation, '
            'never the corrected $sourceName line',
      );
      // 🌐 [TWO-LANG] 듀오 직접 대화에서 대화 언어로 옮긴 줄이면, 사용자가
      //   **실제로 한 말**(`original_text_raw`)을 참고로 함께 준다. 배울 언어를
      //   맞게 말한 구간은 배울글에 그대로 살리기 위해서다. 틀렸거나 줄이
      //   고쳐졌으면 대화 언어 원문(LINE)을 따른다.
      String spokenReference = '';
      final Map<String, dynamic>? cachedLineData =
          cachedDoc?.data() as Map<String, dynamic>?;
      if ((cachedLineData?['duo_mode'] ?? '').toString().trim() == 'direct' ||
          cachedLineData?[kTwoLangField] == true) {
        try {
          final fresh = await messageRef.get();
          final freshData = fresh.data() as Map<String, dynamic>?;
          if ((freshData?['target_generated_by'] ?? '').toString() ==
              kDuoNativeRenderMarker) {
            spokenReference =
                (freshData?['original_text_raw'] ?? '').toString().trim();
          }
        } catch (_) {}
      }
      if (spokenReference == source) spokenReference = '';
      final String spokenRefRule = spokenReference.isEmpty
          ? ''
          : '''

SPOKEN LINE — what the speaker actually said before LINE was written in $sourceName. They may have mixed $targetLanguage into it:
- Where the speaker said something in $targetLanguage and it is correct, natural $targetLanguage that still fits LINE, keep that exact wording in the translation.
- Where that wording is wrong or unnatural, or no longer matches LINE (LINE may have been edited since), translate from LINE instead.
- LINE decides the meaning. Never add anything that is in neither. This never changes the corrected $sourceName line.
''';
      final String context = _historyRepairContext(messageRef);
      // 🧭 [SUBJECT-HINT] 이 줄이 누구 얘기인지 이미 정해져 있으면 싣는다.
      //   줄마다 호출이 따로 도는 구조라 GPT 혼자서는 사람을 일관되게 못
      //   고른다. 정해진 값을 주는 것이 그 흔들림을 없애는 유일한 길이다.
      final String subjectHint = _subjectHintOf(messageRef.id);
      final String lineBlock = (subjectHint.isEmpty
              ? 'LINE: $source'
              : 'SUBJECT: $subjectHint\nLINE: $source') +
          (spokenReference.isEmpty
              ? ''
              : '\nSPOKEN LINE: $spokenReference');
      final String userContent = context.isEmpty
          ? lineBlock
          : 'SURROUNDING CONVERSATION:\n$context\n\n$lineBlock';
      final String polishPrompt =
          '''You are preparing ONE line of a saved voice conversation for a language-learning review screen.

The speaker is learning $targetLanguage and said this line in $targetLanguage on a call between two people. It came from speech recognition.

Rewrite LINE as the natural spoken $targetLanguage the speaker meant to say, so they can practice it.
- Fix grammar, word choice and word order. Use SURROUNDING CONVERSATION to settle misheard words and missing subjects.
- Keep the meaning, viewpoint, tone and politeness level. Do not add or remove information, and never invent a name, number, or fact.
- Stay close to the speaker's own words and level. If LINE is already natural, return it unchanged.
Reply as JSON: {"target": "<the natural $targetLanguage line>"}$styleBlock''';
      if (!sameLanguage || polishSameLang) {
        final response = await http
            .post(
              SecureAiGateway.openAiUri('/v1/chat/completions'),
              headers: <String, String>{
                'Authorization': 'Bearer $_apiKey',
                'Content-Type': 'application/json; charset=utf-8',
              },
              body: jsonEncode(<String, dynamic>{
                'model': kHistoryRepairModel,
                'reasoning_effort': kHistoryTextReasoningEffort,
                'max_completion_tokens': 1000,
                'response_format': <String, String>{'type': 'json_object'},
                'messages': <Map<String, String>>[
                  <String, String>{
                    'role': 'system',
                    'content': polishSameLang
                        ? polishPrompt
                        : '''You are preparing ONE line of a saved voice conversation for a language-learning review screen.

The line came from speech recognition, so a word may have been misheard. Use the surrounding lines to restore what the speaker actually said, then translate that.

CORRECTED $sourceName LINE — rules:
- Fix ONLY words speech recognition clearly got wrong. The signal is a word that makes no sense in this conversation.
- Never rephrase, polish, shorten, expand, or change the speaker's wording, style, tone, or politeness level.
- Never add or remove information, and never invent a name, number, or fact.
- Keep the word count identical. Replace at most one or two clearly misheard words, each with a similar-sounding word. If more than that looks off, the line was NOT misheard — return it EXACTLY as given.
- Changing a particle, an ending, the word order, the subject, or who does what to whom is NOT a correction. It is a rewrite, and a rewrite is forbidden here.
- If nothing is clearly wrong, return the line EXACTLY as given.

TRANSLATION — natural spoken $targetLanguage of the corrected line. Preserve the speaker viewpoint, meaning, tone, and relationship.

WHO THE LINE IS ABOUT — read this before you translate:
- $sourceName leaves out the subject and the object whenever they are already understood. $targetLanguage cannot. You must supply them, and SURROUNDING CONVERSATION is where they are.
- This is a call between two people, so nearly every line is about one of those two — the speaker, or the person they are talking to. Reach for "I" and "you" first. Take a third person only when the line actually points at one.
- THE TWO PEOPLE ON THIS CALL ARE NEVER "he", "she", OR "they". The one speaking is "I". The one being spoken to is "you". There is no wording, no missing subject, and no awkward phrasing that makes a third-person word right for either of them — if you have written one for a person who is on this call, it is wrong, and the line is about "I" or "you".
- $sourceName says a third person out loud whenever it means one, because the listener could not follow otherwise (그 사람이, 그들이, 선생님이). No such mention, and no third person just handed the topic, means the line is about the speaker or the listener.
- The one exception: when the turns just before were about a third person and this line plainly carries that same topic on, it is still about that person.
- When the line IS about a third person, name them by the role or relationship the conversation itself gives — the teacher, the guide, my friend, your mom — or by their name if one was said. A role noun reads the same on every line, so it holds that person steady through the whole conversation.
- NEVER invent a gender. Write "he" or "she" only where the conversation states which one. Where it does not, the role noun already carries no gender, so use that. Fall back on "they" only when the conversation gives no noun at all — and then use "they" for that person in every line, never switching to "he" or "she" later.
- Keep each person's relationship to the speaker exactly as stated. Do not promote, demote, or merge them, and do not invent one who was never mentioned.
- When a SUBJECT line is given below, who this line is about has already been settled. Take it as decided: the line is about that person, name them the way SUBJECT names them, and do not go hunting through the surrounding lines for someone else.
- These subject rules serve the TRANSLATION only. Never reach back and change the corrected $sourceName line to match them.
${spokenRefRule}Reply as JSON: {"original": "<corrected $sourceName line>", "target": "<$targetLanguage translation>"}$styleBlock''',
                  },
                  <String, String>{
                    'role': 'user',
                    'content': userContent,
                  },
                ],
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          debugPrint(
              '[HISTORY-TARGET] status=${response.statusCode} msg=${messageRef.id}');
          _recordTargetFailure(
              messageRef.id, _targetFailureKindForStatus(response.statusCode));
          return false;
        }
        final body =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        logCompletionBudget('[HISTORY-TARGET]', body);
        final choices = body['choices'] as List? ?? const <dynamic>[];
        final firstChoice =
            choices.isEmpty ? null : choices.first as Map<String, dynamic>?;
        final message = firstChoice?['message'] as Map<String, dynamic>?;
        final content = (message?['content'] ?? '').toString().trim();
        // JSON이 깨져 오면 교정은 포기하고 번역만 살린다. 원문을 못 고치는
        // 것보다 줄이 통째로 비는 쪽이 훨씬 나쁘다.
        try {
          final parsed = jsonDecode(content) as Map<String, dynamic>;
          targetText = (parsed['target'] ?? '').toString().trim();
          repairedOriginal = (parsed['original'] ?? '').toString().trim();
        } catch (_) {
          debugPrint('[HISTORY-TARGET] json_parse_failed msg=${messageRef.id}');
          targetText = content;
        }
      }
      if (targetText.isEmpty) {
        _recordTargetFailure(messageRef.id, 'empty');
        return false;
      }
      // 📝 [ORIGIN-REPAIR] 전사가 잘못 들은 낱말을 문맥으로 되살린다.
      //   대화방에서는 손대지 않는다 — 실장님 지시(2026-08-18). 히스토리는
      //   학습 자료라, 원문이 깨진 채로 남으면 그걸 보고 외우게 된다.
      //
      //   **원본 전사는 지우지 않는다.** `original_text_raw`에 남겨 두어야
      //   교정이 잘못됐을 때 되짚을 수 있고, 무엇이 어떻게 들렸는지도 남는다.
      // 🛡️ 받은 교정문이 **교정인지 다시 쓴 문장인지**를 본다. 프롬프트로
      //   못 박아도 모델은 종종 문장을 통째로 바꾼다. 그때는 전사 원문을
      //   지킨다 — 못 고친 낱말이 남는 편이, 하지 않은 말이 남는 것보다 낫다.
      final bool overreach = repairedOriginal.isNotEmpty &&
          repairedOriginal != source &&
          !isMinimalTranscriptRepair(source, repairedOriginal);
      if (overreach) {
        debugPrint('[ORIGIN-REPAIR] rejected msg=${messageRef.id} '
            '"$source" ↛ "$repairedOriginal"');
      }
      // 📝 [확정본 우선] 새 흐름 방에서는 원문을 **한 글자도 바꾸지 않는다.**
      //   사용자가 방금 눈으로 훑고 확정한 글이라, 전사 교정이 끼어들 자리가
      //   아니다. 배울글만 만든다.
      final bool repaired = repairedOriginal.isNotEmpty &&
          repairedOriginal != source &&
          !overreach &&
          !historyStateIsExplicit(_cachedRoomData);
      await messageRef.update(<String, dynamic>{
        'translated_text': targetText,
        if (repaired) 'original_text': repairedOriginal,
        if (repaired) 'original_text_raw': source,
        if (repaired) 'original_repaired_at': FieldValue.serverTimestamp(),
        'target_generated_by': polishSameLang
            ? kDuoSameLangPolishMarker
            : sameLanguage
                ? 'copy'
                : kHistoryRepairModel,
        'target_generated_at': FieldValue.serverTimestamp(),
      });
      if (repaired) {
        debugPrint('[ORIGIN-REPAIR] msg=${messageRef.id} '
            '"$source" → "$repairedOriginal"');
      }
      debugPrint('[HISTORY-TARGET] generated msg=${messageRef.id} '
          'model=${sameLanguage && !polishSameLang ? 'copy' : kHistoryRepairModel} '
          'src=$sourceName tgt=$targetLanguage '
          'roomSameLang=$_recordSameLang repaired=$repaired');
      _clearTargetFailure(messageRef.id);
      return true;
    } catch (error) {
      debugPrint(
          '[HISTORY-TARGET] failed msg=${messageRef.id} reason=${error.runtimeType}');
      _recordTargetFailure(messageRef.id, 'network');
      return false;
    }
  }

  Future<void> _ensureHistoryTargets(List<DocumentSnapshot> docs) async {
    // 📝 [DRAFT-GATE] 확정 전에는 만들지 않는다(`_scheduleMissingTargetGeneration`).
    if (_historyIsDraft) return;
    if (!_usesDeferredHistoryTargets || _apiKey.isEmpty) return;
    final tasks = <Future<bool>>[];
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      if (_kRequestFailureKinds.contains(_targetFailures[doc.id])) continue;
      if (_historyTargetNeedsWork(doc.id, data)) {
        tasks.add(_generateAndCacheHistoryTarget(
          doc.reference,
          (data['original_text'] ?? '').toString().trim(),
          _sourceLangForMessage(data),
          renderToNative: _lineRendersToNative(data),
          duoCall: _duoLineSpokenInTarget(data),
        ));
      }
    }
    if (tasks.isNotEmpty) await Future.wait(tasks);
  }

  // 📦 [Box 10: 헬퍼 - 권한 요청]
  Future<void> _initPermissions() async {
    await [Permission.microphone].request();
  }

  // 📦 [Box 11-Room: 방 단위 진입]
  //   저장된 대화를 역할 교환 Practice로 연다. 그 다음 단계인
  //   MY ENGLISH / NATIVE ENGLISH는 Practice 화면의 버튼에서 시작한다.
  Future<void> _enterShadowingFromRoom() async {
    if (_isEnteringPractice) return;
    if (!_guardPaidStudy()) return;
    _resumeHistoryFromUserAction();
    if (mounted) setState(() => _isEnteringPractice = true);
    try {
      // 🔄 [FRESH-ROOM] 캐시를 믿지 않는다.
      //
      //   방 문서에는 대화가 끝난 뒤 백그라운드에서 쓰이는 값이 있다. 반면
      //   `_cachedRoomData`는 히스토리 화면이 열릴 때 한 번 읽은 값이라 그
      //   사이에 쓰인 것이 빠져 있다. 문서 하나 더 읽는 값을 치른다.
      var data = _cachedRoomData;
      try {
        final fresh = await widget.historyDoc.get();
        if (!mounted) return;
        final freshData = fresh.data() as Map<String, dynamic>?;
        if (freshData != null) {
          data = freshData;
          _cachedRoomData = freshData;
        }
      } catch (e) {
        debugPrint('[enterShadowing] room refetch $e');
      }
      if (data == null) {
        final snap = await widget.historyDoc.get();
        if (!mounted) return;
        data = snap.data() as Map<String, dynamic>?;
        _cachedRoomData = data;
      }

      if (data == null) {
        _showRoomEntryToast("연습할 대화가 없습니다");
        return;
      }

      _cachedRoomMode = _inferHistoryMode(data);

      // 📝 [DRAFT-GATE] 확정 전 대화로는 연습을 열지 않는다. 지금 연습을
      //   만들어 봐야 사용자가 다음 줄을 고치면 다른 대화가 된다.
      //
      //   막고 끝내지 않는다 — **여기서 바로 확정을 묻는다.** 아래로
      //   내려가 버튼을 찾아 누르고 다시 올라오는 걸음이 사라진다. 대신
      //   되돌릴 수 없는 동작이므로 확정 버튼과 같은 말로 한 번 묻는다.
      if (!historyGenerationAllowed(data)) {
        if (!await _confirmFinalizeForPractice()) return;
        if (!mounted) return;
        data = _cachedRoomData ?? data;
      }

      // 대화 재생 연습(Practice)으로 들어간다. MY ENGLISH / NATIVE ENGLISH는
      // 학습 경로 카드를 누를 때 각각 만든다.
      await _remoteConfigFuture;
      // 확정 직후 번역 생성과 ESSAY가 바로 키를 쓴다. 열 때 못 받았으면 여기서.
      await _ensureApiKey();
      if (!mounted) return;
      var messageDocs = _cachedDocs;
      if (messageDocs.isEmpty) {
        final messagesSnap = await widget.historyDoc
            .collection('messages')
            .orderBy('created_at', descending: false)
            .get();
        messageDocs = _visibleMessages(messagesSnap.docs);
        _cachedDocs = messageDocs;
      }
      await _ensureHistoryTargets(messageDocs);
      final refreshedMessages = await widget.historyDoc
          .collection('messages')
          .orderBy('created_at', descending: false)
          .get();
      messageDocs = _visibleMessages(refreshedMessages.docs);
      _cachedDocs = messageDocs;
      if (!mounted) return;

      // 타겟을 끝내 못 만든 줄이 몇 개인지 먼저 센다.
      //
      // ⚠️ 아래 `?? original_text` 폴백은 **필드가 null일 때만** 돈다. Duo 직접
      //    대화는 `translated_text`를 빈 문자열로 저장하므로 폴백이 돌지 않고,
      //    그 줄은 아래 `where`에서 조용히 빠진다. 모국어를 따라 읽히지 않는
      //    결과 자체는 옳으니 동작은 그대로 두고, **몇 줄이 빠졌는지 알린다.**
      final int untranslatedCount = _usesDeferredHistoryTargets
          ? messageDocs.where((doc) {
              final d = doc.data() as Map<String, dynamic>;
              return (d['translated_text'] ?? '').toString().trim().isEmpty &&
                  (d['original_text'] ?? '').toString().trim().isNotEmpty;
            }).length
          : 0;

      final tutorLines = messageDocs
          .map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final caption = duoOriginalVoiceCaption(
              d,
              _sessionTargetLangName(),
              edited: d[kMessageUserEditedAtField] != null ||
                  d[kMessageSubjectHintEditedField] != null,
            );
            return <String, dynamic>{
              'role': d['role'] ?? 'HOST',
              'text':
                  (d['translated_text'] ?? d['original_text'] ?? '').toString(),
              if (caption != null) ...{
                kDuoOriginalVoiceId: d[kDuoOriginalVoiceId],
                'original_voice_caption': caption,
              },
            };
          })
          .where((m) => (m['text'] as String).isNotEmpty)
          .toList();

      if (tutorLines.isEmpty) {
        // 대화는 멀쩡히 쌓여 있는데 번역만 실패한 경우를 "대화가 없다"고
        // 말하면 안 된다. 사용자는 기록이 날아간 줄 안다.
        _showRoomEntryToast(untranslatedCount > 0
            ? "번역이 안 돼 연습할 수 없습니다. 대화 화면에서 '다시 시도'를 눌러 주세요"
            : "아직 연습할 대화가 없습니다");
        return;
      }

      if (untranslatedCount > 0) {
        _showRoomEntryToast("$untranslatedCount개 줄은 번역이 안 돼 연습에서 빠졌습니다");
      }

      // 🧹 듀오만 맞장구를 걷어낸다. 저장된 대화는 그대로 두고 연습 재료만
      //   추린다. 전부 맞장구인 방이면 거르지 않는다 — 연습할 것이 없어진다.
      var practiceLines = tutorLines;
      int droppedBackchannels = 0;
      if (_inferHistoryMode(_cachedRoomData) == 'duo') {
        final kept = tutorLines
            .where((m) => !_isBackchannelOnly(m['text'] as String))
            .toList();
        if (kept.isNotEmpty) {
          droppedBackchannels = tutorLines.length - kept.length;
          practiceLines = kept;
        }
      }
      if (droppedBackchannels > 0 && untranslatedCount == 0) {
        _showRoomEntryToast('맞장구 $droppedBackchannels줄은 연습에서 뺐습니다');
      }

      _tutorLines = practiceLines;
      _preferOriginalVoice = false;
      if (practiceLines.any((line) => line.containsKey(kDuoOriginalVoiceId))) {
        await _loadOriginalVoiceGrant();
        if (!mounted) return;
      }

      // 🗂️ 저장돼 있으면 카드에 미리 보인다. 판이 다른 옛 값은 안 읽는다 —
      //   이름 있는 상대까지 보는 정밀 검사는 카드를 누를 때 한 번 더 한다.
      final bool storedSchemaOk =
          _historyString(data, 'speech_schema_version') ==
              _kSpeechSchemaVersion;
      final String storedMySpeech =
          storedSchemaOk ? _historyString(data, 'my_speech') : '';
      final String storedNativeEnglish =
          storedSchemaOk ? _historyString(data, 'native_english') : '';

      if (mounted) {
        setState(() {
          isPracticeMode = true;
          _phase = ShadowingPhase.studySelect;
          _loadP3Locks(data);
          _mySpeech = storedMySpeech;
          _nativeEnglish = _canReuseStoredNativeEnglish(
                  data, storedNativeEnglish, storedMySpeech)
              ? storedNativeEnglish
              : '';
          _mySpeechError = null;
          currentIndex = 0;
          _isAutoRecording = false;
          _tutorAwaitingStart = true;
          _swapRoles = false;
          _tutorAiSpeaking = false;
          _tutorUserRecording = false;
          _tutorPlayingFullback = false;
        });
        // 📖 첫 페이지를 열면 ESSAY 전체가 바로 보여야 한다(실장님 지시,
        //   2026-10-15). 없으면 여기서 만든다 — 확정·결제·모드 검사는
        //   [_ensureMySpeech]가 그대로 한다.
        if (storedMySpeech.trim().isEmpty &&
            _supportsSpeechPractice(_inferHistoryMode(data))) {
          unawaited(_ensureMySpeech());
        }
      }
    } catch (e) {
      _showRoomEntryToast("연습 진입 실패: $e");
    } finally {
      if (mounted) setState(() => _isEnteringPractice = false);
    }
  }

  // 🆕 [TUTOR] 진입/차단 토스트 헬퍼
  void _showRoomEntryToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF2C2C2E),
      ),
    );
  }

  // ── 🎫 [STUDY-GATE] 보기는 열고, 새 비용만 막는다 ──────────────────────
  //
  //   대화 내용·타임라인·이미 만들어 둔 소리는 누구에게나 보인다. 막는 것은
  //   **지금 새로 돈이 나가는 동작**뿐이다 — TTS 생성, GPT 재가공, 녹음 전사,
  //   에코잉·쉐도잉·연습.
  //
  //   두 겹으로 막는다.
  //     ① 눈에 보이는 겹 — 버튼을 흐리게 두고 누르면 이유를 말한다.
  //        눌러도 아무 일이 없는 버튼은 만들지 않는다.
  //     ② 손에 잡히는 겹 — 실제로 API를 부르는 함수 앞에서 한 번 더 막는다.
  //        자동으로 도는 것(빠진 배울글 생성 등)은 버튼을 거치지 않는다.
  //
  //   판정은 `services/study_access.dart` 한 곳에서 온다. 과금 티커도 같은
  //   자리를 보므로 "버튼은 열렸는데 차감만 막힌" 구간이 생기지 않는다.

  StudyAccess get _studyAccess => currentStudyAccess(
        hasDuoGuestStudyPreview: widget.allowDuoGuestStudyPreview,
        hasStudyTrial: widget.studyTrial,
      );

  bool get _paidStudyAllowed => _studyAccess.canUsePaidStudy;

  /// 눌린 버튼에서 부른다. 막혔으면 이유를 알리고 false.
  bool _guardPaidStudy() {
    final access = _studyAccess;
    if (access.canUsePaidStudy) return true;
    _showRoomEntryToast(access.gateLabel);
    debugPrint('[STUDY-GATE] blocked reason=${access.reason.name}');
    return false;
  }

  /// 검수 중인 원문을 재료로 학습 콘텐츠를 만들지 않는다.
  ///
  /// 이 상태는 로딩 실패가 아니다. 사용자가 하단의 `최종 수정 완료`를 눌러
  /// 원문을 확정하면 같은 기능을 정상적으로 다시 이용할 수 있다.
  bool _guardFinalizedStudyFeature() {
    if (!_historyIsDraft) return true;
    _showRoomEntryToast(_uiCopy['finishFinalEditsFirst']);
    debugPrint('[HISTORY-DRAFT-GATE] blocked study feature reason=draft');
    return false;
  }

  /// 📝 배울글 생성만 따로 묻는다. **다른 유료 동작과 판정이 다르다** —
  /// Duo 게스트에게는 열려 있다(`study_access.canBuildHistoryTarget`).
  ///
  /// 게스트 방의 원문은 두 사람이 각자 자기 말로 한 문장이라, 배울글이 없으면
  /// 공부방에 남는 것이 모국어 대화록뿐이다. 그 통화의 값은 호스트가 이미
  /// 냈고 이 생성은 줄당 한 번이라, 여기까지만 연다.
  bool _historyTargetAllowed() {
    final access = _studyAccess;
    if (access.canBuildHistoryTarget) return true;
    debugPrint('[STUDY-GATE] skipped target_generation '
        'reason=${access.reason.name}');
    return false;
  }

  /// 자동 경로·네트워크 함수 앞에서 부른다. 조용히 막는다 — 화면이 스스로
  /// 부른 일이라 알릴 사람이 없다.
  bool _paidStudySilentlyAllowed(String what) {
    if (_paidStudyAllowed) return true;
    debugPrint('[STUDY-GATE] skipped $what '
        'reason=${_studyAccess.reason.name}');
    return false;
  }

  // 🆕 [TUTOR] 사용자가 종료/중단할 때 호출
  void _cancelPracticeAudio() {
    final cancellation = _practiceFullbackCancellation;
    _practiceFullbackCancellation = null;
    _tutorPlayingFullback = false;
    cancellation?.complete();
    _tutorAudioPlayer?.stop().ignore();
    _practiceRetryPlayer?.stop().ignore();
  }

  void _stopTutorPlayback() {
    resetBillingIdle();
    _cancelPracticeAudio();
    if (mounted) {
      setState(() {
        _isTutorPlaying = false;
      });
    }
  }

  // 역할 선택 안내 말풍선 (2.8초 후 자동 사라짐)
  void _showRoleSelectBubble() {
    if (!mounted) return;
    setState(() => _showRoleBubble = true);
    HapticFeedback.mediumImpact();
    _roleBubbleTimer?.cancel();
    _roleBubbleTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _showRoleBubble = false);
    });
  }

  // 📦 [BOX-30: 시작 화면 - 선택값 반영하여 진행]
  Future<void> _startWithPartnerVoice() async {
    if (!_tutorAwaitingStart || _partnerVoicePromptInProgress) return;
    final request = _practicePlaybackRequest;
    bool canStart() =>
        mounted &&
        _phase == ShadowingPhase.turnPractice &&
        _tutorAwaitingStart &&
        _practicePlaybackRequest == request;
    _partnerVoicePromptInProgress = true;
    try {
      final candidates = <String, Map<String, dynamic>>{
        for (final line in _tutorLines)
          if (_lineRepresentsAi(line) && line[kDuoOriginalVoiceId] is String)
            line[kDuoOriginalVoiceId] as String: line,
      };
      final grantReady = _originalVoiceGrantReady;
      if (candidates.isNotEmpty && grantReady != null &&
          !candidates.values.any(_canPlayOriginalLine)) {
        await grantReady.timeout(const Duration(seconds: 2), onTimeout: () {});
      }
      if (!canStart()) return;
      Map<String, dynamic>? confirmed;
      final available = await hasReadablePracticeOriginal(
        candidates.values.where(_canPlayOriginalLine),
        isCurrent: () => canStart() && _canUseOriginalVoice,
        verifyMedia: (line) async {
          if (!_canPlayOriginalLine(line)) return false;
          final packed = await _getOriginalClip(line[kDuoOriginalVoiceId] as String);
          if (packed == null || !canStart() || !_canPlayOriginalLine(line)) {
            return false;
          }
          if (!await isDuoOriginalVoiceDecodable(packed) ||
              !canStart() || !_canPlayOriginalLine(line)) return false;
          confirmed = line;
          return true;
        },
      );
      if (!canStart()) return;
      final confirmedLine = confirmed;
      final original = await choosePracticePartnerVoice(
        context,
        available: available && confirmedLine != null && _canPlayOriginalLine(confirmedLine),
        playableUntil: _originalVoicePlaybackDeadline,
      );
      if (original == null || !canStart()) return;
      _confirmStart(swap: false, preferOriginal: original);
    } finally {
      _partnerVoicePromptInProgress = false;
    }
  }

  void _confirmStart({required bool swap, bool preferOriginal = false}) {
    _resumeHistoryFromUserAction();
    if (mounted) {
      setState(() {
        _preferOriginalVoice =
            !swap && preferOriginal && _tutorLines.any(_canPlayOriginalLine);
        ++_practicePlaybackRequest;
        for (final line in _tutorLines) {
          line.remove('played_original_voice');
        }
        _swapRoles = swap;
        _tutorAwaitingStart = false;
      });
    }
    if (_preferOriginalVoice) unawaited(_savePracticeOriginalClips());
    _startTurnPractice();
  }

  // ============================================================================
  // 📦 [Box 11-C: 양방향 턴제 연습 엔진 (Turn-Based Practice)]
  // ============================================================================

  void _startTurnPractice() {
    _resumeHistoryFromUserAction();
    if (!mounted || _tutorLines.isEmpty) return;
    currentIndex = 0;
    if (_roleDiagnosticsEnabled) {
      _roleDiagEvents.clear();
      _roleDiagClock..reset()..start();
      _roleDiag('practice_start');
    }
    // currentIndex는 화면이 읽는 값이라 여기서 한 번 다시 그린다.
    if (mounted) setState(() {});
    // 목록을 controller로 먼저 맨 위에 되돌린다. 끝까지 내려간 상태에서는
    // ListView.builder가 아이템 0을 버려 `_practiceItemKeys[0]`의 context가
    // null이고, 그러면 아래 `_scrollPracticeToIndex(0)`이 조용히 아무것도
    // 하지 않는다 — 소리는 첫 대사인데 화면만 끝에 남는다.
    if (_practiceScrollController.hasClients) {
      _practiceScrollController.jumpTo(0);
    }
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollPracticeToIndex(0));
    _checkAndStartTurn();
  }

  void _nextTurn() {
    BillingTicker.instance.resumeFromActivity('history_practice_next');
    if (!mounted || !isPracticeMode || isPaused) return;
    final next = currentIndex + 1;
    if (next >= _tutorLines.length) {
      if (mounted) {
        setState(() {
          currentIndex = next;
          _showRetryHint = false;
        });
        // 🆕 [BOX-34] 완료: 자동 종료 대신 완료 화면 표시
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollPracticeToIndex(_tutorLines.length - 1));
      }
      return;
    }
    if (mounted)
      setState(() {
        currentIndex = next;
        _showRetryHint = false;
      });
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollPracticeToIndex(next));
    _checkAndStartTurn();
  }

  void _checkAndStartTurn() {
    if (!mounted || !isPracticeMode || isPaused) return;
    if (currentIndex >= _tutorLines.length) return;
    final line = _tutorLines[currentIndex];
    final bool isAiTurn = _isAiTurn(line); // 🆕 [BOX-32]
    if (isAiTurn) {
      _checkAndPlayAILine();
    } else {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && isPracticeMode && !isPaused && !_isAutoRecording) {
          _startAutoVADRecording();
        }
      });
    }
  }

  Future<void> _prefetchNextPracticePartner(int index, int request) async {
    if (!_samePracticeTurn(index, request)) return;
    final next = nextPracticePartnerLine(
      _tutorLines, index,
      isPartner: _isAiTurn,
      hasText: (line) => (line['text'] as String).trim().isNotEmpty,
    );
    if (next == null) return;
    final line = _tutorLines[next];
    final key = (request, next);
    if (_practicePrefetchedPartner == key ||
        (_preferOriginalVoice && _canPlayOriginalLine(line))) return;
    _practicePrefetchedPartner = key;
    _roleDiag('ai_prefetch_start');
    try {
      final audio = await _getOrFetchPracticeTTS(
        (line['text'] as String).trim(), _practiceVoiceForLine(line), gemini: true,
      );
      if (_samePracticeTurn(index, request)) {
        _roleDiag(audio == null ? 'ai_prefetch_unavailable' : 'ai_prefetch_ready');
      }
    } catch (_) {
      // Prefetch must not interrupt recording or advance the turn.
      if (_samePracticeTurn(index, request)) _roleDiag('ai_prefetch_unavailable');
    }
  }

  Future<void> _checkAndPlayAILine() async {
    if (!mounted || !isPracticeMode || currentIndex >= _tutorLines.length)
      return;
    final index = currentIndex;
    final line = _tutorLines[index];
    final request = ++_practicePlaybackRequest;
    bool current() =>
        mounted &&
        isPracticeMode &&
        !isPaused &&
        _phase == ShadowingPhase.turnPractice &&
        currentIndex == index &&
        _practicePlaybackRequest == request;
    final text = (line['text'] as String).trim();
    if (text.isEmpty) {
      _nextTurn();
      return;
    }
    final voice = _practiceVoiceForLine(line);
    if (mounted) setState(() => _tutorAiSpeaking = true); // 🆕 [BOX-31]
    _resumeHistoryFromUserAction();
    try {
      _roleDiag('partner_prepare');
      final original = await _practiceOriginalVoice(line);
      if (!current()) {
        unawaited(releaseDuoOriginalVoiceFile(original));
        return;
      }
      if (original != null && _canPlayOriginalLine(line)) {
        try {
          _practiceOriginalPlaybackFile = original;
          setState(() => line['played_original_voice'] = true);
          await audioPlayer.setSource(DeviceFileSource(original.path));
          if (!current()) return;
          await audioPlayer.resume();
          if (current()) _roleDiag('original_play_started');
          return;
        } catch (_) {
          _releasePracticeOriginalVoice();
          if (!current()) return;
        }
      } else {
        unawaited(releaseDuoOriginalVoiceFile(original));
      }
      setState(() => line['played_original_voice'] = false);
      final audio = await _getOrFetchPracticeTTS(text, voice, gemini: true);
      if (!current()) return;
      if (audio != null) {
        line['ai_audio_bytes'] = audio;
        await audioPlayer.setSource(BytesSource(audio));
        if (!current()) return;
        await audioPlayer.resume();
        if (current()) _roleDiag('ai_play_started');
      } else {
        _roleDiag('ai_audio_unavailable');
        setState(() => _tutorAiSpeaking = false);
        _nextTurn();
      }
    } catch (e) {
      debugPrint("[playSmartAudio] $e");
      if (current()) {
        setState(() => _tutorAiSpeaking = false);
        _nextTurn();
      }
    }
  }

  String get _originalVoiceRoomId =>
      (_cachedRoomData?[kDuoRoomIdField] ?? '').toString();

  bool get _canUseOriginalVoice =>
      !_originalVoiceBlocked &&
      _originalVoiceOwner != null &&
      _originalVoiceOwner == FirebaseAuth.instance.currentUser?.uid;

  String? get _originalVoiceDownloadSpeaker =>
      _canUseOriginalVoice && duoOriginalVoiceDownloadAvailable(_originalVoiceGrant)
          ? duoOriginalVoiceSpeaker(
              _originalVoiceGrant,
              uid: _originalVoiceOwner!,
              historyId: widget.historyDoc.id,
            )
          : null;

  bool _canPlayOriginalLine(Map<String, dynamic> line) {
    final clipId = line[kDuoOriginalVoiceId];
    return _canUseOriginalVoice &&
        clipId is String &&
        ((_savedOriginalVoiceUntil?.isAfter(DateTime.now()) == true &&
                _savedOriginalClips.contains(clipId)) ||
            _originalVoiceDownloadSpeaker != null);
  }

  Future<void> _loadOriginalVoiceGrant() async {
    _originalVoiceGrantReady = null;
    final roomId = _originalVoiceRoomId;
    final user = FirebaseAuth.instance.currentUser;
    if (!duoOriginalVoiceSupported ||
        roomId.isEmpty ||
        user == null ||
        user.isAnonymous ||
        widget.historyDoc.parent.parent?.id != user.uid) {
      return;
    }
    await _originalVoiceGrantSub?.cancel();
    _originalVoiceOwner = user.uid;
    _originalVoiceGrant = null;
    final saved = await savedDuoOriginalVoiceClips(user.uid, widget.historyDoc.id);
    if (!mounted || !_canUseOriginalVoice) return;
    _savedOriginalVoiceUntil = saved.playbackUntil;
    _savedOriginalClips
      ..clear()
      ..addAll(saved.clipIds);
    _scheduleOriginalVoiceExpiry();
    final firstServerResult = Completer<void>();
    _originalVoiceGrantReady = firstServerResult.future;
    void finishGrantLookup() {
      if (!firstServerResult.isCompleted) firstServerResult.complete();
    }
    try {
      final grant = duoOriginalVoiceGrant(roomId);
      _originalVoiceGrantSub = grant.snapshots(includeMetadataChanges: true).listen((snap) {
        if (!snap.metadata.isFromCache) finishGrantLookup();
        if (!mounted || !_canUseOriginalVoice) return;
        final data = snap.data();
        // An empty Firestore cache is not a revocation. An authoritative
        // revocation or deleted study room also removes local copies.
        if (snap.metadata.isFromCache && data == null) return;
        final speaker = duoOriginalVoiceSpeaker(
          data,
          uid: user.uid,
          historyId: widget.historyDoc.id,
        );
        final deadline = duoOriginalVoicePlaybackUntil(data);
        if (speaker == null) {
          final revoked = data?['revokedAt'] != null ||
              (data?['hostUid'] == user.uid && data?['hostHistoryDeletedAt'] != null) ||
              (data?['partnerUid'] == user.uid && data?['partnerHistoryDeletedAt'] != null);
          if (revoked ||
              (deadline != null && !deadline.isAfter(DateTime.now())) ||
              (_savedOriginalClips.isNotEmpty && !snap.metadata.isFromCache)) {
            _disableOriginalVoice();
          }
        } else if (!snap.metadata.isFromCache) {
          setState(() => _originalVoiceGrant = data);
          _scheduleOriginalVoiceExpiry();
        }
      }, onError: (Object error) {
        finishGrantLookup();
        if (error is FirebaseException && error.code == 'permission-denied') {
          if (_savedOriginalClips.isNotEmpty) _disableOriginalVoice();
        } else if (mounted) {
          setState(() => _originalVoiceGrant = null);
        }
      });
    } on FirebaseException catch (error) {
      finishGrantLookup();
      if (error.code == 'permission-denied' && _savedOriginalClips.isNotEmpty) {
        _disableOriginalVoice();
      }
    } on ArgumentError {
      finishGrantLookup();
      // Ignore a malformed room reference from a legacy history document.
    }
  }

  DateTime? get _originalVoicePlaybackDeadline =>
      _savedOriginalVoiceUntil ?? duoOriginalVoicePlaybackUntil(_originalVoiceGrant);

  void _scheduleOriginalVoiceExpiry() {
    _originalVoiceExpiryTimer?.cancel();
    final deadline = _originalVoicePlaybackDeadline;
    if (!mounted || !_canUseOriginalVoice || deadline == null) return;
    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _disableOriginalVoice();
      return;
    }
    const recheck = Duration(hours: 12);
    _originalVoiceExpiryTimer = Timer(
      remaining < recheck ? remaining : recheck,
      _scheduleOriginalVoiceExpiry,
    );
  }

  void _disableOriginalVoice({bool clearFiles = true}) {
    if (!mounted) return;
    _practiceRevoked.value++;
    _originalVoiceExpiryTimer?.cancel();
    final playbackFile = _practiceOriginalPlaybackFile;
    final index = currentIndex;
    setState(() {
      _originalVoiceBlocked = true;
      _originalVoiceGrant = null;
      _savedOriginalVoiceUntil = null;
      _savedOriginalClips.clear();
    });
    if (playbackFile != null) {
      _practiceOriginalPlaybackFile = null;
      final request = ++_practicePlaybackRequest;
      unawaited(() async {
        try {
          await audioPlayer.stop();
        } catch (_) {
          // Resume with AI even if the native player has already stopped.
        } finally {
          unawaited(releaseDuoOriginalVoiceFile(playbackFile));
          if (mounted && currentIndex == index &&
              _practicePlaybackRequest == request &&
              _phase == ShadowingPhase.turnPractice) {
            unawaited(_checkAndPlayAILine());
          }
        }
      }());
    }
    if (_tutorPlayingFullback && _preferOriginalVoice) {
      setState(() => _tutorPlayingFullback = false);
      _stopTutorPlayback();
    }
    final uid = _originalVoiceOwner;
    if (clearFiles && uid != null) {
      unawaited(clearSavedDuoOriginalVoice(uid, widget.historyDoc.id));
    }
  }

  Future<File?> _practiceOriginalVoice(Map<String, dynamic> line) async {
    final clipId = line[kDuoOriginalVoiceId] as String?;
    if (!_preferOriginalVoice ||
        _swapRoles ||
        clipId == null ||
        !_canPlayOriginalLine(line)) {
      return null;
    }
    final historyId = widget.historyDoc.id;
    try {
      final packed = await _getOriginalClip(clipId);
      if (!mounted || packed == null || !_canPlayOriginalLine(line)) return null;
      final wav = await prepareDuoOriginalVoiceFile(historyId, packed);
      if (!mounted || !_canPlayOriginalLine(line)) {
        unawaited(releaseDuoOriginalVoiceFile(wav));
        return null;
      }
      return wav;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _getOriginalClip(String clipId) async {
    final download = _originalClipDownloads[clipId];
    if (download != null) return download;
    final uid = _originalVoiceOwner;
    if (uid == null || !_canUseOriginalVoice) return null;
    final request = _loadAndSaveOriginalClip(uid, clipId);
    _originalClipDownloads[clipId] = request;
    try {
      return await request;
    } finally {
      _originalClipDownloads.remove(clipId);
    }
  }

  Future<Uint8List?> _loadAndSaveOriginalClip(String uid, String clipId) async {
    final historyId = widget.historyDoc.id;
    try {
      final savedUntil = _savedOriginalVoiceUntil;
      if (savedUntil != null && _savedOriginalClips.contains(clipId)) {
        final saved = await readSavedDuoOriginalVoice(
          uid,
          historyId,
          clipId,
          playbackUntil: savedUntil,
        );
        if (!mounted || !_canUseOriginalVoice) return null;
        if (saved != null && savedUntil.isAfter(DateTime.now())) return saved;
      }
      final speaker = _originalVoiceDownloadSpeaker;
      final deadline = duoOriginalVoicePlaybackUntil(_originalVoiceGrant);
      if (speaker == null || deadline == null) return null;
      final packed = await readDuoOriginalVoice(_originalVoiceRoomId, speaker, clipId);
      if (!mounted ||
          packed == null ||
          !_canUseOriginalVoice ||
          !deadline.isAfter(DateTime.now())) return null;
      try {
        await saveDuoOriginalVoice(
          uid,
          historyId,
          clipId,
          packed,
          playbackUntil: deadline,
        );
        if (_originalVoiceBlocked) {
          await clearSavedDuoOriginalVoice(uid, historyId);
          return null;
        }
        if (mounted && _canUseOriginalVoice) {
          setState(() {
            _savedOriginalVoiceUntil = deadline;
            _savedOriginalClips.add(clipId);
          });
          _scheduleOriginalVoiceExpiry();
        }
      } catch (error) {
        debugPrint('[DUO-ORIGINAL-VOICE] save ${error.runtimeType}');
      }
      return packed;
    } catch (_) {
      return null;
    }
  }

  Future<void> _savePracticeOriginalClips() async {
    for (final line in _tutorLines) {
      if (!mounted || _originalVoiceDownloadSpeaker == null) return;
      final clipId = line[kDuoOriginalVoiceId];
      if (clipId is String && !_savedOriginalClips.contains(clipId)) {
        await _getOriginalClip(clipId);
      }
    }
  }

  void _releasePracticeOriginalVoice() {
    final file = _practiceOriginalPlaybackFile;
    _practiceOriginalPlaybackFile = null;
    unawaited(releaseDuoOriginalVoiceFile(file));
  }

  Future<void> _startAutoVADRecording() async {
    final index = currentIndex;
    final request = _practicePlaybackRequest;
    if (!_samePracticeTurn(index, request) ||
        _isAutoRecording || _practiceMicStarting || _practiceRetrying) return;
    if (!_guardPaidStudy()) return;
    _roleDiag('mic_start_requested');
    _practiceMicStarting = true;
    try {
      final hasPermission = await appAudioRecorder.hasPermission();
      if (!_samePracticeTurn(index, request)) return;
      if (!hasPermission) {
        _roleDiag('mic_permission_denied');
        _showRoomEntryToast(_surfaceCopy['p3MicRequired']);
        return;
      }
      final dir = await getTemporaryDirectory();
      if (!_samePracticeTurn(index, request)) return;
      final path =
          '${dir.path}/turn_${currentIndex}_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await appAudioRecorder.start(
        const RecordConfig(
            androidConfig: kMicAndroidConfig,
            encoder: AudioEncoder.aacLc,
            sampleRate: 16000,
            numChannels: 1),
        path: path,
      );
      if (!_samePracticeTurn(index, request)) {
        _discardPracticeAudio(await appAudioRecorder.stop());
        return;
      }
      setState(() {
        _isAutoRecording = true;
        _tutorUserRecording = true;
      });
      _roleDiagLastVoiceMs = null;
      _roleDiag('mic_started');
      _hasSpoken = false;
      final endpoint = PracticeSpeechEndpoint();
      final recordingClock = Stopwatch()..start();
      _autoVadPollBusy = false;
      debugPrint('[turnPracticeVAD] my_turn_start index=$index');
      _silenceTimer?.cancel();
      _silenceTimer =
          Timer.periodic(const Duration(milliseconds: 100), (timer) async {
        if (!_samePracticeTurn(index, request) || !_isAutoRecording) {
          timer.cancel();
          return;
        }
        // Do not overlap async amplitude/stop calls from Timer.periodic.
        if (_autoVadPollBusy) return;
        _autoVadPollBusy = true;
        try {
          if (!await appAudioRecorder.isRecording()) {
            timer.cancel();
            await _recoverAutoVADRecording('recorder stopped unexpectedly');
            return;
          }

          // 🧪 [AUDIO-INJECT] 디버그: 마이크 대신 넣은 녹음 파일이 있으면 그 파일로 이 차례를 끝낸다.
          final injected = await takeDebugAudioInject();
          if (injected != null) {
            timer.cancel();
            debugPrint('🧪 [AUDIO-INJECT] practice index=$currentIndex');
            try {
              await appAudioRecorder.stop();
            } catch (_) {}
            if (mounted) {
              setState(() {
                _isAutoRecording = false;
                _tutorUserRecording = false;
              });
            }
            if (mounted && isPracticeMode && !isPaused) {
              await _processAutoVADRecording(injected);
            }
            return;
          }

          final amp = await appAudioRecorder.getAmplitude();
          if (!_samePracticeTurn(index, request) || !_isAutoRecording) return;
          final outcome = endpoint.add(recordingClock.elapsedMilliseconds, amp.current);
          if (endpoint.hasSpoken && !_hasSpoken) {
            _roleDiag('voice_detected');
            unawaited(_prefetchNextPracticePartner(index, request));
          }
          _hasSpoken = endpoint.hasSpoken;
          if (_roleDiagnosticsEnabled && amp.current > -40) {
            _roleDiagLastVoiceMs = _roleDiagClock.elapsedMilliseconds;
          }
          final reachedSilence = outcome == PracticeEndpoint.quiet;
          final reachedMax = outcome == PracticeEndpoint.safetyLimit;
          final noSpeech = outcome == PracticeEndpoint.noSpeech;
          if (reachedSilence || reachedMax) {
            timer.cancel();
            final last = _roleDiagLastVoiceMs;
            _roleDiag(reachedSilence ? 'vad_silence' : 'vad_max',
              value: last == null ? null : _roleDiagClock.elapsedMilliseconds - last);
            await _stopAutoVADRecordingAndProcess(
              boostForStt: endpoint.shouldBoostForRecognition,
            );
          } else if (noSpeech) {
            timer.cancel();
            _roleDiag('vad_no_speech');
            await _restartAutoVADRecording();
          }
        } catch (e) {
          timer.cancel();
          await _recoverAutoVADRecording('amplitude polling failed: $e');
        } finally {
          _autoVadPollBusy = false;
        }
      });
    } catch (e) {
      _roleDiag('mic_start_error');
      debugPrint('[startAutoVADRecording] ${e.runtimeType}');
      if (_samePracticeTurn(index, request)) {
        setState(() {
          _isAutoRecording = false;
          _tutorUserRecording = false;
        });
        _showRoomEntryToast(_surfaceCopy['p3RecordFailed']);
      }
    } finally {
      _practiceMicStarting = false;
    }
  }

  Future<void> _stopAutoVADRecordingAndProcess({bool boostForStt = false}) async {
    _silenceTimer?.cancel();
    String? path;
    try {
      path = await appAudioRecorder.stop();
      _roleDiag(path == null ? 'mic_stop_no_file' : 'mic_stopped');
    } catch (e) {
      _roleDiag('mic_stop_error');
      debugPrint('[turnPracticeVAD] stop failed: $e');
    }
    BillingTicker.instance.resumeFromActivity('history_practice_stt_result');
    if (mounted)
      setState(() {
        _isAutoRecording = false;
        _tutorUserRecording = false; // 🆕 [BOX-31]
      });
    if (path != null && mounted && isPracticeMode && !isPaused) {
      await _processAutoVADRecording(path, boostForStt: boostForStt);
    } else {
      if (mounted && isPracticeMode && !isPaused) _startAutoVADRecording();
    }
  }

  void _discardPracticeAudio(String? path) {
    if (path != null && path.isNotEmpty) File(path).delete().ignore();
  }

  Future<void> _restartAutoVADRecording() async {
    final index = currentIndex;
    final request = _practicePlaybackRequest;
    try {
      _discardPracticeAudio(await appAudioRecorder.stop());
    } catch (e) {
      debugPrint('[turnPracticeVAD] restart stop failed: ${e.runtimeType}');
    }
    if (!_samePracticeTurn(index, request)) return;
    setState(() {
      _isAutoRecording = false;
      _tutorUserRecording = false;
    });
    await _retrySamePracticeTurn(index, request);
  }

  Future<void> _retrySamePracticeTurn(int index, int request,
      {String? notice}) async {
    if (!_samePracticeTurn(index, request) || _practiceRetrying) return;
    _practiceRetrying = true;
    setState(() => _showRetryHint = notice == null);
    if (notice != null) _showRoomEntryToast(notice);
    try {
      if (notice == null) {
        await _playRetryPrompt(index, request);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    } finally {
      _practiceRetrying = false;
      if (_samePracticeTurn(index, request)) {
        setState(() => _showRetryHint = false);
        unawaited(_startAutoVADRecording());
      }
    }
  }

  /// Recover instead of leaving the UI permanently stuck on "recording".
  Future<void> _recoverAutoVADRecording(String reason) async {
    debugPrint('[turnPracticeVAD] recovering: $reason');
    String? path;
    try {
      path = await appAudioRecorder.stop();
    } catch (e) {
      debugPrint('[turnPracticeVAD] recovery stop failed: $e');
    }
    if (mounted) {
      setState(() {
        _isAutoRecording = false;
        _tutorUserRecording = false;
      });
    }
    if (!mounted || !isPracticeMode || isPaused) return;
    if (_hasSpoken && path != null && path.isNotEmpty) {
      await _processAutoVADRecording(path);
    } else {
      await _startAutoVADRecording();
    }
  }

  void _stopAutoVADRecording() {
    _silenceTimer?.cancel();
    try {
      appAudioRecorder.stop();
    } catch (_) {}
    if (mounted)
      setState(() {
        _isAutoRecording = false;
        _tutorUserRecording = false; // 🆕 [BOX-31]
      });
  }

  Future<void> _playRetryPrompt(int index, int request) async {
    final prompt = Localizations.localeOf(context).languageCode == 'ko'
        ? '다시 말해 주세요'
        : 'Please try saying that again';
    try {
      Uint8List? audio = _apiKey.isNotEmpty
          ? await _getOrFetchPracticeTTS(prompt, _historyPracticeAiVoice)
              .timeout(const Duration(seconds: 2), onTimeout: () => null)
          : null;
      if (audio == null || !_samePracticeTurn(index, request)) return;
      final player = AudioPlayer();
      _practiceRetryPlayer = player;
      final completer = Completer<void>();
      late StreamSubscription sub;
      sub = player.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
        sub.cancel();
      });
      try {
        await player.setSource(BytesSource(audio));
        if (!_samePracticeTurn(index, request)) return;
        await player.resume();
        await completer.future
            .timeout(const Duration(milliseconds: 1800), onTimeout: () {});
      } finally {
        sub.cancel();
        if (identical(_practiceRetryPlayer, player)) _practiceRetryPlayer = null;
        await player.dispose();
      }
    } catch (e) {
      debugPrint("[playRetryPrompt] $e");
    }
  }

  Future<void> _processAutoVADRecording(String path, {bool boostForStt = false}) async {
    final index = currentIndex;
    final turnRequest = _practicePlaybackRequest;
    if (!_samePracticeTurn(index, turnRequest) || !_guardPaidStudy()) {
      _discardPracticeAudio(path);
      return;
    }
    final line = _tutorLines[index];
    final targetText = (line['text'] as String).trim();
    final boosted = boostForStt ? await _boostedPracticeRecording(path) : null;
    if (!_samePracticeTurn(index, turnRequest) || !_guardPaidStudy()) {
      _discardPracticeAudio(path);
      return;
    }
    if (boosted != null) _roleDiag('stt_level_adjusted');
    _roleDiag('stt_start');
    String? transcript;
    try {
      transcript = await (() async {
        final uri = SecureAiGateway.openAiUri('/v1/audio/transcriptions');
        final request = http.MultipartRequest('POST', uri);
        request.headers['Authorization'] = 'Bearer $_apiKey';
        request.fields['model'] = OpenAiTranscribeService.model;
        request.fields['language'] = deepgramLanguageCode(_sessionTargetLangName());
        request.fields['prompt'] = targetText;
        request.files.add(boosted == null
            ? await http.MultipartFile.fromPath('file', path)
            : http.MultipartFile.fromBytes('file', boosted, filename: 'practice.wav'));
        if (!_samePracticeTurn(index, turnRequest)) return null;
        final response = await request.send();
        final body = await response.stream.bytesToString();
        if (response.statusCode != 200) {
          _roleDiag('stt_http_${response.statusCode}');
          debugPrint('[turnPracticeSTT] HTTP ${response.statusCode}');
          return null;
        }
        return (jsonDecode(body)['text'] as String? ?? '').trim();
      })().timeout(const Duration(seconds: 10));
    } catch (e) {
      _roleDiag(e is TimeoutException ? 'stt_timeout' : 'stt_error');
      debugPrint('[turnPracticeSTT] ${e.runtimeType}');
    }
    if (!_samePracticeTurn(index, turnRequest)) {
      _discardPracticeAudio(path);
      return;
    }
    if (transcript != null &&
        practiceReadThroughPass(targetText: targetText, transcript: transcript)) {
      BillingTicker.instance.resumeFromActivity('history_practice_stt_result');
      _roleDiag('read_pass');
      line['user_record_path'] = path;
      _nextTurn();
      return;
    }
    _roleDiag(transcript == null ? 'stt_unavailable' :
        (transcript.isEmpty ? 'stt_empty' : 'read_not_matched'));
    _discardPracticeAudio(path);
    await _retrySamePracticeTurn(
      index, turnRequest,
      notice: transcript == null
          ? (Localizations.localeOf(context).languageCode == 'ko'
              ? '음성 인식에 연결하지 못했어요. 다시 듣겠습니다.'
              : 'Speech recognition was unavailable. Listening again.')
          : null,
    );
  }

  void _exitShadowing() {
    ++_practicePlaybackRequest;
    _releasePracticeOriginalVoice();
    _deleteUserRecordings(); // 🆕 Practice 임시 녹음 파일 정리
    BillingTicker.instance.setRate(billingRateFor(VoiceTierSession.active));
    _stopTutorPlayback();
    _stopAutoVADRecording();
    _utteranceSafetyTimer?.cancel();
    _nativeEnglishRevealTimer?.cancel();
    unawaited(_stopP3Shadowing(resetSelection: true));
    _stopDeepgramListening();
    audioPlayer.stop();
    if (mounted) {
      setState(() {
        isPracticeMode = false;
        isPaused = false;
        _phase = ShadowingPhase.idle;
        _chunks = [];
        _inFlightChunkFetch.clear(); // 🔧 [STAMPEDE-FIX] 진행 중 fetch 정리
        _currentChunkIdx = 0;
        _isListening = false;
        _isPlayingFullUser = false;
        _fullUserPlayIdx = 0;
        _fullAIAudioCache.clear();
        _mySpeech = "";
        _nativeEnglish = "";
        _mySpeechError = null;
        currentIndex = 0;
        _isAutoRecording = false;
        _aiChunkPlaying = false; // 🆕 [P2-INDICATOR]
        _aiChunkLoading = false;
        _isReplayMode = false; // 🆕 [P2-INDICATOR]
        _practicingNativeEnglish = false; // 🆕 [CHUNK-PRACTICE]
        _isPlayingFullAI = false; // 🆕 [CHUNK-PRACTICE]
        _tutorAwaitingStart = true; // 🆕 [BOX-30]
        _swapRoles = false; // 🆕 [BOX-32]
        _tutorAiSpeaking = false; // 🆕 [BOX-31]
        _tutorUserRecording = false; // 🆕 [BOX-31]
        _tutorPlayingFullback = false; // 🆕 [BOX-34]
        _showRetryHint = false;
      });
    }
  }

  // 📦 [Box 12: 상태 머신 본체]

  void _onAudioComplete() {
    _releasePracticeOriginalVoice();
    if (!mounted) return;
    if (_phase == ShadowingPhase.turnPractice && isPracticeMode && !isPaused) {
      if (mounted) setState(() => _tutorAiSpeaking = false); // 🆕 [BOX-31]
      _nextTurn();
    } else if (_practicingNativeEnglish && _nativeEnglishUnitAIPlaying) {
      // Native English 의미단위 AI 재생 완료 → 사용자 녹음 시작
      if (mounted) setState(() => _nativeEnglishUnitAIPlaying = false);
      _startDualCapture();
    } else if (_phase == ShadowingPhase.chunkPractice) {
      if (_isPlayingFullUser) {
        _advanceFullUserPlay();
      } else if (!_isPlayingFullAI &&
          _currentChunkIdx >= 0 &&
          _currentChunkIdx < _chunks.length) {
        // AI 청크 재생 완료 → 자동 녹음 시작
        if (mounted) setState(() => _aiChunkPlaying = false);
        _startDualCapture();
      } else {
        if (mounted) setState(() => _aiChunkPlaying = false);
      }
    } else {
      setState(() {});
    }
  }

  // 📦 [Box 13: 듀얼 캡처 - Deepgram + WAV 파일]
  Future<void> _startDualCapture() async {
    // 🎫 소켓이 열리는 순간부터 전사 비용이 나간다. 이 자리는 버튼이 아니라
    //   재생 완료 콜백(`_onAudioComplete`)이 부르므로 자체 빗장이 필요하다.
    if (!_paidStudySilentlyAllowed('shadow_stt')) return;
    if (_deepgramKey.isEmpty) {
      return;
    }
    if (_isListening) {
      return;
    }
    _pcmBuffer = BytesBuilder();
    try {
      if (mounted) setState(() => _isListening = true);

      final micStatus = await Permission.microphone.status;
      if (!micStatus.isGranted) {}

      final stream = await appAudioRecorder.startStream(const RecordConfig(
        androidConfig: kMicAndroidConfig,
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ));

      _dgSocket = await WebSocket.connect(
        'wss://api.deepgram.com/v1/listen'
        '?model=nova-3'
        '&language=en-US'
        '&encoding=linear16'
        '&sample_rate=16000'
        '&utterance_end_ms=1200'
        '&vad_events=true'
        '&interim_results=true',
        headers: {'Authorization': 'Bearer $_deepgramKey'},
      );

      _micStreamSub = stream.listen((data) {
        if (_dgSocket?.readyState == WebSocket.open) {
          _dgSocket?.add(data);
        }
        _pcmBuffer.add(data);
      });

      _dgSubscription = _dgSocket?.listen(
        (event) {
          if (!mounted || event is! String) return;
          try {
            final json = jsonDecode(event) as Map<String, dynamic>;
            if (json['type'] == 'UtteranceEnd') {
              _onUserUtteranceEnd();
            }
          } catch (_) {}
        },
        onError: (e) {
          debugPrint("[Deepgram] error: $e");
        },
        onDone: () {
          debugPrint("[Deepgram] socket closed");
        },
      );

      _utteranceSafetyTimer?.cancel();
      _utteranceSafetyTimer = Timer(const Duration(seconds: 10), () {
        if (mounted && _isListening) {
          _onUserUtteranceEnd();
        }
      });
    } catch (e) {
      debugPrint("[startDualCapture] $e");
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<String?> _stopDualCaptureAndSave() async {
    _utteranceSafetyTimer?.cancel();
    _utteranceSafetyTimer = null;
    _micStreamSub?.cancel();
    _micStreamSub = null;
    _dgSubscription?.cancel();
    _dgSubscription = null;
    try {
      _dgSocket?.close();
    } catch (_) {}
    _dgSocket = null;
    try {
      await appAudioRecorder.stop();
    } catch (_) {}
    if (mounted) setState(() => _isListening = false);

    final pcmData = _pcmBuffer.takeBytes();
    if (pcmData.isEmpty) return null;
    try {
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/shadow_c${_currentChunkIdx}_${DateTime.now().millisecondsSinceEpoch}.wav';
      await File(path).writeAsBytes(_buildWavFromPcm(pcmData));
      return path;
    } catch (e) {
      debugPrint("[stopDualCaptureAndSave] $e");
      return null;
    }
  }

  void _stopDeepgramListening() {
    _utteranceSafetyTimer?.cancel();
    _utteranceSafetyTimer = null;
    _micStreamSub?.cancel();
    _micStreamSub = null;
    _dgSubscription?.cancel();
    _dgSubscription = null;
    try {
      _dgSocket?.close();
    } catch (_) {}
    _dgSocket = null;
    try {
      appAudioRecorder.stop();
    } catch (_) {}
    if (mounted) setState(() => _isListening = false);
  }

  void _onUserUtteranceEnd() async {
    if (!mounted) return;
    if (!_isListening) return;

    // Native English 의미단위 모드: 녹음 완료 → 다음 유닛으로 자동 이동
    if (_practicingNativeEnglish) {
      await _stopDualCaptureAndSave();
      if (!mounted) return;
      final nextIdx = _nativeEnglishUnitIdx + 1;
      if (nextIdx < _nativeEnglishUnits.length) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted && _practicingNativeEnglish) {
            _onNativeEnglishUnitTapped(nextIdx);
          }
        });
      }
      return;
    }

    if (_phase != ShadowingPhase.chunkPractice) return;
    final path = await _stopDualCaptureAndSave();
    if (!mounted) return;
    if (path != null && _currentChunkIdx < _chunks.length) {
      final int doneIdx = _currentChunkIdx;
      setState(() {
        _chunks[doneIdx].userRecordPath = path;
        _chunks[doneIdx].isDone = true;
      });
      // chunkPractice 모드: 자동으로 다음 청크로 이동
      if (_phase == ShadowingPhase.chunkPractice && !_isReplayMode) {
        final nextIdx = doneIdx + 1;
        if (nextIdx < _chunks.length) {
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted &&
                _phase == ShadowingPhase.chunkPractice &&
                !_isReplayMode) {
              _onChunkTapped(nextIdx);
            }
          });
        }
      }
    }
  }

  Uint8List _buildWavFromPcm(Uint8List pcm) {
    const sampleRate = 16000;
    const channels = 1;
    const bitsPerSample = 16;
    const byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    const blockAlign = channels * bitsPerSample ~/ 8;
    final dataSize = pcm.length;
    final header = ByteData(44);
    void setStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        header.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    setStr(0, 'RIFF');
    header.setUint32(4, 36 + dataSize, Endian.little);
    setStr(8, 'WAVE');
    setStr(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    setStr(36, 'data');
    header.setUint32(40, dataSize, Endian.little);
    final result = Uint8List(44 + dataSize);
    result.setRange(0, 44, header.buffer.asUint8List());
    result.setRange(44, 44 + dataSize, pcm);
    return result;
  }

  // 🔧 [STAMPEDE-FIX] in-flight 잠금: 같은 청크 동시 API 호출을 1회로 합침
  Future<Uint8List?> _getOrFetchChunkAudio(int idx) {
    if (_inFlightChunkFetch.containsKey(idx)) {
      return _inFlightChunkFetch[idx]!;
    }
    final future = _fetchChunkAudioInternal(idx);
    _inFlightChunkFetch[idx] = future;
    future.whenComplete(() => _inFlightChunkFetch.remove(idx));
    return future;
  }

  Future<Uint8List?> _fetchChunkAudioInternal(int idx) async {
    if (idx >= _chunks.length) return null;
    final chunk = _chunks[idx];
    final historyId = widget.historyDoc.id;
    final variant =
        _selectedVariant == SentenceVariant.nativeEnglish ? 'nat' : 'exp';
    final cacheKey = 'gpt4omini_nova_chunk_${variant}_$idx.mp3';
    if (chunk.aiAudio != null) {
      return chunk.aiAudio;
    }
    final diskHit = await _AudioDiskCache.read(historyId, cacheKey);
    if (diskHit != null && mounted && idx < _chunks.length) {
      setState(() => _chunks[idx].aiAudio = diskHit);
      return diskHit;
    }
    // 🔧 [정상속도] formatForSlowRhythm 제거 → 텍스트 그대로 TTS
    final audio = await _getOrFetchPracticeTTS(
      chunk.text,
      _historyPracticeAiVoice,
    );
    if (!mounted) return null;
    if (audio != null && idx < _chunks.length) {
      setState(() => _chunks[idx].aiAudio = audio);
      await _AudioDiskCache.write(historyId, cacheKey, audio);
    } else {}
    return audio;
  }

  Future<void> _playChunkAI(int idx) async {
    _resumeHistoryFromUserAction();
    if (idx >= _chunks.length) return;
    if (mounted)
      setState(() {
        _aiChunkPlaying = true;
        _aiChunkLoading = true;
      });
    try {
      final audio = await _getOrFetchChunkAudio(idx);
      if (!mounted) return;
      if (mounted) setState(() => _aiChunkLoading = false);
      if (audio != null) {
        await audioPlayer.play(BytesSource(audio));
        BillingTicker.instance.resumeFromActivity('history_practice_tts_end');
      } else {
        // [NULL-FALLBACK] Continue to the next chunk when TTS returns no audio.
        if (_phase == ShadowingPhase.chunkPractice && !_isReplayMode) {
          final nextIdx = idx + 1;
          if (nextIdx < _chunks.length) {
            Future.delayed(const Duration(milliseconds: 400), () {
              if (mounted && _phase == ShadowingPhase.chunkPractice) {
                _onChunkTapped(nextIdx);
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("[playChunkAI] $e");
    } finally {
      if (mounted)
        setState(() {
          _aiChunkPlaying = false;
          _aiChunkLoading = false;
        });
    }
  }

  void _advanceFullUserPlay() {
    final nextIdx = _fullUserPlayIdx + 1;
    if (nextIdx < _chunks.length) {
      if (mounted) setState(() => _fullUserPlayIdx = nextIdx);
      _playUserChunk(nextIdx);
    } else {
      if (mounted)
        setState(() {
          _isPlayingFullUser = false;
          _fullUserPlayIdx = 0;
        });
    }
  }

  Future<void> _playUserChunk(int idx) async {
    if (idx >= _chunks.length) return;
    final path = _chunks[idx].userRecordPath;
    if (path == null || path.isEmpty) {
      if (_isPlayingFullUser) _advanceFullUserPlay();
      return;
    }
    _resumeHistoryFromUserAction();
    try {
      await audioPlayer.play(DeviceFileSource(path));
    } catch (e) {
      debugPrint("[playUserChunk] $e");
      if (_isPlayingFullUser) _advanceFullUserPlay();
    }
  }

  // 히스토리 말풍선 소리듣기 — msgId 기반 디스크 캐시 우선
  //
  // 🔇 첫 화면에서는 더 이상 부르지 않는다. 그 자리는 이제 최종 원고 검수라
  //   수정 아이콘이 가져갔고, 소리는 Practice에서 듣는다. 재생기 자체는
  //   남긴다 — 줄 단위 캐시(`_AudioDiskCache`) 규칙이 여기 있고, 말풍선에
  //   소리를 다시 붙일 일이 생기면 이 함수가 그대로 쓰인다.
  // ignore: unused_element
  Future<void> _playMsgAudio(String msgId, String text) async {
    _resumeHistoryFromUserAction();
    if (text.isEmpty || _apiKey.isEmpty) return;
    // 🎫 이미 받아 둔 소리는 그대로 들려준다. 아래 캐시가 비었을 때만
    //   새로 만들게 되고, 그 자리는 [_fetchOpenAITTSInternal]이 막는다.
    if (!_paidStudyAllowed) {
      final cached = await _AudioDiskCache.read(
          widget.historyDoc.id, 'tts1_nova_native_$msgId.mp3');
      if (cached == null) {
        _guardPaidStudy();
        return;
      }
    }
    final historyId = widget.historyDoc.id;
    final cacheKey =
        '${TtsModelPolicy.cacheNamespace(TtsWorkload.conversation, 'native_${LegacyVoiceCacheKey.historyFemale}')}_$msgId.mp3';
    final diskHit = await _AudioDiskCache.read(historyId, cacheKey);
    if (diskHit != null) {
      await audioPlayer.play(BytesSource(diskHit));
      return;
    }
    final audio = await _fetchOpenAITTS(text, 1.0, _historyListenTtsVoice);
    if (audio == null || !mounted) return;
    await _AudioDiskCache.write(historyId, cacheKey, audio);
    await audioPlayer.play(BytesSource(audio));
  }

  // OpenAI TTS 헬퍼
  // 캐시 키에는 옛 이름(nova·verse)을 그대로 쓴다 — 저장된 소리를 다시 만들지 않는다.
  String _practiceCacheVoice(String voice) => TtsModelPolicy.cacheNamespace(
        TtsWorkload.expressiveStudy,
        legacyCacheVoiceFor(voice),
      );

  Future<Uint8List?> _fetchPracticeTTS(String text, String voice,
      {bool gemini = false}) async {
    if (!_paidStudySilentlyAllowed('tts_generate')) return null;
    if (_apiKey.isEmpty && !await _ensureApiKey()) return null;
    if (!mounted) return null;
    if (gemini) {
      // 🎭 역할교환 대사는 Gemini 2.5로 읽는다. 실패하면 Chirp으로 한 번 더.
      final audio = await _fetchOpenAITTSInternal(
        text,
        1.0,
        voice,
        model: _historyPracticeTtsModel,
        engine: 'gemini',
        stylePrompt:
            rolePlayGeminiStylePrompt(languageName: _sessionTargetLangName()),
      );
      if (audio != null && audio.isNotEmpty) return audio;
    }
    return _fetchOpenAITTS(
      text,
      1.0,
      voice,
      model: _historyPracticeTtsModel,
    );
  }

  Future<Uint8List?> _getOrFetchPracticeTTS(String text, String voice,
      {bool gemini = false}) {
    // Gemini 소리는 캐시 칸이 따로 선다 — 예전 Chirp 소리를 재생하지 않는다.
    final cacheVoice = gemini
        ? '${_practiceCacheVoice(voice)}_$kRolePlayGeminiCacheTag'
        : _practiceCacheVoice(voice);
    final normalizedText = text.trim();
    final requestKey = '$cacheVoice|$normalizedText';
    final existing = _openAiTtsInFlight[requestKey];
    if (existing != null) return existing;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final future = loadStudyPracticeReference(
      current: () => mounted && FirebaseAuth.instance.currentUser?.uid == uid,
      readCache: () => TtsCache.get(normalizedText, cacheVoice),
      generate: () => _fetchPracticeTTS(normalizedText, voice, gemini: gemini),
      writeCache: (audio) => TtsCache.put(normalizedText, cacheVoice, audio),
    );
    _openAiTtsInFlight[requestKey] = future;
    void clearInFlight() {
      if (identical(_openAiTtsInFlight[requestKey], future)) {
        _openAiTtsInFlight.remove(requestKey);
      }
    }
    unawaited(future.then<void>((_) => clearInFlight(),
      onError: (Object _, StackTrace __) => clearInFlight()));
    return future;
  }

  Future<Uint8List?> _fetchOpenAITTS(String text, double speed, String voice,
      {String? model, String? instructions, String? instructionTag}) {
    final resolvedModel = model ?? _historyListenTtsModel;
    final requestKey = jsonEncode([
      resolvedModel,
      text.trim(),
      voice,
      speed,
      instructions ?? '',
    ]);
    final existing = _openAiTtsInFlight[requestKey];
    if (existing != null) return existing;
    final future = _fetchOpenAITTSInternal(
      text,
      speed,
      voice,
      model: resolvedModel,
      instructions: instructions,
      instructionTag: instructionTag,
    );
    _openAiTtsInFlight[requestKey] = future;
    future.whenComplete(() => _openAiTtsInFlight.remove(requestKey));
    return future;
  }

  Future<Uint8List?> _fetchOpenAITTSInternal(
    String text,
    double speed,
    String voice, {
    String? model,
    String? instructions,
    String? instructionTag,
    String? responseFormat,
    String? language,
    String? markup,
    String? engine,
    String? stylePrompt,
    void Function(String provider)? onProvider,
  }) async {
    // 🎫 소리를 **새로 만드는** 유일한 자리다. 여기만 막으면 이미 받아 둔
    //   소리는 그대로 들리고, 새 비용만 나가지 않는다.
    if (!_paidStudySilentlyAllowed('tts_generate')) return null;
    if (_apiKey.isEmpty || text.trim().isEmpty) return null;
    try {
      final resolvedModel = model ?? _historyListenTtsModel;
      final workload = resolvedModel == TtsModelPolicy.expressiveStudy.model ||
              (instructions != null && instructions.trim().isNotEmpty)
          ? TtsWorkload.expressiveStudy
          : TtsWorkload.conversation;
      var response = await http
          .post(
            SecureAiGateway.openAiUri('/v1/audio/speech'),
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json'
            },
            body: jsonEncode(
              TtsModelPolicy.forWorkload(workload).speechPayload(
                input: text,
                voice: voice,
                speed: speed,
                instructions: instructions,
                responseFormat: responseFormat,
                // History의 소리는 배울 언어 문장이다. 한글이 섞이면
                // Gateway가 한국어로 읽는다.
                language: language ?? _sessionTargetLangName(),
              )
                ..['model'] = resolvedModel
                // Chirp 전용. 같은 문장에 pause 태그를 얹은 것이다.
                ..addAll({
                  if (markup != null && markup.trim().isNotEmpty)
                    'markup': markup.trim(),
                  // Gemini 전용. Gateway가 모르면 무시하고 Chirp으로 읽는다.
                  if (engine != null && engine.isNotEmpty) 'engine': engine,
                  if (stylePrompt != null && stylePrompt.trim().isNotEmpty)
                    'style_prompt': stylePrompt.trim(),
                  // 표현형 프로필은 speed를 싣지 않는다. 1이 아니면 직접
                  // 싣는다 — Chirp은 speaking_rate로 받는다.
                  if (speed != 1.0) 'speed': speed,
                }),
            ),
          )
          // PCM은 mp3보다 응답이 커서 10초로는 모자랄 수 있다. 연습 음성(PCM)은
          // 길이가 길면 30초를 넘겼다(2026-11-09 실측) — 글을 30초 분량으로
          // 줄였지만 합성이 느린 날을 위해 60초까지 기다린다.
          // Gemini는 Chirp보다 느려 mp3여도 30초까지 기다린다.
          .timeout(Duration(
              seconds: responseFormat == 'pcm'
                  ? 60
                  : (engine == 'gemini' ? 30 : 10)));
      debugPrint(
          '[HISTORY-TTS] model=$model voice=$voice instruction=${instructionTag ?? 'none'} status=${response.statusCode} chars=${text.trim().length}');
      if (response.statusCode == 200) {
        onProvider?.call(response.headers['x-stealthvox-tts-provider'] ?? '');
      }
      return response.statusCode == 200 ? response.bodyBytes : null;
    } catch (e) {
      debugPrint("[fetchOpenAITTS] $e");
      return null;
    }
  }

  // 📦 [Box 17-A: 실전 튜터링 - 말풍선 옆 버튼]
  Widget _buildAppBtn(String docId, String baseText) {
    return IconButton(
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: const Icon(
        Icons.school_rounded,
        color: Colors.deepPurpleAccent,
        size: 24,
      ),
      onPressed: () => _showTutoringPopup(docId, baseText),
      tooltip: _surfaceCopy['practicalTutoring'],
    );
  }

  // 📦 [Box 17-B: 다른 표현 보기]
  //   버튼도 팝업도 Keepers와 함께 쓴다 — `widgets/alt_style_popup.dart`.
  //   화면마다 사본을 두면 같은 이름의 Native가 서로 다른 문장이 된다.
  Widget _buildAltStyleBtn(DocumentSnapshot doc, String baseText) =>
      buildAltStyleButton(onPressed: () => _showAltStylePopup(doc, baseText));

  /// 이 세션의 TARGET 언어 이름. 비어 있으면 영어로 본다(기존 동작).
  String _sessionTargetLangName() {
    final name = (_sessionTargetLang ?? '').trim();
    return name.isEmpty ? 'English' : name;
  }

  /// 이 세션의 CHAT(원문) 언어 이름. 비어 있으면 영어로 본다.
  ///
  /// 🎓 [TUTORING] 튜터링은 **원문 언어로 준 문장을 배울 언어로 말해 보는**
  ///   연습이다. 그래서 두 이름이 다 필요하다 — 예전에는 원문=한국어,
  ///   배울=영어로 프롬프트에 박혀 있어서, 일본어로 배우는 사람에게도
  ///   한국어 문장을 주고 영어로 답하라고 했다.
  String _sessionNativeLangName() {
    final name = (_sessionNativeLang ?? '').trim();
    return name.isEmpty ? 'English' : name;
  }

  /// 같은 뜻을 스타일만 바꿔 늘어놓는다. 목록도 생성 규칙도 공용이다.
  ///
  /// 💾 [ALT-CACHE] 한 번 만든 문장은 그 줄 문서에 남긴다. 대사가 정해진
  ///   줄이라 다시 만들 이유가 없다 — 공부방 체험 사본도 이 값을 그대로
  ///   들고 가서 체험자는 부르지 않고 본다.
  void _showAltStylePopup(DocumentSnapshot doc, String baseText) {
    if (!_guardFinalizedStudyFeature()) return;
    if (!_guardPaidStudy()) return;
    _resumeHistoryFromUserAction();
    showAltStylePopup(
      context: context,
      apiKey: _apiKey,
      baseText: baseText,
      targetLang: _sessionTargetLangName(),
      cached: cachedAltStyles(doc.data() as Map<String, dynamic>?, baseText),
      onFetched: (all) => unawaited(doc.reference.update(<String, dynamic>{
        kAltStylesField: all,
        kAltStylesBaseField: baseText.trim(),
      }).catchError((Object e) => debugPrint('[ALT-CACHE] write $e'))),
    );
  }

  // 📦 [Box 17-A-2: 실전 튜터링 - 팝업 바텀시트]
  void _showTutoringPopup(String docId, String baseText) {
    if (!_guardFinalizedStudyFeature()) return;
    if (!_guardPaidStudy()) return;
    _resumeHistoryFromUserAction();
    if (_appIsRecording) {
      appAudioRecorder.stop().ignore();
    }
    setState(() {
      activeAppDocId = docId;
      appOriginalText = "";
      appCorrectedText = "";
      _appAnswerTarget = "";
      _appCorrection = "";
      _appTranscript = "";
      _appIsRecording = false;
      _appCorrectedAudio = null;
      _isPlayingAppAudio = false;
    });
    _generateAppText(baseText);
    BillingTicker.instance.setRate(billingRateFor(VoiceTierSession.active)); // 튜터링 구간(소리와 같은 등급)

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (_, ss) {
          _dialogSetState = ss;
          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollController) => SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).padding.bottom + 24),
              child: _buildAccordion(
                docId,
                baseText,
                onClose: () => Navigator.of(ctx).pop(),
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      BillingTicker.instance
          .setRate(billingRateFor(VoiceTierSession.active)); // 튜터링 종료(등급은 그대로)
      _dialogSetState = null;
      if (_appIsRecording) {
        appAudioRecorder.stop().ignore();
      }
      if (mounted) {
        setState(() {
          activeAppDocId = null;
          _appIsRecording = false;
        });
      }
    });
  }

  // 📦 [Box 17-B: 실전 튜터링 - 아코디언 UI (4단계)]
  Widget _buildAccordion(String docId, String baseText,
      {VoidCallback? onClose}) {
    void closeAccordion() {
      if (_appIsRecording) {
        appAudioRecorder.stop().ignore();
      }
      setState(() {
        activeAppDocId = null;
        _appIsRecording = false;
      });
      onClose?.call();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 헤더
          Row(
            children: [
              const Icon(Icons.school_rounded, color: Colors.amber, size: 18),
              const SizedBox(width: 8),
              Text(
                _surfaceCopy['practicalTutoring'],
                style: TextStyle(
                    color: Colors.amber,
                    fontSize: 14,
                    fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                onPressed: closeAccordion,
                icon: const Icon(Icons.close, color: Colors.white70, size: 22),
                padding: const EdgeInsets.all(12),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Step 1: 로딩 or 응용 문제(원문 언어)
          if (isGeneratingApp)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(
                    color: Colors.amber, strokeWidth: 2),
              ),
            )
          else if (appOriginalText.isNotEmpty) ...[
            // 문제 문장 박스 — 이 방의 원문 언어로 온다
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
              ),
              child: Text(
                appOriginalText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    height: 1.4),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _surfaceCopy['speakSentenceIn'].replaceAll('{language}',
                  _surfaceCopy.languageName(_sessionTargetLangName())),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
            const SizedBox(height: 16),

            // Step 2: 녹음 버튼 (교정 전)
            if (_appCorrection.isEmpty)
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_appIsRecording) {
                          _stopAppRecordAndProcess(
                              appOriginalText, _appAnswerTarget);
                        } else {
                          _startAppRecording();
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _appIsRecording
                              ? Colors.redAccent.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.05),
                          border: Border.all(
                            color: _appIsRecording
                                ? Colors.redAccent
                                : Colors.white38,
                            width: _appIsRecording ? 2.5 : 1.5,
                          ),
                          boxShadow: _appIsRecording
                              ? [
                                  BoxShadow(
                                      color: Colors.redAccent
                                          .withValues(alpha: 0.3),
                                      blurRadius: 14,
                                      spreadRadius: 2)
                                ]
                              : [],
                        ),
                        child: Icon(
                          _appIsRecording
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          color: _appIsRecording
                              ? Colors.redAccent
                              : Colors.white70,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _appIsRecording
                          ? _surfaceCopy['tutorRecordingTapToStop']
                          : _surfaceCopy['tutorTapToRecord'],
                      style: TextStyle(
                          color: _appIsRecording
                              ? Colors.redAccent
                              : Colors.white38,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),

            // Step 3/4: 교정 결과 + TTS + 쉐도잉
            if (_appCorrection.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.check_circle_outline,
                                color: Colors.greenAccent, size: 14),
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(_surfaceCopy['correctionResult'],
                                style: TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ]),
                    const SizedBox(height: 8),
                    Text(_appCorrection,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13, height: 1.5)),
                  ],
                ),
              ),

              // 🆕 활용 구문 팁 (있을 때만)
              if (_appUsageTip.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(Icons.lightbulb_outline,
                                  color: Colors.amber, size: 14),
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(_surfaceCopy['moreNatural'],
                                  style: TextStyle(
                                      color: Colors.amber,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ]),
                      const SizedBox(height: 8),
                      Text(_appUsageTip,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.5)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),

              // Step 3: TTS 재생 버튼
              OutlinedButton.icon(
                onPressed: (_isPlayingAppAudio || _appCorrectedAudio == null)
                    ? null
                    : _playAppCorrectedAudio,
                icon: Icon(
                  _isPlayingAppAudio
                      ? Icons.volume_up_rounded
                      : Icons.play_circle_outline_rounded,
                  color:
                      _isPlayingAppAudio ? Colors.greenAccent : Colors.white70,
                  size: 18,
                ),
                label: Text(
                  _isPlayingAppAudio
                      ? _surfaceCopy['tutorPlaying']
                      : _surfaceCopy['tutorShadowThis'],
                  style: TextStyle(
                      color: _isPlayingAppAudio
                          ? Colors.greenAccent
                          : Colors.white70,
                      fontSize: 13),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                      color: _isPlayingAppAudio
                          ? Colors.greenAccent.withValues(alpha: 0.6)
                          : Colors.white24),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 14),
            ],

            const SizedBox(height: 18),

            // Show transcript above the bottom action buttons.
            if (_appTranscript.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                child: Text(
                  _appTranscript,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                      height: 1.4,
                      fontStyle: FontStyle.italic),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 하단 버튼
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: _appIsRecording ? null : closeAccordion,
                  child: Text(_surfaceCopy['close'],
                      style: TextStyle(color: Colors.white54, fontSize: 14)),
                ),
                Flexible(
                  child: ElevatedButton.icon(
                    onPressed: (isGeneratingApp || _appIsRecording)
                        ? null
                        : () {
                            setState(() {
                              _appCorrection = "";
                              _appUsageTip = "";
                              _appCorrectedAudio = null;
                              _appTranscript = "";
                            });
                            _generateAppText(baseText);
                          },
                    icon: const Icon(Icons.refresh, size: 15),
                    label: Text(_surfaceCopy['anotherSentence'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: const Color(0xFF121212),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // 📦 [Box 18: AI 튜터링 - 응용 문장 생성 API 호출]
  Future<void> _generateAppText(String baseText) async {
    if (!_paidStudySilentlyAllowed('tutoring_text')) return;
    _resumeHistoryFromUserAction();
    if (!mounted) return;
    setState(() => isGeneratingApp = true);
    _dialogSetState?.call(() {});

    // 🎓 [TUTORING] 문제는 **원문 언어**로 주고 답은 **배울 언어**로 말한다.
    //   이 두 줄이 예전에는 Korean/English로 박혀 있었다.
    final String promptLang = _sessionNativeLangName();
    final String targetLang = _sessionTargetLangName();

    try {
      final response = await http.post(
        SecureAiGateway.openAiUri('/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': kPostProcessModel,
          'reasoning_effort': kPostProcessReasoningEffort,
          'response_format': {'type': 'json_object'},
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a grammar application tutor. Keep ONLY the core '
                      'grammar pattern (tense / structure / word order) of the '
                      'input $targetLang sentence. Then create ONE completely '
                      'NEW $promptLang sentence that uses the SAME structure '
                      'but an ENTIRELY DIFFERENT topic, vocabulary, and '
                      'situation from the input — it must not be a paraphrase '
                      'of the input. Also provide one natural $targetLang '
                      'answer for that new $promptLang sentence. '
                      'reply ONLY in JSON: '
                      '{"prompt": "new $promptLang sentence", '
                      '"answer": "$targetLang answer"}',
            },
            {
              'role': 'user',
              'content': _appRecentPromptSentences.isEmpty
                  ? 'Input $targetLang sentence: "$baseText"'
                  : 'Input $targetLang sentence: "$baseText"\n\nDo NOT repeat the topic or wording of these recently used $promptLang sentences — pick a clearly different subject:\n- ${_appRecentPromptSentences.join("\n- ")}',
            },
          ],
        }),
      );
      if (!mounted) return;
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final jsonResult = jsonDecode(data['choices'][0]['message']['content']);
        // 옛 판은 키가 ko/en이었다. 캐시된 응답이 섞여 와도 읽히게 둘 다 본다.
        final newPrompt =
            ((jsonResult['prompt'] ?? jsonResult['ko']) as String? ?? '')
                .trim();
        setState(() {
          appOriginalText = newPrompt;
          _appAnswerTarget =
              ((jsonResult['answer'] ?? jsonResult['en']) as String? ?? '')
                  .trim();
          appCorrectedText = "";
          _appCorrection = "";
          _appUsageTip = "";
        });
        // 🆕 최근 문장 기록(중복 회피용, 최대 6개 유지)
        if (newPrompt.isNotEmpty) {
          _appRecentPromptSentences.add(newPrompt);
          if (_appRecentPromptSentences.length > 6) {
            _appRecentPromptSentences.removeAt(0);
          }
        }
        _dialogSetState?.call(() {});
      }
    } catch (e) {
      debugPrint("[generateAppText] $e");
    } finally {
      if (mounted) setState(() => isGeneratingApp = false);
      _dialogSetState?.call(() {});
    }
  }

  // 📦 [Box 18-B: 실전 튜터링 - 녹음 시작]
  Future<void> _startAppRecording() async {
    if (!_guardPaidStudy()) return;
    _resumeHistoryFromUserAction();
    final hasPermission = await appAudioRecorder.hasPermission();
    if (!hasPermission) return;
    try {
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/tutoring_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await appAudioRecorder.start(
        const RecordConfig(
            androidConfig: kMicAndroidConfig,
            encoder: AudioEncoder.aacLc,
            sampleRate: 16000,
            numChannels: 1),
        path: path,
      );
      if (mounted) setState(() => _appIsRecording = true);
      _dialogSetState?.call(() {});
    } catch (e) {
      debugPrint("[startAppRecording] $e");
    }
  }

  // 📦 [Box 18-C: 실전 튜터링 - 녹음 중지 → STT → GPT 교정]
  Future<void> _stopAppRecordAndProcess(
      String promptSentence, String exampleAnswer) async {
    if (!_paidStudySilentlyAllowed('tutoring_stt')) return;
    _resumeHistoryFromUserAction();
    final path = await appAudioRecorder.stop();
    if (mounted) setState(() => _appIsRecording = false);
    _dialogSetState?.call(() {});
    if (path == null || !mounted) return;
    if (mounted) setState(() => isGeneratingApp = true);
    _dialogSetState?.call(() {});

    // 🎓 [TUTORING] 문제는 원문 언어, 말하는 것은 배울 언어, 피드백은 다시
    //   원문 언어(= 이 사람이 편한 말)다. 셋 다 방 문서에서 온다.
    final String promptLang = _sessionNativeLangName();
    // 설명(칭찬·교정·쓰임 메모)은 대화 언어가 아니라 폰 시스템 언어다.
    final String explainLang = systemUiLanguageName();
    final String targetLang = _sessionTargetLangName();

    try {
      // 1. GPT Transcribe STT
      final uri = SecureAiGateway.openAiUri('/v1/audio/transcriptions');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $_apiKey';
      request.fields['model'] = OpenAiTranscribeService.model;
      // 🎓 [TUTORING] 사용자가 말하는 것은 **배울 언어**다. 'en' 고정이면
      //   일본어를 배우는 사람의 발화를 영어로 알아들으려 한다.
      request.fields['language'] = deepgramLanguageCode(targetLang);
      request.files.add(await http.MultipartFile.fromPath('file', path));
      final streamed =
          await request.send().timeout(const Duration(seconds: 15));
      final body = await streamed.stream.bytesToString();
      if (!mounted) return;
      final transcript = (jsonDecode(body)['text'] as String? ?? '').trim();
      BillingTicker.instance.resumeFromActivity('history_tutoring_stt_result');

      if (mounted) {
        setState(() => _appTranscript = transcript);
        _dialogSetState?.call(() {});
      }

      // 2. GPT correction + reason — 원문 언어 문제를 "의미 기준"으로 삼아 객관적으로 채점
      final corrPrompt =
          '''You are a strict but fair $targetLang tutor for a $promptLang-speaking learner.

[PROMPT] (in $promptLang — the meaning the user MUST express): "$promptSentence"
[EXAMPLE] (ONE natural $targetLang example answer — NOT the only correct answer): "$exampleAnswer"
[USER_SPEECH] (the learner speaking $targetLang): "$transcript"

Judge OBJECTIVELY. The [PROMPT] is the source of truth for MEANING.

RULES — follow exactly:
1. MEANING CHECK (most important): Does [USER_SPEECH] express the SAME meaning as [PROMPT]?
   - Different wording, synonyms, or a different valid structure are FINE as long as the meaning matches [PROMPT]. Do not mark a real paraphrase wrong.
   - BUT if a content word changes the intended meaning (e.g. said "order" when the prompt means "arrive", wrong verb/noun, or a tense that changes the intent), it is WRONG. Do NOT praise it.
   - Ignore minor STT noise (punctuation, capitalization).
2. If the meaning matches [PROMPT] AND the grammar is correct:
   - "corrected" = the user's OWN sentence, cleaned of STT noise only. Do NOT replace it with [EXAMPLE].
   - "reason" = one short praise line written in $explainLang. You MAY append the [EXAMPLE] as an alternative phrasing.
3. If there is a real error (meaning mismatch vs [PROMPT], grammar, tense, word order, word choice, or a real pronunciation/spelling error):
   - "corrected" = a corrected $targetLang sentence that is BOTH grammatical AND matches [PROMPT]'s meaning. Fix the actual error; keep the parts that are already correct.
   - "reason" = ENCOURAGING, constructive feedback written in $explainLang, 2-3 sentences. Do NOT merely say it is wrong. FIRST acknowledge what [USER_SPEECH] actually means as it stands, so the learner sees their attempt made sense. THEN point to the specific small fix and the meaning it unlocks. Be specific, warm, and positive; never scold. Never invent an error that is not present.
4. "usage_tip": Suggest 1-2 MORE NATURAL, more native-like or idiomatic ways to say the SAME meaning as "corrected" (a native-speaker upgrade). For each, put the $targetLang expression first, then a short note in $explainLang on the nuance or feel it adds and why a native might prefer it. Aim at real spoken naturalness — idioms, natural phrasings, or common conversational add-ons — NOT a plain synonym swap and NOT just making the sentence longer. Write the notes in $explainLang. If "corrected" is already the most natural way and there is genuinely nothing valuable to add, use "".
5. Output ONLY valid JSON with exactly these three keys: {"corrected": "...", "reason": "...", "usage_tip": "..."}''';

      final resp = await http.post(
        SecureAiGateway.openAiUri('/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json'
        },
        body: jsonEncode({
          'model': kPostProcessModel,
          'reasoning_effort': kPostProcessReasoningEffort,
          'response_format': {'type': 'json_object'},
          'max_completion_tokens': 250,
          'messages': [
            {'role': 'user', 'content': corrPrompt}
          ]
        }),
      );
      if (!mounted) return;
      if (resp.statusCode == 200) {
        final rd = jsonDecode(utf8.decode(resp.bodyBytes));
        final jr = jsonDecode(rd['choices'][0]['message']['content']);
        // 옛 키(corrected_en/reason_ko/usage_tip_ko)도 함께 읽는다.
        final correctedEn =
            ((jr['corrected'] ?? jr['corrected_en']) as String? ?? '').trim();
        final reasonKo =
            ((jr['reason'] ?? jr['reason_ko']) as String? ?? '').trim();
        final usageTip =
            ((jr['usage_tip'] ?? jr['usage_tip_ko']) as String? ?? '').trim();
        if (mounted)
          setState(() {
            _appCorrection = "$correctedEn\n\n$reasonKo";
            _appUsageTip = usageTip;
          });
        _dialogSetState?.call(() {});

        // Step 3: TTS 생성 → 자동 재생
        if (correctedEn.isNotEmpty) {
          final corrCacheKey =
              'gpt4omini_nova_correction_${correctedEn.hashCode.abs()}.mp3';
          Uint8List? cachedAudio;
          if (_phase != ShadowingPhase.turnPractice) {
            cachedAudio =
                await _AudioDiskCache.read(widget.historyDoc.id, corrCacheKey);
          }
          final ttsAudio = cachedAudio ??
              await _getOrFetchPracticeTTS(
                correctedEn,
                _historyPracticeAiVoice,
              );
          if (cachedAudio == null && ttsAudio != null) {
            if (_phase != ShadowingPhase.turnPractice) {
              await _AudioDiskCache.write(
                  widget.historyDoc.id, corrCacheKey, ttsAudio);
            }
          }
          if (mounted && ttsAudio != null) {
            setState(() {
              _appCorrectedAudio = ttsAudio;
              _isPlayingAppAudio = true;
            });
            _dialogSetState?.call(() {});
            BillingTicker.instance
                .resumeFromActivity('history_tutoring_tts_start');
            await audioPlayer.play(BytesSource(ttsAudio));
            BillingTicker.instance
                .resumeFromActivity('history_tutoring_tts_end');
            if (mounted) setState(() => _isPlayingAppAudio = false);
            _dialogSetState?.call(() {});
          }
        }
      }
    } catch (e) {
      debugPrint("[stopAppRecordAndProcess] $e");
    } finally {
      if (mounted) setState(() => isGeneratingApp = false);
      _dialogSetState?.call(() {});
    }
  }

  // 📦 [Box 18-D: 실전 튜터링 - 교정 TTS 재생]
  Future<void> _playAppCorrectedAudio() async {
    _resumeHistoryFromUserAction();
    if (_appCorrectedAudio == null || !mounted) return;
    setState(() => _isPlayingAppAudio = true);
    _dialogSetState?.call(() {});
    try {
      BillingTicker.instance.resumeFromActivity('history_tutoring_tts_start');
      await audioPlayer.play(BytesSource(_appCorrectedAudio!));
      BillingTicker.instance.resumeFromActivity('history_tutoring_tts_end');
    } catch (e) {
      debugPrint("[playAppCorrectedAudio] $e");
    } finally {
      if (mounted) setState(() => _isPlayingAppAudio = false);
      _dialogSetState?.call(() {});
    }
  }

  // 📦 [Box 19: UI 메인 - Scaffold 및 분기]
  Widget _buildDuoPreparationScreen() {
    final bool terminal =
        _duoPreparationStage == _HistoryPreparationStage.failed ||
            _duoPreparationStage == _HistoryPreparationStage.timedOut;
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white70),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          _displayRoomTitle(roomName),
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!terminal)
                const SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Icon(
                  _duoPreparationStage == _HistoryPreparationStage.timedOut
                      ? Icons.schedule
                      : Icons.error_outline,
                  color: Colors.white54,
                  size: 34,
                ),
              const SizedBox(height: 20),
              Text(
                _duoPreparationDetail,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                terminal
                    ? '완성되지 않은 원문은 표시하지 않습니다.'
                    : '완료되면 이 화면에서 대화가 자동으로 열립니다.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
              if (terminal) ...[
                const SizedBox(height: 22),
                OutlinedButton(
                  onPressed: _retryDuoPreparation,
                  child: Text(_surfaceCopy['retry']),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadingRoom) {
      return const Scaffold(
          backgroundColor: Color(0xFF121212),
          body: Center(child: CircularProgressIndicator()));
    }

    if (_duoPreparationStage != _HistoryPreparationStage.idle &&
        _duoPreparationStage != _HistoryPreparationStage.ready) {
      return _buildDuoPreparationScreen();
    }

    if (_phase == ShadowingPhase.studySelect) {
      return Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Stack(children: [
          SafeArea(child: _buildStudySelectScreen()),
          Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                  child: GestureDetector(
                child: const SizedBox(width: 40, height: 40),
              ))),
        ]),
      );
    }

    if (_phase == ShadowingPhase.chunkPractice) {
      return Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Stack(children: [
          SafeArea(
            child: Column(
              children: [
                // 🔙 왼쪽 X는 두 문장 고르는 자리로 돌아가고, 오른쪽 SR은
                //   공부방으로 나간다.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 16, 2),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        tooltip: _surfaceCopy['chooseAgain'],
                        onPressed: _backToStudySelect,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                      ),
                      const Spacer(),
                      _buildStudyRoomPill(),
                    ],
                  ),
                ),
                Expanded(child: _buildChunkPracticeScreen()),
              ],
            ),
          ),
          Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                  child: GestureDetector(
                child: const SizedBox(width: 40, height: 40),
              ))),
        ]),
      );
    }

    if (_phase == ShadowingPhase.turnPractice) {
      return Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Stack(children: [
          SafeArea(child: _buildTurnPracticeScreen()),
          Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                  child: GestureDetector(
                child: const SizedBox(width: 40, height: 40),
              ))),
        ]),
      );
    }

    // idle: 일반 채팅 뷰
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                  stream: _messagesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      _messageSnapshotSeen = true;
                      _messageSnapshotFallbackTimer?.cancel();
                      _messageLoadError = null;
                    } else {
                      _armMessageSnapshotFallback();
                    }
                    final rawDocs = snapshot.hasData
                        ? snapshot.data!.docs
                        : _messageFallbackDocs;
                    if (rawDocs == null) {
                      if (_messageLoadError != null || snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _messageLoadError ?? '대화 기록을 불러오지 못했습니다.',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: _retryMessageLoad,
                                child: Text(_surfaceCopy['reload']),
                              ),
                            ],
                          ),
                        );
                      }
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = _visibleMessages(rawDocs);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _cachedDocs = docs;
                        _logHistoryDiagnostics(docs);
                        _scheduleMissingTargetGeneration(docs);
                      }
                    });
                    if (docs.isEmpty) {
                      // 여기 오는 방은 둘이다 — 애초에 빈 방과, 검수하다
                      // 모든 줄을 지운 방. 어느 쪽이든 나가기·앞뒤 이동·방
                      // 삭제는 되어야 한다.
                      final topicHeader = _buildConversationTopicHeader();
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        children: [
                          if (topicHeader != null) topicHeader,
                          Center(
                            child: Text(_surfaceCopy['noData'],
                                style: TextStyle(color: Colors.white54)),
                          ),
                          const SizedBox(height: 24),
                          _buildHistoryFooter(hasLines: false),
                        ],
                      );
                    }
                    return _buildChatBubbles(docs);
                  },
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 📦 [Box 20: UI - 상단 네비게이션 바]
  final _practiceRevoked = ValueNotifier<int>(0);
  bool _voicePracticeOpen = false;
  bool _activeDuoPeek = false;

  Future<void> _openVoicePractice(DocumentSnapshot selectedDoc) async {
    if (_voicePracticeOpen) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      _showRoomEntryToast('회원 로그인 후 사용할 수 있습니다.');
      return;
    }
    if (isBillingBusy || _activeDuoPeek || isLoadingRoom) {
      _showRoomEntryToast('통화나 재생, 녹음을 종료한 뒤 다시 시도하세요.');
      return;
    }
    _voicePracticeOpen = true;
    final ticker = BillingTicker.instance;
    try {
      final paused = await ticker.beginFreePractice();
      if (!mounted) return;
      if (!paused) {
        _showRoomEntryToast(practiceUi(context, 'pauseError'));
        return;
      }
      await audioPlayer.stop();
      await _tutorAudioPlayer?.stop();
      if (!mounted) return;
      final targets = <PracticeTarget>[];
      for (final doc in [selectedDoc]) {
        final data = doc.data() as Map<String, dynamic>;
        final edited = data[kMessageUserEditedAtField] != null ||
            data[kMessageSubjectHintEditedField] != null;
        final caption = duoOriginalVoiceCaption(data, _sessionTargetLangName(), edited: edited);
        final translated = (data['translated_text'] ?? '').toString().trim();
        final text = caption ?? (translated.isEmpty
            ? (data['original_text'] ?? '').toString().trim() : translated);
        if (text.isEmpty) continue;
        final practiceLanguage = caption != null || translated.isNotEmpty
            ? _sessionTargetLangName() : _sessionNativeLangName();
        final practiceLocale = azurePracticeLocale(practiceLanguage);
        bool current() => mounted && _voicePracticeOpen &&
            FirebaseAuth.instance.currentUser?.uid == user.uid;
        targets.add(PracticeTarget(text, () async {
          if (!current()) return null;
          if (caption == null) {
            // Match the actual role-exchange voice and cache namespace.
            // Do not start the normal study billing timer from this popup.
            final voice = _practiceVoiceForLine(
                {'role': data['role'] ?? 'HOST'});
            final audio = await _getOrFetchPracticeTTS(
                text, voice, gemini: true);
            return current() ? audio : null;
          }
          if (_originalVoiceOwner == null) await _loadOriginalVoiceGrant();
          await _originalVoiceGrantReady?.timeout(const Duration(seconds: 4), onTimeout: () {});
          if (!current() || !_canPlayOriginalLine(data)) return null;
          final packed = await _getOriginalClip(data[kDuoOriginalVoiceId] as String);
          if (!current() || packed == null || !_canPlayOriginalLine(data)) return null;
          final file = await prepareDuoOriginalVoiceFile(widget.historyDoc.id, packed);
          try {
            return await file.readAsBytes();
          } finally {
            await releaseDuoOriginalVoiceFile(file);
          }
        }, locale: practiceLocale ?? '', enableProsody: practiceLocale == 'en-US',
            valid: () => current() && (caption == null || _canPlayOriginalLine(data))));
      }
      if (targets.isNotEmpty) {
        await showPractice(context, targets, study: true, evaluate: true, revoked: _practiceRevoked);
      }
    } finally {
      _voicePracticeOpen = false;
      ticker.endFreePractice(resumePrevious: mounted && !_billingHeldForDraft);
    }
  }

  Widget _buildTopBar() {
    // 👆 뒤로 버튼은 화면 왼쪽 끝·위까지 눌리게 한다. 예전에는 바깥 여백
    //   16px가 버튼 밖이라 가장자리를 누르면 반응이 없었다(10-30 실장님).
    //   아이콘 자리(왼쪽 24px)와 머리 높이(88px)는 그대로다.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                  // 돌아갈 화면이 없으면 `pop`은 예외만 내고 버튼이 죽는다.
                  // 🍬 maybePop이어야 맛보기의 "공부방 자료 삭제" 안내(PopScope)가
                  //   뜬다 — pop을 바로 부르면 PopScope를 건너뛴다.
                  onTap: () => Navigator.canPop(context)
                      ? Navigator.maybePop(context)
                      : context.safePop(),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 84,
                    height: 64,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.keyboard_arrow_left,
                        color: Colors.amber, size: 28),
                  )),
            ],
          ),
          Expanded(
            child: Text(
              _displayRoomTitle(roomName),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_isTrialAuthor &&
              _isTrialMasterRoom &&
              !studyTrialRoomPrepared(_cachedRoomData))
            _buildTrialPrepButton(),
          ValueListenableBuilder<int>(
            valueListenable: BillingTicker.instance.billingState,
            builder: (_, s, __) => GestureDetector(
              onTap: s == 0 ? resetBillingIdle : null,
              child: Padding(
                padding: const EdgeInsets.only(left: 4, right: 6),
                child: CustomPaint(
                  size: const Size(16, 16),
                  painter: BillingDotPainter(s),
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.format_size,
              color: _fontScale > 1.0
                  ? const Color(0xFFFBBF24)
                  : _fontScale < 1.0
                      ? Colors.white38
                      : Colors.white70,
              size: 24,
            ),
            padding: const EdgeInsets.all(10),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => setState(() {
              _fontScale = _fontScale == 1.0
                  ? 1.3
                  : _fontScale == 1.3
                      ? 0.8
                      : 1.0;
            }),
          ),
          IconButton(
            icon: CustomPaint(
              size: const Size(26, 26),
              painter: _LangIconPainter(mode: _langDisplayMode),
            ),
            // 🏷️ 눌렀을 때 **가게 될 상태**를 적는다(지금 상태가 아니다).
            //   언어 이름은 이 방의 ChatLang/LearnLang에서 가져온다 —
            //   한/영으로 박아 두면 일본어↔스페인어로 쓰는 사람에게
            //   없는 언어를 말하게 된다.
            tooltip: _langToggleTooltip(),
            onPressed: () => setState(() {
              _langDisplayMode = (_langDisplayMode + 1) % 3;
            }),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
          GestureDetector(
            onLongPress: () {},
            child: IconButton(
              icon: _isEnteringPractice
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.amber,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Icon(
                      isPracticeMode ? Icons.close : Icons.record_voice_over,
                      // 🎫 잠긴 상태를 색으로 먼저 알린다. 누르면 이유가 나온다.
                      color: _paidStudyAllowed
                          ? Colors.amber
                          : Colors.amber.withValues(alpha: 0.35),
                      size: 28,
                    ),
              tooltip: isPracticeMode
                  ? "연습 종료"
                  : (_paidStudyAllowed ? "쉐도잉 연습 시작" : _studyAccess.gateLabel),
              onPressed: _isEnteringPractice
                  ? null
                  : () {
                      if (isPracticeMode) {
                        _exitShadowing();
                      } else {
                        _enterShadowingFromRoom();
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }

  // 📦 [Box 22: UI - 대화 말풍선 리스트 (Shadow 진입 버튼 추가)]
  /// 타겟 문장이 아직/끝내 없는 줄에 붙는 배지.
  ///
  /// 이 줄은 원문(모국어)이 배울글 자리를 대신 채우고 있다. 배지가 없으면
  /// 정상인 줄과 구별되지 않아, 영어를 배우는 줄 알고 한국어를 따라 읽게 된다.
  /// 실패면 원인과 "다시 시도"를, 진행 중이면 "번역 중"을 보여준다.
  Widget _buildTargetStatusBadge(DocumentSnapshot doc, bool isHost) {
    // 📝 [DRAFT] 확정 전에는 배울글을 아예 만들지 않으므로 "번역 중"도
    //   "실패"도 거짓말이다. 아무것도 적지 않는다 — 지금 이 화면의 일은
    //   원문 검수뿐이고, 안내는 아래 확정 버튼이 한 줄로 한다.
    if (_historyIsDraft) return const SizedBox.shrink();
    final String? failure = _targetFailures[doc.id];
    final bool pending =
        failure == null || _targetTranslationInFlight.containsKey(doc.id);
    final MainAxisAlignment align =
        isHost ? MainAxisAlignment.end : MainAxisAlignment.start;

    if (pending) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: align,
          children: [
            const SizedBox(
              width: 11,
              height: 11,
              child: CircularProgressIndicator(
                  strokeWidth: 1.6, color: Colors.white38),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(_surfaceCopy['translating'],
                  style: TextStyle(
                      color: Colors.white38, fontSize: 11 * _fontScale)),
            ),
          ],
        ),
      );
    }

    const Color warn = Color(0xFFF59E0B);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: align,
        children: [
          const Icon(Icons.error_outline, color: warn, size: 13),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _surfaceCopy['originalAsIs']
                  .replaceAll('{reason}', _targetFailureLabel(failure)),
              style: TextStyle(color: warn, fontSize: 11 * _fontScale),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 2),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _retryHistoryTarget(doc),
            child: Padding(
              // 배지 글씨가 작아서 그냥 두면 손가락으로 못 누른다.
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Text(_surfaceCopy['retry'],
                  style: TextStyle(
                      color: warn,
                      fontSize: 11 * _fontScale,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                      decorationColor: warn)),
            ),
          ),
        ],
      ),
    );
  }

  /// 💬 [TOPIC-HEADER] Scenario Talk과 Circle Talk 기록의 주제를 대사 위에
  /// 별도 카드로 보여 준다. 모드는 저장된 `mode`만 보지 않고 레거시
  /// `room_name`까지 해석하는 `_inferHistoryMode`를 사용한다.
  Widget? _buildConversationTopicHeader() {
    final room = _cachedRoomData;
    if (room == null) return null;

    final mode = _inferHistoryMode(room);
    final isScenario = mode == 'scenario_talk';
    final isCircle = mode == 'circle_talk';
    if (!isScenario && !isCircle) return null;

    String topic;
    if (isScenario) {
      topic = _historyString(room, 'scenario_situation');
      if (topic.isEmpty) topic = _historyString(room, 'scenario_keyword');
    } else {
      topic = _historyString(room, 'circle_description');
      // `circle_description`이 없던 예전 기록은
      // "Circle Talk · 주제" 형태의 방 이름에서 주제를 복원한다.
      if (topic.isEmpty) {
        final savedName = _historyString(room, 'room_name');
        final separator = savedName.indexOf('·');
        if (separator >= 0 && separator + 1 < savedName.length) {
          topic = savedName.substring(separator + 1).trim();
        }
      }
    }
    topic = topic.trim();
    if (topic.isEmpty) return null;

    final copy = TalkUiCopy.forSystemLocale();
    String me = '';
    String partner = '';
    if (isScenario) {
      me = _historyString(room, 'user_label');
      if (me.isEmpty) me = _historyString(room, 'user_role');
      partner = _historyString(room, 'partner_label');
      if (partner.isEmpty) partner = _historyString(room, 'ai_role');
    }

    final accent =
        isScenario ? const Color(0xFF60A5FA) : const Color(0xFFFBBF24);
    final shortsSource = _historyString(room, 'shorts_source_url');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.topic_outlined, color: accent, size: 15),
                const SizedBox(width: 6),
                Text(
                  _isShortsRoom
                      ? copy['shortsTopic']
                      : isScenario
                          ? copy['scenarioTopic']
                          : copy['circleTopic'],
                  style: TextStyle(
                    color: accent,
                    fontSize: 11 * _fontScale,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              topic,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.92),
                fontSize: 14 * _fontScale,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            if (isScenario && (me.isNotEmpty || partner.isNotEmpty)) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 1,
                color: Colors.white.withValues(alpha: 0.08),
              ),
              const SizedBox(height: 8),
              Text(
                [
                  if (me.isNotEmpty) '${copy['me']}: $me',
                  if (partner.isNotEmpty) '${copy['partner']}: $partner',
                ].join('  ·  '),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.58),
                  fontSize: 11 * _fontScale,
                ),
              ),
            ],
            // 🎞️ 쇼츠로 만든 방은 원본 출처를 남긴다(누르면 유튜브로 연다).
            if (shortsSource.isNotEmpty) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () => launchUrl(Uri.parse(shortsSource),
                    mode: LaunchMode.externalApplication),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${copy['shortsSource']} '
                    '${shortsSource.replaceFirst('https://www.', '')}',
                    style: TextStyle(
                      color: accent.withValues(alpha: 0.85),
                      fontSize: 11 * _fontScale,
                      decoration: TextDecoration.underline,
                      decorationColor: accent.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubbles(List<DocumentSnapshot> docs) {
    // 🎬 상황 카드는 목록의 0번 자리다. 이 목록은 `_practiceItemKeys`를 쓰지
    //   않으므로(그건 연습 목록의 것) 자리 하나를 앞에 끼워도 어긋나는 색인이
    //   없다.
    final topic = _buildConversationTopicHeader();
    final step = _historyIsDraft
        ? HistoryStep.review
        : historyIsUserFinalized(_cachedRoomData) && _paidStudyAllowed
            ? HistoryStep.practice
            : null;
    final Widget? header = step == null
        ? topic
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HistoryGuidance(step: step, copy: _uiCopy),
              if (topic != null) topic,
            ],
          );
    final int offset = header == null ? 0 : 1;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: docs.length + offset,
      itemBuilder: (context, listIndex) {
        if (header != null && listIndex == 0) return header;
        final int index = listIndex - offset;
        var data = docs[index].data() as Map<String, dynamic>;
        bool isHost = data['role'] == 'HOST';
        // 모든 말풍선: \n\n 앞의 첫 대답만 표시
        String translated = (data['translated_text'] ?? '').toString();
        String original = (data['original_text'] ?? '').toString();
        // ✏️ 화면에 보이는 원문은 아래에서 첫 문단만 남게 잘린다. **편집은
        //   저장된 글 전체를 연다** — 잘린 글을 저장하면 뒷부분이 사라진다.
        final String rawOriginal = original;
        final tParts = translated.split(RegExp(r'\n\s*\n'));
        if (tParts.length > 1) translated = tParts.first.trim();
        final oParts = original.split(RegExp(r'\n\s*\n'));
        if (oParts.length > 1) original = oParts.first.trim();

        // 동일 언어(Origin=Target) → 같은 문장 중복 방지: Target 한 줄만 표시.
        //  1) 기록별 언어값이 있으면 그것으로 판정한다.
        //  2) 언어값이 없는 레거시 기록은 전역 설정이 아니라
        //     original/translated 텍스트가 정규화 후 완전히 동일할 때만 중복 처리한다.
        final bool? recSame = _recordSameLang;
        // ✨ [SAME-LANG] Duo 직접 대화에서 다듬었거나 번역한 줄은 두 문장이
        // 다르므로 같은 언어 방이어도 둘 다 보여 준다.
        final bool directLineDiffers = data['duo_mode'] == 'direct' &&
            translated.isNotEmpty &&
            _normLangText(original) != _normLangText(translated);
        final bool collapseSame = !directLineDiffers &&
            (recSame ??
                (translated.isNotEmpty &&
                    original.isNotEmpty &&
                    _normLangText(original) == _normLangText(translated)));

        // 타겟을 히스토리에서 만드는 방(Duo 직접 대화 등)인데 그 자리가 비었다.
        // 동일 언어 방은 원문이 곧 타겟이라 알릴 게 없다.
        final bool showTargetBadge = _usesDeferredHistoryTargets &&
            !collapseSame &&
            translated.isEmpty &&
            original.isNotEmpty;

        // 📖 원문이 **본문인가 보조인가.**
        //
        //   평소 원문은 배울글 밑에 붙는 작은 회색 글씨다. 위에 본문(타겟)이
        //   있어서 보조로 읽히면 되기 때문이다.
        //
        //   그런데 타겟이 아예 없는 줄은 위가 비어 있다. 그 상태로 원문까지
        //   12px 회색으로 두면, **말풍선에 남는 것이 흐린 잔글씨 한 줄뿐이다.**
        //   로그인 안 한 Duo 게스트는 모든 줄이 이 상태다 — 방금 자기가 한
        //   말이 통째로 잔글씨로 깔린다(실장님 확인, 2026-08-31).
        //
        //   보기는 누구에게도 막지 않는다는 것이 이 화면의 원칙이고
        //   (`study_access.dart`), 잠긴 것은 **새로 만드는 동작**뿐이다.
        //   그러니 타겟이 없으면 원문이 본문 자리를 갖는다.
        final bool originIsBody = _langDisplayMode == 2 || showTargetBadge;

        // 🎛️ 줄마다 아이콘은 **셋 그대로다.** 소리 듣기가 있던 자리를 수정이
        //   가져갔다 — 이 화면의 일이 듣기가 아니라 최종 원고 검수가 됐기
        //   때문이다. 소리는 Practice에서 듣는다.
        //
        //   🎫 비용이 드는 둘(실전 튜터링·다른 표현)만 잠기면 흐려진다.
        //   **편집은 비용이 없다** — 잠금과 무관하게 열려 있다. 대화 글자도
        //   그대로 보인다: 못 쓰는 것은 새로 만드는 동작뿐이다.
        Widget controlButtons = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEditBtn(docs[index], rawOriginal,
                translated: translated, original: original),
            const SizedBox(height: 4),
            Opacity(
              opacity: _paidStudyAllowed ? 1.0 : 0.4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAppBtn(docs[index].id, translated),
                  const SizedBox(height: 4),
                  _buildAltStyleBtn(docs[index], translated),
                ],
              ),
            ),
            if (FirebaseAuth.instance.currentUser != null &&
                FirebaseAuth.instance.currentUser?.isAnonymous == false &&
                !showTargetBadge &&
                (translated.isNotEmpty || collapseSame && original.isNotEmpty) &&
                _sessionTargetLangName().toLowerCase().contains('english')) ...[
              const SizedBox(height: 4),
              IconButton(
                tooltip: practiceUi(context, 'evaluate'),
                icon: const Icon(Icons.graphic_eq, color: Colors.tealAccent, size: 20),
                onPressed: () => _openVoicePractice(docs[index]),
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ],
        );

        final String docId = docs[index].id;
        final bool isEditing = _editingDocId == docId;
        final bool isLast = index == docs.length - 1;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                // 유저: 좌측 정렬, AI(HOST): 우측 정렬
                mainAxisAlignment:
                    isHost ? MainAxisAlignment.end : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // AI(HOST): 아이콘이 말풍선 왼쪽 바깥에
                  if (isHost) ...[
                    controlButtons,
                    const SizedBox(width: 6),
                  ],
                  // 말풍선 본체 (길게 누르기 → Keepers 저장)
                  //   가볍게 스치기만 해도 저장돼서, 스크롤하다 손이 닿거나
                  //   대사를 눈으로 짚는 것만으로 Keepers가 쌓였다. 저장은
                  //   의도가 있어야 하는 동작이므로 길게 누르기로 옮긴다.
                  Flexible(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // 편집 중에는 길게 누르기를 재운다 — 글을 고치다 손이
                      // 머무는 것만으로 Keepers에 쌓이면 안 된다.
                      onLongPress: isEditing
                          ? null
                          : () => _saveToKeepers(
                                messageDocId: docId,
                                translatedText: translated,
                                originalText: original,
                                speakerRole: isHost ? 'HOST' : 'USER',
                              ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width *
                                (isEditing ? 0.92 : 0.75)),
                        decoration: BoxDecoration(
                          color: isHost
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFF2563EB).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: isHost
                              ? null
                              : Border.all(
                                  color: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.3)),
                        ),
                        child: isEditing
                            ? _buildInlineEditor(docs[index])
                            : Column(
                                crossAxisAlignment: isHost
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ...(collapseSame
                                      // Origin=Target 동일 언어(또는 레거시 동일 텍스트):
                                      // 같은 문장이 두 번 나오지 않도록 Target 한 줄만 표시한다.
                                      // Target이 비어 있으면 Origin을 fallback으로 쓴다.
                                      ? [
                                          Text(
                                              translated.isNotEmpty
                                                  ? translated
                                                  : original,
                                              textAlign: isHost
                                                  ? TextAlign.right
                                                  : TextAlign.left,
                                              style: TextStyle(
                                                  color: isHost
                                                      ? Colors.white
                                                      : const Color(0xFF93C5FD),
                                                  fontSize: 16 * _fontScale,
                                                  fontWeight: FontWeight.bold,
                                                  height: 1.4)),
                                        ]
                                      : [
                                          // 영어(타겟) 표시: mode 0,1 에서 보임
                                          // 배지가 붙는 줄은 타겟이 아예 없다 — 빈 줄만
                                          // 남기지 말고 자리를 배지에 넘긴다.
                                          if (_langDisplayMode != 2 &&
                                              !showTargetBadge) ...[
                                            Text(translated,
                                                textAlign: isHost
                                                    ? TextAlign.right
                                                    : TextAlign.left,
                                                style: TextStyle(
                                                    color: isHost
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF93C5FD),
                                                    fontSize: 16 * _fontScale,
                                                    fontWeight: FontWeight.bold,
                                                    height: 1.4)),
                                          ],
                                          // 한글(원어) 표시: mode 0,2 에서 보임
                                          // 타겟만 보는 mode 1이라도, 배지가 붙는 줄은
                                          // 원문을 감추면 말풍선이 통째로 빈다.
                                          if ((_langDisplayMode != 1 ||
                                                  showTargetBadge) &&
                                              original.isNotEmpty) ...[
                                            if (_langDisplayMode == 0)
                                              const SizedBox(height: 8),
                                            _buildSubjectHint(
                                                docs[index], isHost),
                                            Text(original,
                                                textAlign: isHost
                                                    ? TextAlign.right
                                                    : TextAlign.left,
                                                style: TextStyle(
                                                    color: originIsBody
                                                        ? (isHost
                                                            ? Colors.white
                                                            : const Color(
                                                                0xFF93C5FD))
                                                        : Colors.grey,
                                                    fontSize: originIsBody
                                                        ? 16 * _fontScale
                                                        : 12 * _fontScale,
                                                    fontWeight: originIsBody
                                                        ? FontWeight.bold
                                                        : FontWeight.normal)),
                                          ],
                                        ]),
                                  if (showTargetBadge)
                                    _buildTargetStatusBadge(
                                        docs[index], isHost),
                                ],
                              ),
                      ),
                    ),
                  ),
                  // 유저(USER): 아이콘이 말풍선 오른쪽 바깥에
                  if (!isHost) ...[
                    const SizedBox(width: 6),
                    controlButtons,
                  ],
                ],
              ),
            ),
            if (isLast) _buildHistoryFooter(hasLines: true),
          ],
        );
      },
    );
  }

  /// 대화 끝(또는 줄이 하나도 없는 방)에 붙는 하단 바.
  ///
  /// 🧭 **줄이 없는 방에서도 그린다.** 사용자가 검수하다 모든 줄을 지우면
  ///   화면에 그릴 말풍선이 없는데, 예전에는 이 바가 말풍선의 마지막 줄에
  ///   딸려 있어서 함께 사라졌다. 그러면 그 방은 들어가도 지울 수 없고
  ///   앞뒤로 옮길 수도 없는 막다른 화면이 된다.
  Widget _buildHistoryFooter({required bool hasLines}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.studyTrial)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 0, 4),
            child: Row(
              children: [
                IconButton(
                  onPressed: _isOpeningAdjacentHistory
                      ? null
                      : () => _openAdjacentHistoryInSameMode(-1),
                  tooltip: _surfaceCopy['previousConversation'],
                  icon: _isOpeningAdjacentHistory && _openingHistoryOffset == -1
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.amber,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.amber,
                          size: 24,
                        ),
                ),
                IconButton(
                  onPressed: _isOpeningAdjacentHistory
                      ? null
                      : () => _openAdjacentHistoryInSameMode(1),
                  tooltip: _surfaceCopy['nextConversation'],
                  icon: _isOpeningAdjacentHistory && _openingHistoryOffset == 1
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.amber,
                          ),
                        )
                      : const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.amber,
                          size: 24,
                        ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _deleteHistoryRoom,
                  tooltip: _surfaceCopy['deleteConversation'],
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white54,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        _buildFinalizeSection(hasLines: hasLines),
        const SizedBox(width: double.infinity, height: 64),
      ],
    );
  }

  // ══════════════════════════════════════════════════
  // ✏️ [HISTORY-EDIT] 줄 하나를 고치는 자리
  //
  //   별도 편집 화면을 만들지 않는다. 고치려는 줄이 그 자리에서 입력란이
  //   되는 편이 **무엇을 고치는지** 눈에서 떠나지 않는다.
  // ══════════════════════════════════════════════════

  /// 소리 듣기가 있던 자리. 아이콘 수도 크기도 그대로 셋이다.
  /// 🧭 [SUBJECT-HINT] 이 줄이 누구 얘기인지 줄 앞에 흐리게 적는다.
  ///
  /// **말한 글자가 아니다.** 그래서 본문과 같은 색·굵기로 쓰지 않는다 —
  /// 괄호와 흐린 색이 "이건 참고 표시"라고 말하는 유일한 장치다.
  ///
  /// 3자가 나오는 줄에만 붙는다. 두 사람의 통화라 거의 모든 줄은 나 아니면
  /// 너이고, 그런 줄에는 아무것도 안 붙는다 — 붙이면 화면이 `(나는)`으로
  /// 뒤덮여 정작 봐야 할 줄이 묻힌다.
  Widget _buildSubjectHint(DocumentSnapshot doc, bool isHost) {
    final data = doc.data() as Map<String, dynamic>?;
    final String hint =
        (data?[kMessageSubjectHintField] ?? '').toString().trim();
    if (hint.isEmpty) return const SizedBox.shrink();
    final bool editable = _historyIsDraft;
    final Widget label = Text(
      '(\$hint)',
      textAlign: isHost ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        color: const Color(0xFF9CA3AF),
        fontSize: 12 * _fontScale,
        fontStyle: FontStyle.italic,
        decoration: editable ? TextDecoration.underline : TextDecoration.none,
        decorationColor: const Color(0xFF6B7280),
      ),
    );
    return Align(
      alignment: isHost ? Alignment.centerRight : Alignment.centerLeft,
      child: editable
          ? InkWell(
              onTap: () => _editSubjectHint(doc, hint),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: label,
              ),
            )
          : label,
    );
  }

  /// 참고 주어만 고친다. **원문은 건드리지 않는다** — 말은 그대로 두고
  /// 누구 얘기인지만 바로잡는 자리다. 배울글은 비워져 다시 만들어진다
  /// (`historySubjectHintEditPatch`).
  Future<void> _editSubjectHint(DocumentSnapshot doc, String current) async {
    if (!_historyIsDraft) return;
    _resumeHistoryFromUserAction();
    final controller = TextEditingController(text: current);
    final String? next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1F2937),
        title: Text(_surfaceCopy['whoTalking'],
            style: TextStyle(color: Colors.white, fontSize: 16 * _fontScale)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _surfaceCopy['subjectExplanation'],
              style:
                  TextStyle(color: Colors.white70, fontSize: 13 * _fontScale),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: Colors.white, fontSize: 15 * _fontScale),
              decoration: InputDecoration(
                hintText: _surfaceCopy['whoHint'],
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_surfaceCopy['cancel'],
                  style: const TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(_surfaceCopy['save'],
                  style: const TextStyle(color: Color(0xFF60A5FA)))),
        ],
      ),
    );
    controller.dispose();
    if (next == null || !mounted) return;
    final String trimmed = next.trim();
    if (trimmed == current) return;
    try {
      await doc.reference.update(historySubjectHintEditPatch(
        subject: trimmed,
        editedAt: FieldValue.serverTimestamp(),
      ));
    } catch (e) {
      debugPrint('[SUBJECT-HINT] save_failed msg=\${doc.id} \$e');
    }
  }

  Widget _buildEditBtn(
    DocumentSnapshot doc,
    String rawOriginal, {
    required String translated,
    required String original,
  }) {
    final bool editable = _historyIsDraft;
    // 💡 [NATIVE-EXPR] 확정된 방에서는 흐린 연필 대신 현지인 표현이 이 자리에
    //   온다. 아이콘 수는 그대로 셋이다. 비용이 드는 동작이라 잠기면 흐려진다.
    //   배울글이 아직 없는 줄은 재료가 없어 흐리게만 둔다 — 연필은 다시
    //   나오지 않는다.
    if (!editable) {
      final bool ready = translated.trim().isNotEmpty;
      return Opacity(
        opacity: (_paidStudyAllowed && ready) ? 1.0 : 0.4,
        child: buildNativeExpressionButton(
          onPressed: ready
              ? () => _showNativeExpression(doc, translated, original)
              : () {},
        ),
      );
    }
    return IconButton(
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(
        Icons.edit_outlined,
        // 확정된 방에서는 흐린 채로 남는다. 감추면 아이콘이 둘로 줄어
        // 말풍선 줄이 방마다 다르게 보인다.
        color: editable ? Colors.white70 : Colors.white24,
        size: 24,
      ),
      onPressed: editable ? () => _beginEditMessage(doc, rawOriginal) : null,
      tooltip: editable
          ? _surfaceCopy['editLine']
          : _surfaceCopy['finalizedConversation'],
    );
  }

  void _beginEditMessage(DocumentSnapshot doc, String rawOriginal) {
    if (!_historyIsDraft) return;
    _resumeHistoryFromUserAction();
    if (!mounted) return;
    setState(() {
      _editingDocId = doc.id;
      _editController.text = rawOriginal;
      _editController.selection =
          TextSelection.collapsed(offset: rawOriginal.length);
    });
  }

  void _cancelEditMessage() {
    if (!mounted) return;
    setState(() {
      _editingDocId = null;
      _editController.clear();
    });
  }

  /// 저장. **내용을 다 지웠으면 그 줄을 지운 것으로 본다.**
  ///
  /// 문서를 실제로 지우지는 않는다 — `study_state`만 바뀌고 원본은 남는다
  /// (`history_finalize.dart`, `duo_study_state.dart`). 화면·배울글·Practice·
  /// My/Native English가 모두 `_visibleMessages` 하나를 보므로, 그 한 값이
  /// 다섯 곳에서 동시에 빠진다.
  Future<void> _saveEditedMessage(DocumentSnapshot doc) async {
    if (_isSavingEdit) return;
    if (!_historyIsDraft) return;
    final String input = _editController.text;
    setState(() => _isSavingEdit = true);
    try {
      final Object stamp = FieldValue.serverTimestamp();
      final bool deleting = editedOriginalMeansDelete(input);
      // 📋 목록 미리보기는 **지금 보이는 마지막 줄**이어야 한다. 줄을 쓰기
      //   전에 계산해 둔다 — 스트림이 새 스냅샷을 실어 오기를 기다리면 그
      //   사이 목록에는 방금 지운 문장이 그대로 떠 있다.
      final String? preview = recomputeLastMessage(
        visibleOriginals: visibleOriginalsForPreview(_cachedDocs.map((d) =>
            (d.data() as Map<String, dynamic>?) ?? const <String, dynamic>{})),
        changedIndex: _cachedDocs.indexWhere((d) => d.id == doc.id),
        deleted: deleting,
        editedText: input,
      );
      await doc.reference.update(deleting
          ? historyMessageDeletePatch(editedAt: stamp)
          : historyMessageEditPatch(text: input, editedAt: stamp));
      // null이면 중간 줄이라 미리보기가 그대로다 — 방 문서를 건드리지 않는다.
      if (preview != null) {
        // 남은 줄이 없으면 **빈 문자열**이다. 필드를 지우면 목록이 그 방을
        // 통째로 걸러내(`chat_history_list_master`의 `last_message == null`)
        // 다시 들어가 지울 수도 볼 수도 없는 유령 방이 된다. 값이 있되 빈
        // 방은 목록에 남고 "(대화 내용 없음)"으로 그려진다.
        await widget.historyDoc
            .update(<String, dynamic>{'last_message': preview});
      }
      if (!mounted) return;
      setState(() {
        _editingDocId = null;
        _editController.clear();
      });
      if (deleting) _showRoomEntryToast('대사를 지웠습니다.');
    } catch (e) {
      debugPrint('[HISTORY-EDIT] save $e');
      _showRoomEntryToast('저장하지 못했습니다. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _isSavingEdit = false);
    }
  }

  Widget _buildInlineEditor(DocumentSnapshot doc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _editController,
          autofocus: true,
          // 긴 대사도 잘리지 않게 줄 수를 열어 둔다.
          maxLines: null,
          minLines: 1,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          style: TextStyle(
              color: Colors.white, fontSize: 16 * _fontScale, height: 1.4),
          cursorColor: Colors.amber,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: _surfaceCopy['deleteLineHint'],
            hintStyle:
                TextStyle(color: Colors.white30, fontSize: 13 * _fontScale),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: _isSavingEdit ? null : _cancelEditMessage,
              child: Text(_surfaceCopy['cancel'],
                  style: TextStyle(color: Colors.white54, fontSize: 13)),
            ),
            TextButton(
              onPressed: _isSavingEdit ? null : () => _saveEditedMessage(doc),
              child: _isSavingEdit
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.amber))
                  : Text(_surfaceCopy['save'],
                      style: TextStyle(
                          color: Colors.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════
  // ✅ [FINALIZE] 대화 끝에 한 번만 있는 자리
  //
  //   여기를 누르면 원문이 잠기고, 그때부터 학습 자료가 만들어진다.
  //   **되돌리는 문은 만들지 않는다** — 마음에 안 들면 방을 지우고 새로
  //   시작한다. 옛 방(`history_state` 없음)에는 이 자리가 아예 없다.
  // ══════════════════════════════════════════════════
  Widget _buildFinalizeSection({required bool hasLines}) {
    if (!historyStateIsExplicit(_cachedRoomData)) {
      return const SizedBox.shrink();
    }
    final bool draft = _historyIsDraft;
    // 🚫 공부할 줄이 하나도 없는 대화는 확정할 것이 없다([hasLines]).
    //   확정해 버리면 빈 대화가 잠긴 채 남아, 지우는 것 말고는 할 수 있는
    //   일이 없어진다. 값은 화면이 **지금 그리는** 줄에서 오고 캐시를 보지
    //   않는다 — `_cachedDocs`는 프레임 뒤에 채워져 한 박자 늦는다.
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (draft && hasLines && !_isFinalizing)
                  ? _confirmFinalizeHistory
                  : null,
              icon: _isFinalizing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFF121212)))
                  : Icon(draft ? Icons.check_rounded : Icons.check_circle,
                      size: 18),
              label: Text(_uiCopy[draft ? 'finalizeEdits' : 'finalized'],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                // 앱의 기본 강조 버튼과 같은 옷을 입는다(튜터링 팝업·스토어).
                backgroundColor: Colors.amber,
                foregroundColor: const Color(0xFF121212),
                disabledBackgroundColor: Colors.white10,
                disabledForegroundColor: Colors.white38,
                elevation: 0,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (draft)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                  hasLines
                      ? _uiCopy['cannotEditAfter']
                      : _uiCopy['noLinesToFinalize'],
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  /// 되돌릴 수 없는 동작이라 한 번 묻는다. 방 삭제와 같은 모양의 창을 쓴다.
  Future<void> _confirmFinalizeHistory() async {
    if (!canFinalizeHistory(_cachedRoomData)) return;
    _resumeHistoryFromUserAction();
    final bool ok = await _askFinalize(
      title: _uiCopy['finalizeTitle'],
      body: _uiCopy['finalizeBody'],
    );
    if (!ok) return;
    await _finalizeHistory();
  }

  /// Practice를 눌렀는데 아직 검수 중인 방이었다.
  ///
  /// **막기만 하지 않는다.** 확정은 Practice로 가는 길목이라, 아래로 내려가
  /// 버튼을 찾는 대신 이 자리에서 묻고 그대로 이어 간다. 다만 되돌릴 수
  /// 없다는 말은 확정 버튼이 하는 말 그대로다([_askFinalize]).
  ///
  /// 확정까지 마쳤으면 true다 — 부르는 쪽은 연습을 계속 연다. 취소했거나
  /// 확정할 대사가 없으면 false이고, 방은 검수 중 그대로 남는다.
  Future<bool> _confirmFinalizeForPractice() async {
    if (!canFinalizeHistory(_cachedRoomData)) return false;
    _resumeHistoryFromUserAction();
    // 🚫 남은 대사가 없는 방은 확정할 것이 없다 — 확정 버튼과 같은 규칙이다
    //   (`_buildFinalizeSection`의 `hasLines`). 여기서만 예외를 두면 빈 방이
    //   잠긴 채 남아, 지우는 것 말고는 할 수 있는 일이 없어진다.
    var docs = _cachedDocs;
    if (docs.isEmpty) {
      final snap = await widget.historyDoc
          .collection('messages')
          .orderBy('created_at', descending: false)
          .get();
      if (!mounted) return false;
      docs = _visibleMessages(snap.docs);
      _cachedDocs = docs;
    }
    if (docs.isEmpty) {
      _showRoomEntryToast(_uiCopy['noLinesToFinalize']);
      return false;
    }
    final bool ok = await _askFinalize(
      title: _uiCopy['practiceTitle'],
      body: _uiCopy['practiceBody'],
      cancelLabel: _uiCopy['editLines'],
    );
    if (!ok) return false;
    await _finalizeHistory();
    // 확정이 실패하면(쓰기 오류) 방은 검수 중 그대로다. 방 문서가 진실이고,
    // "눌렀다"는 사실은 진실이 아니다.
    return historyIsUserFinalized(_cachedRoomData);
  }

  /// 확정을 묻는 창. 확정 버튼과 Practice 두 자리가 이 창 하나를 쓴다 —
  /// 되돌릴 수 없다는 말이 자리마다 달라지면 안 된다.
  Future<bool> _askFinalize({
    required String title,
    required String body,
    String? cancelLabel,
  }) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFF1C1C1E),
        title: Text(title,
            style: const TextStyle(color: Colors.white, fontSize: 17)),
        content: Text(body,
            style: const TextStyle(color: Colors.white70, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel ?? _uiCopy['cancel'],
                style: const TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_uiCopy['finalConfirm'],
                style: const TextStyle(
                    color: Colors.amber, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  /// 확정은 **1회성이다.**
  ///
  /// ⚠️ 확정 뒤 생성이 실패해도 **DRAFT로 되돌리지 않는다.** 원문은 이미
  ///   확정된 것이고, 못 만든 것은 다음에 다시 만들면 된다. 되돌리면 그
  ///   사이 만들어진 자료가 어느 원문에서 나온 것인지 알 수 없게 된다.
  Future<void> _finalizeHistory() async {
    if (_isFinalizing) return;
    // 두 번 눌러도 한 번만 처리된다 — 창을 두 번 띄운 경우까지 여기서 막힌다.
    if (!canFinalizeHistory(_cachedRoomData)) return;
    setState(() => _isFinalizing = true);
    try {
      // 버튼을 누른 순간 마지막 복원이 돌고 있어도 먼저 끝낸다. 이후부터는
      // Final Canonical Origin이 잠겨 더는 AI가 원문을 바꿀 수 없다.
      await OriginRestorationRunner.instance
          .awaitIfRunning(widget.historyDoc.id);
      final refreshed = await widget.historyDoc.get();
      final freshData = refreshed.data();
      if (freshData is Map<String, dynamic>) {
        _cacheRoomData(freshData);
      }
      await widget.historyDoc.update(
          historyFinalizePatch(finalizedAt: FieldValue.serverTimestamp()));
      final next = Map<String, dynamic>.from(
          _cachedRoomData ?? const <String, dynamic>{});
      next[kHistoryStateField] = kHistoryStateFinalized;
      _cachedRoomData = next;
      if (!mounted) return;
      setState(() {
        _editingDocId = null;
        _editController.clear();
      });
      debugPrint('[HISTORY-FINALIZE] room=${widget.historyDoc.id} '
          'msgs=${_cachedDocs.length}');
      // 💰 [DRAFT-BILLING] 확정한 순간부터 차감한다.
      if (_billingHeldForDraft) {
        _billingHeldForDraft = false;
        debugPrint('[DRAFT-BILLING] start room=$_historyId');
        startBillingRoom(rate: billingRateFor(VoiceTierSession.active));
      }
      // 여기서부터 생성이 열린다. 확정한 원문 하나만이 재료다.
      _scheduleMissingTargetGeneration(_cachedDocs);
      _showRoomEntryToast(_uiCopy['finalized']);
    } catch (e) {
      debugPrint('[HISTORY-FINALIZE] $e');
      _showRoomEntryToast(_uiCopy['finalizeFailed']);
    } finally {
      if (mounted) setState(() => _isFinalizing = false);
    }
  }

  /// 💡 [NATIVE-EXPR] 줄마다 이번에 보여 준 표현. 누를 때마다 다른 것이
  ///   나오도록 다음 요청에 "이건 빼라"로 실어 보낸다. 화면을 나가면 잊는다.
  final Map<String, List<String>> _nativeExprShown = <String, List<String>>{};

  void _showNativeExpression(
      DocumentSnapshot doc, String translated, String original) {
    if (!_guardFinalizedStudyFeature()) return;
    if (!_guardPaidStudy()) return;
    _resumeHistoryFromUserAction();
    final shown = _nativeExprShown.putIfAbsent(doc.id, () => <String>[]);
    final future = fetchNativeExpression(
      apiKey: _apiKey,
      line: translated.trim().isEmpty ? original : translated,
      targetLang: _sessionTargetLangName(),
      // 설명(뜻·쓰임)은 대화 언어가 아니라 폰 시스템 언어로 쓴다.
      explainLang: systemUiLanguageName(),
      avoid: List<String>.of(shown),
    ).then((expr) {
      if (expr != null) shown.add(expr.expression);
      return expr;
    });
    showNativeExpressionPopup(
      context: context,
      future: future,
      onKeep: (expr) => _saveExpressionToKeepers(doc.id, expr),
    );
  }

  /// 표현 → Keepers. 배울 언어(표현) 밑에 대화 언어(뜻)가 오도록 기존
  /// 대사 저장과 같은 칸에 넣는다. 중복은 표현 글자로 본다 — 같은 줄에서
  /// 나온 다른 표현은 따로 쌓여야 하기 때문이다.
  Future<void> _saveExpressionToKeepers(
      String messageDocId, NativeExpression expr) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final keepersRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('keepers');
    void toast(String key, Color color) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_surfaceCopy[key],
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: color,
        duration: const Duration(seconds: 1),
      ));
    }

    try {
      final existing = await keepersRef
          .where('translated_text', isEqualTo: expr.expression)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        toast('keeperExists', const Color(0xFF6B7280));
        return;
      }
      await keepersRef.add({
        'translated_text': expr.expression,
        'original_text': expr.meaning,
        'usage_note': expr.usage,
        'kind': 'native_expression',
        'speaker_role': 'EXPRESSION',
        // 대사 저장의 중복 판정(source_message_id == 줄 id)에 걸리지 않게
        // 꼬리를 붙인다. 이 표현을 저장해도 그 대사는 따로 저장할 수 있다.
        'source_message_id': '$messageDocId#expr',
        'source_room_id': widget.historyDoc.id,
        'source_room_name': roomName,
        'native_lang': _sessionNativeLangName(),
        'target_lang': _sessionTargetLangName(),
        'created_at': FieldValue.serverTimestamp(),
        'pinned_at': null,
        'is_deleted': false,
      });
      toast('keeperSaved', const Color(0xFFD97706));
    } catch (e) {
      debugPrint('[NATIVE-EXPR] keep failed: $e');
      toast('saveFailed', Colors.redAccent);
    }
  }

  // 📦 [Keepers: 대사 → Keepers 복사 저장 + 중복 방지]
  Future<void> _saveToKeepers({
    required String messageDocId,
    required String translatedText,
    required String originalText,
    required String speakerRole,
  }) async {
    if (translatedText.trim().isEmpty) return;
    final userRef = FirebaseAuth.instance.currentUser;
    if (userRef == null) return;
    final keepersRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userRef.uid)
        .collection('keepers');

    try {
      // ── 중복 체크: source_message_id 기준 ──
      final existing = await keepersRef
          .where('source_message_id', isEqualTo: messageDocId)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_surfaceCopy['keeperExists'],
                style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Color(0xFF6B7280),
            duration: Duration(seconds: 1),
          ));
        }
        return;
      }

      // ── 새 Keeper 문서 생성 ──
      await keepersRef.add({
        'translated_text': translatedText,
        'original_text': originalText,
        'speaker_role': speakerRole,
        'source_message_id': messageDocId,
        'source_room_id': widget.historyDoc.id,
        'source_room_name': roomName,
        'native_lang': _sessionNativeLangName(),
        'target_lang': _sessionTargetLangName(),
        'created_at': FieldValue.serverTimestamp(),
        'pinned_at': null,
        'is_deleted': false,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_surfaceCopy['keeperSaved'],
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Color(0xFFD97706),
          duration: Duration(seconds: 1),
        ));
      }
    } catch (e) {
      debugPrint('[saveToKeepers] $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_surfaceCopy['saveFailed'],
              style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 1),
        ));
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // 📦 [Box 22-B: 학습 경로 고르는 자리 — History Study의 첫 화면]
  //
  //   PRACTICE | ESSAY 둘을 나란히 둔다.
  //
  //   ESSAY는 예전 CLEAR & EASY(`my_speech`) 그 글이다. NATURAL & SHARP는
  //   뺐다 — 글 한 벌을 더 만드는 값만 들었다(실장님 지시, 2026-10-15).
  //   만들어 둔 글은 카드에 미리 보인다.
  //   **어느 하나가 다른 하나의 관문이 아니다.** Practice는 몇 번이고 다시
  //   들어오는 자리고, ESSAY는 대화 전체를 한 벌의 발화로 다루는 자리다.
  // ══════════════════════════════════════════════════════════════════
  Widget _buildStudySelectScreen() {
    final bool busy = _isBuildingMySpeech || _isBuildingNativeEnglish;
    // 🎫 잠겨 있어도 카드를 감추지 않는다. 무엇이 있는지 보이고, 왜 지금은
    //   못 쓰는지 적힌다. 탭은 살려 둔다 — 눌러야 이유가 나온다.
    final StudyAccess access = _studyAccess;
    final bool locked = !access.canUsePaidStudy;
    // 대화가 남지 않는 방이면 전체 발화 학습 자체가 성립하지 않는다. 눌러 보고
    // 실패를 읽게 하지 말고 아예 띄우지 않는다.
    final bool speechReady = _supportsSpeechPractice(_cachedRoomMode);
    // 📐 시스템 글자 크기를 크게 써 둔 기기에서 짧은 라벨이 어절 중간에서
    //    끊기지 않게, 이 선택 화면에서만 배율에 천장을 씌운다.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: _exitShadowing,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
                const Spacer(),
                _buildStudyRoomPill(),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_surfaceCopy['chooseStudy'],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildStudyPathCard(
                      title: "PRACTICE",
                      subtitle: locked
                          ? _surfaceCopy['rolePractice']
                          : "${_uiCopy['practiceHint']}\n${_surfaceCopy['rolePractice']}",
                      icon: Icons.swap_horiz_rounded,
                      color: const Color(0xFF4ADE80),
                      locked: locked,
                      emptyHint: locked ? access.gateLabel : '',
                      onTap: busy ? null : _openPracticeStudy,
                    ),
                    if (speechReady) ...[
                      const SizedBox(height: 12),
                      _buildStudyPathCard(
                        title: "MY STORY",
                        icon: Icons.record_voice_over_rounded,
                        color: const Color(0xFF38BDF8),
                        // 📖 만들어 둔 글이 있으면 누르기 전에 읽어 볼 수 있다.
                        preview: _mySpeech,
                        previewScrollable: true,
                        blinkChevron: true,
                        emptyHint: locked
                            ? access.gateLabel
                            : _surfaceCopy['tapToCreate'],
                        error: _mySpeechError,
                        locked: locked,
                        isLoading: _isBuildingMySpeech,
                        onTap:
                            busy ? null : () => unawaited(_openMySpeechStudy()),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: _exitShadowing,
              child: Text(_surfaceCopy['exit'],
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  /// 학습 경로 카드 한 장.
  ///
  /// [preview]가 있으면 그 글을 세 줄까지 보여 준다 — 무엇을 연습하게 되는지
  /// 누르기 전에 보이는 편이 낫다. 없으면 [emptyHint], 실패했으면 [error]다.
  /// 셋은 서로 배타적이라 카드가 거짓말을 하지 않는다.
  Widget _buildStudyPathCard({
    required String title,
    String subtitle = '',
    String titleTop = '',
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
    String preview = '',
    bool previewScrollable = false,
    bool blinkChevron = false,
    String emptyHint = '',
    String? error,
    bool isLoading = false,
    bool locked = false,
  }) {
    // 잠긴 카드는 미리보기를 지운다 — 만들어 둔 문장이 있으면 쓸 수 있는
    // 것처럼 보인다. 자리에는 [emptyHint]로 들어온 이유가 대신 앉는다.
    final String body = locked ? '' : preview.trim();
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: (onTap == null && !isLoading) || locked ? 0.45 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: color.withValues(alpha: 0.65), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    // 🏷️ 두 줄 제목. 윗줄은 **어떤 화자를 기준으로 만든
                    //    영어인가**를 밝히는 긴 줄이라 작게 깔고, 아랫줄이
                    //    유저가 즉시 알아보는 핵심 라벨이라 강조 크기를
                    //    그대로 지킨다(실장님 지시).
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (titleTop.isNotEmpty) ...[
                          Text(titleTop,
                              style: TextStyle(
                                  color: color.withValues(alpha: 0.75),
                                  fontSize: 11,
                                  height: 1.25,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                        ],
                        Text(title,
                            style: TextStyle(
                                color: color,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6)),
                      ],
                    ),
                  ),
                  if (isLoading)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: color, strokeWidth: 2.2),
                    )
                  else if (blinkChevron && body.isNotEmpty)
                    _BlinkingChevron(color: color)
                  else
                    Icon(Icons.chevron_right_rounded,
                        color: color.withValues(alpha: 0.6), size: 20),
                ],
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(subtitle,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 14, height: 1.4)),
              ],
              if (isLoading) ...[
                const SizedBox(height: 10),
                Text(_surfaceCopy['creating'],
                    style: TextStyle(color: Colors.white54, fontSize: 13)),
              ] else if (body.isNotEmpty && previewScrollable) ...[
                const SizedBox(height: 10),
                // 📖 글 전체를 카드 안에서 굴려 본다. 카드가 화면을 다 먹지
                //    않도록 높이에 천장을 둔다. 0.45는 PRACTICE 카드와 합치면
                //    화면보다 커서 글 끝과 ▶ 시작이 바깥 스크롤 밑에 가려졌다
                //    (2026-11-09 실기기: 마지막 문장이 잘린 것처럼 보임).
                ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.32),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(
                        body,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 14 * _fontScale,
                            height: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // 다 읽고 누르면 연습으로 간다는 표시.
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('▶ ${_surfaceCopy['start']}',
                      style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                ),
              ] else if (body.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14 * _fontScale,
                      height: 1.5),
                ),
              ] else if (error != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.refresh_rounded, color: color, size: 15),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text('$error — ${_surfaceCopy['tapToRetry']}',
                          style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              height: 1.4)),
                    ),
                  ],
                ),
              ] else if (emptyHint.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(emptyHint,
                    style: TextStyle(
                        color: color.withValues(alpha: 0.85), fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 📦 [BOX-32: 역할 스왑 - 동적 판정 헬퍼]
  // History Practice는 HOST=사용자, SYSTEM=AI 기준으로 판정한다.
  bool _lineRepresentsAi(Map<String, dynamic> line) =>
      (line['role'] as String) == 'SYSTEM';

  String _practiceVoiceForLine(Map<String, dynamic> line) =>
      _lineRepresentsAi(line)
          ? _historyPracticeAiVoice
          : _historyPracticeUserVoice;

  bool _isAiTurn(Map<String, dynamic> line) {
    final role = line['role'] as String;
    return _swapRoles ? role == 'HOST' : role == 'SYSTEM';
  }

  // 📦 [BOX-33: 유저 재녹음 핸들러]
  void _onTutorUserIconTap() {
    if (_tutorAwaitingStart || _practiceMicStarting || _practiceRetrying ||
        !_isAutoRecording || currentIndex >= _tutorLines.length) return;
    final line = _tutorLines[currentIndex];
    if (_isAiTurn(line)) {
      return;
    }
    try {
      _stopAutoVADRecording();
    } catch (_) {}
    if (mounted) setState(() => _tutorUserRecording = false);
    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      if (currentIndex >= _tutorLines.length) return;
      _startAutoVADRecording();
    });
  }

  // 📦 [BOX-34: 완료 후 전체 통합 재생]
  Future<Uint8List?> _boostedPracticeRecording(String path) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await const MethodChannel('stealthvox/practice_replay')
          .invokeMethod<Uint8List>('boostRecording', {'path': path})
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return null; // The original recording is always playable as fallback.
    }
  }

  Future<void> _startTurnPracticeFullback() async {
    if (_tutorPlayingFullback) {
      audioPlayer.stop().ignore();
      _cancelPracticeAudio();
      if (mounted) setState(() => _tutorPlayingFullback = false);
      return;
    }
    if (!mounted || _phase != ShadowingPhase.turnPractice) return;
    final cancelled = Completer<void>();
    _practiceFullbackCancellation = cancelled;
    bool current() =>
        mounted &&
        _phase == ShadowingPhase.turnPractice &&
        identical(_practiceFullbackCancellation, cancelled);
    setState(() => _tutorPlayingFullback = true);
    try {
      for (int i = 0; i < _tutorLines.length; i++) {
        if (!current()) break;
        final line = _tutorLines[i];
        final bool isAutomatedTurn = _isAiTurn(line);
        final text = (line['text'] as String).trim();
        if (text.isEmpty) continue;
        if (isAutomatedTurn) {
          final voice = _practiceVoiceForLine(line);
          final original = line['played_original_voice'] == true
              ? await _practiceOriginalVoice(line)
              : null;
          if (!current()) {
            unawaited(releaseDuoOriginalVoiceFile(original));
            break;
          }
          final useOriginal = original != null && _canPlayOriginalLine(line);
          if (!useOriginal && line['played_original_voice'] == true) {
            setState(() => line['played_original_voice'] = false);
          }
          Uint8List? audio = line['ai_audio_bytes'] as Uint8List?;
          if (!useOriginal && audio == null) {
            audio = await _getOrFetchPracticeTTS(text, voice, gemini: true);
            if (audio != null) line['ai_audio_bytes'] = audio;
          }
          if (!current()) {
            unawaited(releaseDuoOriginalVoiceFile(original));
            break;
          }
          if (useOriginal || audio != null) {
            final completer = Completer<void>();
            final player = AudioPlayer();
            _tutorAudioPlayer = player;
            StreamSubscription? sub;
            sub = player.onPlayerComplete.listen((_) {
              if (!completer.isCompleted) completer.complete();
              sub?.cancel();
            });
            try {
              await player.setSource(
                useOriginal ? DeviceFileSource(original.path) : BytesSource(audio!),
              );
              if (!current()) break;
              await player.resume();
              await Future.any<void>([completer.future, cancelled.future])
                  .timeout(const Duration(seconds: 30), onTimeout: () {});
            } finally {
              sub?.cancel();
              await player.dispose();
              unawaited(releaseDuoOriginalVoiceFile(original));
              if (identical(_tutorAudioPlayer, player)) _tutorAudioPlayer = null;
            }
          } else {
            unawaited(releaseDuoOriginalVoiceFile(original));
          }
        } else {
          // 🆕 [BOX-34-FIX] 공유 audioPlayer 대신 별도 플레이어 사용
          // (공유 플레이어는 onPlayerComplete에 영구 리스너가 있어 _onAudioComplete 호출 충돌)
          final recordPath = line['user_record_path'] as String?;
          if (recordPath != null && recordPath.isNotEmpty) {
            if (!current()) break;
            final boosted = await _boostedPracticeRecording(recordPath);
            if (!current()) break;
            final completer = Completer<void>();
            final userPlayer = AudioPlayer();
            _tutorAudioPlayer = userPlayer;
            StreamSubscription? sub;
            sub = userPlayer.onPlayerComplete.listen((_) {
              if (!completer.isCompleted) completer.complete();
              sub?.cancel();
            });
            try {
              try {
                await userPlayer.setSource(boosted == null
                    ? DeviceFileSource(recordPath)
                    : BytesSource(boosted));
                if (!current()) break;
                await userPlayer.resume();
              } catch (_) {
                if (boosted == null || !current()) rethrow;
                await userPlayer.setSource(DeviceFileSource(recordPath));
                if (!current()) break;
                await userPlayer.resume();
              }
              await Future.any<void>([completer.future, cancelled.future])
                  .timeout(const Duration(seconds: 30), onTimeout: () {});
            } finally {
              sub?.cancel();
              await userPlayer.dispose();
              if (identical(_tutorAudioPlayer, userPlayer)) _tutorAudioPlayer = null;
            }
          }
        }
        if (!current()) break;
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (e) {
      debugPrint("[startTurnPracticeFullback] $e");
    } finally {
      if (identical(_practiceFullbackCancellation, cancelled)) {
        _practiceFullbackCancellation = null;
        if (mounted) setState(() => _tutorPlayingFullback = false);
      }
    }
  }

  // 📦 [Box 22-E: 양방향 턴제 연습 화면]
  Widget _buildPracticeLineText(
      Map<String, dynamic> line, bool isCurrent, bool lineIsAi) {
    final original =
        line['played_original_voice'] == true && _canPlayOriginalLine(line);
    final text =
        (original ? line['original_voice_caption'] : line['text']) as String;
    final base = TextStyle(
      color: isCurrent ? Colors.white : Colors.white60,
      fontSize: 14 * _fontScale,
      height: 1.5,
      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
    );
    // 📖 배울글 아래에 대화 언어 원문을 함께 둔다. 위는 따라 말할 글,
    //   아래는 그때 실제로 오간 말 — 둘이 붙어 있어야 "내 생각이 저 문장이
    //   됐다"가 보인다. 배울글이 없는 줄은 `native`가 비어 있어 예전과 같다.
    final native = (line['native'] ?? '').toString().trim();
    final showVoice = _preferOriginalVoice &&
        _isAiTurn(line) &&
        line.containsKey('played_original_voice');
    if ((native.isEmpty || native == text) && !showVoice) {
      return Text(text,
          textAlign: lineIsAi ? TextAlign.left : TextAlign.right, style: base);
    }
    return Column(
      crossAxisAlignment:
          lineIsAi ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text,
            textAlign: lineIsAi ? TextAlign.left : TextAlign.right,
            style: base),
        if (native.isNotEmpty && native != text) ...[
          const SizedBox(height: 4),
          Text(
            native,
            textAlign: lineIsAi ? TextAlign.left : TextAlign.right,
            style: TextStyle(
              color: isCurrent ? Colors.white54 : Colors.white38,
              fontSize: 12 * _fontScale,
              height: 1.45,
            ),
          ),
        ],
        if (showVoice)
          Text(
            _practiceVoiceLabel(original),
            style: TextStyle(color: Colors.white54, fontSize: 11 * _fontScale),
          ),
      ],
    );
  }

  String _practiceVoiceLabel(bool original) {
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    if (original) return ko ? '실제 상대 목소리' : 'Original voice';
    return ko ? 'AI 목소리' : 'AI voice';
  }

  Widget _buildTurnPracticeScreen() {
    final bool isAwaiting = _tutorAwaitingStart;
    final bool isComplete = currentIndex >= _tutorLines.length;

    final bool personChosen = !isAwaiting && !_swapRoles;
    final bool aiChosen = !isAwaiting && _swapRoles;
    return Stack(
      children: [
        Column(
          children: [
            // 📦 [BOX-31] 헤더 인디케이터
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    tooltip: _surfaceCopy['chooseStudyAgain'],
                    onPressed: _backToStudySelect,
                  ),
                  if (_roleDiagnosticsEnabled)
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white70),
                      tooltip: Localizations.localeOf(context).languageCode == 'ko'
                          ? '진단 로그 복사' : 'Copy diagnostics',
                      onPressed: _copyRoleDiag,
                    ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 좌측: 인물 아이콘 — 역할 선택(대기) 또는 재녹음.
                        // 🔁 두 아이콘은 "내가 맡은 역할"을 표시한다(실장님 지시,
                        //   2026-11-03). 지금 누가 말하는지가 아니라, 고른
                        //   아이콘이 대화 끝까지 켜져 있다.
                        AnimatedBuilder(
                          animation: _blinkController,
                          builder: (context, child) => Opacity(
                            opacity: isAwaiting ? _blinkOpacity.value : 1.0,
                            child: child,
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: isAwaiting
                                ? _startWithPartnerVoice
                                : (personChosen ? _onTutorUserIconTap : null),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: personChosen
                                    ? Colors.greenAccent.withValues(alpha: 0.15)
                                    : isAwaiting
                                        ? Colors.greenAccent
                                            .withValues(alpha: 0.08)
                                        : Colors.white.withValues(alpha: 0.04),
                                border: Border.all(
                                  color: personChosen
                                      ? Colors.greenAccent
                                      : isAwaiting
                                          ? Colors.greenAccent
                                              .withValues(alpha: 0.65)
                                          : Colors.white24,
                                  width: personChosen ? 2 : 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.person_rounded,
                                size: 18,
                                color: personChosen
                                    ? Colors.greenAccent
                                    : isAwaiting
                                        ? Colors.greenAccent
                                            .withValues(alpha: 0.85)
                                        : Colors.white38,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 📏 글꼴을 크게 써 둔 기기에서도 한 줄로 보이게
                        //   자리에 맞춰 줄인다. 양옆은 인물 아이콘이 잡고 있어
                        //   남는 폭이 좁다.
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isComplete ? "Practice 완료!" : "Practice",
                                maxLines: 1,
                                style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 우측: AI 아이콘 — 역할 선택(대기)
                        AnimatedBuilder(
                          animation: _blinkController,
                          builder: (context, child) => Opacity(
                            opacity: isAwaiting ? _blinkOpacity.value : 1.0,
                            child: child,
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: isAwaiting
                                ? () {
                                    if (!_partnerVoicePromptInProgress) {
                                      _confirmStart(swap: true);
                                    }
                                  }
                                : (aiChosen ? _onTutorUserIconTap : null),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: aiChosen
                                    ? Colors.blue.withValues(alpha: 0.15)
                                    : isAwaiting
                                        ? Colors.blue.withValues(alpha: 0.08)
                                        : Colors.white.withValues(alpha: 0.04),
                                border: Border.all(
                                  color: aiChosen
                                      ? Colors.blue
                                      : isAwaiting
                                          ? Colors.blue.withValues(alpha: 0.65)
                                          : Colors.white24,
                                  width: aiChosen ? 2 : 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.smart_toy_rounded,
                                size: 18,
                                color: aiChosen
                                    ? Colors.blue
                                    : isAwaiting
                                        ? Colors.blue.withValues(alpha: 0.85)
                                        : Colors.white38,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 빌링 상태 인디케이터
                  ValueListenableBuilder<int>(
                    valueListenable: BillingTicker.instance.billingState,
                    builder: (_, s, __) => GestureDetector(
                      onTap: s == 0 ? resetBillingIdle : null,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4, right: 6),
                        child: CustomPaint(
                          size: const Size(16, 16),
                          painter: BillingDotPainter(s),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 진행 바
            LinearProgressIndicator(
              value: _tutorLines.isEmpty
                  ? 0
                  : (currentIndex / _tutorLines.length).clamp(0.0, 1.0),
              backgroundColor: Colors.white12,
              color: Colors.amber,
              minHeight: 3,
            ),

            // 대화 목록
            Expanded(
              child: ListView.builder(
                controller: _practiceScrollController,
                padding: const EdgeInsets.all(14),
                itemCount: _tutorLines.length + 1,
                itemBuilder: (context, i) {
                  if (i == _tutorLines.length) {
                    return Container(
                      height: 120,
                      decoration:
                          const BoxDecoration(color: Colors.transparent),
                    );
                  }
                  final key =
                      _practiceItemKeys.putIfAbsent(i, () => GlobalKey());
                  final line = _tutorLines[i];
                  // 🔁 [BOX-32] 역할을 바꿔도 화면은 그대로다(실장님 지시,
                  //   2026-11-02). 위치·아이콘은 원래 말한 사람(`onLeft`)을
                  //   따르고, 바뀌는 것은 누가 읽느냐(`lineIsAi`) — 녹음 중 /
                  //   AI 재생 중 표시와 테두리 색뿐이다. 예전에는 둘을 한 값으로
                  //   써서 AI 아이콘을 누르면 말풍선이 좌우로 넘어갔다.
                  final bool lineIsAi = _isAiTurn(line);
                  final bool onLeft = _lineRepresentsAi(line);
                  final bool isCurrent = i == currentIndex;
                  final bool isPast = i < currentIndex;
                  final Color roleColor =
                      lineIsAi ? Colors.amber : Colors.greenAccent;

                  return Align(
                    alignment:
                        onLeft ? Alignment.centerLeft : Alignment.centerRight,
                    child: AnimatedOpacity(
                      key: key,
                      duration: const Duration(milliseconds: 300),
                      opacity: isPast ? 0.45 : 1.0,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.80,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? roleColor.withValues(alpha: 0.1)
                              : const Color(0xFF1C1C1E),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent ? roleColor : Colors.white12,
                            width: isCurrent ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (onLeft) ...[
                              _buildTurnPracticeSpeakerIcon(
                                  onLeft, isCurrent, roleColor),
                              const SizedBox(width: 10),
                            ],
                            Flexible(
                              child: Column(
                                crossAxisAlignment: onLeft
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.end,
                                children: [
                                  _buildPracticeLineText(
                                      line, isCurrent, onLeft),
                                  // 📐 아래 세 줄 안내(녹음 중 / 다시 읽어
                                  //   주세요 / AI 재생 중)는 Icon + Text를
                                  //   Row에 나란히 둔다. Text를 그냥 두면
                                  //   기기 글자 크기를 키웠을 때 말풍선 폭을
                                  //   넘어 가로로 터졌다(실기기 1.7배에서
                                  //   37px 초과, 2026-08-27). Flexible로
                                  //   감싸 남는 폭에 맞춰 줄바꿈하게 한다.
                                  if (isCurrent &&
                                      !lineIsAi &&
                                      _isAutoRecording) ...[
                                    const SizedBox(height: 6),
                                    Row(children: [
                                      Icon(Icons.graphic_eq,
                                          color: Colors.greenAccent, size: 15),
                                      SizedBox(width: 5),
                                      Flexible(
                                        child: Text(_surfaceCopy['recording'],
                                            style: TextStyle(
                                                color: Colors.greenAccent,
                                                fontSize: 11)),
                                      ),
                                    ]),
                                  ],
                                  if (isCurrent &&
                                      !lineIsAi &&
                                      _showRetryHint) ...[
                                    const SizedBox(height: 6),
                                    Row(children: [
                                      Icon(Icons.mic_off,
                                          color: Colors.orange, size: 15),
                                      SizedBox(width: 5),
                                      Flexible(
                                        child: Text(_surfaceCopy['readToEnd'],
                                            style: TextStyle(
                                                color: Colors.orange,
                                                fontSize: 11)),
                                      ),
                                    ]),
                                  ],
                                  if (isCurrent && lineIsAi && isPlaying) ...[
                                    const SizedBox(height: 6),
                                    Row(children: [
                                      Icon(Icons.volume_up,
                                          color: Colors.amber, size: 15),
                                      SizedBox(width: 5),
                                      Flexible(
                                        child: Text(_surfaceCopy['aiPlaying'],
                                            style: TextStyle(
                                                color: Colors.amber,
                                                fontSize: 11)),
                                      ),
                                    ]),
                                  ],
                                ],
                              ),
                            ),
                            if (!onLeft) ...[
                              const SizedBox(width: 10),
                              _buildTurnPracticeSpeakerIcon(
                                  onLeft, isCurrent, roleColor),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // 완료 후 액션
            if (isComplete)
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, 12, 20, 20 + MediaQuery.of(context).viewPadding.bottom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: Icon(
                              _tutorPlayingFullback
                                  ? Icons.stop_rounded
                                  : Icons.volume_up_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _tutorPlayingFullback
                                  ? _surfaceCopy['stop']
                                  : _surfaceCopy['playAll'],
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.blue.withValues(alpha: 0.15),
                              foregroundColor: Colors.blue,
                              side: const BorderSide(color: Colors.blue),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: _startTurnPracticeFullback,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: Text(_surfaceCopy['startOver'],
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.greenAccent.withValues(alpha: 0.1),
                              foregroundColor: Colors.greenAccent,
                              side: const BorderSide(color: Colors.greenAccent),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () {
                              audioPlayer.stop();
                              _cancelPracticeAudio();
                              for (final l in _tutorLines) {
                                // 🆕 [BOX-34-CLEANUP] 실제 파일도 삭제
                                final rp = l['user_record_path'] as String?;
                                if (rp != null && rp.isNotEmpty) {
                                  File(rp).delete().ignore();
                                }
                                l.remove('user_record_path');
                                l.remove('ai_audio_bytes');
                              }
                              if (mounted) {
                                setState(() {
                                  currentIndex = 0;
                                  _tutorPlayingFullback = false;
                                  _tutorAwaitingStart = true;
                                  _swapRoles = false;
                                  _tutorAiSpeaking = false;
                                  _tutorUserRecording = false;
                                });
                                // 역할을 고르기 전부터 첫 대사가 보여야
                                // 한다. 여기서 안 돌리면 끝 화면을 본 채
                                // 역할을 고르게 된다.
                                if (_practiceScrollController.hasClients) {
                                  _practiceScrollController.jumpTo(0);
                                }
                                WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _showRoleSelectBubble());
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _exitShadowing,
                      child: Text(_surfaceCopy['end'],
                          style:
                              TextStyle(color: Colors.white38, fontSize: 14)),
                    ),
                  ],
                ),
              ),
          ],
        ),
        // 역할 선택 말풍선 오버레이
        if (_showRoleBubble && isAwaiting)
          Positioned(
            top: 68,
            left: 0,
            right: 0,
            child: Center(child: _buildRoleSpeechBubble()),
          ),
      ],
    );
  }

  Widget _buildTurnPracticeSpeakerIcon(
      bool lineIsAi, bool isCurrent, Color roleColor) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrent
            ? roleColor.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.05),
        border: Border.all(
          color: isCurrent ? roleColor : Colors.white24,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Icon(
        lineIsAi ? Icons.smart_toy_rounded : Icons.person_rounded,
        color: isCurrent ? roleColor : Colors.white38,
        size: 17,
      ),
    );
  }

  // 역할 선택 말풍선 위젯
  Widget _buildRoleSpeechBubble() {
    return const SizedBox.shrink();
  }

  // 📦 [Box 23: UI - 하단 Practice 컨트롤 (enum 비교)]
  // ====================================================================
  // 📦 [Box 22-F: 의미단위 청크 연습 화면 - 새로운 Practice 메인 UI]
  // ====================================================================

  // 청크 탭 핸들러: 진행 중 다른 청크 탭 → 즉시 거기서 재시작
  void _onChunkTapped(int idx) {
    if (_isListening) _stopDeepgramListening();
    audioPlayer.stop();
    if (mounted) {
      setState(() {
        _currentChunkIdx = idx;
        _isPlayingFullUser = false;
        _isPlayingFullAI = false;
        _aiChunkPlaying = false;
        _aiChunkLoading = false;
      });
    }
    _playChunkAI(idx);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollCurrentChunkToCenter();
    });
  }

  void _onNativeEnglishUnitTapped(int idx) {
    if (_isListening) _stopDeepgramListening();
    audioPlayer.stop();
    if (mounted) {
      setState(() {
        _nativeEnglishUnitIdx = idx;
        _nativeEnglishUnitAIPlaying = false;
      });
    }
    _playNativeEnglishUnit(idx);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollCurrentNativeEnglishUnitToCenter();
    });
  }

  // 🆕 [BOX-34-SCROLL] Practice 화면에서 현재 인덱스 아이템을 스크롤
  void _scrollPracticeToIndex(int idx) {
    final key = _practiceItemKeys[idx];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.4,
      );
    }
  }

  // 🆕 [BOX-34-CLEANUP] Practice 세션 임시 녹음 파일 삭제
  Future<void> _deleteUserRecordings() async {
    for (final l in _tutorLines) {
      final path = l['user_record_path'] as String?;
      if (path != null && path.isNotEmpty) {
        try {
          await File(path).delete();
        } catch (_) {}
      }
    }
  }

  // 현재 청크가 화면 중앙에 오도록 스크롤 (GlobalKey 기반 → 실제 높이 반영)
  void _scrollCurrentChunkToCenter() {
    if (_currentChunkIdx < 0) return;
    final key = _itemKeys[_currentChunkIdx];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.35,
      );
      return;
    }
    if (!_chunkScrollController.hasClients) return;
    const double estimatedItemHeight = 120.0;
    final double viewportHeight =
        _chunkScrollController.position.viewportDimension;
    final double targetOffset = (_currentChunkIdx * estimatedItemHeight) -
        (viewportHeight / 2 - estimatedItemHeight / 2);
    final double clamped = targetOffset.clamp(
      0.0,
      _chunkScrollController.position.maxScrollExtent,
    );
    _chunkScrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  // Native English 현재 단위가 화면 중앙에 오도록 스크롤
  void _scrollCurrentNativeEnglishUnitToCenter() {
    if (_nativeEnglishUnitIdx < 0) return;
    final key = _nativeEnglishItemKeys[_nativeEnglishUnitIdx];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.35,
      );
      return;
    }
    if (!_chunkScrollController.hasClients) return;
    const double estimatedItemHeight = 90.0;
    final double viewportHeight =
        _chunkScrollController.position.viewportDimension;
    final double targetOffset = (_nativeEnglishUnitIdx * estimatedItemHeight) -
        (viewportHeight / 2 - estimatedItemHeight / 2);
    final double clamped = targetOffset.clamp(
      0.0,
      _chunkScrollController.position.maxScrollExtent,
    );
    _chunkScrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  // 의미단위 AI TTS 재생
  // 🔧 [v3.7] TtsCache 우선 조회 → MISS 시 API 호출 후 캐시 저장
  Future<void> _playNativeEnglishUnit(int idx) async {
    _resumeHistoryFromUserAction();
    if (!mounted || idx >= _nativeEnglishUnits.length) return;
    if (mounted) setState(() => _nativeEnglishUnitAIPlaying = true);
    final text = _nativeEnglishUnits[idx];
    final cacheVoice = _practiceCacheVoice(_historyPracticeAiVoice);
    Uint8List? audio = await TtsCache.get(text, cacheVoice);
    if (audio != null) {
    } else {
      audio = await _getOrFetchPracticeTTS(text, _historyPracticeAiVoice);
      if (audio != null) {
        TtsCache.put(text, cacheVoice, audio);
      }
    }
    if (!mounted) return;
    if (audio != null) {
      await audioPlayer.play(BytesSource(audio));
    } else {
      if (mounted) setState(() => _nativeEnglishUnitAIPlaying = false);
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // 🎤 [P3-SPEAK] Speaking Practice
  //
  //   고른 한 벌(MY ENGLISH 또는 NATIVE ENGLISH)을 **실제로 입에 붙이는**
  //   자리다. 두 벌 모두 같은 흐름을 그대로 쓴다.
  //
  //     Stage 1 Breath Echoing — 호흡 하나씩 듣고 혼자 따라 말하기
  //     Stage 2 Full Echo      — 전체를 듣고, 끝난 뒤 혼자 전체 말하기
  //     Stage 3 Full Shadow    — 호흡 사이만 벌린 AI와 **동시에** 말하기
  //     Stage 4 Compare        — AI / ECHO / SHADOW 각각 다시 듣기
  //
  //   ⚠️ **TTS는 문장당 딱 한 번이다.** 네 단계가 전부 그 PCM 하나에서 나온다.
  //   Shadow를 열 번 반복해도 API 호출은 늘지 않는다.
  // ══════════════════════════════════════════════════════════════════

  /// 훈련이 대상으로 삼는 문장. CLEAR & EASY(`my_speech`)와
  /// NATURAL & SHARP(`native_english`) 두 벌을 각각 같은 Speaking
  /// Practice 흐름으로 연다.
  ///
  /// ⚠️ **없으면 빈 문자열이다.** Start가 그 경우를 막는다.
  String get _p3TargetSentence => _speechFor(_selectedVariant).trim();

  String _speechFor(SentenceVariant variant) =>
      variant == SentenceVariant.nativeEnglish ? _nativeEnglish : _mySpeech;

  /// 쉐도잉 호흡 사이의 여유. Chirp이 문장부호 뒤 태그 자리에서 직접 쉰다.
  /// **늘 `[pause long]`이다** — 고르는 칸은 없다(실장님 지시, 2026-10-15).
  static const ChirpPause _p3ShadowPause = ChirpPause.long;

  /// 낭독 속도. Gateway가 Chirp의 speaking_rate로 넘긴다.
  /// 쉐도잉은 넷 중에서 고른다. Snap Echoing은 [_snapEchoSpeed].
  /// ⚡ Snap Echoing 속도는 단위 길이와 무관하게 99%로 고정한다.
  double get _snapEchoSpeed => 0.95;
  static const List<double> _kShadowSpeeds = <double>[0.83, 0.87, 0.93, 0.97];

  /// 🚧 P3 전용 timing. **다른 모드의 VAD 값과 무관하다.** 최종값 아님.
  static const int _kP3EchoSilenceMs = 1800;
  static const int _kP3EchoNoSpeechMs = 10000;
  static const int _kP3ShadowTailMs = 700;
  static const Duration _kP3StageGap = Duration(milliseconds: 600);

  /// Start를 누른 뒤 첫 소리까지의 숨. 누르자마자 AI가 튀어나오면 화면을
  /// 볼 새도 준비할 새도 없다. Echoing·Shadowing 둘 다 같은 값을 쓴다.
  static const Duration _kP3StartDelay = Duration(seconds: 1);

  // ── P3 상태 ───────────────────────────────────────────────────────
  P3Stage _p3Stage = P3Stage.idle;
  P3PracticeMode _p3PracticeMode = P3PracticeMode.echoing;

  /// 🗣️ 목소리는 에코잉·쉐도잉이 **따로** 든다(실장님 지시, 2026-10-15).
  final Map<P3PracticeMode, String> _p3Voices = <P3PracticeMode, String>{
    // 에코잉은 남성 목소리가 기본이다(2026-11-23). 이미 정해 둔 대화는 그대로.
    P3PracticeMode.echoing: _kP3MaleVoice,
    P3PracticeMode.shadowing: _kBreathVoice,
  };

  String get _p3Voice => _p3Voices[_p3PracticeMode] ?? _kBreathVoice;
  int _p3Generation = 0;
  Uint8List? _p3FullPcm;
  List<BreathSegment> _p3Segments = const <BreathSegment>[];
  int _p3BreathIndex = 0;
  int _p3BreathTotal = 0;
  double _p3ShadowSpeed = 0.87;

  /// 🔒 [P3-LOCK] 이 대화에서 모드별로 한 번 고른 설정. 있으면 그 모드의
  /// 목소리·속도·반복은 바뀌지 않는다 — 같은 대화는 같은 소리 한 벌로만
  /// 연습한다. 방 문서 `practice_settings`에 남는다.
  final Map<P3PracticeMode, _P3ModeLock> _p3Locks =
      <P3PracticeMode, _P3ModeLock>{};

  bool get _p3SettingsLocked => _p3Locks.containsKey(_p3PracticeMode);

  /// ⚡ [SNAP-ECHO] 한 호흡 의미 단위의 길이. 쉼은 고르지 않는다 — 단위 사이
  /// `[pause short]`는 소리에서 경계를 찾게 하는 표시일 뿐이다.
  SnapUnitSize _p3SnapSize = SnapUnitSize.quick;

  /// ⚡ [SNAP-ECHO] 한 단위를 따라 하기 전에 몇 번 듣는가. 소리는 같으므로
  /// 바꿔도 다시 받지 않는다.
  int _p3EchoRepeat = 1;
  String? _p3EchoPath;
  String? _p3ShadowPath;
  String? _p3Error;
  BreathEchoingEngine? _p3Engine;
  AudioPlayer? _p3Player;
  StreamSubscription<void>? _p3PlayerSub;
  Timer? _p3SilenceTimer;
  bool _p3Recording = false;
  bool _p3UserSpeaking = false;

  /// 🎤 [P3-ONEPAGE] 메뉴는 늘 맨 위에 있고 연습칸이 그 아래로 이어진다.
  ///   화면을 갈아 끼우지 않고 **한 페이지를 오르내린다.**
  final ScrollController _p3PageScrollController = ScrollController();

  /// 연습칸의 시작점. 스크롤이 여기를 화면 위로 올린다.
  final GlobalKey _p3PracticeKey = GlobalKey();

  /// 한 바퀴가 끝나고 메뉴로 되돌아가기까지의 유예. 이 동안 녹음을 눌러
  /// 들어볼 수 있고, 그냥 두면 알아서 위로 올라간다.
  Timer? _p3ReturnTimer;
  static const Duration _kP3ReturnDelay = Duration(seconds: 5);

  /// 자동 읽기 스크롤의 마지막 여백. 버튼 하단을 화면 끝에 딱 붙이면 시스템
  /// 영역과 손가락에 가려지므로, 마지막 대사 몇 줄과 버튼이 함께 보이게 한다.
  static const double _kP3ReadEndClearance = 32.0;

  bool get _p3Busy =>
      _p3Stage == P3Stage.preparing ||
      _p3Stage == P3Stage.breathListen ||
      _p3Stage == P3Stage.breathEcho ||
      _p3Stage == P3Stage.fullEchoListen ||
      _p3Stage == P3Stage.fullEchoRecord ||
      _p3Stage == P3Stage.fullShadowRecord ||
      _p3Recording ||
      _p3Player != null;

  bool _p3Alive(int generation) =>
      mounted &&
      _phase == ShadowingPhase.chunkPractice &&
      generation == _p3Generation;

  void _setP3Stage(P3Stage stage) {
    if (!mounted) return;
    setState(() {
      _p3Stage = stage;
      if (stage != P3Stage.breathEcho) _p3UserSpeaking = false;
    });
  }

  /// 재생·녹음·타이머를 전부 접는다. 화면을 나가는 모든 길이 여기로 온다.
  /// 연습칸을 화면 위로 끌어올린다. 메뉴는 위로 밀려나지만 사라지지 않는다.
  void _scrollP3ToPractice() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _p3PracticeKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// 맨 위 메뉴로 되돌아간다. 연습칸은 아래에 그대로 남는다 — 방금 한 것을
  /// 지우지 않으므로 녹음도 계속 들어볼 수 있다.
  void _scrollP3ToMenu() {
    if (!_p3PageScrollController.hasClients) return;
    _p3PageScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  /// 📜 [P3-READ-SCROLL] 읽는 진행만큼 **페이지를** 민다. 0이면 문장 첫 줄이
  /// 화면 위, 1이면 **문장 끝과 그 아래 버튼까지** 화면 안에 들어온다.
  ///
  /// 끝점을 문장 패널 하단으로 잡으면 패널 바로 밑의 [AI]·[ECHO]·[SHADOW]
  /// 듣기 줄과 Stop이 화면 밖에 남는다. 한 문장짜리 시절에는 패널이 작아
  /// 애초에 다 보였지만, My English는 여러 문장이라 패널이 화면을 채운다.
  /// 그래서 끝점을 **컨트롤 묶음 하단**까지 넓힌다.
  ///
  /// 스크롤 면은 페이지 하나뿐이다. 문장 칸에 자기 스크롤을 주면 그 위에
  /// 얹힌 손가락이 갇혀 아래 버튼까지 못 내려간다.
  ///
  /// 글자와 소리를 잇는 지도는 없다 — 호흡 경계는 PCM에서 나온 값이라 몇 번째
  /// 글자인지 모른다. 그래서 진행률로만 민다. 문장이 한 화면에 다 들어오면
  /// 밀 거리가 없어 아무 일도 하지 않는다.
  void _p3ScrollReadingTo(double progress) {
    if (_p3AutoScrollBlocked) return;
    final c = _p3PageScrollController;
    if (!c.hasClients) return;
    final ctx = _p3SentenceKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    // alignment 0 = 패널 위가 화면 위, 1 = 패널 아래가 화면 아래.
    final double top = viewport.getOffsetToReveal(box, 0.0).offset;
    double bottom = viewport.getOffsetToReveal(box, 1.0).offset;
    // 아래 버튼까지가 끝이다. 둘 중 더 아래를 끝점으로 삼는다.
    final controlsBox =
        _p3ControlsKey.currentContext?.findRenderObject() as RenderBox?;
    if (controlsBox != null && controlsBox.hasSize) {
      final double controlsBottom =
          viewport.getOffsetToReveal(controlsBox, 1.0).offset;
      final double clearedControlsBottom =
          controlsBottom + _kP3ReadEndClearance;
      if (clearedControlsBottom > bottom) bottom = clearedControlsBottom;
    }
    // 본문과 버튼이 통째로 한 화면에 들어오면 `bottom <= top`이라 여기서
    // 멈춘다 — 짧은 문장은 예전처럼 한 번도 움직이지 않는다.
    if (bottom <= top) return;
    final double max = c.position.maxScrollExtent;
    final double target =
        (top + (bottom - top) * progress.clamp(0.0, 1.0)).clamp(0.0, max);
    if ((target - c.offset).abs() < 8) return;
    c.animateTo(
      target,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
    );
  }

  /// 한 바퀴가 끝났다. 바로 튕겨 올리지 않고 [_kP3ReturnDelay]만큼 둔다.
  void _scheduleP3ReturnToMenu() {
    _p3ReturnTimer?.cancel();
    _p3ReturnTimer = Timer(_kP3ReturnDelay, () {
      if (!mounted || _phase != ShadowingPhase.chunkPractice) return;
      _scrollP3ToMenu();
    });
  }

  Future<void> _stopP3Shadowing({bool resetSelection = false}) async {
    _p3ReturnTimer?.cancel();
    _p3Generation++;
    _p3SilenceTimer?.cancel();
    _p3SilenceTimer = null;
    await _p3PlayerSub?.cancel();
    _p3PlayerSub = null;
    final player = _p3Player;
    _p3Player = null;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }
    await _p3Engine?.stop();
    if (_p3Recording) {
      _p3Recording = false;
      try {
        await appAudioRecorder.stop();
      } catch (_) {}
    }
    if (resetSelection) {
      _deleteP3Recordings();
      _p3FullPcm = null;
      _p3Segments = const <BreathSegment>[];
    }
    if (mounted && resetSelection) {
      setState(() {
        _p3Stage = P3Stage.idle;
        _p3Error = null;
        _p3UserSpeaking = false;
      });
    }
  }

  void _deleteP3Recordings() {
    _deleteP3File(_p3EchoPath);
    _deleteP3File(_p3ShadowPath);
    _p3EchoPath = null;
    _p3ShadowPath = null;
  }

  /// 고르는 것은 **고르기까지만** 한다. 시작은 Start 버튼이다 — 누르지도
  /// 않았는데 소리가 나면 놀란다.
  ///
  /// 화면부터 칠하고 정지는 그 뒤에 기다린다. `_stopP3Shadowing`은 플레이어·
  /// 엔진·recorder를 모두 await해서 실기기에서 1초 가까이 걸리는데, 그걸
  /// 기다렸다 칠하니 눌러도 안 바뀌는 것처럼 보였다. 정지가 끝나기 전에는
  /// `_p3Busy`가 참이라 Start도 눌리지 않는다 — 중간에 끼어들 틈이 없다.
  Future<void> _selectP3PracticeMode(P3PracticeMode mode) async {
    if (_p3PracticeMode == mode && _p3Stage == P3Stage.idle) return;
    setState(() {
      _p3PracticeMode = mode;
      _coerceP3VoiceForMode();
      _applyP3Lock();
      _p3Stage = P3Stage.idle;
      _p3Error = null;
      _p3UserSpeaking = false;
    });
    await _stopP3Shadowing(resetSelection: true);
  }

  /// ■ Stop — 연습을 접고 맨 위 메뉴로 되돌아간다.
  Future<void> _stopP3AndReturnToMenu() async {
    await _stopP3Shadowing(resetSelection: true);
    if (!mounted) return;
    _scrollP3ToMenu();
  }

  /// 최종 문장의 Sing-Song Flow PCM을 얻어 호흡으로 가른 뒤 Stage 1을 연다.
  ///
  /// ⚠️ **특정 단어만 세워 읽는 강조 지시문을 넣지 않는다.** 문장을 특정 단어만
  /// 도드라진 상태로 익히면 안 된다.
  Future<void> _startP3Speaking() async {
    if (!_guardPaidStudy()) return;
    final text = _p3TargetSentence;
    if (text.isEmpty) {
      _showRoomEntryToast(_surfaceCopy['p3NoSentence']);
      return;
    }
    await _stopP3Shadowing();
    final generation = ++_p3Generation;
    if (mounted) {
      setState(() {
        _p3Stage = P3Stage.preparing;
        _p3Error = null;
        _p3UserSpeaking = false;
        _p3AutoScrollBlocked = false;
      });
      // 메뉴는 위에 남고 연습칸이 화면 정면으로 올라온다.
      _scrollP3ToPractice();
    }

    Uint8List? pcm = _p3FullPcm;
    if (pcm == null || pcm.isEmpty) {
      try {
        pcm = await _getP3OriginalPcm(text);
      } catch (e) {
        debugPrint('[P3-SPEAK] tts $e');
      }
    }
    if (!_p3Alive(generation)) return;
    if (pcm == null || pcm.isEmpty) {
      setState(() {
        _p3Stage = P3Stage.idle;
        _p3Error = _surfaceCopy['p3VoiceFailed'];
      });
      return;
    }
    final analysis = analyzeBreaths(
      pcm,
      _p3PracticeMode == P3PracticeMode.echoing
          ? _kSnapEchoBreathConfig
          : const BreathAnalysisConfig(),
    );
    if (analysis.segments.isEmpty) {
      setState(() {
        _p3Stage = P3Stage.idle;
        _p3Error = _surfaceCopy['p3BreathFailed'];
      });
      return;
    }
    _p3FullPcm = pcm;
    _p3Segments = analysis.segments;
    _lockP3Settings();
    if (mounted) {
      setState(() {
        _p3BreathIndex = 0;
        _p3BreathTotal = analysis.segments.length;
        _p3Stage = _p3PracticeMode == P3PracticeMode.echoing
            ? P3Stage.breathListen
            : P3Stage.fullShadowRecord;
      });
    }
    debugPrint('[P3-SPEAK] breaths=${analysis.segments.length} '
        'total=${analysis.totalMs}ms voice=$_p3Voice '
        'mode=${_p3PracticeMode.name} chars=${text.length}');
    // 화면이 먼저 자리를 잡고 나서 소리가 난다. 두 모드가 갈리기 전에 한 번만
    // 기다린다 — 각자 넣으면 값이 갈라진다.
    await Future<void>.delayed(_kP3StartDelay);
    if (!_p3Alive(generation)) return;
    if (_p3PracticeMode == P3PracticeMode.echoing) {
      await _ensureP3Engine().start(
        aiPcm: pcm,
        segments: analysis.segments,
        repeatCount: _p3EchoRepeat,
      );
    } else {
      await _runP3FullShadow();
    }
  }

  /// 원본 PCM. **강조 지시가 없는 순수 낭독**이라 Lab 캐시와 키가 다르다.
  Future<Uint8List?> _getP3OriginalPcm(String text,
      {bool forceTrialUpload = false}) {
    final voice = _p3Voice;
    final style = _p3StyleFor(_p3PracticeMode);
    final bool shadowing = _p3PracticeMode == P3PracticeMode.shadowing;
    final ChirpPause pause = shadowing ? _p3ShadowPause : ChirpPause.short;
    final double speed = shadowing ? _p3ShadowSpeed : _snapEchoSpeed;
    final SnapUnitSize size = _p3SnapSize;
    // ✨ 한국어를 뺀 모든 언어의 에코잉은 Gemini TTS를 먼저 쓴다. 소리가 달라서
    //   캐시 칸도 따로 선다. 한국어는 Chirp 3 HD다.
    final String snapLang = _sessionTargetLangName();
    final bool useGemini =
        !shadowing && kSnapGeminiTts && snapIsEnglish(snapLang);
    // 고른 쉼·속도·단위 길이마다 소리가 다르다 — 캐시 칸도 따로 선다.
    final ns = '${_p3CacheNamespaceFor(_p3PracticeMode, voice)}_p3'
        '_${pause.name}_x$speed'
        '${shadowing ? '' : '_snap_plain_v1${useGemini ? '_${size.name}' : ''}'}'
        '${useGemini ? '_$kSnapGeminiCacheTag' : ''}';
    final requestKey = '$ns|$text';
    final existing = _breathPcmInFlight[requestKey];
    if (existing != null) return existing;
    final future = () async {
      final cached = await TtsCache.get(text, ns);
      if (cached != null && cached.length > 44) {
        // 🎟️ 체험 준비: 폰에 이미 있던 소리도 원본이면 올린다.
        if (forceTrialUpload && _cachedRoomData?[kStudyTrialField] == true) {
          await StudyTrialAudio.upload(ns, text, cached);
        }
        return pcmFromWav(cached);
      }
      // 🎟️🔊 [STUDY-TRIAL-AUDIO] 체험 원본·사본은 관리자가 올려 둔 소리를
      //   먼저 받는다. 받으면 TTS·단위 나누기 호출이 모두 빠진다.
      final bool trialRoom = isStudyTrialRoom(_cachedRoomData);
      if (trialRoom) {
        final shared = await StudyTrialAudio.download(ns, text);
        if (shared != null && shared.length > 44) {
          await TtsCache.put(text, ns, shared);
          return pcmFromWav(shared);
        }
      }
      // 쉼은 문장부호·줄 끝 기준이다. 글자를 따로 쪼개지 않는다.
      final markup = chirpPauseMarkup(text, pause);
      final timing = Stopwatch()..start();
      // 낭독 지시(instructions)는 보내지 않는다 — 지시가 붙으면 Gateway가
      // 표현형으로 보고 Chirp 3 HD가 아닌 OpenAI로 넘긴다.
      String provider = '';
      Future<Uint8List?> synth() => _fetchOpenAITTSInternal(
            text,
            speed,
            voice,
            model: _historyPracticeTtsModel,
            instructionTag: '${style.id}_p3',
            responseFormat: 'pcm',
            // Gemini는 쉼 표시 없이 글 전체를 한 번에 보낸다. 표시를 보내면
            // 서버가 조각내 따로 읽어 소리가 되풀이됐다.
            markup: useGemini ? null : markup,
            // 에코잉·쉐도잉은 Gemini를 쓰지 않는 한 Chirp으로 못 박는다. 비워
            // 두면 서버 기본 경로가 속도 1.0 요청을 Gemini로 보낼 수 있다.
            engine: useGemini ? 'gemini' : 'chirp',
            stylePrompt: useGemini
                ? snapGeminiStylePrompt(size, languageName: snapLang)
                : null,
            onProvider: (p) => provider = p,
          );
      var raw = await synth();
      // "음성을 못 불러왔습니다"를 바로 띄우지 않는다. 한 번은 조용히 다시 받는다.
      if (raw == null || raw.isEmpty) {
        debugPrint('[P3-TIMING] retry chars=${text.length} '
            'firstMs=${timing.elapsedMilliseconds}');
        raw = await synth();
      }
      debugPrint('[P3-TIMING] chars=${text.length} '
          'ttsMs=${timing.elapsedMilliseconds} '
          'ok=${raw != null && raw.isNotEmpty} mode=${_p3PracticeMode.name}');
      if (raw == null || raw.isEmpty) return null;
      debugPrint('[SNAP-TTS] provider=$provider gemini=$useGemini');
      // Gemini를 청했는데 Chirp이 읽었으면(Gateway 미배포·폴백) 이 칸에
      // 저장하지 않는다 — 나중에 Gemini 소리가 나올 자리를 막는다.
      if (useGemini && !provider.contains('gemini')) return raw;
      final wav = pcm16ToWav(raw, sampleRate: kStealthVoxSttSampleRate);
      await TtsCache.put(text, ns, wav);
      // 원본(관리자 방)에서 만든 소리만 올린다. 올리기 권한도 관리자뿐이다.
      if (trialRoom && _cachedRoomData?[kStudyTrialField] == true) {
        unawaited(StudyTrialAudio.upload(ns, text, wav));
      }
      return raw;
    }();
    _breathPcmInFlight[requestKey] = future;
    future.whenComplete(() => _breathPcmInFlight.remove(requestKey));
    return future;
  }

  BreathEchoingEngine _ensureP3Engine() {
    final existing = _p3Engine;
    if (existing != null) return existing;
    final engine = BreathEchoingEngine(
      recorder: appAudioRecorder,
      onPhase: (phase, index, total) {
        if (!mounted) return;
        setState(() {
          _p3BreathIndex = index;
          _p3BreathTotal = total;
          _p3UserSpeaking = phase == BreathEchoPhase.userSpeaking;
          if (phase == BreathEchoPhase.aiPlaying) {
            _p3Stage = P3Stage.breathListen;
          } else if (phase == BreathEchoPhase.waitingForUser ||
              phase == BreathEchoPhase.userSpeaking) {
            _p3Stage = P3Stage.breathEcho;
          }
        });
        // 📜 호흡이 넘어갈 때마다 그만큼 본문을 올린다. 첫 호흡은 0이라
        //   시작하자마자 움직이지는 않는다.
        if (phase == BreathEchoPhase.aiPlaying) {
          _p3ScrollReadingTo(total <= 1 ? 0 : index / (total - 1));
        }
        if (phase == BreathEchoPhase.userSpeaking) {
          BillingTicker.instance.resumeFromActivity('p3_breath_user');
        }
      },
      // 🎤 P3는 호흡별 녹음을 쓰지 않는다. 유저 PCM은 턴을 넘기는 판정에만
      //   쓰이고 여기서 버려진다 — 조립하지도 저장하지도 않는다.
      onLineComplete: (_, __) => unawaited(_onP3BreathDone()),
      onError: (message) => debugPrint('[P3-SPEAK] $message'),
    );
    _p3Engine = engine;
    return engine;
  }

  Future<void> _onP3BreathDone() async {
    final generation = _p3Generation;
    await Future<void>.delayed(_kP3StageGap);
    if (!_p3Alive(generation)) return;
    await _runP3FullEcho();
  }

  /// AI 전체를 듣고 **끝난 뒤** 혼자 전체 문장을 말한다. 겹치지 않는다.
  Future<void> _runP3FullEcho() async {
    final pcm = _p3FullPcm;
    if (pcm == null) return;
    final generation = ++_p3Generation;
    _setP3Stage(P3Stage.fullEchoListen);
    await _playP3Pcm(pcm, generation);
    if (!_p3Alive(generation)) return;

    // AI가 완전히 끝났다. 고정 대기를 두지 않는다 — mic start는 30ms 안쪽이다.
    final path = await _startP3Recording('echo');
    if (!_p3Alive(generation) || path == null) {
      await _stopP3Recording();
      return;
    }
    _setP3Stage(P3Stage.fullEchoRecord);
    // 📜 방금 낭독이 끝난 자리는 문장 **끝**이다. 이제 유저가 처음부터 통째로
    //    말할 차례라 첫 줄로 되돌린다. 이 구간에는 진행을 알려 줄 소리가 없어
    //    자동으로 밀지 않는다 — 그 뒤로는 손으로 끄는 대로 둔다.
    _p3ScrollReadingTo(0);
    _watchP3Silence(
      generation,
      silenceMs: _kP3EchoSilenceMs,
      noSpeechMs: _kP3EchoNoSpeechMs,
      // 한 바퀴가 끝나도 화면을 갈아 끼우지 않는다. compare를 그대로 두어
      //   녹음을 들어볼 수 있게 하고, 3초 뒤 **스크롤만** 메뉴로 올린다.
      onDone: (recorded, spoke) {
        if (!spoke) {
          // 말하지 않았다. 빈 파일을 성공한 녹음으로 취급하지 않는다.
          _deleteP3File(recorded ?? path);
          setState(() {
            _p3Error = _surfaceCopy['p3NoSpeech'];
            _p3Stage = P3Stage.compare;
            _p3UserSpeaking = false;
          });
          _p3ScrollReadingTo(1);
          _scheduleP3ReturnToMenu();
          return;
        }
        _deleteP3File(_p3EchoPath);
        setState(() {
          _p3EchoPath = recorded ?? path;
          _p3Error = null;
          _p3Stage = P3Stage.compare;
          _p3UserSpeaking = false;
        });
        _p3ScrollReadingTo(1);
        _scheduleP3ReturnToMenu();
      },
    );
  }

  /// 호흡 사이를 [_p3ShadowPause] 태그로 쉬어 읽은 AI와 **동시에** 말한다.
  /// 간격은 TTS가 이미 넣어 왔으므로 소리를 더 손대지 않는다.
  ///
  /// **recorder를 먼저 연 뒤 재생을 시작한다** — 반대로 하면 첫 음절이 잘린다.
  /// 발화 감지로 폐기하지 않는다: 스피커 소리가 마이크에 들어와 유저 목소리와
  /// 구분되지 않기 때문이다(재생 시간 기준으로 정상 종료).
  Future<void> _runP3FullShadow() async {
    final pcm = _p3FullPcm;
    if (pcm == null || _p3Segments.isEmpty) return;
    final generation = ++_p3Generation;
    await _stopP3Playback();
    if (mounted) setState(() => _p3Error = null);

    final path = await _startP3Recording('shadow');
    if (!_p3Alive(generation) || path == null) {
      await _stopP3Recording();
      return;
    }
    _setP3Stage(P3Stage.fullShadowRecord);
    await _playP3Pcm(pcm, generation);
    if (!_p3Alive(generation)) {
      await _stopP3Recording();
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: _kP3ShadowTailMs));
    if (!_p3Alive(generation)) {
      await _stopP3Recording();
      return;
    }
    final recorded = await _stopP3Recording();
    if (!_p3Alive(generation)) return;
    final old = _p3ShadowPath;
    if (old != null && old != (recorded ?? path)) _deleteP3File(old);
    setState(() {
      _p3ShadowPath = recorded ?? path;
      _p3Stage = P3Stage.compare;
      _p3UserSpeaking = false;
    });
    _p3ScrollReadingTo(1);
    _scheduleP3ReturnToMenu();
  }

  Future<void> _stopP3Playback() async {
    await _p3PlayerSub?.cancel();
    _p3PlayerSub = null;
    final player = _p3Player;
    _p3Player = null;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  /// PCM을 WAV로 감싸 재생하고 **끝날 때까지 기다린다.**
  /// `onPlayerComplete.first`는 쓰지 않는다 — dispose 때 예외가 새어 나간다.
  Future<void> _playP3Pcm(Uint8List pcm, int generation) async {
    await _stopP3Playback();
    if (!_p3Alive(generation)) return;
    final wav = pcm16ToWav(pcm, sampleRate: kStealthVoxSttSampleRate);
    final player = AudioPlayer();
    _p3Player = player;
    final completer = Completer<void>();
    void finish() {
      if (!completer.isCompleted) completer.complete();
    }

    final sub = player.onPlayerComplete.listen(
      (_) => finish(),
      onDone: finish,
      onError: (Object _) => finish(),
      cancelOnError: false,
    );
    _p3PlayerSub = sub;
    final int expectedMs =
        pcm16DurationMs(pcm.length, sampleRate: kStealthVoxSttSampleRate);
    // 📜 통으로 읽는 구간(풀 에코 듣기·쉐도잉)은 재생 위치가 곧 읽는 자리다.
    unawaited(_p3ShadowPositionSub?.cancel());
    _p3ShadowPositionSub = expectedMs <= 0
        ? null
        : player.onPositionChanged.listen((pos) {
            if (!mounted) return;
            _p3ScrollReadingTo(pos.inMilliseconds / expectedMs);
          });
    final Stopwatch playWatch = Stopwatch()..start();
    var endReason = 'complete';
    try {
      await player.play(BytesSource(wav));
      await completer.future.timeout(
        Duration(milliseconds: expectedMs + 8000),
        onTimeout: () {
          endReason = 'timeout';
          finish();
        },
      );
    } catch (e) {
      endReason = 'error';
      debugPrint('[P3-SPEAK] play $e');
    } finally {
      // 📏 끝까지 읽었는가. playedMs가 expectedMs보다 한참 짧으면 중간에
      //   끊긴 것이다 — stopped=true면 화면 쪽(Stop·모드 전환)이 끊었다.
      debugPrint('[P3-PLAY] expectedMs=$expectedMs '
          'playedMs=${playWatch.elapsedMilliseconds} end=$endReason '
          'stopped=${!_p3Alive(generation)} bytes=${pcm.length}');
      await sub.cancel();
      await _p3ShadowPositionSub?.cancel();
      _p3ShadowPositionSub = null;
      if (identical(_p3PlayerSub, sub)) _p3PlayerSub = null;
      if (identical(_p3Player, player)) _p3Player = null;
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  Future<String?> _startP3Recording(String tag) async {
    if (_p3Recording) return null;
    try {
      if (!await appAudioRecorder.hasPermission()) {
        if (mounted) {
          setState(() => _p3Error = _surfaceCopy['p3MicRequired']);
        }
        return null;
      }
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/p3${tag}_'
          '${DateTime.now().millisecondsSinceEpoch}.m4a';
      await appAudioRecorder.start(
        const RecordConfig(
          androidConfig: kMicAndroidConfig,
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      _p3Recording = true;
      return path;
    } catch (e) {
      debugPrint('[P3-SPEAK] record start failed: $e');
      if (mounted) setState(() => _p3Error = _surfaceCopy['p3RecordFailed']);
      return null;
    }
  }

  Future<String?> _stopP3Recording() async {
    _p3SilenceTimer?.cancel();
    _p3SilenceTimer = null;
    if (!_p3Recording) return null;
    _p3Recording = false;
    try {
      return await appAudioRecorder.stop();
    } catch (_) {
      return null;
    }
  }

  /// 진폭 폴링으로 발화 종료를 본다. **Full Echo에만 쓴다** — Shadow는 AI
  /// 소리가 섞여 이 판정이 성립하지 않는다.
  void _watchP3Silence(
    int generation, {
    required int silenceMs,
    required int noSpeechMs,
    required void Function(String? path, bool spoke) onDone,
  }) {
    bool spoke = false;
    int silentTicks = 0;
    int elapsedTicks = 0;
    final int silentLimit = silenceMs ~/ 100;
    final int giveUpLimit = noSpeechMs ~/ 100;
    _p3SilenceTimer?.cancel();
    _p3SilenceTimer =
        Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      if (!_p3Alive(generation) || !_p3Recording) {
        timer.cancel();
        return;
      }
      try {
        if (!await appAudioRecorder.isRecording()) {
          timer.cancel();
          return;
        }
        elapsedTicks++;
        final amp = await appAudioRecorder.getAmplitude();
        if (amp.current > -25.0) {
          spoke = true;
          silentTicks = 0;
        } else {
          silentTicks++;
        }
        final bool done =
            spoke ? silentTicks >= silentLimit : elapsedTicks >= giveUpLimit;
        if (done) {
          timer.cancel();
          final path = await _stopP3Recording();
          if (!_p3Alive(generation)) return;
          onDone(path, spoke);
        }
      } catch (_) {
        timer.cancel();
      }
    });
  }

  void _deleteP3File(String? path) {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  Future<void> _playP3File(String? path) async {
    if (path == null || path.isEmpty) return;
    if (!await File(path).exists()) return;
    await _stopP3Playback();
    final player = AudioPlayer();
    _p3Player = player;
    final completer = Completer<void>();
    void finish() {
      if (!completer.isCompleted) completer.complete();
    }

    final sub = player.onPlayerComplete.listen(
      (_) => finish(),
      onDone: finish,
      onError: (Object _) => finish(),
      cancelOnError: false,
    );
    _p3PlayerSub = sub;
    if (mounted) setState(() {});
    try {
      await player.play(DeviceFileSource(path));
      await completer.future
          .timeout(const Duration(seconds: 90), onTimeout: finish);
    } catch (e) {
      debugPrint('[P3-SPEAK] file play $e');
    } finally {
      await sub.cancel();
      if (identical(_p3PlayerSub, sub)) _p3PlayerSub = null;
      if (identical(_p3Player, player)) _p3Player = null;
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
      if (mounted) setState(() {});
    }
  }

  /// AI 원본 다시 듣기. TTS를 다시 부르지 않는다.
  Future<void> _playP3Original() async {
    final pcm = _p3FullPcm;
    if (pcm == null) return;
    await _playP3Pcm(pcm, _p3Generation);
  }

  // ── P3 화면 ───────────────────────────────────────────────────────

  Widget _buildChunkPracticeScreen() => _buildP3SpeakingScreen();

  String get _p3StageLabel {
    switch (_p3Stage) {
      case P3Stage.idle:
        return '';
      case P3Stage.preparing:
        return _surfaceCopy['preparingVoice'];
      case P3Stage.breathListen:
        return '${_surfaceCopy['p3Breath']} ${(_p3BreathIndex + 1).clamp(1, _p3BreathTotal)}/$_p3BreathTotal · ${_surfaceCopy['p3Listen']}';
      case P3Stage.breathEcho:
        return '${_surfaceCopy['p3Breath']} ${(_p3BreathIndex + 1).clamp(1, _p3BreathTotal)}/$_p3BreathTotal · ${_surfaceCopy['p3YourTurn']}';
      case P3Stage.fullEchoListen:
        return _surfaceCopy['p3FullListen'];
      case P3Stage.fullEchoRecord:
        return _surfaceCopy['p3SayAlone'];
      case P3Stage.fullShadowRecord:
        return _surfaceCopy['p3SpeakAlong'];
      case P3Stage.compare:
        return _surfaceCopy['p3Compare'];
    }
  }

  /// 🎤 [P3-ONEPAGE] 첫 화면은 **메뉴 + ▶ Start**만 있는 그대로다.
  ///
  /// 시작한 뒤부터 한 페이지가 된다 — 메뉴는 맨 위에 남고 연습칸이 그 아래로
  /// 이어진다. 그때부터는 Start를 다시 누르지 않는다: 메뉴에서 모드나 문장을
  /// 고르면 아래 내용이 곧바로 그것으로 바뀌며 진행된다.
  Widget _buildP3SpeakingScreen() {
    // 에코잉을 못 쓰는 언어(베트남어·인도네시아어)는 쉐도잉으로 연다.
    if (!_p3EchoingAvailable && _p3PracticeMode == P3PracticeMode.echoing) {
      _p3PracticeMode = P3PracticeMode.shadowing;
      _coerceP3VoiceForMode();
      _applyP3Lock();
    }
    final text = _p3TargetSentence;
    final bool started = _p3Stage != P3Stage.idle;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: NotificationListener<ScrollStartNotification>(
        // 📜 손으로 끌기 시작하면 자동 스크롤은 물러난다. 우리가 animateTo로
        //    미는 것은 dragDetails가 없어 여기 걸리지 않는다.
        onNotification: (notification) {
          if (notification.dragDetails != null) _p3AutoScrollBlocked = true;
          return false;
        },
        child: SingleChildScrollView(
          controller: _p3PageScrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── 메뉴 ── 첫 화면에서도, 연습 중에도 같은 자리에 있다.
              //   모드를 먼저 고르고, 그 아래가 그 모드만의 설정이다.
              _buildP3PracticeModePicker(),
              const SizedBox(height: 12),
              _buildP3ModeSettings(),
              // Quick Snap / Full Beat 선택은 없앴다(2026-11-23). 한 호흡은
              // MY STORY 글의 한 줄이다.

              // 오류는 연습이 시작되지 못했을 때도 보여야 하므로 밖에 둔다.
              if (_p3Error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _p3Error!,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
                ),
              ],

              // ── Start ── 메뉴 밑에 늘 있다. 첫 화면이면 여기서 한 바퀴가
              //   열리고, 한 바퀴 돌린 뒤에는 고른 그대로 다시 돌린다.
              //   도는 중에는 잠근다 — 모드·보이스와 같은 규칙이다.
              const SizedBox(height: 14),
              _p3PrimaryButton(
                started
                    ? '▶ ${_surfaceCopy['startAgain']}'
                    : '▶ ${_surfaceCopy['start']}',
                _p3Busy ? null : () => unawaited(_startP3Speaking()),
              ),
              const SizedBox(height: 14),

              // ── 연습칸 ── 시작한 뒤에만. 메뉴 아래로 이어 붙는다.
              if (started)
                Column(
                  key: _p3PracticeKey,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    // ⏳ 소리를 만드는 동안(단위 나누기 + TTS)은 두 모드 모두
                    //   같은 자리에 도는 표시와 함께 알린다.
                    if (_p3Stage == P3Stage.preparing)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: _p3BreathAccentColor,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            _surfaceCopy['preparingVoice'],
                            style: const TextStyle(
                              color: _p3BreathAccentColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    // 에코잉에서는 진도(Breath n/n · …)를 여기 두지 않는다.
                    //   귀로 따라오게 하는 연습이라 위쪽에 숫자가 있으면 눈이
                    //   먼저 간다. 호흡 위치는 문장 패널 안 카운터가 알린다.
                    else if (_p3PracticeMode == P3PracticeMode.echoing)
                      Text(
                        _surfaceCopy['readOneBreath'],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      )
                    else
                      Text(
                        _p3StageLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _p3Stage == P3Stage.fullShadowRecord
                              ? Colors.amber
                              : Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 14),
                    _buildP3SentencePanel(text),

                    // ── 2) 한 바퀴가 끝난 뒤: 에코잉만 다시 돌린다.
                    //   모드는 그대로라 쉐도잉으로 넘어가지 않는다. 아래
                    //   [AI]·[ECHO] 듣기 버튼은 건드리지 않는다.
                    if (_p3Stage == P3Stage.compare &&
                        _p3PracticeMode == P3PracticeMode.echoing) ...[
                      const SizedBox(height: 14),
                      _p3PrimaryButton(
                        '↻ Echo Again',
                        _p3Busy ? null : () => unawaited(_startP3Speaking()),
                      ),
                    ],
                    const SizedBox(height: 18),
                    // 📜 [P3-READ-SCROLL] 다 읽었을 때 화면에 들어와야 하는
                    //    끝자락이다. 자동 스크롤이 이 묶음을 기준으로 멈춘다.
                    Column(
                      key: _p3ControlsKey,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildP3CompareRow(),
                        const SizedBox(height: 12),
                        // 맨 밑 정지 — 연습을 접고 첫 화면으로 돌아간다.
                        _p3SecondaryButton(
                          '■ Stop',
                          () => unawaited(_stopP3AndReturnToMenu()),
                        ),
                      ],
                    ),
                    // 연습칸이 화면 맨 위까지 올라갈 수 있으려면 아래에 여백이
                    // 있어야 한다. 없으면 스크롤이 끝에 걸려 메뉴가 안 밀린다.
                    SizedBox(height: MediaQuery.of(context).size.height * 0.55),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Voice Lab의 차분한 surface와 호흡 포인트 컬러를 P3용으로 정리한다.
  /// 사용자 차례가 오면 본문 색만 살짝 바꾸고, VAD가 실제 목소리를 잡은
  /// 동안에만 바탕·테두리·마이크 표시를 한 단계 더 밝힌다.
  /// 어느 경우에도 자리와 크기는 그대로다 — 읽는 중에 글자가 움직이면 안 된다.
  Widget _buildP3SentencePanel(String text) {
    final bool inBreathEcho =
        _p3Stage == P3Stage.breathListen || _p3Stage == P3Stage.breathEcho;
    final bool userTurn = _p3Stage == P3Stage.breathEcho ||
        _p3Stage == P3Stage.fullEchoRecord ||
        _p3Stage == P3Stage.fullShadowRecord;
    final bool speaking = (inBreathEcho && _p3UserSpeaking) ||
        _p3Stage == P3Stage.fullEchoRecord ||
        _p3Stage == P3Stage.fullShadowRecord;
    final Color userTurnAccent = _p3PracticeMode == P3PracticeMode.echoing
        ? _p3BreathAccentColor
        : _p3ShadowingAccentColor;
    // 🙈 [SNAP-ECHO] 에코잉은 귀로만 한다. 준비·호흡 단계에서는 글을 가리고,
    //   전체 문장 단계부터 보여 준다.
    final bool hideText = _p3PracticeMode == P3PracticeMode.echoing &&
        (inBreathEcho || _p3Stage == P3Stage.preparing);
    // 호흡 수는 글 길이에 따라 24를 넘는다(2026-11-09 실측 35). 24로 묶으면
    // 24번째에서 표시가 멈춘 채 연습만 계속 돈다.
    final int safeTotal = _p3BreathTotal < 0 ? 0 : _p3BreathTotal;
    final int safeIndex =
        safeTotal == 0 ? 0 : _p3BreathIndex.clamp(0, safeTotal - 1);

    return AnimatedContainer(
      key: _p3SentenceKey,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 17),
      decoration: BoxDecoration(
        color: speaking
            ? _p3BreathAccentColor.withValues(alpha: 0.10)
            : _p3PracticeSurfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: speaking
              ? _p3BreathAccentColor.withValues(alpha: 0.72)
              : inBreathEcho
                  ? _p3BreathAccentColor.withValues(alpha: 0.30)
                  : _p3PracticeBorderColor,
          // 굵기는 고정이다. 1 → 1.4로 바뀌면 테두리가 안쪽을 그만큼 먹어
          // 본문이 미세하게 밀린다 — 읽는 중에 글자가 흔들려 보였다.
          width: 1.4,
        ),
        boxShadow: speaking
            ? <BoxShadow>[
                BoxShadow(
                  color: _p3BreathAccentColor.withValues(alpha: 0.10),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : const <BoxShadow>[],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // 높이를 잡아 둔다. READING 배지가 떴다 사라질 때마다 이 줄이
          // 커졌다 작아지면서 아래 본문이 통째로 오르내렸다.
          SizedBox(
            height: 24,
            child: Row(
              children: <Widget>[
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    speaking ? Icons.mic_rounded : Icons.air_rounded,
                    key: ValueKey<bool>(speaking),
                    color: inBreathEcho ? _p3BreathAccentColor : Colors.white30,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 7),
                // 남는 폭만 쓴다. 일본어 READING 배지(リーディング)가 붙으면
                // 줄이 27px 넘쳤다(2026-10-22, S25 큰 글꼴).
                Expanded(
                  child: Text(
                    _p3PracticeMode == P3PracticeMode.echoing
                        ? 'SNAP ECHOING'
                        : 'SHADOWING',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          inBreathEcho ? _p3BreathAccentColor : Colors.white38,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // 카운터와 READING을 한 자리에서 교대시키면 정작 말하는 동안
                // 몇 번째 호흡인지가 사라진다. 둘을 나란히 두고 카운터는 늘
                // 남긴다.
                if (inBreathEcho && safeTotal > 0)
                  Text(
                    '${safeIndex + 1} / $safeTotal',
                    style: TextStyle(
                      color: userTurn ? userTurnAccent : Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: speaking
                      ? Container(
                          key: const ValueKey<String>('p3-speaking'),
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _p3BreathAccentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _surfaceCopy['reading'].toUpperCase(),
                            style: TextStyle(
                              color: _p3BreathAccentColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(
                          key: ValueKey<String>('p3-no-status')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 🚫 본문은 크기도 굵기도 그대로다 — 읽는 중에 글자가 조금이라도
          //    움직이면 눈이 줄을 놓친다. 내 차례라는 신호는 색만 얹는다.
          //
          // 📜 [P3-READ-SCROLL] 문장 칸을 따로 스크롤시키지 않는다. 스크롤
          //    면이 둘이면 손가락이 안쪽에 갇혀 페이지가 안 밀리고, 아래 버튼에
          //    닿지 못한다. 읽는 진행은 페이지째 민다 — _p3ScrollReadingTo.
          if (hideText)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hearing_rounded,
                      color: _p3BreathAccentColor.withValues(alpha: 0.8),
                      size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _surfaceCopy['listenNoText'],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              text.isEmpty ? 'Sentence unavailable' : text,
              style: TextStyle(
                color: userTurn
                    ? Color.lerp(Colors.white, userTurnAccent, 0.34)!
                        .withValues(alpha: 0.96)
                    : Colors.white.withValues(alpha: 0.90),
                fontSize: 16 * _fontScale,
                fontWeight: FontWeight.w400,
                height: 1.6,
              ),
            ),
        ],
      ),
    );
  }

  /// 🔒 [P3-LOCK] 지금 모드에 고정된 설정이 있으면 그 값으로 맞춘다.
  // ── 🎟️ [STUDY-TRIAL] 체험 원본 준비 ─────────────────────────────────
  //   관리자가 원본 방에서 한 번 누르면 체험자가 쓸 것을 미리 만들어 둔다.
  //   ESSAY → 줄마다 다른 표현 → 연습 소리 3벌(에코잉 Quick·Full, 쉐도잉).
  //   이미 있는 것은 건너뛰므로 몇 번을 눌러도 같은 결과다. 소리는 폰에
  //   있어도 다시 올린다 — 규칙 배포 전에 만든 소리를 배포 뒤에 올리려고.
  bool _isTrialAuthor = false;

  /// 🎙️ [VOICE-TIER] 이번 방문에서 등급이 정해졌는가. false면 연습 첫 Start가
  /// 팝업으로 묻는다.
  bool _voiceTierChosen = false;

  /// 방 문서에 남긴 등급을 읽는 작업. 입장 과금 시작과 첫 소리 입구가
  /// 이것을 기다린다 — 읽기 전에 눌러도 다시 묻지 않게.
  Future<void> _roomVoiceTierLoad = Future<void>.value();

  /// 방 문서를 읽는다. `voice_tier`가 있으면 다시 묻지 않고, 공부방
  /// 팝업으로 새로 고른 등급(`voice_tier_chosen`)일 때만 그 등급으로 연다.
  /// 그 밖에는 입장할 때 건 로비 등급 그대로다.
  Future<void> _loadRoomVoiceTier() async {
    try {
      final snap = await widget.historyDoc.get();
      final data = snap.data() as Map<String, dynamic>?;
      final raw = data?['voice_tier'];
      if (raw is String && raw.isNotEmpty) {
        _voiceTierChosen = true;
        if (data?['voice_tier_chosen'] == true) {
          final tier = parseVoiceTier(raw);
          VoiceTierSession.activate(tier, reason: 'study_saved_choice');
          debugPrint('[VOICE-TIER] study chosen=${tier.name}');
        } else {
          debugPrint('[VOICE-TIER] study lobby=${VoiceTierSession.active.name} '
              '(saved=$raw not chosen)');
        }
      }
    } catch (e) {
      debugPrint('[VOICE-TIER] load $e');
    }
  }

  /// 이 방(대화)의 등급을 남긴다. 한 번 정하면 다시 묻지 않는다.
  /// [chosen]은 공부방 팝업으로 새로 고른 등급이다 — 그 방은 이후 로비 대신
  /// 이 등급을 쓴다.
  void _saveRoomVoiceTier(VoiceTier tier, {bool chosen = false}) {
    unawaited(widget.historyDoc.update(<String, dynamic>{
      'voice_tier': tier.name,
      if (chosen) 'voice_tier_chosen': true,
    }).catchError((Object e) => debugPrint('[VOICE-TIER] save $e')));
  }

  /// 🎙️ 소리가 처음 필요한 입구(PRACTICE·MY STORY 연습)에서 부른다.
  /// 이미 정해졌으면 그대로 true. 아니면 한 번 묻고, 고른 등급을 방에
  /// 남기고 과금 배율도 그 등급으로 바꾼다.
  Future<bool> _ensureStudyVoiceTier() async {
    await _roomVoiceTierLoad;
    if (_voiceTierChosen) return true;
    if (!mounted) return false;
    final tier = await _askPracticeVoiceTier();
    if (tier == null || !mounted) return false;
    _voiceTierChosen = true;
    VoiceTierSession.activate(tier, reason: 'study_first_sound');
    _saveRoomVoiceTier(tier, chosen: true);
    BillingTicker.instance.setRate(billingRateFor(tier));
    return true;
  }

  /// 연습 음성 등급을 묻는다. 닫으면 null(Start 취소).
  Future<VoiceTier?> _askPracticeVoiceTier() {
    final copy = _surfaceCopy;
    Widget option(VoiceTier tier, String title, String note) => ListTile(
          leading: Icon(
            tier == VoiceTier.premium
                ? Icons.graphic_eq_rounded
                : Icons.record_voice_over_rounded,
          ),
          title: Text(title),
          subtitle: Text(note),
          trailing: tier == lobbyVoiceTier
              ? const Icon(Icons.check_rounded, size: 18)
              : null,
          onTap: () =>
              Navigator.of(context, rootNavigator: true).pop(tier),
        );
    return showDialog<VoiceTier>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => SimpleDialog(
        title: Text(copy['voiceTierTitle']),
        children: [
          option(VoiceTier.premium, copy['voiceTierPremium'],
              copy['voiceTierPremiumNote']),
          option(VoiceTier.basic, copy['voiceTierBasic'],
              copy['voiceTierBasicNote']),
        ],
      ),
    );
  }
  bool _preparingTrial = false;
  String _trialPrepStatus = '';

  bool get _isTrialMasterRoom => _cachedRoomData?[kStudyTrialField] == true;

  void _setTrialPrep(String status) {
    debugPrint('[TRIAL-PREP] $status');
    if (mounted) setState(() => _trialPrepStatus = status);
  }

  Future<void> _prepareStudyTrialRoom() async {
    if (_preparingTrial || !_isTrialMasterRoom) return;
    if (!_guardFinalizedStudyFeature()) return;
    setState(() => _preparingTrial = true);
    final savedMode = _p3PracticeMode;
    final savedSize = _p3SnapSize;
    try {
      // ① ESSAY
      if (_mySpeech.trim().isEmpty) {
        _setTrialPrep('MY STORY 만드는 중');
        if (!await _ensureMySpeech()) throw StateError('essay');
      }
      // ② 다른 표현
      final target = _sessionTargetLangName();
      final allStyles = allAltStyles(target);
      int made = 0;
      int altMissing = 0;
      final docs = List<DocumentSnapshot>.of(_cachedDocs);
      for (int i = 0; i < docs.length; i++) {
        if (!mounted) return;
        final data = docs[i].data() as Map<String, dynamic>?;
        final base = (data?['translated_text'] ?? '').toString().trim();
        if (base.isEmpty) continue;
        final cached = cachedAltStyles(data, base);
        final missing = allStyles.where((s) => !cached.containsKey(s)).toList();
        if (missing.isEmpty) continue;
        _setTrialPrep('다른 표현 ${i + 1}/${docs.length}');
        final fetched = await fetchAltStyleSentences(
          apiKey: _apiKey,
          baseText: base,
          styles: missing,
          targetLang: target,
        );
        if (missing.any((s) => !fetched.containsKey(s))) altMissing++;
        if (fetched.isEmpty) continue;
        await docs[i].reference.update(<String, dynamic>{
          kAltStylesField: <String, String>{...cached, ...fetched},
          kAltStylesBaseField: base,
        });
        made++;
      }
      // ③ 연습 소리 — 체험의 고정 설정으로.
      final essay = _mySpeech.trim();
      _p3Voices[P3PracticeMode.echoing] = _kP3FemaleVoice;
      _p3Voices[P3PracticeMode.shadowing] = _kP3MaleVoice;
      _p3ShadowSpeed = 0.87;
      int sounds = 0;
      for (final step in <(P3PracticeMode, SnapUnitSize)>[
        (P3PracticeMode.echoing, SnapUnitSize.quick),
        (P3PracticeMode.shadowing, SnapUnitSize.quick),
      ]) {
        if (!mounted) return;
        _p3PracticeMode = step.$1;
        _p3SnapSize = step.$2;
        _setTrialPrep('연습 소리 ${sounds + 1}/2');
        final pcm = await _getP3OriginalPcm(essay, forceTrialUpload: true);
        if (pcm != null && pcm.isNotEmpty) sounds++;
      }
      // 빠진 것 없이 다 갖춰졌을 때만 준비 완료로 적는다. 그 뒤로 🪄은 사라진다.
      if (altMissing == 0 && sounds == 2) {
        await widget.historyDoc.update(<String, dynamic>{
          kStudyTrialPreparedField: FieldValue.serverTimestamp(),
        });
        _cachedRoomData = <String, dynamic>{
          ...?_cachedRoomData,
          kStudyTrialPreparedField: Timestamp.now(),
        };
      }
      _setTrialPrep('완료 · 다른 표현 $made줄 · 소리 $sounds/2');
      _showRoomEntryToast(altMissing == 0 && sounds == 2
          ? '체험 준비 완료 · 다른 표현 $made줄 · 소리 $sounds/2'
          : '체험 준비 덜 됨 · 다른 표현 빠짐 $altMissing줄 · 소리 $sounds/2 — 다시 눌러 주세요');
    } catch (e) {
      _setTrialPrep('실패: $e');
      _showRoomEntryToast('체험 준비 실패: $e');
    } finally {
      _p3PracticeMode = savedMode;
      _p3SnapSize = savedSize;
      _p3FullPcm = null;
      if (mounted) setState(() => _preparingTrial = false);
    }
  }

  Widget _buildTrialPrepButton() {
    return Tooltip(
      message: _trialPrepStatus.isEmpty ? '체험 준비' : _trialPrepStatus,
      child: GestureDetector(
        onTap: _prepareStudyTrialRoom,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: _preparingTrial
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFFF59E0B)))
              : const Icon(Icons.auto_fix_high_rounded,
                  color: Color(0xFFF59E0B), size: 24),
        ),
      ),
    );
  }

  void _applyP3Lock() {
    final lock = _p3Locks[_p3PracticeMode];
    if (lock == null) return;
    // 에코잉은 반복 횟수만 묶는다. 목소리(남/여)는 언제든 바꿀 수 있다
    // (2026-11-23). 쉐도잉은 예전처럼 목소리도 묶는다.
    if (_p3PracticeMode != P3PracticeMode.echoing &&
        _kP3Voices.contains(lock.voice)) {
      _p3Voices[_p3PracticeMode] = lock.voice;
    }
    if (lock.repeat != null) _p3EchoRepeat = lock.repeat!;
    if (lock.speed != null) _p3ShadowSpeed = lock.speed!;
    _p3FullPcm = null;
    _p3Segments = const <BreathSegment>[];
  }

  /// 🔒 [P3-LOCK] 첫 Start가 소리를 받아 오면 그 설정을 이 대화에 묶는다.
  /// 소리를 못 받은 시도는 아무것도 묶지 않는다.
  void _lockP3Settings() {
    final mode = _p3PracticeMode;
    if (_p3Locks.containsKey(mode)) return;
    final lock = mode == P3PracticeMode.echoing
        ? _P3ModeLock(voice: _p3Voice, repeat: _p3EchoRepeat)
        : _P3ModeLock(voice: _p3Voice, speed: _p3ShadowSpeed);
    if (mounted) setState(() => _p3Locks[mode] = lock);
    unawaited(widget.historyDoc.update(<String, dynamic>{
      'practice_settings.${mode.name}': lock.toMap(),
    }).catchError((Object e) => debugPrint('[P3-LOCK] write $e')));
  }

  /// 방 문서의 `practice_settings`를 읽는다. 모르는 값은 버린다.
  void _loadP3Locks(Map<String, dynamic>? data) {
    _p3Locks.clear();
    final raw = data?['practice_settings'];
    if (raw is! Map) return;
    for (final mode in P3PracticeMode.values) {
      final lock = _P3ModeLock.fromMap(raw[mode.name]);
      if (lock != null) _p3Locks[mode] = lock;
    }
  }

  String _p3VoiceLabel(String voice) => voice == _kP3MaleVoice
      ? _surfaceCopy['voiceMale']
      : _surfaceCopy['voiceFemale'];

  /// 🔒 [P3-LOCK] 지금 모드의 고정 설정 — 목소리 + (에코잉 반복 | 쉐도잉 속도).
  ///
  /// 아직 안 묶였으면 풀다운 두 개로 고른다. 첫 Start로 묶인 뒤에는 고른
  /// 글자만 남는다 — 바꿀 수 없는 칸을 메뉴 모양으로 두지 않는다.
  Widget _buildP3ModeSettings() {
    final bool echoing = _p3PracticeMode == P3PracticeMode.echoing;
    final String second =
        echoing ? 'Repeat ×$_p3EchoRepeat' : '${_p3ShadowSpeed}x';
    // 🔒 에코잉: 반복 횟수는 묶였어도 목소리는 계속 고를 수 있다.
    if (_p3SettingsLocked && echoing) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _p3Dropdown<String>(
              label: _surfaceCopy['voice'],
              value: _p3Voice,
              items: <String, String>{
                for (final v in _kP3Voices) v: _p3VoiceLabel(v),
              },
              onChanged: !_p3Busy ? (v) => unawaited(_selectP3Voice(v)) : null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.035),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _p3ShadowingAccentColor.withValues(alpha: 0.34)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_rounded,
                      size: 14, color: Colors.white38),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      second,
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (_p3SettingsLocked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: _p3ShadowingAccentColor.withValues(alpha: 0.34)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_rounded, size: 14, color: Colors.white38),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${_p3VoiceLabel(_p3Voice)} · $second',
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
    final bool enabled = !_p3Busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _p3Dropdown<String>(
                label: _surfaceCopy['voice'],
                value: _p3Voice,
                items: <String, String>{
                  for (final v in _kP3Voices) v: _p3VoiceLabel(v),
                },
                onChanged: enabled ? (v) => unawaited(_selectP3Voice(v)) : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: echoing
                  ? _p3Dropdown<int>(
                      label: 'Repeat',
                      value: _p3EchoRepeat,
                      items: const <int, String>{
                        1: 'Repeat ×1',
                        2: 'Repeat ×2',
                      },
                      onChanged: enabled
                          ? (v) => setState(() => _p3EchoRepeat = v)
                          : null,
                    )
                  : _p3Dropdown<double>(
                      label: 'Speed',
                      value: _p3ShadowSpeed,
                      items: <double, String>{
                        for (final sp in _kShadowSpeeds) sp: '${sp}x',
                      },
                      onChanged: enabled
                          ? (v) => _resetP3Audio(() => _p3ShadowSpeed = v)
                          : null,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.info_outline_rounded,
                size: 13, color: Colors.white38),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _surfaceCopy['p3SettingsOnce'],
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 11.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 풀다운 하나. 위에 작은 이름, 아래에 고른 값.
  Widget _p3Dropdown<T>({
    required String label,
    required T value,
    required Map<T, String> items,
    required ValueChanged<T>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              dropdownColor: const Color(0xFF1C1C1C),
              iconEnabledColor: _p3ShadowingAccentColor,
              iconDisabledColor: Colors.white24,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
              items: <DropdownMenuItem<T>>[
                for (final e in items.entries)
                  DropdownMenuItem<T>(
                    value: e.key,
                    child: Text(e.value, maxLines: 1),
                  ),
              ],
              onChanged: onChanged == null
                  ? null
                  : (v) {
                      if (v != null && v != value) onChanged(v);
                    },
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  /// 지금 모드에서 고를 수 있는 목소리.
  List<String> get _p3VoiceChoices => _kP3Voices;

  /// 모드를 바꾸면 목소리도 그 모드의 것으로 맞춘다. 남의 모드 목소리가 그대로
  /// 남으면 어느 칸도 켜지지 않은 채 그 목소리로 소리가 난다.
  void _coerceP3VoiceForMode() {
    final choices = _p3VoiceChoices;
    if (choices.contains(_p3Voice)) return;
    _p3Voices[_p3PracticeMode] = choices.first;
    _p3FullPcm = null;
    _p3Segments = const <BreathSegment>[];
  }

  /// 목소리를 바꾸면 만들어 둔 소리와 호흡 경계는 버린다 — 그 목소리로 뜬
  /// 파형이라 다음 재생이 어긋난다. 캐시는 목소리별로 나뉘어 있어 되돌아오면
  /// 다시 받지 않는다.
  ///
  /// 모드 고르기와 같은 규칙이다 — 화면부터 칠하고, 정지는 뒤에서 기다리고,
  /// 시작은 Start 버튼이 한다.
  Future<void> _selectP3Voice(String voice) async {
    if (voice == _p3Voice) return;
    setState(() {
      _p3Voices[_p3PracticeMode] = voice;
      _p3FullPcm = null;
      _p3Segments = const <BreathSegment>[];
      _p3Stage = P3Stage.idle;
      _p3Error = null;
      _p3UserSpeaking = false;
    });
    await _stopP3Shadowing(resetSelection: true);
  }

  /// 이 언어에서 Snap Echoing을 쓸 수 있는가. 못 쓰면 메뉴에서 빠진다.
  bool get _p3EchoingAvailable =>
      snapEchoingSupported(_sessionTargetLangName());

  Widget _buildP3PracticeModePicker() {
    final List<P3PracticeMode> modes = <P3PracticeMode>[
      for (final m in P3PracticeMode.values)
        if (m != P3PracticeMode.echoing || _p3EchoingAvailable) m,
    ];
    return Row(
      children: [
        for (final mode in modes) ...[
          Expanded(
            child: InkWell(
              onTap:
                  _p3Busy ? null : () => unawaited(_selectP3PracticeMode(mode)),
              borderRadius: BorderRadius.circular(11),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _p3PracticeMode == mode
                      ? _p3ShadowingAccentColor.withValues(alpha: 0.18)
                      : Colors.white.withValues(alpha: 0.035),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _p3PracticeMode == mode
                        ? _p3ShadowingAccentColor
                        : Colors.white12,
                    width: _p3PracticeMode == mode ? 1.4 : 1,
                  ),
                ),
                child: Text(
                  mode == P3PracticeMode.echoing ? 'Snap Echoing' : 'Shadowing',
                  style: TextStyle(
                    color:
                        _p3PracticeMode == mode ? Colors.white : Colors.white54,
                    fontSize: 13,
                    fontWeight: _p3PracticeMode == mode
                        ? FontWeight.bold
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          if (mode != modes.last) const SizedBox(width: 8),
        ],
      ],
    );
  }

  /// 쉐도잉 속도 고르기. 간격 고르기와 같은 생김새다.
  /// 고르기 칸 하나. 간격·속도·단위 고르기가 모두 이 생김새다.
  Widget _p3OptionChip({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? _p3ShadowingAccentColor.withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _p3ShadowingAccentColor : Colors.white24,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: selected ? _p3ShadowingAccentColor : Colors.white60,
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// 고른 값이 바뀌면 소리와 호흡 경계가 달라진다. 받아 둔 것을 버리고
  /// 다음 Start에서 그 값으로 다시 받는다.
  void _resetP3Audio(VoidCallback change) => setState(() {
        change();
        _p3FullPcm = null;
        _p3Segments = const <BreathSegment>[];
      });

  /// AI / ECHO / SHADOW 각각 독립 재생. 자동 연속 재생은 하지 않는다.
  Widget _buildP3CompareRow() {
    return Row(
      children: [
        Expanded(
          child: _p3CompareButton(
              'AI', _p3FullPcm != null, () => unawaited(_playP3Original())),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _p3PracticeMode == P3PracticeMode.echoing
              ? _p3CompareButton('ECHO', _p3EchoPath != null,
                  () => unawaited(_playP3File(_p3EchoPath)))
              : _p3CompareButton('SHADOW', _p3ShadowPath != null,
                  () => unawaited(_playP3File(_p3ShadowPath))),
        ),
      ],
    );
  }

  Widget _p3CompareButton(String label, bool enabled, VoidCallback onTap) {
    final bool active = enabled && !_p3Busy;
    return InkWell(
      onTap: active ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        // 📐 최소 높이로 바꿔 라벨이 커져도 잘리지 않게 한다.
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: active ? 0.06 : 0.02),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? Colors.white24 : Colors.white10),
        ),
        child: Text(
          '▶ $label',
          style: TextStyle(
            color: active ? Colors.white70 : Colors.white24,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _p3PrimaryButton(String label, VoidCallback? onTap) => ConstrainedBox(
        // 📐 높이 고정 해제 — 배율이 크면 라벨이 버튼 밖으로 잘렸다.
        constraints: const BoxConstraints(minHeight: 48),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _p3ShadowingAccentColor,
            disabledBackgroundColor: Colors.white12,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white38,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onTap,
          child: Text(label,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _p3SecondaryButton(String label, VoidCallback? onTap) =>
      ConstrainedBox(
        // 📐 위와 같은 이유로 최소 높이만 둔다.
        constraints: const BoxConstraints(minHeight: 48),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white70,
            side: const BorderSide(color: Colors.white24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      );

  String _historyString(Map<String, dynamic>? data, String key) {
    return (data?[key] ?? '').toString().trim();
  }

  String _normalizeHistoryMode(String mode) {
    return mode.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
  }

  // 🏷️ [모드 별칭 해석표 — 표시명이 바뀔 때 여기만 한 줄씩 추가한다]
  //   저장 id는 절대 바꾸지 않는다. 이미 저장된 문서가 미분류로 떨어진다.
  //     free_talk   ← 표시명 Free Talk → Anyone → Circle Talk 로 변천
  //     scenario_talk  ← room_name "Scenario Talk Mode"
  //   기존 조건은 지우지 말고 OR로 덧붙일 것. 지우면 그 시기 기록이 죽는다.
  String _inferHistoryMode(Map<String, dynamic>? data) {
    final mode = _normalizeHistoryMode(_historyString(data, 'mode'));
    if (mode.isNotEmpty) return mode;
    final room = _historyString(data, 'room_name');
    if (room == 'Clone Mode') return 'clone';
    if (room == 'Scenario Talk Mode') return 'scenario_talk';
    if (room == 'FreeTalk Mode' ||
        room == 'Free Talk Mode' ||
        room.startsWith('Circle Talk')) return 'circle_talk';
    if (room == 'Duo Mode' || room == 'Duo Connect Mode') return 'duo';
    return '';
  }

  /// 원문만 저장해 두고 타겟 문장은 **히스토리에서 처음 열 때 만드는** 모드들.
  ///
  /// Duo는 두 방식이 한 컬렉션에 섞인다. 만능 통역 줄은 대화 중에 이미
  /// `translated_text`가 채워져 있어 생성 대상에서 자동으로 빠지고(호출부가
  /// 비어 있는 줄만 고른다), 직접 대화 줄만 여기서 타겟을 얻는다.
  bool get _usesDeferredHistoryTargets {
    final mode = _inferHistoryMode(_cachedRoomData);
    return mode == 'circle_talk' || mode == 'scenario_talk' || mode == 'duo';
  }

  /// 🧹 [DUO-PRACTICE-FILTER] 연습 재료에서 맞장구만 뺀다.
  ///
  /// **저장은 손대지 않는다.** 듀오는 말한 것을 그대로 다 남긴다(짧다고 버리면
  /// "네"·"왜?" 같은 진짜 대답까지 사라진다 — 2026-08-14에 31건 중 5건을 그렇게
  /// 잃었다). 다만 두 사람이 실제로 주고받은 말이라 맞장구가 그대로 줄이 되고,
  /// 그것을 따라 말하는 연습은 배울 것이 없다. 그래서 **고를 때만** 뺀다.
  ///
  /// 기준은 "줄 전체가 맞장구뿐인가"다. 다른 낱말이 하나라도 섞이면 남긴다 —
  /// "네, 그건 내일 할게요"는 맥락이 있는 말이다.
  static final RegExp _kBackchannelStrip = kTranscriptNonLetterPattern;
  static final RegExp _kBackchannelSplit = RegExp(r'\s+');
  static const Set<String> _kBackchannelTokens = <String>{
    '네',
    '넹',
    '넵',
    '예',
    '응',
    '어',
    '엉',
    '음',
    '아',
    '오',
    '와',
    '그래',
    '그래요',
    '그렇지',
    '맞아',
    '맞아요',
    '알겠어',
    '알겠어요',
    '알았어',
    'ok',
    'okay',
    'yeah',
    'yep',
    'yup',
    'yes',
    'no',
    'uh',
    'um',
    'hmm',
    'mhm',
    'right',
    'sure',
    'wow',
    'oh',
    'ah',
  };

  bool _isBackchannelOnly(String text) {
    final cleaned =
        text.toLowerCase().replaceAll(_kBackchannelStrip, ' ').trim();
    if (cleaned.isEmpty) return true;
    final tokens = cleaned.split(_kBackchannelSplit);
    // 세 낱말을 넘으면 맞장구만으로 보지 않는다. 볼 것도 없이 남긴다.
    if (tokens.length > 3) return false;
    return tokens.every(_kBackchannelTokens.contains);
  }

  String _historyModeKey(Map<String, dynamic>? data) {
    final inferred = _inferHistoryMode(data);
    if (inferred.isNotEmpty) return 'mode:$inferred';
    return 'room:${_normalizeHistoryMode(_historyString(data, 'room_name'))}';
  }

  Future<String> _fetchCloneNameForHistory(String cloneId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || cloneId.isEmpty) return '';
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('clones')
          .doc(cloneId)
          .get();
      return (snap.data()?['name'] ?? '').toString().trim();
    } catch (e) {
      debugPrint('[historyLabels] clone fetch $e');
      return '';
    }
  }

  Future<Map<String, String>> _resolveHistoryExpandLabels(
      Map<String, dynamic>? data) async {
    final mode = _inferHistoryMode(data);
    if (mode == 'clone') {
      String partner = _historyString(data, 'partner_label');
      if (partner.isEmpty) partner = _historyString(data, 'clone_name');
      if (partner.isEmpty)
        partner = _historyString(data, 'expand_partner_name');
      if (partner.isEmpty) {
        partner =
            await _fetchCloneNameForHistory(_historyString(data, 'clone_id'));
      }
      if (partner.isEmpty) partner = 'the clone';
      String user = _historyString(data, 'user_label');
      if (user.isEmpty) user = _historyString(data, 'expand_user_label');
      if (user.isEmpty) user = 'the user';
      return {
        'mode': 'clone',
        'userLabel': user,
        'partnerLabel': partner,
        'partnerType': 'clone',
        'situation': '',
      };
    }
    if (mode == 'scenario_talk') {
      String partner = _historyString(data, 'partner_label');
      if (partner.isEmpty) partner = _historyString(data, 'ai_role');
      if (partner.isEmpty)
        partner = _historyString(data, 'expand_partner_name');
      if (partner.isEmpty) partner = 'the roleplay partner';
      String user = _historyString(data, 'user_label');
      if (user.isEmpty) user = _historyString(data, 'user_role');
      if (user.isEmpty) user = _historyString(data, 'expand_user_label');
      if (user.isEmpty) user = 'the user';
      final situation = _historyString(data, 'scenario_situation').isNotEmpty
          ? _historyString(data, 'scenario_situation')
          : _historyString(data, 'scenario_keyword');
      return {
        'mode': 'scenario_talk',
        'userLabel': user,
        'partnerLabel': partner,
        'partnerType': 'scenario_talk',
        'situation': situation,
      };
    }
    return {
      'mode': mode,
      'userLabel': 'User',
      'partnerLabel': 'AI',
      'partnerType': mode,
      'situation': '',
    };
  }

  /// 🗣️ [MY-ENGLISH] 이 방이 MY ENGLISH / NATIVE ENGLISH를 만들 수 있는 방인가.
  ///
  /// **세 대화 모드가 전부 만든다.** 사람이 실제로 나눈 대화가 있는 방이면
  /// 그 대화가 곧 재료다. 옛 Clone 방도 같은 모양이라 함께 연다.
  static const Set<String> _kSpeechPracticeModes = <String>{
    'duo',
    'circle_talk',
    'scenario_talk',
    'clone',
  };

  bool _supportsSpeechPractice(String mode) =>
      _kSpeechPracticeModes.contains(_normalizeHistoryMode(mode));

  /// 저장 모양의 판. 규칙이 바뀌면 이 값을 올려 옛 결과를 다시 만들게 한다.
  ///
  /// `my_speech_v1`은 **유저가 실제로 한 말만** 모으던 시절의 결과다. 지금
  /// My English는 대화를 seed로 삼아 새로 짓는 확장 스피치라, 두 글은 같은
  /// 칸에 들어 있어도 전혀 다른 물건이다. 판을 올려 옛 글을 안 읽는다.
  /// `my_english_v2`는 대화에 없던 내용을 붙이던 확장 글이다. v3부터는
  /// 대화 안에서만, 유저 1인칭으로 쓴다(2026-10-15).
  /// `my_story_v1`부터는 친구에게 말하듯 그 나라 일상 말투, 한 줄 = 한
  /// 호흡이다(2026-11-08). 옛 ESSAY는 방을 열 때 새로 만든다.
  /// `my_story_v2`부터는 약 30초 분량으로 줄여 쓴다(2026-11-09). 긴 글은 연습
  /// 음성이 30초 안에 안 만들어졌다. 옛 긴 글은 방을 열 때 새로 만든다.
  /// `my_story_v3`: v2는 분량을 줄이라는 말만 듣고 문장을 중간에서 끝냈고
  /// 요약체였다(2026-11-09). 끝맺음·대화체 규칙을 넣어 다시 만든다.
  /// `my_story_v4`: v3도 "At the end, …" 같은 보고서 말투가 남아, 그런 글은 한
  /// 번 다시 쓰게 했다(2026-11-09).
  /// `my_story_v5`: 줄 하나가 3~7단어의 작은 문장이고 연결사로 이어 말한다
  /// (2026-11-23). 한 줄이 곧 Snap Echoing 한 호흡이다. 옛 글은 방을 열 때
  /// 새로 만든다.
  static const String _kSpeechSchemaVersion = 'my_story_v5';
  static const String _kNativeEnglishSchemaVersion = 'natural_sharp_trevor_v1';

  /// 저장된 MY ENGLISH를 그대로 써도 되는가.
  ///
  /// 판이 다르면 옛 규칙으로 만든 글이라 쓰지 않는다.
  /// 이름 있는 상대가 바뀐 방도 마찬가지다 — 그 이름으로 다시 만들어야 한다.
  bool _canReuseStoredMySpeech(
    Map<String, dynamic>? data,
    String mySpeech,
    Map<String, String> labels,
  ) {
    if (mySpeech.trim().isEmpty) return false;
    if (_historyString(data, 'speech_schema_version') !=
        _kSpeechSchemaVersion) {
      return false;
    }
    final mode = labels['mode'] ?? '';
    if (mode == 'clone' || mode == 'scenario_talk') {
      if (_historyString(data, 'speech_partner_type') != mode) return false;
      final savedPartner = _historyString(data, 'speech_partner_name');
      if (savedPartner.isNotEmpty && savedPartner != labels['partnerLabel']) {
        return false;
      }
    }
    return true;
  }

  /// 저장된 NATIVE ENGLISH를 그대로 써도 되는가.
  ///
  /// 영어 타겟 방에서 한글이 섞여 있으면 만들다 만 값이라 버린다. 타겟이
  /// 한국어인 방은 한글이 정답이므로 이 검사를 하지 않는다 — 예전에는
  /// 여기서 버려져 방을 열 때마다 다시 만들고 덮어썼다(2026-10-13).
  /// 두 카드가 같은 글자여도 버린다 — 견줄 것이 없으면 배울 것도 없다.
  bool _canReuseStoredNativeEnglish(
    Map<String, dynamic>? data,
    String nativeEnglish,
    String mySpeech,
  ) {
    final text = nativeEnglish.trim();
    if (text.isEmpty) return false;
    if (_historyString(data, 'native_english_schema_version') !=
        _kNativeEnglishSchemaVersion) {
      return false;
    }
    final roomTarget = _historyString(data, 'target_lang');
    final target = roomTarget.isEmpty ? _sessionTargetLangName() : roomTarget;
    if (target == 'English' && _hangul.hasMatch(text)) return false;
    if (text == mySpeech.trim()) return false;
    return true;
  }

  /// messages 서브컬렉션 → My English가 seed로 읽을 대화록.
  ///
  /// **교정된 원어(`original_text`)를 쓴다.** 배울글은 번역을 한 번 거친 글이라
  /// 유저가 실제로 무슨 뜻으로 말했는지가 옅어진다. 뜻의 근거는 유저가 자기
  /// 말로 한 그 문장이어야 한다. 원어가 비어 있는 줄만 배울글로 받는다.
  ///
  /// HOST가 유저, SYSTEM이 상대다 — 세 모드가 같은 규칙으로 저장한다.
  List<SpeechTranscriptTurn> _speechTranscriptTurns() {
    final turns = <SpeechTranscriptTurn>[];
    for (final doc in _cachedDocs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) continue;
      var text = _historyString(data, 'original_text');
      if (text.isEmpty) text = _historyString(data, 'translated_text');
      if (text.isEmpty) continue;
      final role = (data['role'] as String?) ?? 'HOST';
      turns.add(SpeechTranscriptTurn(isUser: role == 'HOST', text: text));
    }
    return turns;
  }

  /// 실패 종류를 유저 말로 옮긴다. 무엇을 다시 해야 하는지가 보여야 한다.
  String _speechFailureMessage(SpeechBuildFailure failure) {
    switch (failure) {
      case SpeechBuildFailure.apiKeyMissing:
        return 'API 키가 없어 만들 수 없습니다';
      case SpeechBuildFailure.emptyTranscript:
        return '내가 말한 내용이 없어 만들 수 없습니다';
      case SpeechBuildFailure.timeout:
        return '시간이 오래 걸려 멈췄습니다 — 다시 시도해 주세요';
      case SpeechBuildFailure.httpError:
      case SpeechBuildFailure.emptyReply:
      case SpeechBuildFailure.transportError:
      case SpeechBuildFailure.none:
        return '만들지 못했습니다 — 다시 시도해 주세요';
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // 🎓 [STUDY] 나란한 세 학습 경로
  //
  //   PRACTICE  — 역할을 바꿔 가며 대화를 다시 해 보는 자리. **끝이 없다.**
  //               몇 번이고 다시 들어온다.
  //   MY ENGLISH — 대화에서 고른 소재로 지은 말하기 연습용 확장 스피치.
  //   NATIVE ENGLISH — 그 My English를 미국식 사고 배열로 다시 세운 한 벌.
  //
  //   셋은 **서로의 전제가 아니다.** Practice를 끝내야 My English가 열리는
  //   식이면 "계속 반복하는 연습"과 "전체 발화 학습"이 한 줄에 꿰여, 둘 다
  //   제 성격을 잃는다. 어느 카드든 언제나 누를 수 있다.
  //
  //   다만 **생성 순서는 하나뿐이다** — Conversation Seed → My English →
  //   Native English. NATIVE ENGLISH를 먼저 눌러도 My English가 먼저 선다.
  // ══════════════════════════════════════════════════════════════════

  /// 🔄 PRACTICE — 역할 교환 대화 연습. 재료는 진입할 때 이미 실려 있다.
  Future<void> _openPracticeStudy() async {
    if (!_guardPaidStudy()) return;
    if (_tutorLines.isEmpty) {
      _showRoomEntryToast('연습할 대화가 없습니다');
      return;
    }
    // 🎙️ 소리가 처음 필요한 자리 — 등급이 아직이면 여기서 한 번 묻는다.
    if (!await _ensureStudyVoiceTier()) return;
    _resumeHistoryFromUserAction();
    // 다시 들어올 때마다 새 회차다. 지난 회차의 녹음을 들고 시작하면 방금
    // 말한 것처럼 보인다. 재료(`_tutorLines`)는 그대로 두고 흔적만 지운다.
    for (final line in _tutorLines) {
      final path = line['user_record_path'] as String?;
      if (path != null && path.isNotEmpty) File(path).delete().ignore();
      line.remove('user_record_path');
      line.remove('ai_audio_bytes');
    }
    if (!mounted) return;
    setState(() {
      _phase = ShadowingPhase.turnPractice;
      currentIndex = 0;
      _isAutoRecording = false;
      _tutorAwaitingStart = true;
      _swapRoles = false;
      _tutorAiSpeaking = false;
      _tutorUserRecording = false;
      _tutorPlayingFullback = false;
      _showRetryHint = false;
    });
    // 역할 선택 말풍선 (2.8초 후 자동 사라짐)
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _showRoleSelectBubble());
  }

  /// 🗣️ MY ENGLISH — 없으면 만들고, 그대로 훈련으로 들어간다.
  Future<void> _openMySpeechStudy() async {
    if (!_guardPaidStudy()) return;
    if (_isBuildingMySpeech || _isBuildingNativeEnglish) return;
    // 📖 처음 만든 글은 이 자리에서 먼저 보여 준다. 다 읽고 한 번 더 누르면
    //   연습으로 간다(실장님 지시, 2026-10-15).
    if (_mySpeech.trim().isEmpty) {
      await _ensureMySpeech();
      return;
    }
    if (!mounted) return;
    // 🎙️ 글은 소리가 없다. 연습(에코잉·쉐도잉)으로 들어가는 이때 묻는다.
    if (!await _ensureStudyVoiceTier()) return;
    if (!mounted) return;
    _openSpeechStage(SentenceVariant.mySpeech);
  }

  /// 대화를 seed로 MY ENGLISH 한 벌을 확보한다. 이미 있으면 그대로 쓴다.
  ///
  /// 실패하면 **false다.** 아무 문장이나 만들어 채우지 않는다 — 대화와
  /// 무관한 글은 연습문이 아니다. 이유는 카드에 그대로 적힌다.
  Future<bool> _ensureMySpeech() async {
    if (!_paidStudySilentlyAllowed('my_speech')) return false;
    if (_isBuildingMySpeech) return false;
    if (mounted) {
      setState(() {
        _isBuildingMySpeech = true;
        _mySpeechError = null;
      });
    }
    try {
      audioPlayer.stop();
      _stopAutoVADRecording();

      Map<String, dynamic>? roomData = _cachedRoomData;
      try {
        final snap = await widget.historyDoc.get();
        final fresh = snap.data() as Map<String, dynamic>?;
        if (fresh != null) {
          roomData = fresh;
          _cachedRoomData = fresh;
        }
      } catch (e) {
        debugPrint('[MY-ENGLISH] room fetch $e');
      }
      if (!mounted) return false;

      // 📝 [DRAFT-GATE] 확정한 원문만 재료가 된다.
      if (!historyGenerationAllowed(roomData)) {
        setState(() => _mySpeechError = '먼저 대화를 최종 확정해 주세요');
        return false;
      }

      final mode = _inferHistoryMode(roomData);
      _cachedRoomMode = mode;
      if (!_supportsSpeechPractice(mode)) {
        setState(() => _mySpeechError = '이 방에서는 만들 수 없습니다');
        return false;
      }

      final labels = await _resolveHistoryExpandLabels(roomData);
      if (!mounted) return false;

      var mySpeech = _historyString(roomData, 'my_speech');
      if (_canReuseStoredMySpeech(roomData, mySpeech, labels)) {
        final stored = _historyString(roomData, 'native_english');
        setState(() {
          _mySpeech = mySpeech;
          _nativeEnglish =
              _canReuseStoredNativeEnglish(roomData, stored, mySpeech)
                  ? stored
                  : '';
        });
        return true;
      }

      // ESSAY "다시 시도"가 빈 키로 같은 실패만 되풀이하지 않게.
      await _ensureApiKey();
      if (!mounted) return false;
      final result = await MySpeechBuilder.build(
        apiKey: _apiKey,
        turns: _speechTranscriptTurns(),
        targetLang: _sessionTargetLangName(),
        userLabel: labels['userLabel'] ?? '',
        partnerLabel: labels['partnerLabel'] ?? '',
        situation: labels['situation'] ?? '',
        onLog: (tag, message) => debugPrint('$tag $message'),
      );
      if (!mounted) return false;
      if (!result.isUsable) {
        setState(() => _mySpeechError = _speechFailureMessage(result.failure));
        return false;
      }
      mySpeech = result.text;
      setState(() {
        _mySpeech = mySpeech;
        // 새로 만든 My English에는 짝이 없다. 옛 Native English를 그대로
        // 걸어 두면 서로 다른 두 생각이 한 쌍인 척한다.
        _nativeEnglish = '';
        _practicingNativeEnglish = false;
        _nativeEnglishUnits = <String>[];
        _nativeEnglishUnitIdx = -1;
      });
      try {
        await widget.historyDoc.update(<String, dynamic>{
          'my_speech': mySpeech,
          'native_english': FieldValue.delete(),
          'native_english_schema_version': FieldValue.delete(),
          'speech_schema_version': _kSpeechSchemaVersion,
          'speech_generated_at': FieldValue.serverTimestamp(),
          'speech_user_label': labels['userLabel'],
          'speech_partner_name': labels['partnerLabel'],
          'speech_partner_type': labels['partnerType'],
          'has_practice': true,
        });
      } catch (e) {
        debugPrint('[MY-ENGLISH] cache write $e');
      }
      return true;
    } catch (e) {
      debugPrint('[MY-ENGLISH] $e');
      if (mounted) setState(() => _mySpeechError = '오류: $e');
      return false;
    } finally {
      if (mounted) setState(() => _isBuildingMySpeech = false);
    }
  }

  /// 훈련 중 X는 방을 닫지 않고 **학습 경로 고르는 자리로** 돌아간다.
  /// 어느 경로에서 나가든 같은 자리로 돌아와야 셋이 나란해 보인다.
  void _backToStudySelect() {
    ++_practicePlaybackRequest;
    _releasePracticeOriginalVoice();
    _stopTutorPlayback();
    _stopAutoVADRecording();
    _utteranceSafetyTimer?.cancel();
    _stopDeepgramListening();
    unawaited(_stopP3Shadowing(resetSelection: true));
    _echoingOverlayTimer?.cancel();
    audioPlayer.stop();
    if (!mounted) return;
    setState(() {
      _phase = ShadowingPhase.studySelect;
      _isListening = false;
      _isPlayingFullUser = false;
      _isPlayingFullAI = false;
      _isReplayMode = false;
      _aiChunkPlaying = false;
      _aiChunkLoading = false;
      _currentChunkIdx = 0;
    });
  }

  /// MY ENGLISH / NATIVE ENGLISH 카드 하나를 골라 훈련으로 들어간다.
  void _openSpeechStage(SentenceVariant variant) {
    _selectedVariant = variant;
    _goToChunkPractice();
  }

  /// 고른 문장으로 Speaking Practice(에코잉·쉐도잉)를 연다.
  ///
  /// ⚠️ 여기서 `_selectedVariant`를 손대지 않는다. 어느 카드를 눌렀는지는
  ///    [_openSpeechStage]가 이미 정해 두었고, 여기서 다시 덮으면 NATIVE
  ///    ENGLISH를 눌러도 MY ENGLISH가 열린다.
  void _goToChunkPractice() {
    if (!mounted) return;
    _silenceTimer?.cancel();
    try {
      appAudioRecorder.stop();
    } catch (_) {}
    audioPlayer.stop();
    _echoingOverlayTimer?.cancel();
    unawaited(_stopP3Shadowing(resetSelection: true));
    if (mounted) {
      setState(() {
        _isAutoRecording = false;
        _showRetryHint = false;
        _currentChunkIdx = -1;
        _phase = ShadowingPhase.chunkPractice;
        // 첫 진입에서도 어느 칸도 선택되지 않은 상태가 없게 맞춘다.
        _coerceP3VoiceForMode();
        _applyP3Lock();
        // 🎤 [P3-SPEAK] 새 세션으로 연다. 이전 녹음은 남기지 않는다 —
        //   AI 원본 TTS 캐시는 그대로 재사용된다.
        _p3Stage = P3Stage.idle;
        _p3Error = null;
        _p3UserSpeaking = false;
      });
      unawaited(_stopP3Shadowing(resetSelection: true));
    }
  }

  /// 🏫 [SR] 공부방 목록으로 가는 알약. 설정 페이지·대화방에 단 것과 같다.
  ///
  /// 자리를 내주고 간다(`pushReplacement`) — 이 방은 열려 있는 동안 과금이
  /// 돌아서, 방이 정리되어야 차감이 멈춘다.
  Widget _buildStudyRoomPill() {
    return Tooltip(
      message: _surfaceCopy['studyRoom'],
      child: GestureDetector(
        onTap: () => context.pushReplacementNamed('ChatHistory'),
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
}

// 📦 [Box 24: API Brain - 쉐도잉 포맷팅용 HTTP 통신 정적 클래스]
class ShadowingBrain {
  static final http.Client client = http.Client();

  static Future<String> formatForSlowRhythm(
      String apiKey, String rawText) async {
    try {
      Uri uri = SecureAiGateway.openAiUri('/v1/chat/completions');
      String systemPrompt = '''Role: 너는 영어 학습 앱의 '쉐도잉 텍스트 에디터'이다.
사용자가 입력한 영문을 OpenAI tts-1 모델이 읽기에 가장 적합한 '아주 느리고 리듬감 있는 텍스트'로 재구성한다.
Core Objective:
인위적인 속도 조절(speed) 없이, 오직 텍스트 포맷팅만으로 발화 속도를 늦추고 또박또박 끊어 읽게 만든다.
Formatting Rules (Strict):
1. Micro-Chunking: 문장을 2~3단어 단위의 아주 짧은 의미 군으로 잘게 쪼개고, 그 사이에 무조건 쉼표(,)를 삽입하라. 의미 경계가 강한 곳(전치사구, 접속사, 부사절 시작 등)에는 쉼표를 중첩(,, )하여 더 깊은 휴지를 만들어라.
2. Expanding Contractions: 모든 축약어(I'm, don't, can't 등)는 완전한 형태(I am, do not, cannot 등)로 풀어서 써라.
숫자도 스펠링으로 풀어 써라.
3. Deep Pause Markers: 쉼표(,) 뒤에는 반드시 두 번의 줄바꿈(\\n\\n)을 넣어 TTS가 물리적으로 길게 쉬도록 만들어라. 특히 강조할 경계에는 쉼표 뒤에 마침표를 추가(,. )하거나 쉼표를 중첩(,, )한 뒤 줄바꿈(\\n\\n)을 삽입하여 TTS가 가장 깊게 쉬어가도록 유도하라.
예시 패턴: "I went,. \\n\\nto the store,, \\n\\nbecause I needed,. \\n\\nsome time, \\n\\nto think."
4. Neutral Tone: 대문자 강조나 느낌표(!)를 쓰지 말고, 오직 쉼표(,)와 마침표(.)만 사용하여 감정 없이 평탄하고 또박또박하게(deliberate and slow) 읽히도록 유도하라.
5. Output ONLY the formatted text. Do not add any extra explanations.''';

      var res = await client
          .post(uri,
              headers: {
                'Authorization': 'Bearer $apiKey',
                'Content-Type': 'application/json; charset=utf-8'
              },
              body: jsonEncode({
                'model': kPostProcessModel,
                'reasoning_effort': kPostProcessReasoningEffort,
                'messages': [
                  {'role': 'system', 'content': systemPrompt},
                  {'role': 'user', 'content': rawText}
                ]
              }))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        var data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['choices'][0]['message']['content'].toString().trim();
      }
    } catch (e) {
      debugPrint("[ShadowingBrain] $e");
    }
    return rawText;
  }
}

// 📦 [Box 24-B: 디스크 TTS 캐시 헬퍼]
class _AudioDiskCache {
  static Future<File> _fileFor(String historyId, String key) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/tts_cache/$historyId');
    await folder.create(recursive: true);
    return File('${folder.path}/$key');
  }

  static Future<Uint8List?> read(String historyId, String key) async {
    if (historyId.isEmpty) return null;
    try {
      final file = await _fileFor(historyId, key);
      if (await file.exists()) return await file.readAsBytes();
    } catch (e) {
      debugPrint('[_AudioDiskCache.read] $e');
    }
    return null;
  }

  static Future<void> write(
      String historyId, String key, Uint8List bytes) async {
    if (historyId.isEmpty) return;
    try {
      final file = await _fileFor(historyId, key);
      await file.writeAsBytes(bytes);
    } catch (e) {
      debugPrint('[_AudioDiskCache.write] $e');
    }
  }

  /// 방을 지울 때 그 방의 오디오 폴더도 같이 지운다. 방이 사라지면 이
  /// historyId는 다시 매칭될 일이 없어, 남겨두면 회수 불가능한 고아가 된다.
  static Future<void> clearRoom(String historyId) async {
    if (historyId.isEmpty) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/tts_cache/$historyId');
      if (await folder.exists()) await folder.delete(recursive: true);
    } catch (e) {
      debugPrint('[_AudioDiskCache.clearRoom] $e');
    }
  }
}

// 📦 [Box 25: enum + PracticeChunk 모델 클래스]
enum ShadowingPhase {
  idle,

  /// 학습 경로 셋을 나란히 고르는 자리. History Study의 첫 화면이다.
  studySelect,

  /// PRACTICE — 역할 교환 대화 연습.
  turnPractice,

  /// MY ENGLISH · NATIVE ENGLISH 훈련(Echoing / Shadowing).
  /// 이름은 옛것이다 — 지금 이 자리는 청크를 쓰지 않는다.
  chunkPractice,
}

/// 두 학습 문장. 화면 이름은 MY ENGLISH / NATIVE ENGLISH다.
enum SentenceVariant { mySpeech, nativeEnglish }

/// 다음 페이지로 간다는 것을 눈에 띄게 하는 깜박이는 >.
class _BlinkingChevron extends StatefulWidget {
  const _BlinkingChevron({required this.color});

  final Color color;

  @override
  State<_BlinkingChevron> createState() => _BlinkingChevronState();
}

class _BlinkingChevronState extends State<_BlinkingChevron>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.2, end: 1.0).animate(_controller),
      child: Icon(Icons.chevron_right_rounded, color: widget.color, size: 26),
    );
  }
}

/// 🔒 [P3-LOCK] 한 모드에 묶인 설정. 에코잉은 반복, 쉐도잉은 속도를 든다.
class _P3ModeLock {
  const _P3ModeLock({required this.voice, this.repeat, this.speed});

  final String voice;
  final int? repeat;
  final double? speed;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'voice': voice,
        if (repeat != null) 'repeat': repeat,
        if (speed != null) 'speed': speed,
      };

  static _P3ModeLock? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final voice = raw['voice'];
    if (voice is! String || voice.isEmpty) return null;
    final repeat = raw['repeat'];
    final speed = raw['speed'];
    return _P3ModeLock(
      voice: voice,
      repeat: repeat is num ? repeat.toInt() : null,
      speed: speed is num ? speed.toDouble() : null,
    );
  }
}

enum P3PracticeMode { echoing, shadowing }

/// 🎤 [P3-SPEAK] 말하기 연습의 단계. bool 조합으로 단계를 짐작하지 않는다.
enum P3Stage {
  idle,
  preparing,
  breathListen,
  breathEcho,
  fullEchoListen,
  fullEchoRecord,
  fullShadowRecord,
  compare,
}

class PracticeChunk {
  final String text;
  final String? korean; // 🆕 [KO-FRAG] 영어어순 직독 한국어 조각 (없으면 null)
  Uint8List? aiAudio;
  String? userRecordPath;
  bool isDone;

  PracticeChunk({
    required this.text,
    this.korean,
    this.aiAudio,
    this.userRecordPath,
    this.isDone = false,
  });
}

class _LangIconPainter extends CustomPainter {
  /// 0=원문+배울글, 1=배울글만, 2=원문만.
  /// 그림에 적히는 글자는 'T' 둘이라 언어 이름을 타지 않는다.
  final int mode;
  const _LangIconPainter({required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);

    canvas
        .clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r)));

    // ── 배경 ──
    // mode 0: 파란 투톤, mode 1: 하단 파란+상단 어둡게, mode 2: 상단 파란+하단 어둡게
    if (mode == 0) {
      // 밝은 파란 전체
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = const Color(0xFF1E7DB5));
      // 짙은 파란 삼각형 (하단 우측)
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.05, size.height)
          ..lineTo(size.width, size.height * 0.05)
          ..lineTo(size.width, size.height)
          ..close(),
        Paint()..color = const Color(0xFF0B4870),
      );
    } else if (mode == 1) {
      // 배울글만: 상단(원문) 어둡게, 하단(배울글) 파란
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = const Color(0xFF2A2A2A));
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.05, size.height)
          ..lineTo(size.width, size.height * 0.05)
          ..lineTo(size.width, size.height)
          ..close(),
        Paint()..color = const Color(0xFF0B4870),
      );
    } else {
      // 원문만: 상단(원문) 파란, 하단(배울글) 어둡게
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = const Color(0xFF1E7DB5));
      canvas.drawPath(
        Path()
          ..moveTo(size.width * 0.05, size.height)
          ..lineTo(size.width, size.height * 0.05)
          ..lineTo(size.width, size.height)
          ..close(),
        Paint()..color = const Color(0xFF2A2A2A),
      );
    }

    // ── 대각선 ──
    canvas.drawLine(
      Offset(size.width * 0.04, size.height * 0.96),
      Offset(size.width * 0.96, size.height * 0.04),
      Paint()
        ..color = const Color(0xFFD4AF37)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // ── 원형 테두리 ──
    canvas.drawCircle(
      center,
      r - 1.5,
      Paint()
        ..color = const Color(0xFFD4AF37)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // ── 상단 좌측 "T" (원문 = ChatLang) ──
    final bool origActive = (mode == 0 || mode == 2);
    _drawText(canvas, 'T', Offset(size.width * 0.09, size.height * 0.06),
        size.width * 0.34, origActive ? Colors.white : const Color(0x44FFFFFF));

    // ── 상단 우측: 빨간 점(활성) 또는 X(비활성) ──
    if (origActive) {
      final dotC = Offset(size.width * 0.63, size.height * 0.23);
      final dotR = size.width * 0.105;
      canvas.drawCircle(dotC, dotR, Paint()..color = const Color(0xFFE03030));
      canvas.drawCircle(
          dotC, dotR * 0.45, Paint()..color = const Color(0xFFFF6060));
      canvas.drawCircle(
          dotC,
          dotR,
          Paint()
            ..color = const Color(0xBBFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8);
    } else {
      // 원어 숨김 X
      final xPaint = Paint()
        ..color = Colors.redAccent.withValues(alpha: 0.65)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(size.width * 0.53, size.height * 0.11),
          Offset(size.width * 0.74, size.height * 0.32), xPaint);
      canvas.drawLine(Offset(size.width * 0.74, size.height * 0.11),
          Offset(size.width * 0.53, size.height * 0.32), xPaint);
    }

    // ── 하단 우측 "T" (배울글 = LearnLang) ──
    final bool targetActive = (mode == 0 || mode == 1);
    _drawText(
        canvas,
        'T',
        Offset(size.width * 0.55, size.height * 0.58),
        size.width * 0.34,
        targetActive ? Colors.white : const Color(0x44FFFFFF));

    // ── 하단 좌측: 타겟 비활성일 때 X 표시 ──
    if (!targetActive) {
      final xPaint = Paint()
        ..color = Colors.redAccent.withValues(alpha: 0.65)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(size.width * 0.27, size.height * 0.65),
          Offset(size.width * 0.48, size.height * 0.86), xPaint);
      canvas.drawLine(Offset(size.width * 0.48, size.height * 0.65),
          Offset(size.width * 0.27, size.height * 0.86), xPaint);
    }
  }

  void _drawText(
      Canvas canvas, String text, Offset offset, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              height: 1.0)),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_LangIconPainter old) => old.mode != mode;
}
