import '/custom_code/services/system_ui_language.dart';
import 'package:flutter/material.dart';
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/api_requests/api_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'flutter_flow/flutter_flow_util.dart';
import '/custom_code/services/other_chat_language.dart';

class FFAppState extends ChangeNotifier {
  static FFAppState _instance = FFAppState._internal();

  factory FFAppState() {
    return _instance;
  }

  FFAppState._internal();

  static void reset() {
    _instance = FFAppState._internal();
    AppUiLanguage.instance.setGuestConversationLanguage(null);
    AppUiLanguage.instance.setConversationLanguage('');
  }

  Future initializePersistedState() async {
    prefs = await SharedPreferences.getInstance();
    _safeInit(() {
      final saved = prefs.getString('ff_targetLang')?.trim() ?? '';
      _targetLang = saved;
    });
    _safeInit(() {
      _tone = prefs.getString('ff_tone') ?? _tone;
    });
    _safeInit(() {
      _aiStyle = prefs.getString('ff_aiStyle') ?? _aiStyle;
    });
    _safeInit(() {
      _voiceTier = prefs.getString('ff_voiceTier') ?? _voiceTier;
    });
    _safeInit(() {
      _otherChatLang = prefs.getString('ff_otherChatLang') ?? '';
      _otherChatLangCode = prefs.getString('ff_otherChatLangCode') ?? '';
    });
    _safeInit(() {
      _aiVoice = prefs.getString('ff_aiVoice') ?? _aiVoice;
    });
    _safeInit(() {
      _aiRole = prefs.getString('ff_aiRole') ?? _aiRole;
    });
    _safeInit(() {
      final saved = prefs.getString('ff_chatLang')?.trim() ?? '';
      if (saved.isNotEmpty || prefs.containsKey('ff_chatLang')) {
        _chatLang = saved;
        return;
      }

      // One-time migration for installations saved before Chat Lang was
      // named consistently. Write the new key before removing the old one so
      // an interrupted migration never loses the user's choice.
      final legacy = prefs.getString('ff_nativeLang')?.trim() ?? '';
      _chatLang = legacy;
      prefs.setString('ff_chatLang', legacy);
      prefs.remove('ff_nativeLang');
    });
    _safeInit(() {
      _aiLevel = prefs.getString('ff_aiLevel') ?? _aiLevel;
    });
    _safeInit(() {
      _inviterUid = prefs.getString('ff_inviterUid') ?? _inviterUid;
    });
    _safeInit(() {
      _isGuestSession = prefs.getBool('ff_isGuestSession') ?? _isGuestSession;
    });
    _safeInit(() {
      _hasLinkedAccount =
          prefs.getBool('ff_hasLinkedAccount') ?? _hasLinkedAccount;
    });
    _safeInit(() {
      _duoRoomId = prefs.getString('ff_duoRoomId') ?? _duoRoomId;
    });
    _safeInit(() {
      _tasteTrialUid = prefs.getString('ff_tasteTrialUid') ?? _tasteTrialUid;
    });
    _safeInit(() {
      _pendingInviteType =
          prefs.getString('ff_pendingInviteType') ?? _pendingInviteType;
    });
    _safeInit(() {
      _duoGuestClaim = prefs.getString('ff_duoGuestClaim') ?? _duoGuestClaim;
    });
    _safeInit(() {
      _lastAuthProvider =
          prefs.getString('ff_lastAuthProvider') ?? _lastAuthProvider;
    });
    _uiChoice = prefs.getString(uiChoiceKey) ?? '';
    // The old schema seeded Chat Lang automatically. It cannot distinguish an
    // actual user choice. Preserve the stored speech/learning preferences and
    // wait for the next explicit selection or Enter instead of guessing.
    _uiOtherDetected = false;
    _syncConversationUiLanguage();
  }

  void update(VoidCallback callback) {
    callback();
    notifyListeners();
  }

  late SharedPreferences prefs;

  bool _isRecording = false;
  bool get isRecording => _isRecording;
  set isRecording(bool value) {
    _isRecording = value;
  }

  List<ChatMessageStruct> _chatHistory = [];
  List<ChatMessageStruct> get chatHistory => _chatHistory;
  set chatHistory(List<ChatMessageStruct> value) {
    _chatHistory = value;
  }

  void addToChatHistory(ChatMessageStruct value) {
    chatHistory.add(value);
  }

  void removeFromChatHistory(ChatMessageStruct value) {
    chatHistory.remove(value);
  }

  void removeAtIndexFromChatHistory(int index) {
    chatHistory.removeAt(index);
  }

  void updateChatHistoryAtIndex(
    int index,
    ChatMessageStruct Function(ChatMessageStruct) updateFn,
  ) {
    chatHistory[index] = updateFn(_chatHistory[index]);
  }

  void insertAtIndexInChatHistory(int index, ChatMessageStruct value) {
    chatHistory.insert(index, value);
  }

  String _selectedRole = '';
  String get selectedRole => _selectedRole;
  set selectedRole(String value) {
    _selectedRole = value;
  }

  int _selectedEpisode = 0;
  int get selectedEpisode => _selectedEpisode;
  set selectedEpisode(int value) {
    _selectedEpisode = value;
  }

  /// 빈 값은 아직 선택하지 않은 상태이며, 로비에서 Select로 표시한다.
  /// 사용자가 고른 값은 setter를 통해 SharedPreferences에 보존된다.
  String _targetLang = '';
  String get targetLang => _targetLang;
  set targetLang(String value) {
    _targetLang = value;
    prefs.setString('ff_targetLang', value);
  }

  /// Formal
  String _tone = 'Formal';
  String get tone => _tone;
  set tone(String value) {
    _tone = value;
    prefs.setString('ff_tone', value);
  }

  /// AI response style selected in the lobby.
  String _aiStyle = 'Standard';
  String get aiStyle => _aiStyle;
  set aiStyle(String value) {
    _aiStyle = value;
    prefs.setString('ff_aiStyle', value);
  }

  /// 로비에서 고른 음성 등급(`premium` / `basic`). `voice_tier.dart`가 읽는다.
  String _voiceTier = 'premium';
  String get voiceTier => _voiceTier;
  set voiceTier(String value) {
    _voiceTier = value;
    prefs.setString('ff_voiceTier', value);
  }

  /// 남은 시간 (초)
  int _remainingTime = 0;
  int get remainingTime => _remainingTime;
  set remainingTime(int value) {
    _remainingTime = value;
  }

  /// remainingTime을 Firestore에서 최초 로드했는지 여부.
  /// false인 동안 UI는 숫자 대신 로딩 표시를 해야 한다.
  bool _remainingTimeLoaded = false;
  bool get remainingTimeLoaded => _remainingTimeLoaded;
  set remainingTimeLoaded(bool value) {
    _remainingTimeLoaded = value;
  }

  /// Firestore fetch가 완료되고 실제로 0(또는 그 이하)임이 확정된 경우에만 true.
  /// 로딩 중에는 이 값이 true가 되지 않아야 한다.
  bool get hasConfirmedZeroTime => remainingTimeLoaded && remainingTime <= 0;

  /// 로딩 완료 후 실제로 사용할 시간이 있는 경우에만 true.
  bool get hasConfirmedPositiveTime => remainingTimeLoaded && remainingTime > 0;

  String _secureApiKey = '';
  String get secureApiKey => _secureApiKey;
  set secureApiKey(String value) {
    _secureApiKey = value;
  }

  String _aiVoice = 'echo';
  String get aiVoice => _aiVoice;
  set aiVoice(String value) {
    _aiVoice = value;
    prefs.setString('ff_aiVoice', value);
  }

  String _aiRole = '';
  String get aiRole => _aiRole;
  set aiRole(String value) {
    _aiRole = value;
    prefs.setString('ff_aiRole', value);
  }

  /// 사용자가 실제로 말하고 듣는 Chat Lang이다. 배우는 언어는
  /// [targetLang]이다. 신규 사용자와 비어 있는 저장값은 아직 선택하지
  /// 않은 상태이다.
  /// 로비 진입 전에는 Select로 보이고, 사용자가 고른 값은 보존된다.
  String _chatLang = '';
  String _uiOwner = 'guest';
  String get uiChoiceKey => 'ff_uiConversation.$_uiOwner';
  String _uiChoice = '';
  bool _uiOtherDetected = false;
  bool get uiConversationConfirmed => _uiChoice.isNotEmpty;
  int _languageGeneration = 0;
  int get languageGeneration => _languageGeneration;
  void invalidateLanguageDetection() {
    _languageGeneration++;
  }

  // Never infer a UI selection from legacy device-wide speech preferences.
  void bindUiAccount(String? uid, {bool anonymous = false}) {
    final owner = uid == null || uid.isEmpty
        ? 'guest'
        : '${anonymous ? 'guest' : 'member'}.$uid';
    if (_uiOwner == owner) return;
    _uiOwner = owner;
    invalidateLanguageDetection();
    _uiChoice = prefs.getString(uiChoiceKey) ?? '';
    _uiOtherDetected = false;
    _syncConversationUiLanguage();
  }

  String get uiConversationLanguage {
    if (_uiChoice != kOtherChatLanguage) return _uiChoice;
    return _uiOtherDetected && _otherChatLang.isNotEmpty
        ? _otherChatLang
        : kOtherChatLanguage;
  }

  void _syncConversationUiLanguage() =>
      AppUiLanguage.instance.setConversationLanguage(uiConversationLanguage);

  void confirmConversationUiLanguage({bool resetOtherDetection = false}) {
    if (_chatLang.trim().isEmpty) return;
    invalidateLanguageDetection();
    _uiChoice = _chatLang;
    if (resetOtherDetection) _uiOtherDetected = false;
    prefs.setString(uiChoiceKey, _uiChoice);
    _syncConversationUiLanguage();
  }

  void selectConversationLanguage(String value) {
    chatLang = value;
    confirmConversationUiLanguage(resetOtherDetection: true);
  }

  /// 실제로 말하는 언어 이름. 로비에서 "기타 언어"(`'Other'`)를 골랐으면
  /// 첫 마디에서 판정해 둔 언어(없으면 폰 시스템 언어로 짐작)를 돌려준다
  /// — 프롬프트·히스토리·음성은 'Thai' 같은 진짜 이름을 받아야 한다.
  /// 로비 목록처럼 저장값 자체가 필요한 곳은 [chatLangRaw]를 쓴다.
  String get chatLang {
    if (_chatLang != kOtherChatLanguage) return _chatLang;
    return _otherChatLang.isNotEmpty
        ? _otherChatLang
        : otherLanguageDeviceGuess().name;
  }

  /// 로비에 저장된 값 그대로(`'Other'` 포함).
  String get chatLangRaw => _chatLang;
  set chatLang(String value) {
    invalidateLanguageDetection();
    if (_chatLang != value) _uiOtherDetected = false;
    _chatLang = value;
    prefs.setString('ff_chatLang', value);
    _syncConversationUiLanguage();
  }

  /// 🌍 [OTHER-LANG] "기타 언어"로 판정된 실제 언어(영문 이름·ISO 코드).
  String _otherChatLang = '';
  String get otherChatLang => _otherChatLang;
  set otherChatLang(String value) {
    _otherChatLang = value;
    _uiOtherDetected =
        _chatLang == kOtherChatLanguage && value.trim().isNotEmpty;
    prefs.setString('ff_otherChatLang', value);
    _syncConversationUiLanguage();
  }

  String _otherChatLangCode = '';
  String get otherChatLangCode => _otherChatLangCode.isNotEmpty
      ? _otherChatLangCode
      : otherLanguageDeviceGuess().code;
  set otherChatLangCode(String value) {
    _otherChatLangCode = value;
    prefs.setString('ff_otherChatLangCode', value);
  }

  String _aiLevel = 'Ⅰ';
  String get aiLevel => _aiLevel;
  set aiLevel(String value) {
    _aiLevel = value;
    prefs.setString('ff_aiLevel', value);
  }

  int _currentMode = 0;
  int get currentMode => _currentMode;
  set currentMode(int value) {
    _currentMode = value;
  }

  bool _isGuestSession = false;
  bool get isGuestSession => _isGuestSession;
  set isGuestSession(bool value) {
    _isGuestSession = value;
    prefs.setBool('ff_isGuestSession', value);
  }

  /// 🍬 [TASTE] 맛보기를 시작한 익명 계정 uid(`taste_trial.dart`). 판정은
  ///   "지금 익명이고 이 uid와 같은가"로 한다 — 가입하면 저절로 맛보기가 끝난다.
  String _tasteTrialUid = '';
  String get tasteTrialUid => _tasteTrialUid;
  set tasteTrialUid(String value) {
    _tasteTrialUid = value;
    prefs.setString('ff_tasteTrialUid', value);
  }

  bool _hasLinkedAccount = false;
  bool get hasLinkedAccount => _hasLinkedAccount;
  set hasLinkedAccount(bool value) {
    _hasLinkedAccount = value;
    prefs.setBool('ff_hasLinkedAccount', value);
  }

  String _inviterUid = '';
  String get inviterUid => _inviterUid;
  set inviterUid(String value) {
    _inviterUid = value;
    prefs.setString('ff_inviterUid', value);
  }

  String _duoRoomId = '';
  String get duoRoomId => _duoRoomId;
  set duoRoomId(String value) {
    _duoRoomId = value;
    prefs.setString('ff_duoRoomId', value);
  }

  String _pendingInviteType = '';
  String get pendingInviteType => _pendingInviteType;
  set pendingInviteType(String value) {
    _pendingInviteType = value;
    prefs.setString('ff_pendingInviteType', value);
  }

  /// Duo 게스트로 대화한 흔적(JSON 한 줄). **기기에만 남는다.**
  ///
  /// 익명으로 초대받아 대화한 사람이 끝나고 자기 기존 계정으로 로그인하면
  /// uid가 바뀌어 방금 그 대화가 안 보인다. 그때 어느 통화의 누구였는지를
  /// 증명할 유일한 값이라 [duoRoomId]와 따로 둔다 — 그쪽은 입장하는 순간
  /// 지워진다. 읽고 쓰는 곳은 `services/duo_guest_handoff.dart` 하나다.
  String _duoGuestClaim = '';
  String get duoGuestClaim => _duoGuestClaim;
  set duoGuestClaim(String value) {
    _duoGuestClaim = value;
    prefs.setString('ff_duoGuestClaim', value);
  }

  String _lastAuthProvider = '';
  String get lastAuthProvider => _lastAuthProvider;
  set lastAuthProvider(String value) {
    _lastAuthProvider = value;
    prefs.setString('ff_lastAuthProvider', value);
  }
}

void _safeInit(Function() initializeField) {
  try {
    initializeField();
  } catch (_) {}
}

Future _safeInitAsync(Function() initializeField) async {
  try {
    await initializeField();
  } catch (_) {}
}
