import '../services/private_duo_lease.dart';
import '/custom_code/services/duo_original_voice_help.dart';
import '/custom_code/services/extra_ui_copy.dart';
import '/custom_code/widgets/sv_design.dart';
import '/custom_code/services/ai_duo_reply_transport.dart';
import '/custom_code/services/openai_connection_pool.dart';
import '/custom_code/services/taste_trial.dart';
import '/custom_code/services/secure_ai_gateway.dart';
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

import 'dart:async';
import '/custom_code/services/ai_board_invite.dart';
import '/custom_code/services/ai_duo_interpreter_turns.dart';
import '/custom_code/services/ai_duo_voice_level.dart';
import '/custom_code/services/ai_duo_barge_in.dart';
import '/custom_code/services/ai_duo_listening_copy.dart';
import '/custom_code/services/ai_duo_study_policy.dart';
import '/custom_code/services/guest_funnel.dart';
import '/custom_code/services/duo_exit_history.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '/custom_code/actions/billing_ticker.dart';
import '/custom_code/actions/billing_idle_mixin.dart';
// 진단 로그를 개발 빌드에서만 남기기 위한 것. 이 파일의 다른 import들과
// 이름이 겹쳐 `kDebugMode`가 그냥은 안 잡히므로 접두사로 가져온다.
import 'package:flutter/foundation.dart' as foundation;
import '/custom_code/services/transcript_text_clean.dart';
import '/custom_code/services/completion_budget.dart';
import '/custom_code/services/duo_direct_audio.dart';
import '/custom_code/services/duo_ice_config.dart';
import '/custom_code/services/duo_partner_echo.dart';
import '/custom_code/services/duo_call_resolution.dart';
import '/custom_code/services/duo_interpreter_protocol.dart';
import '/custom_code/services/duo_interpreter_callable.dart';
import '/custom_code/services/duo_original_voice.dart';
import '/custom_code/services/history_finalize.dart';
import '/custom_code/services/duo_transcript_gate.dart';
import '/custom_code/services/duo_stt_ab_probe.dart';
import '/custom_code/services/duo_final_transcription_runner.dart';
import '/custom_code/services/duo_socket_pcm_capture.dart';
import '/custom_code/services/duo_stt_pipeline.dart';
import '/custom_code/services/debug_stt_inject.dart';
import '/custom_code/widgets/lobby_master.dart' show LobbyBrain;
import '/custom_code/services/duo_utterance_capture.dart';
import '/custom_code/services/openai_transcribe_service.dart';
import '/custom_code/services/pcm_audio_utils.dart'
    show kStealthVoxSttSampleRate;
import '/custom_code/services/duo_interp_pcm_player.dart';
import '/custom_code/services/origin_language_session.dart'
    show
        detectOriginScript,
        textIsLanguage,
        // 🌐 [INTERP-ORIGIN] 만능 통역의 첫 발화 언어 판정. 서클톡·시나리오톡이
        //   쓰는 것과 **같은 물건**이다 — 언어 상태를 새로 만들지 않는다.
        resolveOriginFromFirstUtterance,
        OriginLanguageSession;
// 🌐 언어별 확인 문구. 3모드가 같은 표를 쓴다 — 문구표를 새로 만들지 않는다.
import 'first_utterance_context_judge.dart'
    show originLanguageCheckPromptLine, originLanguageResetHintLine;
// 🆔 테스트 기기를 Remote Config 조건으로 고르는 데 쓰는 설치본 ID.
import 'package:firebase_app_installations/firebase_app_installations.dart';
import '/custom_code/services/duo_interp_pending_sends.dart';
import '/custom_code/services/duo_interp_retry.dart';
import '/custom_code/services/duo_pcm_relay_client.dart';
// 📞 직접 대화의 새 통화 경로. **직접 대화에서만 만든다** — 만능 통역은
// 원음을 보내지 않으므로 이 파일에 닿을 일이 없다.
import '/custom_code/services/duo_webrtc_call.dart';
// 🎙️ 마이크를 두 번 열지 않기 위한 통로. WebRTC가 잡은 PCM을 전사로 흘린다.
// 🔊 통역 경로에서 스피커폰을 켜는 데만 쓴다(`Helper`). 통화 자체는
// `DuoWebrtcCall`이 감싸고 있어 위젯이 WebRTC를 직접 다루지 않는다.
import 'package:flutter_webrtc/flutter_webrtc.dart' show Helper;
import '/custom_code/services/duo_webrtc_mic_tap.dart'
    show DuoWebrtcMicTap, kDuoSttPcmSourceWebrtcMic, kDuoMicTapSampleRate;
// 🌊 만능 통역의 번역 스트리밍 — 읽어도 되는 구절을 떼는 자리와 그 시각표.
import '/custom_code/services/duo_speech_chunker.dart';
import '/custom_code/services/duo_interp_latency.dart';
import '/custom_code/services/openai_streaming_transcribe_session.dart';
// 상대 발화 재생은 Circle Talk과 **같은 재생기 한 벌**을 쓴다. tts-1 PCM을
// 받는 대로 트는 구조라, mp3를 다 받고 재생하던 예전 경로보다 첫 소리가 빠르다.
import '/custom_code/services/tts_adapter.dart';
import '/custom_code/services/voice_ids.dart';
import 'duo_stage.dart';
// 마이크 캡처는 Circle Talk과 **같은 구현 한 벌**을 쓴다. 복제하면 sample rate ·
// 권한 · 종료 처리가 두 군데로 갈라진다.
import 'routine_mode_circle_talk.dart' show PreparedAudioCapture;
// 공부방 표시 여부. 정돈에서 빠진 줄은 지우지 않고 이 상태만 바꾼다.
import '/custom_code/services/duo_study_state.dart';
import '/custom_code/services/origin_pcm_store.dart';
import '/custom_code/services/origin_restoration.dart';
// 익명 게스트가 끝나고 자기 계정으로 돌아왔을 때 이 통화를 되찾을 표.
import '/custom_code/services/duo_guest_handoff.dart';
// 통화가 끝난 게스트가 방금 한 대화를 보는 자리.
import 'duo_guest_study_page.dart';
import 'duo_board_sheet.dart';
import '/custom_code/services/duo_board_host_presence.dart';
import '/custom_code/services/duo_board_human_preference.dart';
import '/custom_code/services/duo_board_preference.dart';
import '/custom_code/services/duo_board_service.dart';
import '/custom_code/services/duo_board_push_service.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '/custom_code/services/duo_history_handoff_ticket.dart';
import '/custom_code/services/history_text_model.dart';
import '/custom_code/services/duo_canonical.dart';
import '/custom_code/services/origin_surface_localization.dart';
import '/custom_code/services/duo_invite_localization.dart';
import '/custom_code/services/duo_buddy_localization.dart';
import '/custom_code/services/study_access.dart' show DuoPartnerPays;
import '/custom_code/services/system_ui_language.dart';
import '../services/voice_tier.dart';
import '../services/duo_billing_policy.dart';
import '../services/other_chat_language.dart';

// ============================================================================
// 🗣️ [DUO-MODE] Duo는 두 가지 방식으로 갈린다. **통신 로직 자체가 다르다** —
// 이름만 다른 두 화면이 아니다.
//
//   direct      — 사람 목소리 그대로 오가는 통화. AI가 끼지 않는다.
//                 마이크 PCM을 릴레이(`duo_pcm_relay_client`)로 보내고, 같은
//                 PCM을 전사에도 흘려 History용 텍스트만 뒤에서 만든다.
//                 → 소리는 실시간, 글자는 부산물.
//
//   interpreter — 기존 Duo. **서클톡과 같은 통신 로직이다.** 릴레이를 쓰지
//                 않는다. 내 말을 STT로 글자로 만들어 채널에 올리고, 상대
//                 글자를 받아 GPT로 번역해 TTS로 들려준다. 마이크 캡처
//                 (`PreparedAudioCapture`)·전사 세션·재생기(`TtsAdapter`)
//                 세 벌 모두 서클톡과 같은 구현을 쓴다.
//                 → 글자가 본체, 소리는 그것을 읽어 주는 것.
//
// **그래서 Replay·canonical은 direct에만 있다.** interpreter는 오간 것이
// 애초에 글자이고 상대에게 들린 것은 번역문이라, "실제로 나눈 대화를 다시
// 세운다"가 성립하지 않는다. 통화가 끝나면 세션 문서도 지운다 — 남길 공유
// 결과가 없기 때문이다(`_handleAutoSaveAndExit`의 delete 갈래).
//
// 저장 id는 이 두 문자열이다. 표시명이 바뀌어도 여기는 바꾸지 않는다.
// ============================================================================
const String kDuoModeDirect = 'direct';

// ============================================================================
// 🔀 [DUO-TRANSPORT] 직접 대화의 음성 통로
// ----------------------------------------------------------------------------
// 두 값 중 하나다. **모드(`mode`)와는 완전히 다른 축이다** — mode는 "직접
// 대화냐 만능 통역이냐"이고, 이 값은 "직접 대화의 소리를 어느 통로로
// 나르느냐"다. 만능 통역은 이 값을 아예 보지 않는다(원음을 안 보낸다).
//
//   webrtc — **정식 구조.** WebRTC P2P, 실패 시 TURN. 오디오가 앱 코드를
//            지나지 않고, 마이크도 WebRTC 것 하나만 연다(1-mic fan-out)
//   relay  — 옛 Cloud Run duo-relay. **긴급 롤백 손잡이일 뿐이다.**
//            정상 운용 경로가 아니고, 검증이 끝나면 코드째 걷어낸다
//
// Remote Config `DuoDirectTransport`가 정한다. **값이 없으면 webrtc다.**
//
// TURN이 없는 운영 환경에서 WebRTC가 붙지 않으면 기존 PCM 릴레이로 한 번
// 전환한다. 전환은 로그에 남기며, 어느 쪽이든 번역 없는 Direct 원음 통화다.
// ============================================================================
const String kDuoTransportRelay = 'relay';
const String kDuoTransportWebrtc = 'webrtc';

/// Remote Config 키. `'relay'`를 넣으면 옛 경로로 되돌린다(긴급 롤백 전용).
const String kDuoTransportRemoteConfigKey = 'DuoDirectTransport';

/// 🌊 [INTERP-STREAM] 만능 통역에서 번역을 흘려 받으며 조기 재생할 것인가.
///
/// 켜면 번역과 TTS가 시간상 겹친다. 끄면 예전처럼 번역이 다 끝난 뒤 읽는다.
///
/// **기존 경로를 지우지 않는 이유가 이 스위치다.** 두 경로의 지연을 같은
/// 빌드에서 견주려면 둘 다 살아 있어야 한다:
///   flutter build apk --dart-define=DUO_INTERP_STREAM_TTS=false
///
/// ⚠️ 직접 대화에는 아무 영향이 없다 — 거기는 번역도 TTS도 돌지 않는다.
/// ⚠️ **2026-09-03 실기기 검증에서 효과가 없어 껐다. 코드는 남긴다.**
///
/// 10턴을 재어 본 결과:
///   · `overlapped=false`가 **전부**였다 — 한 번도 겹치지 않았다
///   · `translateTotalMs − translateTtfbMs`가 55~335ms뿐이다.
///     GPT가 번역을 찔끔찔끔 주는 게 아니라 **거의 한 덩어리로 뱉는다**
///     (번역문이 50~150자라 토큰이 몇 개 안 된다). 나눌 시간 자체가 없다.
///   · 유일하게 나뉜 턴(`ttsChunks=4`)은 조각 넷이 **같은 초에** 확정됐고,
///     `totalMs=14,486ms`로 한 조각짜리 턴(2.8~4.9초)보다 훨씬 느렸다.
///     조각마다 붙는 프리롤·요청 비용이 이득을 넘어섰다.
///
/// 지우지 않는 이유: 번역 모델이나 문장 길이가 달라지면 전제가 바뀐다.
/// 다시 켜 보려면 `--dart-define=DUO_INTERP_STREAM_TTS=true`.
const bool kDuoInterpStreamingTts =
    bool.fromEnvironment('DUO_INTERP_STREAM_TTS', defaultValue: false);

/// 초대 게스트가 화면 잠금·알림 확인처럼 잠깐 앱을 벗어난 경우의 복귀 유예.
/// 이 안에 돌아오면 통화를 유지하고, 지나면 기존과 같이 저장 후 종료한다.
const Duration kDuoGuestBackgroundGrace = Duration(seconds: 30);

DateTime? _duoEpochDateTime(Object? value) {
  if (value is! num) return null;
  final milliseconds = value.toInt();
  if (milliseconds <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(milliseconds);
}

/// 🌐 [INTERP-ORIGIN] 만능 통역에서 로비 ORIGIN이 실제 발화 언어와 어긋났는지
/// 확인할 것인가.
///
/// 이 기능은 첫 발화의 STT 개방 방식을 바꾼다(로비값 고정 → 자동 감지).
/// 그래서 지연 개선과 한 빌드에서 섞이지 않도록 한동안 꺼 두었다.
///
///   v147  꺼짐 — 지연 개선만. STT는 예전과 **완전히 같다**
///   v148  `--dart-define=DUO_INTERP_ORIGIN_CHECK=true` — 언어 확인 추가
///   v150  **기본 켜짐.** 지연 개선은 실기기에서 확인이 끝났고, 꺼져 있는
///         동안에는 언어 확인 창이 아무 빌드에도 뜨지 않았다. 되돌리려면
///         `--dart-define=DUO_INTERP_ORIGIN_CHECK=false`.
///
/// ⚠️ 꺼져 있으면 UI만 안 뜨는 것이 아니다. `OriginLanguageSession`도,
///   자동 감지도, GPT 판정도, `switchLanguage`도 **하나도 돌지 않는다.**
///   그래야 "꺼진 빌드 = 기존 동작"이 성립한다.
///
/// 🚫 직접 대화에는 어느 값이든 영향이 없다 — 그쪽은 이 경로를 안 탄다.
const bool kDuoInterpOriginCheck =
    bool.fromEnvironment('DUO_INTERP_ORIGIN_CHECK', defaultValue: true);

/// 📡 [INTERP-WEBRTC] 만능 통역을 직접 대화와 **같은 WebRTC 골격** 위에 올린다.
///
/// 켜면 통역의 마이크와 전달 통로가 통째로 바뀐다:
///
///   끄면(기존)  record AudioRecord → STT → Firestore messages → 상대
///   켜면(새것)  WebRTC 마이크(AEC/NS/AGC) → MicTap → STT → DataChannel → 상대
///
/// **원어는 상대에게 보내지 않는다**(`sendAudio: false`). 통역에서 상대가
/// 들어야 하는 것은 번역된 목소리뿐이고, 오디오 트랙을 붙이면 원어가 그대로
/// 상대 스피커에서 난다. 마이크는 그래도 연다 — WebRTC의 오디오 처리를 태운
/// PCM을 전사에 쓰는 것이 이 변경의 목적이기 때문이다.
///
/// **상대 PCM을 전사하지 않는다.** 이미 깨끗한 내 마이크 PCM이 있는데
/// Opus 압축·네트워크·지터버퍼·복원을 거친 소리를 전사할 이유가 없다.
/// 각자 자기 말을 전사해서 **글자만** 보낸다.
///
/// ✅ **v150부터 기본 켜짐.** 그 전까지는 `--dart-define`을 붙인 빌드에서만
///   돌았고, 붙이는 자리가 저장소 어디에도 없어서 debug APK·release APK·AAB
///   어느 것도 이 경로를 타지 않았다. 기본값을 바꾸는 것이 "빌드 명령을 외워야
///   하는 구조"를 없애는 가장 짧은 길이다.
///
/// 🔙 **롤백은 빌드 타임이다.** `--dart-define=DUO_INTERP_WEBRTC=false`를 주면
///   record + Firestore 경로가 그대로 돌아온다. 기존 경로는 지우지 않았다.
///   다만 Remote Config가 아니므로 되돌리려면 **새 빌드가 필요하다** —
///   직접 대화(`DuoDirectTransport`)처럼 런타임에 되돌릴 수는 없다.
///
/// ⚠️ 켜진 경로가 실패하면 **조용히 옛 경로로 돌아가지 않는다**
///   (`_startInterpreterCapture`). 그건 의도된 것이었다 — 어느 마이크로 만든
///   글자인지 로그에서 가리기 위해서다. 기본이 된 지금은 그 성질이 곧
///   "WebRTC가 안 붙으면 통역이 시작되지 않는다"는 뜻이기도 하다.
const bool kDuoInterpWebrtc =
    bool.fromEnvironment('DUO_INTERP_WEBRTC', defaultValue: true);

/// 🔀 [INTERP-STT-KIND] 만능 통역이 쓰는 **전사 엔진**. 통로(`INTERP-TRANSPORT`)와
/// 다른 축이다 — 그쪽은 글자를 상대에게 어떻게 보내느냐이고, 이쪽은 내 소리를
/// 무엇이 글자로 만드느냐다.
///
///   socket    OpenAI 스트리밍 소켓 하나가 **경계와 글자를 같이** 맡는다
///   deepgram  Deepgram이 경계를, gpt-transcribe가 글자를 맡는다(09-06 이후)
///
/// **기본은 소켓이다.** 09-06에 둘로 가른 뒤 통역에서만 호스트 발화가 전부
/// `empty_text`로 끝났다. 2026-09-10 실기기에서 확인한 것이 이렇다 —
/// Deepgram이 연 구간(7.56초·15.84초)에 목소리 프레임이 0개였고, 같은 소리를
/// 받은 gpt-transcribe는 빈 글을 돌려줬다. **두 엔진의 의견이 갈릴 수 있는
/// 구조가 그때 생겼다.**
///
/// 직접 대화는 이 값을 보지 않는다 — 그쪽은 09-06 구조 그대로 잘 돈다.
/// Deepgram 경로는 지우지 않는다. 견주려면 둘 다 있어야 한다.
///
///   flutter build apk --dart-define=DUO_INTERP_SOCKET_STT=false
const bool kDuoInterpUseSocketStt =
    bool.fromEnvironment('DUO_INTERP_SOCKET_STT', defaultValue: true);

/// 🔀 [INTERP-STT-KIND] 두 엔진을 **같은 이름으로** 감싼다.
///
/// 부르는 자리 스무 곳을 갈래마다 고쳐 쓰지 않기 위한 얇은 껍데기다. 멤버
/// 이름이 이미 같으므로 하는 일은 넘겨 주는 것뿐이고, 한쪽에만 있는 것은
/// 여기서 흡수한다(`noteAccepted`는 소켓에 없다 — 그쪽은 문맥 힌트를 안 쓴다).
class _InterpSttHandle {
  _InterpSttHandle.socket(OpenAiStreamingTranscribeSession s)
      : _socket = s,
        _pipeline = null;
  _InterpSttHandle.pipeline(DuoSttPipeline p)
      : _socket = null,
        _pipeline = p;

  final OpenAiStreamingTranscribeSession? _socket;
  final DuoSttPipeline? _pipeline;

  /// 어느 엔진으로 도는가. 로그에서 갈라 읽는 자리다.
  String get kind => _socket != null ? 'socket' : 'deepgram';

  bool get isConnected => _socket?.isConnected ?? _pipeline!.isConnected;
  bool get audioGateOpen => _socket?.audioGateOpen ?? _pipeline!.audioGateOpen;
  bool get isUserSpeaking =>
      _socket?.isUserSpeaking ?? _pipeline!.isUserSpeaking;
  bool get hasPendingUtterance =>
      _socket?.hasPendingUtterance ?? _pipeline!.hasPendingUtterance;

  int? utteranceVoicedMsOf(String itemId) =>
      _socket?.utteranceVoicedMsOf(itemId) ??
      _pipeline?.utteranceVoicedMsOf(itemId);
  String? utteranceVoicedSourceOf(String itemId) =>
      _socket?.utteranceVoicedSourceOf(itemId) ??
      _pipeline?.utteranceVoicedSourceOf(itemId);

  void appendAudio(Uint8List pcm) {
    final s = _socket;
    if (s != null) {
      s.appendAudio(pcm);
      return;
    }
    _pipeline!.appendAudio(pcm);
  }

  void openAudioGate({required String reason}) {
    final s = _socket;
    if (s != null) {
      s.openAudioGate(reason: reason);
      return;
    }
    _pipeline!.openAudioGate(reason: reason);
  }

  void closeAudioGate({required String reason}) {
    final s = _socket;
    if (s != null) {
      s.closeAudioGate(reason: reason);
      return;
    }
    _pipeline!.closeAudioGate(reason: reason);
  }

  Future<bool> flushPendingUtterance({required String reason}) =>
      _socket?.flushPendingUtterance(reason: reason) ??
      _pipeline!.flushPendingUtterance(reason: reason);

  Future<bool> switchLanguage(String code) =>
      _socket?.switchLanguage(code) ?? _pipeline!.switchLanguage(code);

  /// 🧭 문맥 힌트. **소켓에는 없다** — 그쪽은 서버가 문맥을 들고 있다.
  void noteAccepted(String text) => _pipeline?.noteAccepted(text);

  Future<void> dispose() => _socket?.dispose() ?? _pipeline!.dispose();
}

// ============================================================================
// 🔀 [INTERP-TRANSPORT] 만능 통역의 글자 통로 — 런타임 손잡이
// ----------------------------------------------------------------------------
// [kDuoInterpWebrtc]는 빌드에 박히는 값이라, 배포한 뒤 문제가 나면 되돌리는 데
// 스토어 새 빌드가 필요했다. 직접 대화가 `DuoDirectTransport`로 그 문제를 이미
// 푼 자리가 있으므로 **같은 모양**을 하나 더 둔다.
//
//   webrtc     WebRTC 마이크 → MicTap → STT → DataChannel
//   firestore  record 마이크 → STT → duo_sessions/{room}/messages
//
// 🔒 **한 통화에서 이 값은 딱 한 번 정해진다.** 통화 도중 Remote Config가
//   바뀌어도 지금 통화는 그대로 간다 — 다음 통화부터 새 값이다.
//
//   그래야 하는 이유가 이 기능의 전부다. 마이크는 WebRTC로 열렸는데 Firestore
//   가드가 다른 값을 보면 **한 발화를 두 번 번역하고 두 번 읽는다.** 거꾸로면
//   상대 발화를 아예 못 받는다. 두 사고 다 조용히 일어나서 로그를 봐야만
//   보인다. 그래서 판단하는 자리마다 Remote Config를 다시 읽지 않고,
//   세션이 확정한 `_interpTransport` **하나만** 본다.
//
// 🚫 직접 대화의 `DuoDirectTransport`는 건드리지 않는다. 축이 다르다 —
//   그쪽은 "소리를 어느 통로로 나르나"이고 이쪽은 "글자를 어느 통로로 나르나"다.
// ============================================================================
/// 📢 [PARTNER-ECHO] 발화가 아니라 "지금 이걸 소리 낸다"는 알림이다.
/// 이 열쇠가 붙은 메시지는 히스토리에도, 번역에도, 과금에도 가지 않는다.
const String kInterpDataKindSpoke = 'spoke';

/// 🗣️ [DUO-VAD] 듀오에서 발화가 끝났다고 볼 무음의 길이.
///
/// 기본값(600ms)은 서클톡·시나리오톡의 값이다. 그 두 모드에는 갈린 조각을
/// 다시 붙이는 장치가 있다 — `late_continuation.dart`의 1200ms 창이다.
/// **듀오에는 그 장치가 없다.** 그래서 600ms에 갈린 조각이 그대로 말풍선
/// 여러 개가 되고, 두세 글자짜리는 번역이 비어 통째로 사라지기까지 한다.
///
/// 2026-09-04 실기기에서 잰 실제 쉼:
///   · 한 문장 안의 숨 고르기 — 617 · 629 · 760 · 834 · **1164** ms
///   · 진짜 턴 전환          — **4957** · 5813 ms 이상
/// 1.2초와 5초 사이가 비어 있다. 1500이면 앞을 다 덮고 뒤와는 3초 이상 뜬다.
///
/// 대가는 턴마다 전사가 0.9초 늦어지는 것뿐이다. 목소리는 WebRTC로 이미
/// 실시간이므로 대화 속도는 이 값과 무관하다.
///
/// 🚫 서클톡·시나리오톡은 600 그대로 둔다. 그쪽은 이어 붙이는 장치가 이미
///   있어서 올릴 이유가 없고, 올리면 AI 응답만 늦어진다.
const int kDuoVadSilenceDurationMs = 1500;

const String kDuoInterpTransportWebrtc = 'webrtc';
const String kDuoInterpTransportFirestore = 'firestore';

/// Remote Config 키. 두 값만 알아듣는다 — 빈 값·오타·모르는 값·fetch 실패는
/// 전부 [kDuoInterpWebrtc]가 정하는 빌드 타임 기본값으로 떨어진다.
///
/// ⚠️ 직접 대화(`DuoDirectTransport`)와 달리 **양쪽 값을 모두 명시로 받는다.**
///   그쪽은 'relay'만 알아듣고 나머지를 전부 webrtc로 보내는데, 여기서는
///   되돌리는 쪽(`firestore`)도 오타로 무시되면 안 되기 때문이다.
const String kDuoInterpTransportRemoteConfigKey = 'DuoInterpreterTransport';

/// 🌐 상대가 실어 보낸 `srcLang`을 **글자 판정으로 뒤집기 위한** 최소 길이.
///
/// 이보다 짧으면 선언값을 믿는다. 선언값은 로비 설정에서 오므로 흔들리지
/// 않지만, 짧은 전사문은 흔들린다.
///
/// 📏 값의 근거 (2026-09-03 SM-S931N ↔ SM-F946N 실측 한 통):
///   len=1, 4, 9   → 아주 작게 말한 조각. 9글자짜리가 한글로 잘못 전사돼
///                    번역을 건너뛰게 만들었다(rmsDbfs=-40.7)
///   len=19, 20, 30, 42, 109 → 전부 정상 판정
/// 12는 그 사이다. 실기기 값이 더 쌓이면 다시 잡는다.
///
/// ⚠️ [detectOriginScript] 자체는 건드리지 않는다 — 서클톡·시나리오톡이
///   같은 함수를 쓰고, 그쪽은 선언값이라는 대안이 없어 지금 문턱이 맞다.
const int kDuoSrcLangOverrideMinChars = 12;

/// 💰 [DUO-PAY] "상대 몫을 대신 내시겠습니까?" 창이 답을 기다리는 시간.
/// 지나면 거절로 보고 통화를 끝낸다.
const Duration kCoverPartnerAnswerWindow = Duration(seconds: 3);

/// 종료 직전 마지막 전사문의 History·채널 저장을 기다리는 상한.
/// Firestore 쓰기가 걸려도 통화 종료가 무한정 늘어지면 안 된다.
const Duration kDuoDirectSaveTimeout = Duration(seconds: 3);
const Duration kDuoDirectCurateTimeout = Duration(seconds: 15);
const String kDuoModeInterpreter = 'interpreter';

/// 호스트가 초대를 만드는 동안 보는 문구 — 대화 방식 선택 시트와,
/// 그 직후 화면 밑에서 올라오는 초대 완료·실패 알림([_showDuoSnack]).
///
/// **로비의 Chat Lang(대화 언어)으로 고른다.**
/// 초대를 만드는 사람이 실제로 말하고 듣는 언어가 ORIGIN이라서, 배우는
/// 언어(TARGET)가 아니라 이쪽을 기준으로 잡는다.
///
/// 키는 로비 드롭다운이 쓰는 언어 이름 표기 그대로다(`Korean`, `English` …).
/// 목록에 없는 값이 들어오면 [_kModePickerFallbackLang]으로 떨어진다.
/// 저장 id(`kDuoModeDirect`/`kDuoModeInterpreter`)는 여기에 없다 — 표시명만 둔다.
const Map<String, Map<String, String>> kModePickerText = {
  'Korean': {
    'waiting': '연결 대기 중...',
    'connecting': '안전한 StealthVox 연결을 설정하고 있습니다',
    'cancelConnection': '연결 취소',
    'title': '대화 방식 선택',
    'subtitle': '초대할 대화 방식을 골라주세요.',
    'directTitle': '직접 통화',
    'directDesc': '서로의 실제 목소리로 통화합니다.',
    'interpTitle': '통화 통역',
    'interpDesc': '상대의 말을 통역 음성으로 들려줍니다.',
    'interpPayNote': '상대가 비회원이면 초대한 분이 통역 비용을 함께 냅니다.',
    'note': '상대방도 선택한 방식으로 초대됩니다.',
    'cancel': '취소',
    'invite': '초대하기',
    'inviteShareText': 'StealthVox Duo 초대 - 저와 함께 Duo 대화해요!',
    'inviteShareSubject': 'StealthVox Duo 초대',
    'inviteDoneDirect': '직접 통화로 초대했습니다',
    'inviteDoneInterp': '통화 통역으로 초대했습니다',
    'inviteDoneDetail': '초대 링크를 복사해 뒀어요.',
    'inviteFailTitle': '초대 링크를 만들지 못했습니다',
    'inviteFailDetail': '잠시 후 다시 시도해 주세요.',
  },
  'English': {
    'waiting': 'Waiting...',
    'connecting': 'Establishing secure StealthVox connection',
    'cancelConnection': 'Cancel Connection',
    'title': 'Choose Call Mode',
    'subtitle': "Pick how you'd like to talk.",
    'directTitle': 'Direct Call',
    'directDesc': 'Talk with your real voices.',
    'interpTitle': 'Interpretation Call',
    'interpDesc': 'Hear their words in your language.',
    'interpPayNote':
        'If the other person isn\'t a member, the inviter also pays for their interpretation.',
    'note': 'The guest will join in this mode.',
    'cancel': 'Cancel',
    'invite': 'Invite',
    'inviteShareText':
        'StealthVox Duo invitation - Join me for a Duo conversation!',
    'inviteShareSubject': 'StealthVox Duo Invitation',
    'inviteDoneDirect': 'Invited to a Direct Call',
    'inviteDoneInterp': 'Invited to an Interpretation Call',
    'inviteDoneDetail': 'The invite link is copied.',
    'inviteFailTitle': "Couldn't create the invite link",
    'inviteFailDetail': 'Please try again in a moment.',
  },
  'Japanese': {
    'waiting': '接続を待っています...',
    'connecting': '安全なStealthVox接続を確立しています',
    'cancelConnection': '接続をキャンセル',
    'title': '通話方法を選ぶ',
    'subtitle': '招待する通話方法を選んでください。',
    'directTitle': '直接通話',
    'directDesc': 'お互いの実際の声で通話します。',
    'interpTitle': '通訳通話',
    'interpDesc': '相手の話を通訳音声で聞きます。',
    'interpPayNote': '相手が会員でない場合、招待した方が相手の通訳料金もあわせて支払います。',
    'note': '相手も選んだ方法で招待されます。',
    'cancel': 'キャンセル',
    'invite': '招待する',
    'inviteShareText': 'StealthVox Duoへの招待 - 一緒にDuoで会話しましょう！',
    'inviteShareSubject': 'StealthVox Duoへの招待',
    'inviteDoneDirect': '直接通話で招待しました',
    'inviteDoneInterp': '通訳通話で招待しました',
    'inviteDoneDetail': '招待リンクをコピーしました。',
    'inviteFailTitle': '招待リンクを作成できませんでした',
    'inviteFailDetail': 'しばらくしてからもう一度お試しください。',
  },
  'Chinese': {
    'waiting': '正在等待连接…',
    'connecting': '正在建立安全的StealthVox连接',
    'cancelConnection': '取消连接',
    'title': '选择通话方式',
    'subtitle': '请选择邀请使用的通话方式。',
    'directTitle': '直接通话',
    'directDesc': '用彼此真实的声音通话。',
    'interpTitle': '翻译通话',
    'interpDesc': '对方的话会以翻译语音播放。',
    'interpPayNote': '如果对方不是会员，邀请人也会支付对方的翻译费用。',
    'note': '对方也会以所选方式收到邀请。',
    'cancel': '取消',
    'invite': '邀请',
    'inviteShareText': 'StealthVox Duo邀请 - 和我一起进行Duo对话吧！',
    'inviteShareSubject': 'StealthVox Duo邀请',
    'inviteDoneDirect': '已用直接通话发出邀请',
    'inviteDoneInterp': '已用翻译通话发出邀请',
    'inviteDoneDetail': '邀请链接已复制。',
    'inviteFailTitle': '无法生成邀请链接',
    'inviteFailDetail': '请稍后再试。',
  },
  'Spanish': {
    'waiting': 'Esperando...',
    'connecting': 'Estableciendo una conexión segura de StealthVox',
    'cancelConnection': 'Cancelar conexión',
    'title': 'Elige el tipo de llamada',
    'subtitle': 'Elige cómo quieres hablar en esta invitación.',
    'directTitle': 'Llamada directa',
    'directDesc': 'Hablarán con sus propias voces reales.',
    'interpTitle': 'Llamada con intérprete',
    'interpDesc': 'Oirás a la otra persona con voz interpretada.',
    'interpPayNote':
        'Si la otra persona no es miembro, quien invita también paga su servicio de interpretación.',
    'note': 'La persona invitada entra con el mismo tipo de llamada.',
    'cancel': 'Cancelar',
    'invite': 'Invitar',
    'inviteShareText':
        'Invitación a StealthVox Duo - ¡Conversemos juntos en Duo!',
    'inviteShareSubject': 'Invitación a StealthVox Duo',
    'inviteDoneDirect': 'Invitación de llamada directa enviada',
    'inviteDoneInterp': 'Invitación de llamada con intérprete enviada',
    'inviteDoneDetail': 'El enlace de invitación está copiado.',
    'inviteFailTitle': 'No se pudo crear el enlace de invitación',
    'inviteFailDetail': 'Inténtalo de nuevo en un momento.',
  },
  'French': {
    'waiting': 'En attente...',
    'connecting': 'Établissement de la connexion StealthVox sécurisée',
    'cancelConnection': 'Annuler la connexion',
    'title': "Choisissez le type d'appel",
    'subtitle': 'Choisissez comment vous voulez parler pour cette invitation.',
    'directTitle': 'Appel direct',
    'directDesc': 'Vous vous parlez avec vos vraies voix.',
    'interpTitle': 'Appel avec interprète',
    'interpDesc': "Vous entendez l'autre personne en voix interprétée.",
    'interpPayNote':
        'Si l’autre personne n’est pas membre, la personne qui invite paie aussi ses frais d’interprétation.',
    'note': 'La personne invitée rejoint avec le même type d\'appel.',
    'cancel': 'Annuler',
    'invite': 'Inviter',
    'inviteShareText':
        'Invitation StealthVox Duo - Discutons ensemble sur Duo !',
    'inviteShareSubject': 'Invitation StealthVox Duo',
    'inviteDoneDirect': 'Invitation en appel direct envoyée',
    'inviteDoneInterp': 'Invitation à un appel avec interprète envoyée',
    'inviteDoneDetail': "Le lien d'invitation est copié.",
    'inviteFailTitle': "Impossible de créer le lien d'invitation",
    'inviteFailDetail': 'Réessayez dans un instant.',
  },
  'German': {
    'waiting': 'Warten...',
    'connecting': 'Sichere StealthVox-Verbindung wird hergestellt',
    'cancelConnection': 'Verbindung abbrechen',
    'title': 'Gesprächsart wählen',
    'subtitle': 'Wähle, wie ihr in dieser Einladung sprechen wollt.',
    'directTitle': 'Direktanruf',
    'directDesc': 'Ihr sprecht mit euren echten Stimmen.',
    'interpTitle': 'Gedolmetschter Anruf',
    'interpDesc': 'Du hörst die andere Person als gedolmetschte Stimme.',
    'interpPayNote':
        'Wenn die andere Person kein Mitglied ist, übernimmt die einladende Person auch deren Dolmetschkosten.',
    'note': 'Die eingeladene Person nimmt mit derselben Gesprächsart teil.',
    'cancel': 'Abbrechen',
    'invite': 'Einladen',
    'inviteShareText':
        'StealthVox Duo-Einladung - Lass uns gemeinsam über Duo sprechen!',
    'inviteShareSubject': 'StealthVox Duo-Einladung',
    'inviteDoneDirect': 'Zum Direktanruf eingeladen',
    'inviteDoneInterp': 'Zum gedolmetschten Anruf eingeladen',
    'inviteDoneDetail': 'Der Einladungslink ist kopiert.',
    'inviteFailTitle': 'Einladungslink konnte nicht erstellt werden',
    'inviteFailDetail': 'Bitte versuche es gleich noch einmal.',
  },
  'Hindi': {
    'waiting': 'प्रतीक्षा हो रही है...',
    'connecting': 'सुरक्षित StealthVox कनेक्शन स्थापित हो रहा है',
    'cancelConnection': 'कनेक्शन रद्द करें',
    'title': 'कॉल का तरीका चुनें',
    'subtitle': 'इस न्योते के लिए बातचीत का तरीका चुनें।',
    'directTitle': 'सीधी कॉल',
    'directDesc': 'आप दोनों अपनी असली आवाज़ में बात करेंगे।',
    'interpTitle': 'अनुवाद कॉल',
    'interpDesc': 'सामने वाले की बात अनुवाद की आवाज़ में सुनाई देगी।',
    'interpPayNote':
        'अगर सामने वाला व्यक्ति सदस्य नहीं है, तो आमंत्रित करने वाला व्यक्ति उसके अनुवाद का खर्च भी उठाता है।',
    'note': 'न्योता पाने वाला भी इसी तरीके से जुड़ेगा।',
    'cancel': 'रद्द करें',
    'invite': 'न्योता भेजें',
    'inviteShareText': 'StealthVox Duo आमंत्रण - मेरे साथ Duo पर बातचीत करें!',
    'inviteShareSubject': 'StealthVox Duo आमंत्रण',
    'inviteDoneDirect': 'सीधी कॉल का न्योता भेजा गया',
    'inviteDoneInterp': 'अनुवाद कॉल का न्योता भेजा गया',
    'inviteDoneDetail': 'न्योते का लिंक कॉपी हो गया।',
    'inviteFailTitle': 'न्योते का लिंक नहीं बन सका',
    'inviteFailDetail': 'थोड़ी देर बाद फिर कोशिश करें।',
  },
  'Russian': {
    'waiting': 'Ожидание...',
    'connecting': 'Устанавливается защищённое соединение StealthVox',
    'cancelConnection': 'Отменить подключение',
    'title': 'Выберите тип звонка',
    'subtitle': 'Выберите, как вы хотите общаться в этом приглашении.',
    'directTitle': 'Прямой звонок',
    'directDesc': 'Вы говорите своими настоящими голосами.',
    'interpTitle': 'Звонок с переводом',
    'interpDesc': 'Собеседника вы услышите переведённым голосом.',
    'interpPayNote':
        'Если собеседник не состоит в клубе, приглашающий также оплачивает его перевод.',
    'note': 'Приглашённый присоединится с тем же типом звонка.',
    'cancel': 'Отмена',
    'invite': 'Пригласить',
    'inviteShareText':
        'Приглашение в StealthVox Duo — Давайте поговорим вместе в Duo!',
    'inviteShareSubject': 'Приглашение в StealthVox Duo',
    'inviteDoneDirect': 'Приглашение на прямой звонок отправлено',
    'inviteDoneInterp': 'Приглашение на звонок с переводом отправлено',
    'inviteDoneDetail': 'Ссылка-приглашение скопирована.',
    'inviteFailTitle': 'Не удалось создать ссылку-приглашение',
    'inviteFailDetail': 'Попробуйте ещё раз через минуту.',
  },
  'Portuguese': {
    'waiting': 'Aguardando...',
    'connecting': 'Estabelecendo conexão segura do StealthVox',
    'cancelConnection': 'Cancelar conexão',
    'title': 'Escolha o tipo de chamada',
    'subtitle': 'Escolha como vocês vão conversar neste convite.',
    'directTitle': 'Chamada direta',
    'directDesc': 'Vocês falam com as próprias vozes reais.',
    'interpTitle': 'Chamada com intérprete',
    'interpDesc': 'Você ouve a outra pessoa com voz interpretada.',
    'interpPayNote':
        'Se a outra pessoa não for membro, quem convida também paga pela interpretação dela.',
    'note': 'A pessoa convidada entra com o mesmo tipo de chamada.',
    'cancel': 'Cancelar',
    'invite': 'Convidar',
    'inviteShareText':
        'Convite para o StealthVox Duo - Vamos conversar juntos no Duo!',
    'inviteShareSubject': 'Convite para o StealthVox Duo',
    'inviteDoneDirect': 'Convite de chamada direta enviado',
    'inviteDoneInterp': 'Convite de chamada com intérprete enviado',
    'inviteDoneDetail': 'O link do convite foi copiado.',
    'inviteFailTitle': 'Não foi possível criar o link do convite',
    'inviteFailDetail': 'Tente novamente em instantes.',
  },
  'Italian': {
    'waiting': 'In attesa...',
    'connecting': 'Connessione sicura StealthVox in corso',
    'cancelConnection': 'Annulla connessione',
    'title': 'Scegli il tipo di chiamata',
    'subtitle': 'Scegli come volete parlare in questo invito.',
    'directTitle': 'Chiamata diretta',
    'directDesc': 'Parlate con le vostre voci reali.',
    'interpTitle': 'Chiamata con interprete',
    'interpDesc': "Senti l'altra persona con voce tradotta.",
    'interpPayNote':
        'Se l\'altra persona non è iscritta, chi invita paga anche le sue spese di interpretazione.',
    'note': 'La persona invitata entra con lo stesso tipo di chiamata.',
    'cancel': 'Annulla',
    'invite': 'Invita',
    'inviteShareText': 'Invito a StealthVox Duo - Parliamo insieme su Duo!',
    'inviteShareSubject': 'Invito a StealthVox Duo',
    'inviteDoneDirect': 'Invito a una chiamata diretta inviato',
    'inviteDoneInterp': 'Invito a una chiamata con interprete inviato',
    'inviteDoneDetail': "Il link dell'invito è stato copiato.",
    'inviteFailTitle': "Impossibile creare il link dell'invito",
    'inviteFailDetail': 'Riprova tra un momento.',
  },
  'Dutch': {
    'waiting': 'Wachten...',
    'connecting': 'Beveiligde StealthVox-verbinding wordt gemaakt',
    'cancelConnection': 'Verbinding annuleren',
    'title': 'Kies het gesprekstype',
    'subtitle': 'Kies hoe jullie willen praten in deze uitnodiging.',
    'directTitle': 'Direct gesprek',
    'directDesc': 'Jullie praten met je eigen echte stem.',
    'interpTitle': 'Gesprek met tolk',
    'interpDesc': 'Je hoort de ander als getolkte stem.',
    'interpPayNote':
        'Als de ander geen lid is, betaalt degene die uitnodigt ook de tolkkosten voor die persoon.',
    'note': 'De uitgenodigde persoon doet mee met hetzelfde gesprekstype.',
    'cancel': 'Annuleren',
    'invite': 'Uitnodigen',
    'inviteShareText':
        'StealthVox Duo-uitnodiging - Laten we samen praten via Duo!',
    'inviteShareSubject': 'StealthVox Duo-uitnodiging',
    'inviteDoneDirect': 'Uitnodiging voor direct gesprek verstuurd',
    'inviteDoneInterp': 'Uitnodiging voor gesprek met tolk verstuurd',
    'inviteDoneDetail': 'De uitnodigingslink is gekopieerd.',
    'inviteFailTitle': 'Kon de uitnodigingslink niet maken',
    'inviteFailDetail': 'Probeer het zo meteen opnieuw.',
  },
};

/// ORIGIN이 [kModePickerText]에 없을 때 쓰는 언어.
const String _kModePickerFallbackLang = 'English';

/// ORIGIN 언어 이름으로 대화 방식 선택 시트 문구를 고른다.
/// 빈 값·모르는 언어는 영어로 떨어진다 — 시트가 빈 채로 뜨는 일은 없다.
Map<String, String> modePickerTextFor(String originLang) =>
    kModePickerText[originLang.trim()] ??
    kModePickerText[_kModePickerFallbackLang]!;

Map<String, String> modePickerTextForSystemUi() =>
    modePickerTextFor(appUiLanguageName());

// 'alloy'는 Gateway가 여자로 읽는다. 같은 소리를 중립 ID로 적었다(2026-11-25).
const String kInterpreterPartnerTtsVoice = kVoiceFemale;

/// 재생이 끝난 뒤 이만큼 안에 들어온 전사문만 에코로 의심한다.
/// 스피커 소리가 마이크로 돌아오는 데 걸리는 시간은 길어야 한두 순간이다.
/// 이 창을 넘어서면 근거 없이 막는 것이 되므로 그냥 통과시킨다.
const Duration _kEchoWindow = Duration(seconds: 6);

/// 한 줄 요약을 만들 때 AI에 보낼 최근 발화 수의 상한.
/// 긴 통화라고 토큰이 함께 늘면 곤란하다 — 미리보기 한 줄이면 충분하다.
const int _kSummaryMaxLines = 60;

/// 🔇 [INTERP-GATE] 상대 발화 재생이 끝나고 이만큼 지난 뒤에 오디오 게이트를
/// 다시 연다.
///
/// **이 값이 만능 통역 always-on의 유일한 에코 방어선이다.** 마이크는 세션
/// 내내 열려 있고, 앱이 읽어 주는 문장은 나와 **같은 언어**라 텍스트 필터
/// ([_looksLikeEcho])만으로는 못 가른다. 재생이 끝난 직후 스피커에 남는
/// 잔향이 마이크로 돌아오는 시간만큼은 STT로 보내지 않는 것이 1차 방어다.
///
/// 조정 근거는 로그다 — `[ECHO-GUARD] gate_reopened sinceTtsEndMs=...`와
/// `[INTERP-DROP] ... sinceTtsMs=...`를 같이 본다. 드롭 로그의 echo=true가
/// 이 값보다 짧은 간격에서만 나오면 값을 키우고, 그보다 한참 뒤에도 나오면
/// 잔향이 아니라 다른 원인이다.
const Duration kInterpGateReopenTail = Duration(milliseconds: 350);

/// item_id 없이 도착한 전사문의 중복 판정 창.
/// `completed`와 `done`이 같은 발화로 연달아 오는 간격은 수 ms다. 반대로
/// 사람이 같은 문장을 정말 두 번 말하려면 VAD 침묵 구간(수백 ms)에 발화
/// 시간까지 더해지므로, 이 창이 둘을 가른다.
const Duration _kEmptyIdDedupeWindow = Duration(seconds: 2);

/// 🔵 [INTERP-PHASE] 만능 통역의 **내 마이크** 국면.
///
/// 상대 발화 처리([InterpPartnerPhase])와 반드시 따로 둔다. 예전에는
/// `_duoState` 문자열 하나가 두 축을 겸했는데, 마이크가 세션 내내 열려 있는
/// 지금은 "나는 듣는 중이면서 동시에 상대 말을 재생 중"이 정상 상태라
/// 한 변수로는 표현이 안 된다(둘 중 하나가 반드시 지워진다).
enum InterpMicPhase {
  /// 상대가 아직 없다. 마이크를 열지 않는다.
  waitingPartner,

  /// 상대는 들어왔고 소켓·캡처를 준비하는 중이다.
  preparing,

  /// 게이트가 열려 있다 — **이제 그냥 말하면 된다.**
  listening,

  /// 서버 VAD가 발화 시작을 봤다.
  speaking,

  /// 상대 말을 재생하는 동안 게이트를 닫아 뒀다. 캡처는 살아 있다.
  gated,

  /// 상대가 나갔거나 준비에 실패했다.
  ended,
}

/// 🔵 [INTERP-PHASE] 상대 발화 처리 국면. 내 마이크와 독립이다.
enum InterpPartnerPhase { idle, translating, playing }

class RoutineModeDuo extends StatefulWidget {
  const RoutineModeDuo({
    super.key,
    this.width,
    this.height,
    this.roomId,
    this.hostRoomId,
    this.hostReservation,
    this.hostHistoryPath,
    this.aiBoardSession,
  });
  final AiBoardSession? aiBoardSession;
  final double? width;
  final double? height;
  final String? roomId;
  final String? hostRoomId;
  final String? hostHistoryPath;
  final String? hostReservation;

  @override
  State<RoutineModeDuo> createState() => _RoutineModeDuoState();
}

class _RoutineModeDuoState extends State<RoutineModeDuo>
    with
        WidgetsBindingObserver,
        TickerProviderStateMixin,
        BillingIdleMixin<RoutineModeDuo> {
  // ============================================================================
  // 📦 [1. 상태 변수 (STATE VARIABLES)]
  // 앱의 전반적인 상태, UI 설정, 데이터 보관용 변수 모음
  // ============================================================================
  String _openAiKey = "";
  bool _isConversationActive = false;
  final List<AiDuoContextLine> _aiDuoContext = [];
  // Text that both sides actually heard; never archive microphones or TTS.
  final List<AiDuoContextLine> _aiDuoStudyLines = [];
  String? _aiDuoStudyOwner;
  bool _aiDuoBeganAsTrial = false;
  var _aiDuoStarted = false;
  Timer? _aiDuoLimit;
  bool _aiDuoTurnBusy = false;
  String? _aiDuoPendingSpeech;
  String? _aiDuoCarryoverSpeech;
  bool _aiDuoReplyWasInterrupted = false;
  bool _aiDuoReplyUnavailable = false;
  bool _aiDuoReadyForSpeech = false;
  static const _qaDuoPcmEnabled =
      foundation.kDebugMode && bool.fromEnvironment('SV_INTERNAL_DUO_PCM_QA');
  Timer? _qaDuoPcmTimer;
  bool _qaDuoPcmFeeding = false;

  bool _aiDuoBargingIn = false;
  bool _aiDuoPlaybackLive = false;
  bool _aiDuoTtsPriming = false;
  bool _aiDuoYieldedToSpeech = false;
  int _aiDuoInputSerial = 0;
  final _aiDuoBargeIn = AiDuoBargeIn();

  void Function()? _aiDuoActualPlayback;
  DateTime? _aiDuoQuietSpeechAt;
  final Map<String, double> _aiDuoBufferedVoiceLevels = {};
  bool get _isAiDuo => widget.aiBoardSession != null;
  bool get _aiDuoActive =>
      mounted &&
      !_isExiting &&
      widget.aiBoardSession?.expired == false &&
      _myUid.isNotEmpty &&
      FirebaseAuth.instance.currentUser?.uid == _myUid;

  // ── 🆕 [직접 대화] 모드 상태 ─────────────────────────────────────────────
  // 기본값은 **직접 대화**다. 초대 팝업이 이 값으로 열리므로, 호스트가 아무것도
  // 안 고르고 "초대하기"를 누르면 직접 통화로 초대된다. 만능 통역은 팝업에서
  // 골라야 한다.
  //
  // ⚠️ 이건 **화면 기본값**일 뿐이다. 실제 방의 방식은 duo_sessions 문서의
  //   `mode`가 정하고, 그 해석은 `_normalizeDuoMode`가 전담한다 — `mode`가
  //   없는 옛 방은 지금도 만능 통역으로 읽힌다.
  String _duoMode = kDuoModeDirect;
  String? _resolvedDuoMode;
  String? _duoResolutionReason;

  /// `mode`는 초대 방식이고 `resolvedMode`는 실제 오디오 경로다.
  ///
  /// 원래 Direct 초대는 별도 협상 없이 Direct다. Interpreter 초대만 게스트
  /// 입장 뒤 동일 ORIGIN 여부를 호스트가 한 번 잠그며, 잠기기 전에는 기존
  /// Interpreter로 보되 어떤 마이크도 시작하지 않는다.
  String get _effectiveDuoMode => _duoMode == kDuoModeDirect
      ? kDuoModeDirect
      : (_resolvedDuoMode ?? kDuoModeInterpreter);
  bool get _isDirectMode => _effectiveDuoMode == kDuoModeDirect;

  /// 게스트가 입장 팝업에서 초대 방식을 읽어오는 중인지.
  bool _pendingModeLoading = false;

  /// 세션 문서의 `mode`를 표준화한다. 값이 없거나 모르는 값이면 기존 Duo 동작인
  /// 만능 통역으로 떨어진다 — mode 필드가 없던 시절 세션과의 호환이다.
  static String _normalizeDuoMode(Object? raw) =>
      raw?.toString().trim() == kDuoModeDirect
          ? kDuoModeDirect
          : kDuoModeInterpreter;

  // 릴레이 접속 정보 (Remote Config → 없으면 --dart-define)
  String _relayUrl = kDuoRelayUrlFromEnv;
  String _relayToken = kDuoRelayTokenFromEnv;

  /// 🔀 [DUO-TRANSPORT] 직접 대화의 음성 통로.
  ///
  /// **기본은 WebRTC다.** 직접 대화의 정식 통신 구조가 WebRTC로 확정됐고,
  /// 마이크도 그쪽 하나만 연다(1-mic fan-out).
  ///
  /// Remote Config `DuoDirectTransport`에 `'relay'`를 넣으면 옛 WebSocket PCM
  /// 릴레이로 되돌아간다. **그건 긴급 롤백 손잡이일 뿐 정상 경로가 아니다.**
  ///
  /// WebRTC가 붙지 않고 릴레이 설정이 있으면 해당 통화부터 기존 PCM 릴레이로
  /// 한 번 전환한다. 전환 이유와 실제 통로는 진단 로그에 반드시 남긴다.
  ///
  /// 🚫 이 값은 **직접 대화에만** 쓰인다. 만능 통역은 어느 값이든 통화
  ///    경로를 열지 않는다(원음을 보내지 않는다).
  String _directTransport = kDuoTransportWebrtc;

  // 같은 화면에서 WebRTC 실패를 확인한 뒤에는 재연결도 릴레이로 한다.
  // 양쪽 통로를 한 통화 안에서 동시에 살리지 않기 위한 세션 범위 핀이다.
  bool _directRelayFallback = false;
  bool _directFallbackInProgress = false;

  bool get _useWebrtcTransport =>
      !_directRelayFallback && _directTransport == kDuoTransportWebrtc;

  String get _effectiveDirectTransport =>
      _useWebrtcTransport ? kDuoTransportWebrtc : kDuoTransportRelay;

  /// 이 글자를 만든 PCM이 어느 마이크에서 왔는가. 저장 문서와 진단 로그가
  /// 같은 값을 쓴다 — 실기기 로그에서 어느 경로로 만든 글자인지 가리는 근거다.
  ///
  /// 둘 다 **이 단말의 마이크**다. 다른 것은 잡은 주체뿐이다
  /// (`record` 패키지 vs WebRTC). 상대 오디오는 어느 쪽에도 닿지 않는다.
  String get _directSttSource => _useWebrtcTransport
      ? kDuoSttPcmSourceWebrtcMic
      : kDuoSttPcmSourceLocalMic;

  // 직접 대화 한 통화의 부속들. 통화가 끝나면 전부 버리고 새로 만든다.
  DuoPcmRelayClient? _relayClient;

  /// 📞 WebRTC 통화 한 벌. **릴레이와 동시에 살지 않는다** —
  /// `_startDirectCall`이 둘 중 하나만 만든다.
  DuoWebrtcCall? _webrtcCall;

  /// 🎙️ WebRTC가 연 **하나뿐인 마이크**에서 전사 갈래를 받는 통로.
  /// 릴레이 경로에서는 null이고, 그때는 `_directCapture`가 그 자리를 맡는다.
  DuoWebrtcMicTap? _webrtcMicTap;

  /// ⏱️ [INTERP-LATENCY] 지금 처리 중인 상대 발화 한 턴의 시각표.
  /// 턴마다 새로 만들고, 로그 한 줄을 남긴 뒤 버린다.
  DuoInterpLatency? _interpLatency;
  StreamSubscription<Uint8List>? _relayInboundSub;
  DuoPcmJitterPlayer? _jitterPlayer;
  PreparedAudioCapture? _directCapture;
  StreamSubscription<Uint8List>? _directCaptureSub;
  DuoSttPipeline? _directStt;
  // 🧪 [STT-INJECT] 디버그 빌드에서 파일 한 줄을 내 발화 전사문으로 넣는다.
  Timer? _debugSttInject;

  /// 📡 발화 경계를 재는 Deepgram 키. **글자를 만드는 데 쓰지 않는다.**
  String _deepgramKey = "";

  /// 발화 id → 그 발화의 `voicedMs`. 소리가 닫힐 때 적고 전사문이 올 때 읽는다.
  ///
  /// 옛 Server VAD는 세션이 이 장부를 들고 있었다. 경계가 앱으로 넘어왔으니
  /// 장부도 여기로 온다.
  final Map<String, int?> _directVoicedMs = <String, int?>{};

  /// 마이크 한 줄기를 통화·전사 두 갈래로 나누는 자리. 전사로 들어가는 PCM은
  /// 여기를 반드시 지나므로, 출처가 로컬 마이크인지가 이 한 곳에서 보장된다.
  DuoMicPcmFanout? _directFanout;

  /// 상대에게서 받은 PCM의 계측기. **재생 쪽에만 붙는다** — 전사로 가는
  /// 출구가 없다는 사실이 코드 모양으로 남아 있어야 한다.
  DuoRemotePcmMeter? _remotePcmMeter;

  /// 🔉 [DUO-LEVEL] 발화 구간의 평균 세기를 재는 계측기.
  ///
  /// ⚠️ **진단이 아니다.** low_level 게이트의 근거라서 release에서도 반드시
  /// 만들어진다. 아래 진단기(`_sttAbProbe`)와 수명만 같을 뿐 서로 모른다.
  DuoUtteranceRmsMeter? _utteranceRms;

  /// 🩺 [DUO-MIC-HEALTH] STT 마이크가 **실제 소리를 주고 있는가**를 재는
  /// 계측기. 위 `_utteranceRms`와 달리 발화 구간 밖에서도 돈다.
  ///
  /// ⚠️ **판정에 쓰지 않는다.** 두 AudioRecord가 공존하는지를 실기기 로그로
  /// 가르기 위한 관찰용이다 — 조각은 오는데 전부 0이면 마이크 경합이다.
  DuoMicLiveMeter? _micLiveMeter;

  /// 🔬 [DUO-AB] 같은 발화를 실시간 스트리밍과 파일 전사에 나란히 넣어
  /// 견주는 진단기. **개발 빌드에서만 만들어진다.** null이면 아무 일도 없다.
  DuoSttAbProbe? _sttAbProbe;

  /// 진단용 WAV를 남길 자리. 통화 시작 때 만들고 비운다.
  Directory? _sttAbWavDir;

  /// 🎙️ [DUO-AB-CALL] 통화 한 통을 통째로 남기는 녹음기. 발화 단위 비교로는
  /// **Server VAD 분절 문제를 못 가리므로** 통짜 파일이 따로 필요하다.
  DuoAbCallRecorder? _sttAbCallRecorder;

  /// 통화 세대값. 방을 나가거나 재입장하면 올라가고, 이전 세대의 늦은
  /// 콜백(전사 완료·릴레이 프레임)은 전부 무시된다.
  int _directGeneration = 0;
  bool _directCallActive = false;
  bool _relayConnected = false;
  bool _partnerRelayConnected = false;
  bool _micActive = false;
  bool _directPcmFlowing = false;
  bool _sttActive = false;
  bool _directStarting = false;

  /// 🔇 [DUO-MUTE] 내 소리를 보내지 않는 상태. **연결은 살아 있다** —
  /// 릴레이도 붙어 있고 상대 목소리도 계속 들린다. 마이크 PCM만 버린다.
  bool _directMuted = false;

  /// 🔴 [DUO-LIVE] 자동 연결을 이미 시도한 방인지. 실패한 뒤 스냅샷이 또
  /// 떨어질 때마다 자동으로 재시도하면, 권한을 거부한 유저에게 권한 창이
  /// 반복해서 뜬다. 자동은 한 번만 하고 그 뒤는 버튼(수동)에 맡긴다.
  bool _autoStartAttempted = false;
  DateTime? _directCaptureFirstFrameAt;

  /// 화자별 발화 일련번호와 발화 시작 시각. History 순서 복원용이다.
  int _directSeq = 0;
  DateTime? _directSpeechStartedAt;

  /// 종료 처리가 도는 중. 연속 탭으로 두 번 들어오는 것을 막는다.
  bool _directStopping = false;

  /// 종료 직전 마지막 전사문을 기다리는 창. 이 동안 도착한 전사문은
  /// 세대가 아직 살아 있으므로 정상 경로로 저장된다.
  bool _directFlushing = false;

  // ── 🆕 [만능 통역] 스트리밍 전사 + 스트리밍 재생 ─────────────────────────
  // 예전에는 m4a 파일을 다 녹음하고 닫은 **뒤에야** whisper-1로 업로드했다.
  // 말이 끝나야 비로소 보내기 시작하니, 길게 말할수록 파일도 업로드도 커졌다.
  // 이제 말하는 동안 PCM이 계속 흘러가고 발화 종료는 서버 VAD가 판단한다 —
  // 직접 대화가 이미 쓰는 세션과 같은 것이다.
  _InterpSttHandle? _interpStt;
  PreparedAudioCapture? _interpCapture;
  StreamSubscription<Uint8List>? _interpCaptureSub;

  /// 📡 [INTERP-WEBRTC] 통역이 여는 WebRTC 통화. 소리는 안 보내고 글자만
  /// 보낸다. 직접 대화의 `_webrtcCall`과 **다른 필드**다 — 두 모드는 동시에
  /// 돌지 않지만, 같은 필드를 쓰면 정리 경로가 서로 얽힌다.
  DuoWebrtcCall? _interpCall;

  /// 그 통화가 연 마이크에 붙는 전사 탭.
  DuoWebrtcMicTap? _interpMicTap;

  /// 글자 통로가 열려 있는가. 화면에는 안 쓰고 로그와 판단에만 쓴다.
  bool _interpDataOpen = false;

  /// 🔊 이 화면이 스피커폰을 **직접 켰는가.** 켠 것만 되돌린다.
  bool _interpForcedSpeaker = false;

  /// 이번 세션에서 이미 확정한 전사문 id. 같은 item이 두 번 오면 한 번만 쓴다.
  /// 마이크가 세션 내내 열려 있으므로 턴 경계에서 비우지 않는다 — 비우면
  /// 재전달된 item이 두 번째 발화로 살아난다.
  final Set<String> _interpHandledItemIds = <String>{};

  /// 전사 세션 세대값. 방을 나가거나 재연결하면 올라가고, 이전 세대의 늦은
  /// 전사 완료는 무시된다.
  int _interpGeneration = 0;

  // ── 🔵 [만능 통역 Always-on] 마이크 수명과 상태 축 ───────────────────────
  // 마이크는 상대가 들어온 뒤 **한 번만** 열고 세션이 끝날 때까지 유지한다.
  // 턴 경계는 서버 VAD와 오디오 게이트가 전담한다 — recorder를 턴마다
  // stop/start하지 않는다(그 왕복이 첫 소리 지연의 정체였다).

  /// 캡처를 여는 중. 스냅샷이 연달아 떨어져도 마이크를 두 번 열지 않는다.
  bool _interpStarting = false;

  /// 이 상대 세션에서 자동 시작을 이미 시도했는가. 직접 대화의
  /// `_autoStartAttempted`와 같은 정책이다 — 실패 후 무한 재시도로 권한 창이
  /// 반복해 뜨는 것을 막고, 상대가 나가면 풀어 다음 상대에 다시 시도한다.
  bool _interpAutoStartAttempted = false;

  /// 준비가 실패로 끝났다. 화면이 "준비 중"에 영원히 머무는 대신 왜 말이
  /// 안 가는지 말해 줘야 한다.
  bool _interpStartFailed = false;

  /// 🔁 [RECONNECT] 전사 소켓이 끊겨 다시 붙는 중. **실패가 아니다** —
  /// 통화가 살아 있는 동안은 계속 붙어 보므로, 화면도 "실패"가 아니라
  /// "연결 중"이라고 적어야 한다.
  bool _interpSttReconnecting = false;

  // ==========================================================================
  // 🔁 [INTERP-RETRY] 못 붙었을 때 다시 붙는다
  // --------------------------------------------------------------------------
  // 규칙은 `duo_interp_retry.dart`에 있고 여기서는 시계만 건다. 자동 3회
  // (2·5·10초)가 다 지나면 화면의 "다시 시도"로 넘긴다.
  //
  // 🚫 실패해도 Firestore로 갈아타지 않는다 — 통로는 통화가 시작될 때 박히고
  //   끝날 때까지 고정이다(`_interpTransport`).
  // ==========================================================================

  /// 📮 [INTERP-PENDING] DataChannel이 안 열려 못 보낸 발화를 잠깐 든다.
  ///
  /// **DataChannel 송신 재시도 큐다.** 파이프라인을 다시 돌리는 물건이 아니다 —
  /// 처음 만든 payload를 그대로 다시 밀어 넣고, `msgId`도 그대로다.
  /// 규칙(5건·10초)은 `duo_interp_pending_sends.dart`에 있다.
  final DuoInterpPendingSendQueue _interpPending = DuoInterpPendingSendQueue();

  /// 몇 번 걸었고 다음은 언제인가. 통화 한 번짜리다.
  final DuoInterpRetryPolicy _interpRetry = DuoInterpRetryPolicy();

  /// 예약된 재시도. null이면 지금 기다리는 것이 없다.
  Timer? _interpRetryTimer;

  /// 통역 마이크가 **실제로 살아 있는가.**
  ///
  /// `_interpCapture`만 보면 안 된다 — WebRTC 경로는 그 필드를 채우지 않고
  /// `_interpMicTap`을 채운다. 한쪽만 보면 이미 도는 통역 위에 두 번째 시작을
  /// 얹게 된다.
  bool get _interpCaptureLive =>
      _interpCapture != null || _interpMicTap != null;

  /// 화면에 "다시 시도"를 띄울 것인가. 자동 재시도가 다 끝났을 때만이다.
  bool get _interpShowManualRetry =>
      !_isDirectMode &&
      _interpStartFailed &&
      _interpRetryTimer == null &&
      _hasConversationPartner &&
      !_isExiting &&
      (_useInterpWebrtc || _isAiDuo) &&
      !_interpCaptureLive &&
      !_interpStarting;

  /// 내 마이크 국면. **UI 마이크 등은 오직 이 값과 [_interpReady]만 본다.**
  InterpMicPhase _interpMicPhase = InterpMicPhase.waitingPartner;

  /// 상대 발화 처리 국면. 내 마이크와 독립이다.
  InterpPartnerPhase _interpPartnerPhase = InterpPartnerPhase.idle;

  /// 게이트를 다시 열 예정인 타이머. 재생이 연달아 오면 앞선 예약은 버린다.
  Timer? _interpGateReopenTimer;

  /// 내 발화 일련번호와 발화 시작 시각. History 순서 복원용이다
  /// (직접 대화의 `_directSeq`/`_directSpeechStartedAt`과 같은 목적).
  int _interpSeq = 0;
  DateTime? _interpSpeechStartedAt;

  /// 🎙️ [SOCKET-PCM] 소켓 갈래에서 발화 소리를 담는 자리.
  ///
  /// Deepgram 갈래는 `DuoSttPipeline` 안에 같은 것이 이미 있다. 소켓 갈래에만
  /// 없어서 origin probe도, 통화 후 재전사도 설 자리가 없었다.
  /// **소켓으로 도는 통화에서만 만든다.**
  DuoSocketPcmCapture? _interpSocketPcm;

  /// 🌐 [INTERP-ORIGIN] 로비값이 맞는지 **한 번 더 들어 볼** 소리.
  ///
  /// 기록에 쓰는 전사는 로비 언어로 박고 나가므로, 그 글자로는 로비값이
  /// 틀렸는지 알 수 없다(틀렸으면 음차로 돌아온다). 판정은 같은 소리를
  /// 자동 감지로 다시 들어서 한다. 판정이 끝나면 버린다.
  DuoCapturedUtterance? _interpOriginProbe;

  /// 그 소리가 어느 발화였나. 유저가 안내 창에서 언어를 바꾸면 이 발화를
  /// 새 언어로 다시 전사해 기록을 고친다.
  String _interpOriginProbeUttId = '';

  /// item_id 없이 도착한 마지막 전사문과 그 시각. 중복 판정용이다
  /// ([_isDuplicateEmptyIdTranscript] 참고).
  String _lastEmptyIdTranscript = '';
  DateTime? _lastEmptyIdTranscriptAt;

  /// 상태등의 약한 맥박. **발화 중에만 돈다** — 가만히 있는 화면에서 프레임을
  /// 계속 태우지 않기 위해 [_setInterpMicPhase]가 켜고 끈다.
  late final AnimationController _interpPulse;

  /// 호스트가 상대를 기다리는 동안 초대 버튼의 위치를 알려 주는 맥박.
  /// 아이콘만 움직이고 IconButton의 56dp 터치 영역과 동작은 그대로 둔다.
  late final AnimationController _invitePulse;

  /// 상대 발화 재생기. tts-1 PCM을 받는 대로 튼다(mp3 통파일 대기 없음).
  TtsAdapter? _interpTts;

  /// 🔊 [INTERP-PLAY] 통역 TTS를 통화 경로로 내보내는 재생기.
  /// 어댑터와 수명을 같이한다 — 계측값을 프리롤 줄에 실으려고 들고 있다.
  DuoInterpPcmPlayer? _interpPcmSink;
  int _interpTtsTurnSeq = 0;

  /// 🔇 [ECHO] 앱이 마지막으로 말을 끝낸 시각.
  ///
  /// 이번 변경으로 두 가지가 한꺼번에 바뀌었다 — 앱이 **나와 같은 언어로**
  /// 말하게 된 것(언어)과 마이크·전사 경로가 바뀐 것(통로)이다. 에코가 나면
  /// 둘 중 어느 쪽인지 갈라야 하는데, 판단 재료는 **재생이 끝나고 마이크가
  /// 열리기까지의 간격**이다. 간격이 충분한데도 에코면 언어 탓이고(같은 언어라
  /// 필터가 못 거른다), 간격이 짧거나 음수면 통로 탓이다(마이크가 너무 일찍 열렸다).
  DateTime? _interpTtsEndedAt;

  /// 🎚️ [AEC-PROBE] 재생 중 마이크 세기와 잡음 바닥을 따로 모으는 계측기.
  /// **아무것도 막지 않는다** — 게이트를 재생 중에도 열 수 있는지 판단할
  /// 재료를 모을 뿐이다. 자세한 것은 [DuoAecProbe] 주석에 있다.
  final DuoAecProbe _aecProbe = DuoAecProbe();

  /// 아직 안 끝난 History/채널 저장들. 종료 전에 이것들을 기다린다.
  final Set<Future<void>> _directSaves = <Future<void>>{};

  /// 이미 저장한 전사 item. 같은 발화가 두 번 들어와도 한 번만 남긴다.
  final Set<String> _savedDirectItemIds = <String>{};

  /// History에 실제로 쓴 메시지 수. 직접 대화는 말풍선을 만들지 않으므로
  /// `_localMessages`로 저장 여부를 판단하면 히스토리가 통째로 지워진다.
  int _historyMessageCount = 0;

  // 🆕 [게스트 언어 오버레이] 초대 게스트(회원·비회원)가 입장 전 언어쌍 선택
  bool _showLangOverlay = false;
  bool _boardGuestLanguagesConfirmed = false;
  String? _pendingJoinRoomId;
  DateTime? _privateInviteExpiry;
  String? _pinnedChat, _pinnedNative, _pinnedTarget;
  bool get _roomOther => _pinnedChat == null
      ? isOtherChatLanguageSelected
      : _pinnedChat == kOtherChatLanguage;
  bool _restoring = false;
  bool _disposed = false;
  bool _foreground = true;
  late final String _attemptId =
      FirebaseFirestore.instance.collection('duo_sessions').doc().id;
  bool get _alive =>
      mounted &&
      !_disposed &&
      !_isExiting &&
      _exitFlow == null &&
      _myUid.isNotEmpty &&
      FirebaseAuth.instance.currentUser?.uid == _myUid;
  void _pinHost(Map<String, dynamic> data) {
    final settings = InvitedHostSettings.fromRoom(data,
        currentNative: FFAppState().chatLang,
        currentTarget: FFAppState().targetLang);
    _pinnedChat = settings.chat;
    _pinnedNative = settings.native;
    _pinnedTarget = settings.target;
    if (settings.tier != null && _iAmMember) {
      VoiceTierSession.activate(parseVoiceTier(settings.tier),
          reason: 'private_host_restore');
    }
  }

  Future<bool> _privateHostUpdate = Future<bool>.value(true);
  bool _privateGuestWaiting = false;
  bool _guestRoomRead = false;
  bool _privateGuestInvite = false;
  bool _privateGuestAdmitted = false;

  /// 게스트 언어 오버레이가 고를 수 있는 언어. 드롭다운 목록이자
  /// 저장값이 유효한지 판정하는 기준이다.
  static const List<String> _kGuestLangs = [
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
    'Indonesian'
  ];

  /// 폰 시스템 언어를 못 읽거나 목록 밖일 때 쓰는 ORIGIN.
  /// **초대받는 쪽은 영어권 이용자를 기준으로 본다** — 팝업 문구도 영어다.
  static const String _kGuestDefaultNativeLang = 'English';

  /// ORIGIN이 영어일 때의 짝. 아래 [_guestTargetFor]가 쓴다.
  static const String _kGuestDefaultTargetLang = 'Korean';

  /// 시스템 언어 코드 → 로비 언어 이름. 목록 밖 언어는 여기 없다.
  static const Map<String, String> _kLocaleToGuestLang = <String, String>{
    'en': 'English',
    'ja': 'Japanese',
    'zh': 'Chinese',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'ko': 'Korean',
    'hi': 'Hindi',
    'ru': 'Russian',
    'pt': 'Portuguese',
    'it': 'Italian',
    'nl': 'Dutch',
    'vi': 'Vietnamese',
    'id': 'Indonesian',
  };

  /// 이 폰의 시스템 언어. 목록 밖이면 [_kGuestDefaultNativeLang].
  ///
  /// 초대를 받은 사람은 **자기 폰 언어로 말한다**고 보는 것이 넘겨짚기보다
  /// 정확하다. 로비를 한 번도 안 열어 본 게스트에게 이 값이 쓰인다.
  static String _guestNativeFromDevice() {
    final String code = WidgetsBinding
        .instance.platformDispatcher.locale.languageCode
        .trim()
        .toLowerCase();
    return _kLocaleToGuestLang[code] ?? _kGuestDefaultNativeLang;
  }

  /// ORIGIN의 짝이 되는 TARGET. **절대 ORIGIN과 같지 않다.**
  ///
  /// 예전에는 TARGET 기본값이 'Korean' 하나로 박혀 있었다. 저장된 TARGET은
  /// 처음 설치하면 빈 문자열이라 목록 밖으로 걸려 항상 이 값으로 채워졌고,
  /// 한국어 폰 게스트는 ORIGIN=Korean · TARGET=Korean으로 입장했다 —
  /// **배울 언어가 자기 모국어**가 되는 상태다. 그러면 히스토리의 두 줄이
  /// 같은 글이 되어 나란히 둘 이유가 사라진다.
  static String _guestTargetFor(String native) =>
      native == 'English' ? _kGuestDefaultTargetLang : 'English';

  /// 게스트 언어 오버레이를 띄우기 전에 값을 목록 안의 값으로 맞춘다.
  /// **이 폰에 저장된 값이 목록에 있으면 그대로 둔다.** 비어 있거나 목록 밖의
  /// 값일 때만 기본값 — ORIGIN=English, TARGET=Korean — 으로 채운다.
  ///
  /// 화면에만 기본값을 보여 주고 저장값은 옛 값으로 남는 어긋남을 여기서
  /// 없앤다. 게스트가 아무것도 안 건드리고 입장해도 보이는 값과 실제로
  /// 쓰는 값(전사 언어·통역 프롬프트)이 같다.
  void _normalizeGuestLangs() {
    final app = FFAppState();
    // 한 번도 고른 적이 없으면 저장 키 자체가 없다. 그때만 폰 언어를 따른다
    // — 앱 초기값('Korean')은 유저가 고른 값과 구분되지 않으므로, 저장 키가
    // 있으면(=직접 골랐거나 이미 쓰던 값이면) 건드리지 않는다.
    final bool neverChoseNative = !app.prefs.containsKey('ff_chatLang');
    if (neverChoseNative || !_kGuestLangs.contains(app.chatLang)) {
      app.chatLang = _guestNativeFromDevice();
    }
    // TARGET은 ORIGIN과 같으면 안 된다. 배울 언어가 모국어가 되면 두 줄이
    // 같은 글이 된다.
    if (!_kGuestLangs.contains(app.targetLang) ||
        app.targetLang == app.chatLang) {
      app.targetLang = _guestTargetFor(app.chatLang);
    }
    _lgDuo(
        '[GUEST-LANG]',
        'origin=${app.chatLang} target=${app.targetLang} '
            'device=${WidgetsBinding.instance.platformDispatcher.locale.languageCode} '
            'firstTime=$neverChoseNative');
  }

  // 🆕 [PTT] Duo 무전기 상태기계
  // idle: 대기 / recording: 녹음 중 / finishing: 마이크 종료 표시 /
  // processing: STT·번역 중 / playing: TTS 재생 중 / cooldown: 재생 후 짧은 잠금
  //
  // ⚠️ **읽는 곳이 남아 있지 않다.** 만능 통역이 always-on으로 바뀌면서
  //   [InterpMicPhase]/[InterpPartnerPhase] 두 축으로 갈라졌고, 이 문자열의
  //   마지막 독자였던 PTT 마이크 버튼이 사라졌다. 직접 대화가 쓰던 쓰기
  //   (`'live'`/`'idle'`)만 남아 있는데, 그 경로를 이번 작업에서 건드리지
  //   않기로 해서 필드째로 남긴다. 직접 대화 화면을 손볼 때 같이 걷어낼 것.
  // ignore: unused_field
  String _duoState = 'idle';
  // 🆕 [과금정책] 게스트 입장 후에만 과금 시작 (호스트 대기 중 정지)
  bool _billingStarted = false;

  /// 🎙️ [VOICE-TIER] 내가 초대자일 때 쓸 등급. 비회원(홍보 통화)은 기본 음성.
  VoiceTier get _hostVoiceTier => _iAmMember ? lobbyVoiceTier : VoiceTier.basic;

  /// 로비가 하던 잔액 읽기. 실패하면 "아직 모름"으로 두고 통화는 계속한다.
  Future<void> _loadRemainingTimeForInvite() async {
    final user = FirebaseAuth.instance.currentUser;
    final value = await LobbyBrain.getRemainingTime(user);
    _lgDuo('[DUO-PAY]', 'invite_balance_load value=${value ?? 'failed'}');
    if (value == null) return;
    FFAppState().remainingTime = value;
    FFAppState().remainingTimeLoaded = true;
    LobbyBrain.lastSyncedUid = user?.uid;
    BillingTicker.instance.remainingSecondsNotifier.value = value;
  }

  /// 요금을 내는 쪽인가. 🍬 맛보기 체험자는 익명이지만 회원처럼 자기 몫을
  ///   자기 1시간에서 낸다(2026-12-10 실장님, 서버 `billing_duo.js`와 같은 뜻).
  bool get _iAmMember =>
      FirebaseAuth.instance.currentUser?.isAnonymous == false ||
      TasteTrial.active;

  // ── 💰 [DUO-PAY] 누가 내는가 (2026-11-10, duo_billing_policy.dart) ──────
  /// 상대가 회원인가. null = 상대 앱이 이 칸을 모른다(옛 앱) → 초대자가 낸다.
  bool? _partnerIsMember;

  /// 상대 회원의 잔액이 없어 초대자가 대신 내기로 했는가(방 문서).
  bool _hostCoversPartner = false;

  /// 게스트인 내가 지금 내 잔액으로 내고 있는가.
  bool _guestBilling = false;
  bool _partnerEmptyReported = false;
  bool _partnerEmptyPromptShown = false;

  /// 🎙️ [VOICE-TIER] 회원은 자기 로비 등급으로 듣는다. 비회원은 돈을 내는
  ///   회원 상대의 등급을 따른다 — 초대자 쪽은 `voice_tier`, 게스트 쪽은
  ///   `partnerVoiceTier`. 초대자가 대신 내게 된 회원 게스트도 초대자 등급.
  void _applyDuoVoiceTier(Map<String, dynamic>? data, String reason) {
    if (data == null) return;
    Object? raw;
    if (!_iAmMember) {
      raw = _amIHost
          ? (data['partnerIsMember'] == true ? data['partnerVoiceTier'] : null)
          : data['voice_tier'];
    } else if (!_amIHost && data['hostCoversPartner'] == true) {
      raw = data['voice_tier'];
    } else if (!_amIHost && data['hostIsMember'] == false) {
      // 비회원이 연 방에 회원이 들어왔다. 회원이 양쪽 몫을 내되 기본 음성으로
      // 간다(2026-11-10 실장님) — 입장 안내 문구와 같은 요금이다.
      raw = VoiceTier.basic.name;
    }
    if (raw == null) return;
    final tier = parseVoiceTier(raw);
    if (tier != VoiceTierSession.active) {
      VoiceTierSession.activate(tier, reason: reason);
    }
  }

  DuoPayShare get _myPayShare {
    return duoPayShareFor(
      iAmMember: _iAmMember,
      iAmHost: _amIHost,
      partnerIsMember: _partnerIsMember,
      hostCoversPartner: _hostCoversPartner,
    );
  }

  BillingRate? get _duoBillingRate => duoBillingRateFor(
        _myPayShare,
        direct: _isDirectMode,
        tier: VoiceTierSession.active,
      );

  // ── 💰 [서버 세션] 회원의 Duo 과금은 서버가 판정한다 ──────────────────────
  //   누가 얼마를 내는지(몫·배율)는 서버가 방과 회원 장부를 읽어 정한다. 이 화면은
  //   "게스트가 입장했다 / 방이 바뀌었다 / 나간다"만 알린다. 방 문서에 앱이 쓴 값
  //   (hostIsMember·hostCoversPartner)은 서버 판정에 쓰이지 않는다.
  //   비회원은 낼 몫이 없어 옛 경로(무료)로 둔다.
  bool get _useServerDuoBilling =>
      _iAmMember && BillingTicker.instance.duoServerAvailable;

  bool _duoShareListening = false;

  void _onDuoShareChanged() {
    final share = BillingTicker.instance.duoShare.value;
    if (_amIHost || share.isEmpty) return;
    // 게스트: 서버가 내 몫을 없앴으면(대신 내기·무료) 무료 게스트로 돌아간다.
    final paying = share == 'own' || share == 'both';
    _guestBilling = paying;
    DuoPartnerPays.active = paying;
    _lgDuo('[DUO-PAY]', 'server_share=$share guest_billing=$paying');
  }

  void _startDuoBillingServer() {
    if (!_duoShareListening) {
      _duoShareListening = true;
      BillingTicker.instance.duoShare.addListener(_onDuoShareChanged);
    }
    if (!_amIHost && !_billingStarted) {
      // 낼지 말지는 서버가 정한다. 결과가 올 때까지는 자기 몫으로 보고 연다.
      _guestBilling = true;
      DuoPartnerPays.active = true;
    }
    BillingTicker.instance.setSessionIdentifiers(
      sessionDocId: _myHistoryRef?.id,
      roomId: _duoSessionRef?.id ?? widget.roomId,
    );
    BillingTicker.instance.setRate(billingRateFor(VoiceTierSession.active));
    BillingTicker.instance.start();
    if (!_billingStarted) {
      _billingStarted = true;
      BillingTicker.instance.logMode('duo');
      resetBillingIdle();
      if (BillingTicker.instance.isPaused) BillingTicker.instance.resume();
    } else {
      BillingTicker.instance.duoSync('room_changed',
          preservePause: isBillingIdlePaused || !ownsBillingForeground);
    }
  }

  /// 몫이 바뀔 때마다 다시 불러도 된다(배율만 갈아 끼운다).
  bool _guestBalanceReady = false;
  bool _peerConnected = true;
  bool _publishingConnection = false;
  bool _publishedConnection = false;
  bool get _transportReady => _isDirectMode
      ? _relayConnected && _partnerRelayConnected && _micActive
      : _interpDataOpen && _interpCaptureLive;

  void _maybeBillConnected() {
    if (!_alive ||
        _isAiDuo ||
        !_isPartnerOnline ||
        !_transportReady ||
        !_peerConnected ||
        (!_amIHost && !_guestBalanceReady) ||
        _billingStarted) return;
    if (_leasedGuest && !_publishedConnection) {
      if (!_publishingConnection) unawaited(_publishConnection());
      return;
    }
    if (!_amIHost &&
        _myPayShare == DuoPayShare.own &&
        FFAppState().hasConfirmedZeroTime) {
      unawaited(_reportPartnerBalanceEmpty('join_zero_balance'));
      return;
    }
    _startDuoBilling();
  }

  Future<void> _publishConnection() async {
    _publishingConnection = true;
    final ref = _duoSessionRef!;
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final data = (await tx.get(ref)).data() as Map<String, dynamic>?;
        if (!_alive ||
            !_transportReady ||
            data == null ||
            !PrivateDuoLease.owns(data, _myUid, _attemptId) ||
            data['privateConfirmed'] != _attemptId ||
            data['isPartnerJoined'] != true ||
            data['isDuoEnabled'] != true) throw StateError('Disconnected');
        tx.update(ref, {'privateConnected': _attemptId});
      });
      _publishedConnection = true;
      _maybeBillConnected();
    } catch (_) {
      if (_alive) unawaited(_handleAutoSaveAndExit('connection_unconfirmed'));
    } finally {
      _publishingConnection = false;
    }
  }

  void _startDuoBilling() {
    if (_useServerDuoBilling) {
      _startDuoBillingServer();
      return;
    }
    final rate = _duoBillingRate;
    _lgDuo(
      '[DUO-PAY]',
      'share=${_myPayShare.name} rate=${rate?.name ?? 'none'} host=$_amIHost '
          'member=$_iAmMember partnerMember=$_partnerIsMember '
          'covers=$_hostCoversPartner direct=$_isDirectMode',
    );
    if (rate == null) {
      if (_billingStarted) _stopDuoBilling();
      return;
    }
    if (!_amIHost) {
      // 게스트 차감은 기본으로 막혀 있다(무료 Duo 게스트). 내가 낼 때만 연다.
      _guestBilling = true;
      DuoPartnerPays.active = true;
    }
    BillingTicker.instance.setSessionIdentifiers(
      sessionDocId: _myHistoryRef?.id,
      roomId: _duoSessionRef?.id ?? widget.roomId,
    );
    BillingTicker.instance.setRate(rate);
    BillingTicker.instance.start();
    // 💰 [BILLING-IDLE] 통화가 1분간 조용하면 정지, 다시 말하면 재개.
    //   예전에는 Duo만 유휴 타이머가 없어 켜 둔 채 잊으면 계속 차감됐다.
    if (!_billingStarted) {
      _billingStarted = true;
      BillingTicker.instance.logMode('duo');
      resetBillingIdle();
      if (BillingTicker.instance.isPaused) BillingTicker.instance.resume();
    }
  }

  void _stopDuoBilling() {
    if (!_amIHost && !_guestBilling) return;
    _billingStarted = false;
    clearBillingIdle();
    BillingTicker.instance.pause();
  }

  /// 게스트인 내가 내던 것을 멈춘다(초대자가 대신 내기로 했거나 나갈 때).
  void _releaseGuestBilling() {
    if (!_guestBilling) return;
    _stopDuoBilling();
    _guestBilling = false;
    DuoPartnerPays.active = false;
    _lgDuo('[DUO-PAY]', 'guest_billing=false');
  }

  /// 게스트 회원의 잔액이 0이 됐다 — 초대자(회원)에게 알린다.
  Future<void> _reportPartnerBalanceEmpty(String reason) async {
    print('[DUO-DIAG] reportPartnerBalanceEmpty reason=$reason '
        'already=$_partnerEmptyReported');
    if (_partnerEmptyReported) return;
    _partnerEmptyReported = true;
    _lgDuo('[DUO-PAY]', 'partner_balance_empty reason=$reason');
    try {
      await _duoSessionRef?.update({'partnerBalanceEmpty': true});
    } catch (e) {
      _lgDuo('[DUO-PAY]', 'report_failed(${e.runtimeType})');
    }
  }

  void _onGuestBalanceGrace() {
    print('[DUO-DIAG] guestGrace host=$_amIHost guestBilling=$_guestBilling '
        'partnerIsMember=$_partnerIsMember '
        'grace=${BillingTicker.instance.balanceGraceActive.value}');
    if (_amIHost || !_guestBilling || _partnerIsMember != true) return;
    if (!BillingTicker.instance.balanceGraceActive.value) return;
    unawaited(_reportPartnerBalanceEmpty('grace'));
  }

  /// 게스트가 듣는 방 문서. 초대자가 대신 내기로 하면 내 차감을 멈춘다.
  void _onGuestSessionDoc(Map<String, dynamic> data) {
    if (_amIHost) return;
    if (_leasedGuest &&
        (data['isDuoEnabled'] != true ||
            data['isPartnerJoined'] != true ||
            !PrivateDuoLease.owns(data, _myUid, _attemptId))) {
      unawaited(_handleAutoSaveAndExit('private_seat_lost'));
      return;
    }
    if (_useServerDuoBilling) {
      // 서버 전용 칸(hostCoversPartnerServer)만 본다. 서버가 내 세션을 닫아 준다.
      if (data['hostCoversPartnerServer'] == true && !_hostCoversPartner) {
        _hostCoversPartner = true;
        _lgDuo('[DUO-PAY]', 'host_covers_partner(server)');
        BillingTicker.instance.duoSync('host_covers', preservePause: isBillingIdlePaused || !BillingTicker.instance.appInForeground.value);
      }
      return;
    }
    if (data['hostCoversPartner'] == true && !_hostCoversPartner) {
      _hostCoversPartner = true;
      _lgDuo('[DUO-PAY]', 'host_covers_partner');
      _applyDuoVoiceTier(data, 'duo_host_covers');
      _releaseGuestBilling();
    }
  }

  /// 비회원이 연 방에 들어온 회원에게 한 번 알린다 — 내가 양쪽 몫을 낸다.
  bool _nonMemberHostNoticeShown = false;
  void _notifyNonMemberHostPay() {
    if (_nonMemberHostNoticeShown || !mounted) return;
    _nonMemberHostNoticeShown = true;
    _lgDuo('[DUO-PAY]', 'non_member_host_notice direct=$_isDirectMode');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isExiting) return;
      showDialog<void>(
        context: context,
        builder: (ctx) {
          final copy = DuoInviteCopy.forLocaleCode(appUiCodeOf(ctx));
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              copy['nonMemberHostTitle'],
              style:
                  const TextStyle(color: Sv.ink, fontWeight: FontWeight.w800),
            ),
            content: Text(
              copy[_isDirectMode
                  ? 'nonMemberHostDirect'
                  : 'nonMemberHostInterp'],
              style: const TextStyle(color: Sv.muted, height: 1.45),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
              ),
            ],
          );
        },
      );
    });
  }

  /// 초대자(회원)에게: 상대 회원 잔액이 없다. 대신 내면 계속, 아니면 종료.
  Future<void> _askCoverPartner() async {
    print('[DUO-DIAG] askCoverPartner shown');
    // ⏱️ 답이 없으면 거절로 본다(2026-11-10 실장님). 창을 띄워 둔 채 통화를
    //   이어가면 상대 몫을 아무도 내지 않기 때문이다.
    BuildContext? dialogContext;
    bool answered = false;
    final autoDecline = Timer(kCoverPartnerAnswerWindow, () {
      final ctx = dialogContext;
      if (answered || ctx == null || !ctx.mounted) return;
      _lgDuo('[DUO-PAY]', 'cover_partner timeout → declined');
      Navigator.pop(ctx, false);
    });
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final copy = DuoInviteCopy.forLocaleCode(appUiCodeOf(ctx));
        dialogContext = ctx;
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            copy['coverPartnerTitle'],
            style: const TextStyle(color: Sv.ink, fontWeight: FontWeight.w800),
          ),
          content: Text(
            copy['coverPartnerBody'],
            style: const TextStyle(color: Sv.muted, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(copy['coverPartnerNo']),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(copy['coverPartnerYes']),
            ),
          ],
        );
      },
    );
    answered = true;
    autoDecline.cancel();
    if (!mounted || _isExiting) return;
    _lgDuo('[DUO-PAY]', 'cover_partner answer=$ok');
    if (ok == true) {
      if (_useServerDuoBilling) {
        // 서버가 게스트 잔액 소진을 확인하고 방에 기록한다(앱이 쓰는 값은 판정에 안 쓴다).
        final roomId = _duoSessionRef?.id ?? widget.roomId;
        final approved = roomId != null &&
            await BillingTicker.instance.approveDuoCover(roomId);
        if (!mounted || _isExiting) return;
        _lgDuo('[DUO-PAY]', 'server_cover approved=$approved');
        if (approved) {
          _hostCoversPartner = true;
          BillingTicker.instance.duoSync('cover_approved', preservePause: isBillingIdlePaused || !BillingTicker.instance.appInForeground.value);
        } else {
          unawaited(_handleAutoSaveAndExit('partner_balance_declined'));
        }
        return;
      }
      _hostCoversPartner = true;
      try {
        await _duoSessionRef?.update({'hostCoversPartner': true});
      } catch (e) {
        _lgDuo('[DUO-PAY]', 'cover_write_failed(${e.runtimeType})');
      }
      if (_billingStarted) _startDuoBilling();
    } else {
      unawaited(_handleAutoSaveAndExit('partner_balance_declined'));
    }
  }

  // ── 📣 [PROMO] 비회원 초대 통화 끝 안내 ──────────────────────────
  // 통화 시간 상한(예전 3분)은 없앴다. 비회원 글은 회원만 받고, 회원이 양쪽을
  // 부담하기 때문이다. 끝 안내 카드(가입·공부방 체험)만 남아 있다.
  bool _promoEndCardShown = false;

  /// 홍보 통화가 끝났을 때의 안내 카드. 비회원에게는 가입 아이콘을 보여 주고
  /// 'signup' / 'trial'(공부방 5분 체험, 남은 대화가 있을 때만) / 'later'를
  /// 돌려준다. 회원에게는 확인 하나뿐이다.
  Future<String?> _showPromoEndCard({
    required bool fullTime,
    required bool offerStudyTrial,
  }) {
    final anonymous = FirebaseAuth.instance.currentUser?.isAnonymous ?? true;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final copy = DuoInviteCopy.forLocaleCode(appUiCodeOf(dialogContext));
        // 로고 그림 파일은 프로젝트에 없다(Intro도 대체 아이콘을 쓴다).
        // 아이콘으로 그린다.
        Widget logo(Widget icon, Color background) => InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => Navigator.pop(dialogContext, 'signup'),
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: icon,
              ),
            );
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            fullTime ? copy['promoEndTitle'] : copy['promoEndTitleEarly'],
            style: const TextStyle(color: Sv.ink, fontWeight: FontWeight.w800),
          ),
          // 글자를 크게 쓰는 폰에서 넘쳐 잘렸다(10-30 S25). 스크롤로 감싼다.
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  anonymous
                      ? copy['promoEndGuestBody']
                      : copy['promoEndMemberBody'],
                  style: const TextStyle(color: Sv.muted, height: 1.5),
                ),
                if (anonymous) ...[
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      logo(
                        const FaIcon(FontAwesomeIcons.google,
                            color: Color(0xFF4285F4), size: 24),
                        Colors.white,
                      ),
                      const SizedBox(width: 18),
                      logo(
                        const Icon(Icons.chat_bubble, color: Sv.ink, size: 22),
                        const Color(0xFFFEE500),
                      ),
                    ],
                  ),
                  if (offerStudyTrial) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(dialogContext, 'trial'),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: Text(copy['promoTryStudy']),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Sv.purple,
                        side: const BorderSide(color: Sv.line),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          actions: anonymous
              ? [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, 'later'),
                    child: Text(copy['later']),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, 'signup'),
                    child: Text(copy['promoSignUp']),
                  ),
                ]
              : [
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, 'ok'),
                    child: Text(copy['promoOk']),
                  ),
                ],
        );
      },
    );
  }

  /// 🚩 통화 상대 신고. 한 번으로는 상대에게 불이익이 없다 — 나와 그 사람이
  /// 다시 연결되지 않을 뿐이다. 누적 판단은 서버(`reportDuoPartner`)가 한다.
  Future<void> _reportPartner() async {
    final roomId = _duoSessionRef?.id;
    if (roomId == null || _isExiting) return;
    final copy = DuoInviteCopy.forSystemLocale();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(copy['reportTitle'], style: const TextStyle(color: Sv.ink)),
        content: Text(copy['reportBody'],
            style: const TextStyle(color: Sv.muted, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(copy['reportCancel']),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(copy['reportConfirm']),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _isExiting) return;
    // 서버 응답보다 먼저 세운다. 기다리는 사이에 상대가 나가 종료가 시작돼도
    // 이 통화가 저장되지 않아야 한다.
    _discardReportedCall = true;
    _originalVoiceUpload?.close(discard: true);
    var reported = false;
    try {
      await DuoBoardService.reportPartner(roomId);
      reported = true;
      _lgDuo('[REPORT]', 'sent role=$_myRole');
    } catch (error) {
      _lgDuo('[REPORT]', 'failed=${error.runtimeType}');
    }
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(reported ? copy['reportDone'] : copy['reportFailed'])));
    await _handleAutoSaveAndExit('reported_partner');
  }

  // ── 💰 [BILLING-IDLE] Duo의 "대화 중" 판정 ────────────────────────
  // 다른 방과 달리 재생기 상태로는 알 수 없다. 릴레이는 침묵도 계속 보내서
  // "수신 중"이 곧 "대화 중"이 아니기 때문이다. 그래서 **양쪽 목소리를
  // 따로 본다** — 내 말은 Server VAD가, 상대 말은 들어온 PCM의 진폭이 알려
  // 준다. 상대만 말하는 동안 호스트가 유휴로 빠지면, 대화가 이어지는데도
  // 과금이 멈춘다.
  DateTime? _lastPartnerVoiceAt;

  /// 상대 목소리로 볼 최소 진폭(PCM16). 생마이크 노이즈는 이보다 훨씬 작다.
  static const int _kPartnerVoiceThreshold = 1200;

  /// 마지막 목소리 이후 이 시간까지는 "대화 중"으로 본다. 말 사이의 자연스러운
  /// 끊김에서 유휴로 떨어지지 않게 하는 여유다.
  static const Duration _kVoiceActivityWindow = Duration(seconds: 3);

  void _noteInboundAudio(Uint8List pcm) {
    // 16bit little-endian. 두 바이트씩 훑되 전부 볼 필요는 없다 —
    // 매 프레임 수천 샘플이라 띄엄띄엄 봐도 큰 소리는 걸린다.
    for (int i = 0; i + 1 < pcm.length; i += 64) {
      final int v = (pcm[i + 1] << 8) | pcm[i];
      final int sample = v >= 0x8000 ? v - 0x10000 : v;
      if (sample.abs() >= _kPartnerVoiceThreshold) {
        _lastPartnerVoiceAt = DateTime.now();
        if (isBillingIdlePaused) _noteDuoBillingActivity('duo_peer_voice');
        return;
      }
    }
  }

  @override
  String get billingModeName => 'duo';

  /// Only participants with an actual payment share may resume after silence.
  @override
  bool get isBillingEnabled {
    if (!_billingStarted || _isExiting || _disposed) return false;
    if (_isAiDuo) return _iAmMember;
    if (_useServerDuoBilling) {
      final share = BillingTicker.instance.duoShare.value;
      return share == 'own' || share == 'both' ||
          (share.isEmpty && (_amIHost || _guestBilling));
    }
    return _duoBillingRate != null;
  }

  /// ⚠️ **기준은 "마이크가 열려 있는가"가 아니라 "실제로 말하고 있는가"다.**
  /// 만능 통역이 always-on이 되면서 마이크는 세션 내내 열려 있으므로, 열림을
  /// 기준으로 삼으면 유휴 판정이 영영 서지 않는다. 두 방식 모두 서버 VAD가
  /// 잡은 `isUserSpeaking`만 본다.
  @override
  bool get isBillingBusy {
    if (_directStt?.isUserSpeaking == true && _micActive && !_directMuted) return true;
    // 게이트가 열려 있을 때만 본다. 닫힌 채 굳은 `isUserSpeaking`으로 유휴
    // 판정이 막히는 일이 없게 하는 이중 안전장치다(1차 방어는 닫을 때의 flush).
    final interp = _interpStt;
    if (interp != null && interp.isUserSpeaking && interp.audioGateOpen) {
      return true;
    }
    // 상대 말을 통역해 들려주는 중이면 대화가 도는 중이다.
    if (_interpPartnerPhase != InterpPartnerPhase.idle || _aiDuoPlaybackLive) return true;
    final at = _lastPartnerVoiceAt;
    if (at != null && DateTime.now().difference(at) < _kVoiceActivityWindow) {
      return true;
    }
    return false;
  }

  void _noteDuoBillingActivity(String reason) {
    if (!canResumeBillingFromActivity) return;
    if (isBillingIdlePaused) {
      resetBillingIdle();
    } else {
      holdBillingIdle();
    }
    BillingTicker.instance.resumeFromActivity(reason);
  }

  // 🆕 [PTT 에코 차단] 최근 앱이 생성/표시한 문장 보관 (target/original 혼합, 최대 10개)
  final List<String> _recentGenerated = [];

  /// 📢 [PARTNER-ECHO] **상대 폰이** 방금 소리 낸 문장들.
  ///
  /// `_recentGenerated`와 갈라 둔다. 저건 내 폰이 낸 소리이고 시간 기준이
  /// 내 재생 종료(`_latestTtsEnd`)인데, 이쪽은 기준이 상대의 알림이다.
  /// 한 상자에 섞으면 어느 시계로 재야 할지 알 수 없다.
  final PartnerEchoMemory _partnerEcho = PartnerEchoMemory();

  String _normForEcho(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^\w가-힣]'), '');

  void _rememberGenerated(String s) {
    final t = s.trim();
    if (t.isEmpty) return;
    _recentGenerated.add(t);
    while (_recentGenerated.length > 10) {
      _recentGenerated.removeAt(0);
    }
  }

  // 토큰 자카드 유사도 (0~1)
  double _jaccard(String a, String b) {
    final sa = a
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    final sb = b
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    if (sa.isEmpty || sb.isEmpty) return 0.0;
    final inter = sa.intersection(sb).length;
    final uni = sa.union(sb).length;
    return uni == 0 ? 0.0 : inter / uni;
  }

  /// 이 폰이 마지막으로 소리를 낸 시각.
  ///
  /// 재생 경로는 이제 하나다 — `_speakPartner`의 스트리밍 TTS(`TtsAdapter`).
  /// 예전에는 MP3/Realtime 경로가 남기던 `_lastTtsEndAt`도 함께 봤는데, 그
  /// 경로가 통째로 잠들어 값이 영영 null이었다(v150에서 걷어냈다).
  DateTime? _latestTtsEnd() => _interpTtsEndedAt;

  /// 방금 앱이 읽은 문장이 마이크로 되돌아온 것인지.
  ///
  /// 🔇 **에코는 이 폰에서 소리가 나왔을 때만 성립한다.** 스피커가 조용했으면
  ///   되돌아올 소리도 없다. 예전에는 이 전제를 확인하지 않아서, 몇 분 동안
  ///   아무 소리도 내지 않은 상태에서 사용자가 **같은 말을 두 번 하면 두 번째가
  ///   에코로 버려졌다**(업로드조차 되지 않아 상대는 그 말을 듣지 못했다).
  ///   `_recentGenerated`에는 내가 한 말도 들어가는데 목록에 시간 제한이 없어,
  ///   열 턴 전에 한 말까지 계속 막고 있었다.
  ///
  ///   그래서 재생 직후 [_kEchoWindow] 안에서만 따진다. 진짜 에코는 재생과
  ///   겹치거나 바로 뒤에 오므로 이 창이면 충분하고, 창 밖에서는 근거 없이
  ///   막지 않는다 — 짧고 유효한 발화를 소리 없이 삼키는 쪽이 더 나쁘다.
  bool _looksLikeEcho(String transcript) {
    final t = transcript.trim();
    if (t.length < 4) return false;

    // 📢 [PARTNER-ECHO] 상대 폰 스피커가 낸 소리부터 본다. 아래 검사는 **내**
    //   TTS가 끝난 시각을 기준으로 하므로, 내가 아무 소리도 안 낸 동안 들어온
    //   상대 스피커 소리는 거기까지 가지도 못하고 통과했다.
    if (_looksLikePartnerEcho(t)) return true;

    final DateTime? spokeAt = _latestTtsEnd();
    if (spokeAt == null) return false;
    final int sinceTtsMs = DateTime.now().difference(spokeAt).inMilliseconds;
    if (sinceTtsMs > _kEchoWindow.inMilliseconds) return false;

    final tn = _normForEcho(t);

    // TTS 종료 직후 1.2초는 엄격 모드(임계값 완화 → 더 잘 버림)
    final bool strict = sinceTtsMs < 1200;
    final double simThreshold = strict ? 0.6 : 0.8;

    for (final g in _recentGenerated) {
      if (g.isEmpty) continue;
      final gn = _normForEcho(g);
      if (gn.isEmpty) continue;
      // ① 정규화 포함 관계
      if (gn == tn || gn.contains(tn) || tn.contains(gn)) return true;
      // ② 토큰 자카드 유사도
      if (_jaccard(g, t) >= simThreshold) return true;
    }
    return false;
  }

  /// 📢 [PARTNER-ECHO] 상대 폰 스피커가 방금 낸 문장인가.
  ///
  /// **마이크를 닫지 않는다.** 소리는 그대로 들어오고 전사도 된다. 여기서
  /// 하는 일은 그 전사문이 사람이 한 말인지 상대 폰이 낸 소리인지 가르는
  /// 것뿐이다 — 그래서 이 창 동안에도 진짜 발화는 살아서 지나간다.
  bool _looksLikePartnerEcho(String t) => _partnerEcho.matches(t);

  /// 📝 [KEEP-ALL] 큐에 남은 상대 발화를 **글자로만** 히스토리에 남기고 비운다.
  ///
  /// 방이 끝나는 자리에서만 부른다. 번역도 재생도 하지 않는다 — 여기서 GPT를
  /// 기다리면 정리가 늦어지고, 옮기지 못한 글자는 공부방이 맡는다.
  Future<void> _drainQueueToHistory(String reason) async {
    if (_isDirectMode || _incomingQueue.isEmpty) {
      _incomingQueue.clear();
      return;
    }
    final List<Map<String, dynamic>> left =
        List<Map<String, dynamic>>.from(_incomingQueue);
    _incomingQueue.clear();
    _lgDuo('[KEEP-ALL]', 'queue_to_history reason=$reason left=${left.length}');
    for (final data in left) {
      final String raw = data['text']?.toString() ?? '';
      if (raw.trim().isEmpty) continue;
      await _saveUntranslatedIncoming(
          data, raw, _resolvePartnerSrcLang(data, raw), 'room_end');
    }
  }

  /// 📝 [KEEP-ALL] 옮기지 못한 상대 발화를 **상대 언어 그대로** 남긴다.
  ///
  /// 원문 자리에 상대 언어를 넣고 `sourceLang`에 그 언어를 적는다. 직접
  /// 대화가 상대 발화를 저장하는 모양과 같다 — 공부방이 "내 언어가 아니다"를
  /// 알고 제대로 옮긴다. 배울글 자리는 비워 두고 [deferTarget]으로 넘긴다.
  Future<void> _saveUntranslatedIncoming(
      Map<String, dynamic> data, String raw, String srcLang, String why) async {
    final int? spokenMs = (data['spokenAt'] as num?)?.toInt();
    _lgDuo('[KEEP-ALL]',
        'saved_untranslated why=$why src=$srcLang len=${raw.trim().length}');
    await _saveHistoryMessage(
      '',
      raw.trim(),
      'SYSTEM',
      mode: kDuoModeInterpreter,
      seq: (data['seq'] as num?)?.toInt(),
      spokenAt: spokenMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(spokenMs),
      speakerUid: data['senderUid']?.toString(),
      speakerRole: data['senderRole']?.toString(),
      sourceLang: srcLang,
      deferTarget: true,
    );
  }

  /// 📢 상대가 "이 문장을 소리 낸다"고 알려 왔다.
  void _notePartnerSpoke(String text) {
    final String t = text.trim();
    if (t.isEmpty) return;
    _partnerEcho.note(t);
    _lgDuo('[PARTNER-ECHO]',
        'heard_announce len=${t.length} kept=${_partnerEcho.length}');
  }

  /// 📢 내가 지금 소리 낼 문장을 상대에게 알린다.
  ///
  /// 마주 앉는 것이 이 모드의 정상 사용이다. 그러면 **내 스피커 소리가 상대
  /// 마이크로 들어간다.** 2026-09-04 실기기에서 2m 떨어져 있을 때는 −47~−60
  /// dBFS로 들어와 세기 게이트(−42.0)가 다 걸렀지만, 50cm면 그 문턱을 넘는다.
  ///
  /// 게이트로 막지 않는 이유: 상대 마이크를 닫으면 그동안 상대가 실제로 한
  /// 말이 잘리고, 알림이 유실되면 마이크가 닫힌 채로 남는다. 대신 문장을
  /// 미리 건네 두고 **들어온 뒤에 골라낸다** — 거리와 무관하고, 알림이 못
  /// 가면 지금 동작(세기 게이트)으로 그대로 떨어진다.
  void _announceSpokenToPartner(String spoken) {
    final String t = spoken.trim();
    if (t.isEmpty || !_useInterpWebrtc) return;
    final bool sent = _interpCall?.sendData(<String, dynamic>{
          'kind': kInterpDataKindSpoke,
          'senderRole': _myRole,
          'text': t,
        }) ??
        false;
    // 📮 못 보내도 큐에 넣지 않는다. 이 알림은 **지금 이 순간에만** 쓸모가
    //   있다 — 늦게 도착하면 상대의 엉뚱한 발화를 지운다.
    _lgDuo('[PARTNER-ECHO]', 'announce ok=$sent len=${t.length}');
  }

  /// ⚠️ **직접 대화 전용으로 남은 값이다.** 만능 통역은 이 문자열을 더 이상
  /// 쓰지 않는다 — 마이크와 상대 재생을 [InterpMicPhase]/[InterpPartnerPhase]
  /// 두 축으로 따로 관리한다.
  void _setDuoState(String s) {
    if (!mounted) return;
    setState(() => _duoState = s);
  }

  // ── 🔵 [만능 통역 Always-on] readiness와 국면 전환 ───────────────────────

  /// **화면의 마이크 등이 밝아도 되는가.**
  ///
  /// 요구사항의 핵심이다 — 이 getter가 참인 것과 실제로 PCM이 STT로 흘러갈
  /// 수 있는 것이 **같은 뜻이어야 한다.** 그래서 조건을 UI용으로 따로 두지
  /// 않고, PCM이 지나가는 길목에 실제로 놓인 것들만 그대로 나열한다:
  /// 상대가 있고 / 소켓이 붙어 있고 / 캡처가 살아 있고 / 게이트가 열려 있다.
  bool get _interpReady =>
      !_isDirectMode &&
      !_isExiting &&
      _hasConversationPartner &&
      (_interpStt?.isConnected ?? false) &&
      // 🎙️ WebRTC 경로는 `_interpCapture`를 안 채운다. 한쪽만 보면 탭이
      //   멀쩡히 도는데도 "준비 안 됨"이 되어 화면에 마이크가 잠긴다.
      _interpCaptureLive &&
      (_interpStt?.audioGateOpen ?? false);

  void _setInterpMicPhase(InterpMicPhase phase) {
    if (!mounted || _interpMicPhase == phase) return;
    setState(() => _interpMicPhase = phase);
    if (phase == InterpMicPhase.speaking) {
      if (!_interpPulse.isAnimating) _interpPulse.repeat(reverse: true);
    } else {
      _interpPulse.stop();
      _interpPulse.value = 0;
    }
    _lgDuo('[INTERP-PHASE]', 'mic=${phase.name} ready=$_interpReady');
  }

  void _setInterpPartnerPhase(InterpPartnerPhase phase) {
    if (!mounted || _interpPartnerPhase == phase) return;
    setState(() => _interpPartnerPhase = phase);
    _lgDuo('[INTERP-PHASE]', 'partner=${phase.name}');
  }

  /// 게이트를 연다. 여는 조건은 [_interpReady]의 게이트 항목을 뺀 나머지와
  /// 같다 — 여기서 열면 그 즉시 [_interpReady]가 참이 된다.
  void _openInterpGate(String reason) {
    _interpGateReopenTimer?.cancel();
    _interpGateReopenTimer = null;
    if (_isDirectMode || _isExiting || !mounted) return;
    if (!_hasConversationPartner) return;
    final stt = _interpStt;
    // 🎙️ 두 경로를 다 본다. `_interpCapture`만 보면 WebRTC에서는 여기서
    //   그냥 돌아나가 게이트가 영영 안 열린다 — 탭이 PCM을 올려도 전부
    //   버려지고 화면은 `preparing`에 멈춘다. (2026-09-04 실기기에서 그랬다)
    if (stt == null || !stt.isConnected || !_interpCaptureLive) return;
    stt.openAudioGate(reason: reason);
    // 🎙️ [SOCKET-PCM] 늘려 뒀던 고리를 평소 길이로 되돌린다.
    _interpSocketPcm?.onGateOpened();
    // 닫을 때 진행 중이던 발화는 확정시켰으므로, 여는 순간은 언제나 "듣는
    // 중"에서 시작한다. 다음 `speech_started`가 오면 그때 발화 중으로 간다.
    _setInterpMicPhase(InterpMicPhase.listening);
  }

  /// 게이트를 닫는다. **캡처 객체는 건드리지 않는다** — recorder를 살려 두는
  /// 것이 always-on의 전부다. 여기서 stop을 부르면 다음 발화의 첫 소리에
  /// 다시 마이크 기동 시간이 붙는다.
  ///
  /// ⚠️ **말하는 도중에 닫히는 경우를 반드시 같이 처리한다.** 그냥 닫으면
  /// 담고 있던 소리가 버려져 유저가 이미 한 말이 통째로 사라진다.
  ///
  /// 🚨 **순서가 전부다 — 확정이 먼저, 닫는 것이 나중이다.**
  ///
  /// `closeAudioGate`는 안에서 `_capture.abort()`를 부른다. 닫고 나서
  /// flush하면 그때는 이미 버려진 뒤라 **아무것도 못 살린다.** 로그에는
  /// `flush_on_close … 말하던 중이었다`가 남는데 정작 저장되는 것이 없다.
  ///
  /// 2026-09-07 실기기 통역에서 그 일이 났다. 게이트가 닫히는 자리는 상대
  /// 목소리가 재생될 때(`tts_playing`)인데, 게스트는 호스트 말을 듣고 바로
  /// 대답하니 **정확히 그 순간에 겹친다.** 게스트 발화 두 건이 그렇게 사라졌고
  /// (`started=2 ended=1`), 호스트에는 한 글자도 안 갔다.
  void _closeInterpGate(String reason) {
    if (_qaDuoPcmEnabled && !_isAiDuo && reason == 'tts_playing') {
      _lgDuo('[QA-DUO-PCM]',
          'receiver_pcm_begin_utc_ms=${DateTime.now().millisecondsSinceEpoch}');
    }
    if (_isAiDuo && reason == 'tts_playing') _aiDuoActualPlayback?.call();
    _interpGateReopenTimer?.cancel();
    _interpGateReopenTimer = null;
    final stt = _interpStt;
    if (stt == null) return;
    // ⚠️ **이미 닫혀 있으면 flush하지 않는다.** 상대 메시지가 연달아 오면
    //   이 함수가 재생마다 불리는데, 앞 재생이 닫아 둔 상태에서 또 flush하면
    //   같은 버퍼를 두 번 확정하려 든다.
    final bool wasOpen = stt.audioGateOpen;
    final bool wasSpeaking = wasOpen && stt.hasPendingUtterance;
    if (wasSpeaking) {
      _lgDuo('[INTERP-GATE]', 'flush_on_close reason=$reason — 말하던 중이었다');
      // 🚨 닫기 **전에** 확정한다. 기다리지는 않는다 — 전사문이 오면 평소
      //   경로(`_onInterpreterTranscript`)로 흘러가고, 안 와도 세션이 상한에서
      //   대기를 풀어 준다.
      unawaited(
          stt.flushPendingUtterance(reason: reason).catchError((Object e) {
        _lgDuo('⚠️ [INTERP-GATE]', 'flush_failed=${e.runtimeType}');
        return false;
      }));
    }
    stt.closeAudioGate(reason: reason);
    // 🎙️ [SOCKET-PCM] 담던 발화는 버리되 **고리는 유지한다.** 문이 닫힌
    //   동안의 소리도 통화가 끝난 뒤에는 다시 들을 수 있어야 한다.
    _interpSocketPcm?.abortSpeech(reason);
    _interpSocketPcm?.onGateClosed();
    if (!_isDirectMode && _interpCaptureLive) {
      _setInterpMicPhase(InterpMicPhase.gated);
    }
  }

  /// item_id 없이 온 전사문이 방금 처리한 것과 같은가.
  ///
  /// 정상 경로에서는 서버가 item_id를 준다. 이 함수는 그것이 비어 도착했을
  /// 때만 쓰는 그물이다 — `completed`와 `done`이 같은 발화로 연달아 들어오는
  /// 경우를 잡는다(두 이벤트 사이는 수 ms다). 창을 짧게 둬서, 사람이 같은
  /// 문장을 실제로 두 번 말한 경우까지 삼키지 않게 한다.
  bool _isDuplicateEmptyIdTranscript(String trimmed) {
    if (trimmed.isEmpty) return false;
    final DateTime now = DateTime.now();
    final DateTime? last = _lastEmptyIdTranscriptAt;
    final bool duplicate = trimmed == _lastEmptyIdTranscript &&
        last != null &&
        now.difference(last) < _kEmptyIdDedupeWindow;
    _lastEmptyIdTranscript = trimmed;
    _lastEmptyIdTranscriptAt = now;
    return duplicate;
  }

  /// 재생이 끝난 뒤 [kInterpGateReopenTail]만큼 기다렸다가 연다.
  /// 그 사이에 다음 재생이 시작되면 [_closeInterpGate]가 이 예약을 취소한다.
  void _scheduleInterpGateReopen(String reason) {
    _interpGateReopenTimer?.cancel();
    final int generation = _interpGeneration;
    _interpGateReopenTimer = Timer(kInterpGateReopenTail, () {
      _interpGateReopenTimer = null;
      if (generation != _interpGeneration) return;
      final DateTime? ttsEnd = _interpTtsEndedAt;
      // 🔇 [ECHO] tail 값을 정하는 근거가 이 숫자다. 필드 주석 참고.
      _lgDuo(
          '[ECHO-GUARD]',
          'gate_reopened reason=$reason sinceTtsEndMs='
              '${ttsEnd == null ? -1 : DateTime.now().difference(ttsEnd).inMilliseconds}');
      _logAecProbe();
      _openInterpGate(reason);
    });
  }

  /// 🎚️ [AEC-PROBE] 재생 한 구간이 끝났다. 그동안 마이크로 들어온 소리의
  /// 세기와 통화 내내 쌓은 잡음 바닥을 나란히 남긴다.
  ///
  /// 읽는 법은 `delta` 하나다 — 재생 중 마이크가 바닥보다 얼마나 시끄러웠는가.
  ///
  ///   delta 0~5dB   AEC가 스피커 소리를 지우고 있다.
  ///   delta 10dB↑   그대로 새어 들어온다. 게이트가 유일한 방어선이다.
  ///
  /// 이 숫자는 **재생 중에도 통로를 열어 진짜 끼어들기를 허용할 수 있는가**를
  /// 가릴 재료다. 지금 동작은 이 값과 무관하게 바뀌지 않는다.
  void _logAecProbe() {
    final double? during = _aecProbe.duringTtsDbfs;
    final double? idle = _aecProbe.idleDbfs;
    // 재생 중 조각이 하나도 없으면(=소리가 안 났다) 남길 것이 없다.
    if (during == null) return;
    final String deltaText =
        idle == null ? 'unknown' : '${(during - idle).toStringAsFixed(1)}dB';
    _lgDuo(
        '[AEC-PROBE]',
        'duringTts=${during.toStringAsFixed(1)}dBFS '
            'idle=${idle == null ? 'n/a' : '${idle.toStringAsFixed(1)}dBFS'} '
            'delta=$deltaText '
            'ttsMs=${_aecProbe.duringTtsMs} idleMs=${_aecProbe.idleMs}');
    _aecProbe.resetDuringTts();
  }

  bool _isPartnerOnline = false;

  /// 실제 상대가 방에 입장했는가.
  bool get _hasConversationPartner => _isPartnerOnline;

  /// 상대가 쓰는 대화 언어. 만능 통역 화면의 언어쌍 표시에 쓴다.
  ///
  /// 첫 메시지가 오기 전에도 보여줘야 하므로 세션 문서(`hostLang`/`partnerLang`)로
  /// 주고받는다. 문서에 없는 옛 방을 위해 수신 메시지의 `srcLang`으로도 채운다.
  String? _partnerChatLang;

  void _notePartnerChatLang(String? lang, String from) {
    final String v = (lang ?? '').trim();
    if (v.isEmpty || v == _partnerChatLang) return;
    _partnerChatLang = v;
    _lgDuo('[LANG-PAIR]', 'partner=$v from=$from');
    if (mounted) setState(() {});
  }

  bool _isExiting = false;
  // 🚩 신고하고 나가는 중. 이 통화는 내 공부방에 남기지 않는다.
  bool _discardReportedCall = false;
  int _turnCounter = 0;
  int _duoConversationTurnCounter = 0;

  // 자막을 만들지 않으므로 말풍선 목록·스크롤·글자 크기 상태가 전부 없다.
  // 아래는 화면용이 아니라 나갈 때 만들 한 줄 요약의 재료다.
  final List<String> _summaryLines = [];

  DocumentReference? _myHistoryRef;
  // 첫 발화 PCM은 History 문서보다 먼저 도착할 수 있다. 그 쓰기가 끝난 뒤
  // 임시 폴더를 실제 방으로 옮겨야 rename/delete 경합으로 잃지 않는다.
  Future<void> _pendingDuoPcmWrite = Future<void>.value();
  DocumentReference? _duoSessionRef;
  Future<void>? _originalVoiceConsent;
  DuoOriginalVoiceUpload? _originalVoiceUpload;
  StreamSubscription? _partnerJoinedSubscription;
  String? _interpreterProtocol;
  Future<DuoLockedCallResolution?>? _callResolutionLock;
  DuoInterpreterCallableClient? _interpreterCallable;
  final Map<String, String> _interpreterUtteranceIds = {};
  StreamSubscription? _utteranceSubscription;
  bool _utterancesPrimed = false;
  final Map<String, Map<String, dynamic>> _callableUtterances = {};
  final Set<String> _callableTtsReserved = {};
  bool _callableTtsDraining = false;
  int _callableLastConsumedTargetSeq = 0;

  /// 직접 대화 게스트가 호스트 이탈을 지켜보는 구독. 호스트용
  /// [_partnerJoinedSubscription]과 **따로 둔다** — 같은 필드를 쓰면 한쪽이
  /// 다른 쪽을 끊는다.
  StreamSubscription? _hostExitSubscription;

  // ── 🆕 [양방향 통역] 역할/메시지 채널 상태 ────────────────────────────────
  // _amIHost: 이 방에서 내가 호스트인지.
  //
  // **세션 진입 경로 하나로만 정해진다.**
  //   · 초대 링크(roomId)를 타고 들어옴 → 게스트  (initState / _joinAsGuest)
  //   · 그 외(스텔스룸 메뉴로 직접 진입) → 호스트 (아래 기본값)
  // UI 액션으로는 절대 바뀌지 않는다. 이 값이 senderRole · 릴레이 hello의
  // role · 과금 대상 판정을 모두 좌우하므로, 여기가 흔들리면 세 곳이 같이 어긋난다.
  bool _amIHost = true;
  // _myUid: 메시지 발신자 식별용 (호스트=firebase uid, 게스트=합류 시 부여된 uid)
  String _myUid = '';
  // 내 역할 문자열 ('HOST' 또는 'GUEST') — 발신/필터 기준
  String get _myRole => _amIHost ? 'HOST' : 'GUEST';

  // ══════════════════════════════════════════════════════════════════
  // 🚪 [DUO-EXIT] 나가는 길은 여럿이고 마무리는 하나다.
  // ══════════════════════════════════════════════════════════════════

  /// 저장·정돈을 이미 끝냈는가. 두 번 돌면 빈 방 삭제와 정돈이 겹친다.
  Future<void>? _sessionFinalization;
  Future<void>? _exitFlow;
  late final Object _duoInviteOwner;
  String? _exitRoomId;

  /// 마무리하면서 읽은 값. 화면 이동 쪽이 이어서 쓴다 — 마무리가 끝난 뒤에는
  /// `FFAppState`가 달라져 있을 수 있어, 그때 다시 읽으면 다른 길로 간다.
  bool _exitWasInviteGuest = false;

  String? _humanPreferenceRoom;
  DuoBoardHumanPreference? _humanPreference;
  DuoBoardHumanPreference? _humanBoardPreference() {
    final room = _duoSessionRef?.id;
    if (_amIHost || room == null) return null;
    if (_humanPreferenceRoom != room) {
      _humanPreferenceRoom = room;
      _humanPreference = null;
    }
    return _humanPreference ??= DuoBoardHumanPreference.claim(room);
  }

  void _noteHumanBoardSpeech() {
    final preference = _humanBoardPreference();
    if (preference != null && preference.markAcceptedLocalSpeech()) {
      DuoBoardPreference.record(
        event: 'first_speech',
        kind: 'human',
        language: preference.language,
        topic: 'unspecified',
      );
    }
  }

  Timer? _guestBackgroundExitTimer;
  DateTime? _guestBackgroundedAt;
  bool _activeCallNetworkProbed = false;
  // 공유 메시지 채널(duo_sessions/{roomId}/messages) 구독
  StreamSubscription? _messageSubscription;
  // 이미 처리한 메시지 doc id (중복 렌더 방지)
  final Set<String> _processedMsgIds = {};
  // 리스너 첫 스냅샷 priming 여부 (기존 메시지 replay 방지)
  bool _messagesPrimed = false;
  // 상대 메시지 처리 큐 (순차 처리 — 음성 겹침 방지)
  final List<Map<String, dynamic>> _incomingQueue = [];
  bool _isDrainingIncoming = false;
  // 오디오 재생 직렬화 체인 (내 음성 ↔ 상대 음성 동시재생 방지)
  // ──────────────────────────────────────────────────────────────────────────

  // ============================================================================
  // 📦 [2. 오디오 컨트롤러 (AUDIO CONTROLLERS)]
  // 녹음, 재생, 타이머 관리를 위한 오디오 변수 모음
  // ============================================================================
  final AudioRecorder _audioRecorder = AudioRecorder();

  // 진폭을 100ms마다 재서 "1.5초 조용하면 전송"을 판단하던 시계와 그 카운터는
  // 없어졌다. 발화 종료는 이제 서버 VAD가 판단한다(`_startInterpreterTurn`).

  // ── 🆕 [양방향 통역] 언어쌍/보이스 헬퍼 (로비 값 매번 참조) ────────────────
  String _myTarget() {
    if (_pinnedTarget != null) return _pinnedTarget!;
    return FFAppState().targetLang.isNotEmpty
        ? FFAppState().targetLang
        : 'English';
  }

  String _myNative() =>
      _pinnedNative ??
      (FFAppState().chatLang.isNotEmpty ? FFAppState().chatLang : 'English');

  /// 🌍 [OTHER-LANG] 기타 언어면 전사는 늘 자동 감지다(빈 값).
  String _mySttLangCode() => _roomOther ? '' : _mapLanguageToCode(_myNative());

  /// 🌐 [TWO-LANG] 배울 언어의 전사 코드. 목록에 없는 언어는 빈 값이다 —
  ///   [_mapLanguageToCode]는 모르는 언어를 `'en'`으로 떨어뜨리므로 그대로
  ///   쓰면 "영어로 말했다"가 엉뚱하게 배울 언어로 읽힌다.
  String _myTargetSttLangCode() {
    final String target = _myTarget();
    final String code = _mapLanguageToCode(target);
    if (code == 'en' && target.trim().toLowerCase() != 'english') return '';
    return code;
  }

  /// 🌐 [TWO-LANG] 전사가 가려 준 언어를 이름으로. 배울 언어로 확정된 줄만
  ///   배울 언어이고, 나머지(대화 언어·모름)는 대화 언어다.
  String _spokenLangName(String spoken) {
    final String targetCode = _myTargetSttLangCode();
    if (spoken.isNotEmpty &&
        targetCode.isNotEmpty &&
        spoken == targetCode &&
        spoken != _mySttLangCode()) {
      return _myTarget();
    }
    return _myNative();
  }

  /// 방 문서에 적는 내 대화 언어. 기타면 `'Other'` — 직접통화 판정 목록에
  /// 없으므로 통화 통역이 직접통화로 절대 넘어가지 않는다.
  String _myRoomLang() => _roomOther ? kOtherChatLanguage : _myNative();

  /// 상대 말을 들을 언어. 기타면 내 **배울 언어**로 듣는다(2026-11-10).
  String _myListenLang() => _roomOther ? _myTarget() : _myNative();

  // ──────────────────────────────────────────────────────────────────────────

  // ──────────────────────────────────────────────────────────────────────────

  // ============================================================================
  // 📦 [3. 라이프사이클 (LIFECYCLE)]
  // 위젯의 시작(initState)과 끝(dispose) 및 초기 설정
  // ============================================================================
  @override
  void initState() {
    super.initState();
    _duoInviteOwner =
        AppsFlyerManager.retainDuoInviteOwner(roomId: _resolveGuestRoomId());
    // 잔여시간 소진 시 StealthRoom이 이 경로로 방을 닫는다(호스트만 해당 —
    // 게스트는 과금 대상이 아니라 소진 신호 자체가 뜨지 않는다).
    StealthRoomMaster.saveAndExitCurrentMode = _handleAutoSaveAndExit;
    WidgetsBinding.instance.addObserver(this);
    // 이전 통화의 말투 문맥이 이번 통화에 섞이지 않게 비운다.
    DuoBrain.clearContext();
    unawaited(_probeDuoNetwork('session_start'));
    // 상태등 맥박. 발화 중에만 돈다(`_setInterpMicPhase`가 켜고 끈다).
    _interpPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _invitePulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _fetchKeys();

    // 🆕 발신자 식별용 uid 확보 (게스트는 _joinAsGuest에서 덮어씀)
    _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.inactive;

    // 🆕 [과금정책] Duo는 게스트 입장 시점에 과금 시작 — 진입 시엔 rate만 설정하고 pause 유지
    BillingTicker.instance.setSessionIdentifiers();
    BillingTicker.instance.setRate(BillingRate.full);
    _stopDuoBilling();
    _billingStarted = false;

    // 🔒 [역할 확정] 진입 경로만으로 역할을 정한다. 초대 링크(roomId)를 들고
    //    들어왔으면 게스트다. 첫 프레임을 그리기 전에 정해야 호스트용 UI(초대
    //    버튼)가 한 프레임도 게스트에게 보이지 않는다.
    //    ※ 과금 초기화(_stopDuoBilling)는 이 줄 위에서 끝내 둔다 — 그 함수가
    //      _amIHost를 보고 갈라지기 때문이다.
    if (_resolveGuestRoomId() != null) {
      _amIHost = false;
      debugPrint('[Duo] role=GUEST (invite entry)');
    } else {
      debugPrint('[Duo] role=HOST (direct entry)');
      _invitePulse.repeat(reverse: true);
    }
    _lgDuo('[DUO-SESSION]', 'started role=$_myRole');
    // 🎙️ 회원은 자기 로비 등급, 비회원은 기본 음성으로 시작한다(상대 회원이
    //   들어오면 [_applyDuoVoiceTier]가 그 회원 등급으로 바꾼다).
    VoiceTierSession.activate(
      _iAmMember ? lobbyVoiceTier : VoiceTier.basic,
      reason: _amIHost ? 'duo_host' : 'duo_guest',
    );
    BillingTicker.instance.balanceGraceActive.addListener(_onGuestBalanceGrace);
    if (_qaDuoPcmEnabled && !_isAiDuo) {
      _qaDuoPcmTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!_amIHost && _interpReady && !_qaDuoPcmFeeding) {
          unawaited(_runQaDuoPcmFixture());
        }
      });
    }

    final aiSession = widget.aiBoardSession;
    if (aiSession != null) {
      _duoMode = kDuoModeInterpreter;
      _resolvedDuoMode = kDuoModeInterpreter;
      _interpTransport = kDuoInterpTransportFirestore;
      _isPartnerOnline = true;
      _isConversationActive = true;
      _invitePulse.stop();
      _aiDuoLimit = Timer(aiSession.remaining, () {
        if (mounted) unawaited(_handleAutoSaveAndExit('ai_duo_limit'));
      });
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if ((widget.hostRoomId ?? '').isNotEmpty) {
        DuoGuestHostLaunch.consume();
        unawaited(_restoreBoardHostRoom());
        return;
      }
      final boardWrite =
          _amIHost ? DuoGuestHostLaunch.consumeWithSource() : null;
      if (boardWrite != null) {
        unawaited(_startGuestHostInvite(boardWrite.$1, boardWrite.$2));
        return;
      }
      final String? pendingRoomId = _resolveGuestRoomId();
      if (pendingRoomId != null) {
        debugPrint(
            '[Duo] initState — guest entry, show lang overlay: $pendingRoomId');
        // 🆕 입장 전 언어 선택 오버레이 — 기본값 보정 후 표시
        _normalizeGuestLangs();
        if (mounted) {
          setState(() {
            _pendingJoinRoomId = pendingRoomId;
            _boardGuestLanguagesConfirmed =
                DuoGuestHostLaunch.consumeLanguagesForRoom(pendingRoomId);
            _showLangOverlay = true;
            _pendingModeLoading = true;
          });
        }
        // 🆕 대화 방식은 딥링크가 아니라 **세션 문서**가 기준이다. 팝업을 띄운
        //    뒤 곧바로 방 문서를 읽어 호스트가 정한 방식을 표시한다.
        unawaited(_loadInvitedMode(pendingRoomId));
      } else if (_amIHost) {
        unawaited(_restoreBoardHostRoom());
      }
    });
  }

  Future<void> _prepareAiDuo() async {
    if (!_aiDuoActive || _openAiKey.isEmpty || _aiDuoStarted) return;
    _aiDuoStarted = true;
    final caller = FirebaseAuth.instance.currentUser;
    _aiDuoBeganAsTrial = caller?.isAnonymous == true && TasteTrial.active;
    if (caller != null && (!caller.isAnonymous || _aiDuoBeganAsTrial)) {
      _aiDuoStudyOwner = caller.uid;
    }
    await _startInterpreterCapture('ai_duo');
  }

  Future<String?> _requestAiDuoReply({
    required String slot,
    required String topic,
    required String partnerLanguage,
    required String message,
    required List<AiDuoContextLine> context,
    required bool Function() isCurrent,
  }) async {
    final messages = [
      {
        'role': 'system',
        'content': buildAiDuoSystemPrompt(
          slot: slot,
          replyLanguage: partnerLanguage,
          topic: topic,
        ),
      },
      ...context.map((line) => {
            'role': line.fromAi ? 'assistant' : 'user',
            'content': line.text,
          }),
      {'role': 'user', 'content': message},
    ];
    // Same persistent HTTP connection and SSE used by Circle Talk.
    final client = OpenAiConnectionPool.instance.client;
    for (var attempt = 0; attempt < 2; attempt++) {
      if (!isCurrent()) return null;
      final fallback = attempt == 1;
      final stopwatch = Stopwatch()..start();
      final budget = Duration(milliseconds: fallback ? 3500 : 5400);
      final request = http.Request(
        'POST',
        SecureAiGateway.openAiUri('/v1/chat/completions'),
      )..headers.addAll({
          'Authorization': 'Bearer $_openAiKey',
          'Content-Type': 'application/json; charset=utf-8',
        });
      request.body = jsonEncode({
        if (fallback) ...{
          'model': 'gpt-4o-mini',
          'max_tokens': 100
        } else ...{
          ...kDuoLiveTranslationModelOptions,
          'max_completion_tokens': 256
        },
        'stream': true,
        'messages': messages,
      });
      var abandoned = false;
      try {
        final response = await client.send(request).then((response) {
          if (abandoned) unawaited(response.stream.listen((_) {}).cancel());
          return response;
        }).timeout(budget);
        _lgDuo('[AI-DUO]',
            'reply_sse_status=${response.statusCode} attempt=$attempt');
        if (response.statusCode == 200) {
          final reply = await readAiDuoReplyStream(
            response.stream,
            isCurrent: isCurrent,
            budget: budget - stopwatch.elapsed,
          );
          if (reply != null || !isCurrent()) return reply;
        } else {
          await response.stream.listen((_) {}).cancel();
          if (response.statusCode != 408 &&
              response.statusCode != 429 &&
              response.statusCode < 500) return null;
        }
      } on TimeoutException {
        abandoned = true;
        _lgDuo('[AI-DUO]', 'reply_sse_timeout attempt=$attempt');
      } on http.ClientException {
        abandoned = true;
        _lgDuo('[AI-DUO]', 'reply_sse_transport_error attempt=$attempt');
      }
    }
    return null;
  }

  void _rememberAiDuoLine(String text, {required bool fromAi}) {
    _aiDuoContext.add(AiDuoContextLine(text, fromAi: fromAi));
    if (_aiDuoContext.length > 8) _aiDuoContext.removeAt(0);
  }

  Future<void> _processAiDuoSpeech(String original) async {
    final session = widget.aiBoardSession!;
    if (!_aiDuoActive || !_aiDuoReadyForSpeech) return;
    if (_aiDuoTurnBusy) {
      _aiDuoPendingSpeech = joinAiDuoSpeech(_aiDuoPendingSpeech, original);
      _lgDuo('[AI-DUO]', 'next_turn_queued');
      return;
    }
    setState(() {
      _aiDuoTurnBusy = true;
      _aiDuoQuietSpeechAt = null;
      _aiDuoReplyUnavailable = false;
    });
    final sw = Stopwatch()..start();
    var heard = joinAiDuoSpeech(_aiDuoCarryoverSpeech, original);
    _aiDuoCarryoverSpeech = null;
    _aiDuoReplyWasInterrupted = false;
    final first = session.acceptFirstVoice(recognized: true, typed: false);
    if (first) _lgDuo('[AI-DUO]', 'first_microphone_utterance_accepted');
    try {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      final listening = Stopwatch()..start();
      while (_aiDuoActive &&
          _interpMicPhase == InterpMicPhase.speaking &&
          listening.elapsed < const Duration(seconds: 5)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (!_aiDuoActive) return;
      if (_interpMicPhase == InterpMicPhase.speaking) {
        _aiDuoCarryoverSpeech = heard;
        return;
      }
      if (_aiDuoPendingSpeech != null) {
        heard = joinAiDuoSpeech(heard, _aiDuoPendingSpeech!);
        _aiDuoPendingSpeech = null;
      }
      final inputSerial = _aiDuoInputSerial;
      final reply = await _requestAiDuoReply(
        slot: session.invite.slot,
        topic: session.invite.title,
        partnerLanguage: _myListenLang(),
        message: heard,
        context: List<AiDuoContextLine>.unmodifiable(_aiDuoContext),
        isCurrent: () =>
            _aiDuoActive &&
            _aiDuoInputSerial == inputSerial &&
            _interpMicPhase != InterpMicPhase.speaking &&
            _aiDuoPendingSpeech == null,
      );
      if (!_aiDuoActive) return;
      if (_aiDuoInputSerial != inputSerial && _aiDuoPendingSpeech == null) {
        final handoff = Stopwatch()..start();
        while (_aiDuoActive &&
            _aiDuoPendingSpeech == null &&
            handoff.elapsed < const Duration(milliseconds: 950)) {
          await Future<void>.delayed(const Duration(milliseconds: 80));
        }
      }
      if (!_aiDuoActive) return;
      if (_aiDuoPendingSpeech != null ||
          _interpMicPhase == InterpMicPhase.speaking) {
        _aiDuoCarryoverSpeech = heard;
        _lgDuo('[AI-DUO]', 'reply_deferred_for_active_human_turn');
        return;
      }
      if (reply == null) {
        setState(() => _aiDuoReplyUnavailable = true);
        _lgDuo('[AI-DUO]', 'reply_missing');
        return;
      }
      _rememberGenerated(reply);
      var played = false;
      await _speakPartner(reply, onPlaybackStart: () {
        played = true;
        session.noteReplyPlayback();
        _lgDuo('[AI-DUO]',
            'reply_audio_started elapsed_ms=${sw.elapsedMilliseconds}');
      });
      if (!_aiDuoActive) return;
      if (!played) {
        if (_aiDuoYieldedToSpeech) {
          _aiDuoCarryoverSpeech = heard;
        } else {
          setState(() => _aiDuoReplyUnavailable = true);
        }
        return;
      }
      _rememberAiDuoLine(heard, fromAi: false);
      if (!_aiDuoReplyWasInterrupted) {
        _rememberAiDuoLine(reply, fromAi: true);
        if (_aiDuoStudyOwner != null && _aiDuoStudyLines.length < 480) {
          _aiDuoStudyLines.addAll([
            AiDuoContextLine(heard, fromAi: false),
            AiDuoContextLine(reply, fromAi: true),
          ]);
        }
      }
    } catch (error) {
      if (_aiDuoActive) setState(() => _aiDuoReplyUnavailable = true);
      _lgDuo('[AI-DUO]', 'turn_failed type=${error.runtimeType}');
    } finally {
      if (mounted && !_isExiting) {
        setState(() => _aiDuoTurnBusy = false);
      } else {
        _aiDuoTurnBusy = false;
      }
      _setInterpPartnerPhase(InterpPartnerPhase.idle);
      final pending = _aiDuoPendingSpeech;
      _aiDuoPendingSpeech = null;
      if (pending != null && _aiDuoActive) {
        unawaited(_processAiDuoSpeech(pending));
      }
    }
  }

  Future<void> _saveAiDuoPractice() async {
    final caller = FirebaseAuth.instance.currentUser;
    if (caller == null || _aiDuoStudyLines.isEmpty) return;
    final uid = caller.uid;
    final retention = aiDuoStudyRetention(
      callOwner: _aiDuoStudyOwner,
      currentOwner: uid,
      isAnonymous: caller.isAnonymous,
      beganAsTrial: _aiDuoBeganAsTrial,
    );
    if (retention == null) return;
    final db = FirebaseFirestore.instance;
    final history =
        db.collection('users').doc(uid).collection('chat_history').doc();
    final batch = db.batch();
    final ended = DateTime.now();
    final lines = List<AiDuoContextLine>.of(_aiDuoStudyLines);
    batch.set(history, {
      'created_at': FieldValue.serverTimestamp(),
      'last_active': FieldValue.serverTimestamp(),
      'last_message_time': FieldValue.serverTimestamp(),
      'last_message': lines.last.text,
      'room_name': 'Duo Connect Mode',
      'is_pinned': false,
      'msg_count': lines.length,
      'native_lang': _myNative(),
      'target_lang': _myTarget(),
      'practice_partner_kind': 'ai',
      if (retention == AiDuoStudyRetention.trial)
        TasteTrial.duoEndedAtField: FieldValue.serverTimestamp(),
      ...historyDraftSeed(),
    });
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      batch.set(history.collection('messages').doc(), {
        'role': line.fromAi ? 'SYSTEM' : 'HOST',
        'original_text': line.text,
        'translated_text': '',
        'created_at':
            Timestamp.fromDate(ended.add(Duration(microseconds: index))),
        'source_lang': line.fromAi ? _myListenLang() : _myNative(),
        'speaker_role': line.fromAi ? 'PARTNER' : 'HOST',
        'speaker_seq': index,
      });
    }
    await batch.commit();
    _myHistoryRef = history;
    _historyMessageCount = lines.length;
    _lgDuo('[AI-DUO]',
        'practice_saved type=${retention.name} lines=${lines.length}');
  }

  Future<void> _finishAiDuo(AiBoardSession session) async {
    _isExiting = true;
    _isConversationActive = false;
    _aiDuoLimit?.cancel();
    _aiDuoContext.clear();
    _aiDuoPendingSpeech = null;
    _aiDuoCarryoverSpeech = null;
    _aiDuoPlaybackLive = false;
    _aiDuoBargeIn.start();
    _aiDuoActualPlayback = null;
    _closeInterpGate('ai_duo_exit');
    ++_interpGeneration;
    final stt = _interpStt;
    _interpStt = null;
    _interpTts?.stopAll(reason: 'ai_duo_exit');
    _stopDuoBilling();

    Future<void> bounded(String step, Future<Object?> Function() run) async {
      try {
        await run().timeout(const Duration(seconds: 4));
      } catch (error) {
        _lgDuo('[AI-DUO]', 'close_step=$step type=${error.runtimeType}');
      }
    }

    await Future.wait<void>([
      bounded('microphone', () async {
        await _stopInterpreterCapture('ai_duo_exit');
        return null;
      }),
      bounded('transcription', () async {
        await stt?.dispose();
        return null;
      }),
      bounded('billing', () async {
        await BillingTicker.instance.endSession();
        return null;
      }),
      bounded('admission', () => AiBoardInvites.finish(session)),
      bounded('practice', () async {
        await _saveAiDuoPractice();
        return null;
      }),
    ]);
    _aiDuoStudyLines.clear();
  }

  // Private invitations stay unbillable until the host is ready and a guest
  // takes the normal seat. A reserved guest is not an active participant.
  // An idle host never grants an open-ended seat. Authorize one reservation
  // from a live foreground listener. No periodic presence writes are needed.
  Future<bool> _setPrivateHostWaiting(bool waiting,
      {DocumentReference? restoring,
      String? expected,
      bool claim = false,
      Object? previousOwner}) {
    final ref = restoring ?? _duoSessionRef;
    final uid = _myUid;
    if (!_amIHost || ref == null || uid.isEmpty) return Future.value(false);
    return _privateHostUpdate = _privateHostUpdate.then((_) async {
      try {
        return await FirebaseFirestore.instance
            .runTransaction<bool>((tx) async {
          final data = (await tx.get(ref)).data() as Map<String, dynamic>?;
          if (data == null ||
              !PrivateDuoLease.live(data, uid, DateTime.now()) ||
              FirebaseAuth.instance.currentUser?.uid != uid ||
              data['privateHostOwner'] != (claim ? previousOwner : _attemptId))
            return false;
          final id = PrivateDuoLease.reservation(data);
          if (!claim &&
              waiting &&
              data['privateInviteWaiting'] == true &&
              data['privateHostReadyAt'] == null) return true;
          if (expected != null &&
              (expected != PrivateDuoLease.requestKey(data) ||
                  data['privateInviteWaiting'] != true)) return false;
          if (!waiting &&
              (!_alive ||
                  !_foreground ||
                  (restoring == null && ref != _duoSessionRef))) return false;
          final ready = !waiting && id != null;
          tx.update(ref, {
            'privateHostOwner': _attemptId,
            'privateInviteWaiting': !ready,
            'privateHostReadyAt':
                ready ? FieldValue.serverTimestamp() : FieldValue.delete(),
          });
          return true;
        });
      } catch (error) {
        _lgDuo('[PrivateDuo]', 'host wait failed: ${error.runtimeType}');
        return false;
      }
    });
  }

  DuoWait<DocumentSnapshot>? _roomWait;
  bool _leasedGuest = false;
  Future<void> _cancelPrivateGuestWait([DocumentReference? captured]) async {
    final ref = captured ?? _duoSessionRef;
    final uid = _myUid;
    if (ref == null || uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final data = (await tx.get(ref)).data() as Map<String, dynamic>?;
        if (data == null || FirebaseAuth.instance.currentUser?.uid != uid)
          return;
        final joined = data['isPartnerJoined'] == true;
        if (_leasedGuest) {
          if (!PrivateDuoLease.owns(data, uid, _attemptId) ||
              data['privateConnected'] != null) return;
        } else if (joined
            ? data['partnerUid'] != uid ||
                data['privateAdmissionId'] != _attemptId
            : data['privatePendingGuestUid'] != uid ||
                data['privateReservationId'] != _attemptId) return;
        tx.update(ref, {
          if (joined) 'isPartnerJoined': false,
          if (joined) 'partnerUid': FieldValue.delete(),
          if (_leasedGuest) 'privateInviteWaiting': true,
          if (_leasedGuest) 'privateHostReadyAt': FieldValue.delete(),
          'privateConfirmed': FieldValue.delete(),
          'privateAdmissionId': FieldValue.delete(),
          'privateReservationId': FieldValue.delete(),
          'privatePendingGuestUid': FieldValue.delete(),
          'privatePendingGuestUntil': FieldValue.delete(),
        });
      });
    } catch (error) {
      _lgDuo('[PrivateDuo]', 'cancel failed: ${error.runtimeType}');
    }
  }

  Future<void> _restoreBoardHostRoom() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !_alive || _restoring || _duoSessionRef != null) return;
    _restoring = true;
    var roomId = widget.hostRoomId?.trim() ?? '';
    try {
      if (roomId.isEmpty) {
        roomId = DuoBoardPushService.pendingPrivateRoomId ??
            await PrivateDuoLease.load(user.uid, DateTime.now()) ??
            '';
        if (roomId.isEmpty || !_alive) return;
      }
      final roomRef =
          FirebaseFirestore.instance.collection('duo_sessions').doc(roomId);
      final data =
          (await roomRef.get(const GetOptions(source: Source.server))).data();
      if (!_alive || _duoSessionRef != null) return;
      final expected = widget.hostReservation;
      final privateExpiry = data?['privateInviteExpiresAt'];
      if (data == null ||
          data['hostUid'] != user.uid ||
          data['isDuoEnabled'] != true ||
          data['ended_at'] != null ||
          ((expected != null || (widget.hostRoomId ?? '').isEmpty) &&
              privateExpiry is! Timestamp) ||
          (privateExpiry is Timestamp &&
              !PrivateDuoLease.live(data, user.uid, DateTime.now()))) {
        await PrivateDuoLease.forget(user.uid, roomId);
        throw StateError('Inactive host room');
      }
      if (privateExpiry is Timestamp) {
        if (!await _setPrivateHostWaiting(false,
            restoring: roomRef,
            claim: true,
            previousOwner: data['privateHostOwner'],
            expected: expected)) {
          throw StateError('Reservation changed');
        }
        if (!_alive || !_foreground || _duoSessionRef != null) {
          await _setPrivateHostWaiting(true, restoring: roomRef);
          return;
        }
        try {
          await PrivateDuoLease.save(user.uid, roomId, privateExpiry.toDate());
        } catch (_) {
          await _setPrivateHostWaiting(true, restoring: roomRef);
          rethrow;
        }
        if (!_alive || !_foreground || _duoSessionRef != null) {
          await _setPrivateHostWaiting(true, restoring: roomRef);
          return;
        }
        _pinHost(data);
        _privateInviteExpiry = privateExpiry.toDate();
        DuoBoardPushService.activatePrivateRoom(roomId, _attemptId);
        DuoBoardPushService.watchPrivateInvite(roomId, _privateInviteExpiry!);
      }
      _duoSessionRef = roomRef;
      final historyPath = widget.hostHistoryPath?.trim() ?? '';
      if (historyPath.startsWith('users/${user.uid}/chat_history/')) {
        _myHistoryRef = FirebaseFirestore.instance.doc(historyPath);
      }
      if (mounted) {
        setState(() => _duoMode = _normalizeDuoMode(data['mode']));
      }
      BillingTicker.instance.setSessionIdentifiers(
        sessionDocId: _myHistoryRef?.id,
        roomId: roomId,
      );
      _listenForPartnerJoined();
      _listenForMessages();
    } catch (error) {
      _lgDuo('[BOARD]', 'host_restore_failed(${error.runtimeType})');
      if (_alive) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_surfaceCopy['duoRoomReopenFailed'])),
        );
      }
    } finally {
      _restoring = false;
    }
  }

  /// 초대받은 방의 대화 방식을 읽어 온다(게스트 입장 팝업용).
  Future<void> _loadInvitedMode(String roomId) async {
    // 못 읽었을 때 게스트 팝업에 보여 줄 값. 방의 진짜 방식은 아래에서 문서를
    // 읽어 덮어쓰고, 통화를 여는 순간 한 번 더 문서로 확인한다.
    String mode = kDuoModeDirect;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('duo_sessions')
          .doc(roomId)
          .get();
      mode = _normalizeDuoMode(snap.data()?['mode']);
      _lgDuo('[MODE]', 'invited mode=$mode room=$roomId');
    } catch (e) {
      _lgDuo('[MODE]', 'invited_mode_read_failed(${e.runtimeType}) → 기본값 사용');
    }
    if (!mounted) return;
    setState(() {
      _duoMode = mode;
      _pendingModeLoading = false;
    });
  }

  @override
  void dispose() {
    clearBillingIdle();
    FFAppState().invalidateLanguageDetection();
    _disposed = true;
    _roomWait?.cancel();
    if (_privateInviteExpiry != null)
      DuoBoardPushService.leavePrivateRoom(_attemptId);
    _aiDuoLimit?.cancel();
    _qaDuoPcmTimer?.cancel();
    DuoBrain.clearContext();
    if (StealthRoomMaster.saveAndExitCurrentMode == _handleAutoSaveAndExit) {
      StealthRoomMaster.saveAndExitCurrentMode = null;
    }
    // 🚪 [DUO-EXIT] **마지막 그물.** 나가기 버튼도 시스템 뒤로가기도 안 타고
    //   화면이 사라지는 길이 있다(탭 이동·라우트 교체). 그때도 저장과 공유
    //   정돈은 끝나야 한다 — 안 그러면 두 사람의 기록이 갈리고 원문 복원이
    //   시작조차 못 한다(실기기 2026-09-08).
    //
    // Wait for the old room's single finalization before consuming a new link.
    unawaited(_finalizeDuoSession('dispose').catchError((Object error) {
      _lgDuo('[DUO-EXIT]', 'dispose_finalize_failed type=${error.runtimeType}');
    }).whenComplete(
      () => AppsFlyerManager.releaseDuoInviteOwner(_duoInviteOwner),
    ));
    _releasePartnerPays();
    BillingTicker.instance.balanceGraceActive
        .removeListener(_onGuestBalanceGrace);
    if (_duoShareListening) {
      BillingTicker.instance.duoShare.removeListener(_onDuoShareChanged);
      _duoShareListening = false;
      unawaited(BillingTicker.instance.endSession());
    }
    WidgetsBinding.instance.removeObserver(this);
    _guestBackgroundExitTimer?.cancel();
    _guestBackgroundExitTimer = null;
    _partnerJoinedSubscription?.cancel();
    _hostExitSubscription?.cancel();
    _utteranceSubscription?.cancel();
    _originalVoiceUpload?.close(discard: _discardReportedCall);
    _messageSubscription?.cancel(); // 🆕 메시지 채널 구독 해제
    // 🆕 직접 대화 통화 경로(마이크·릴레이·전사·재생) 즉시 정리
    unawaited(_stopDirectCall('dispose'));
    // 🆕 만능 통역 경로(마이크·전사 소켓·재생기)도 같이 내린다. 세대를 먼저
    //    올려 늦게 도착하는 전사 완료가 지워진 화면을 건드리지 못하게 한다.
    ++_interpGeneration;
    _interpGateReopenTimer?.cancel();
    _interpGateReopenTimer = null;
    unawaited(_stopInterpreterCapture('dispose'));
    unawaited(_interpStt?.dispose());
    _interpStt = null;
    unawaited(_interpTts?.dispose());
    _interpTts = null;
    _interpPulse.dispose();
    _invitePulse.dispose();
    _cancelInterpRetry('dispose');
    _clearInterpPendingSends('dispose');
    _cancelAudio();
    _audioRecorder.dispose();
    BillingTicker.instance.pause();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isAiDuo) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.detached) {
        unawaited(_handleAutoSaveAndExit('ai_duo_background'));
      }
      return;
    }
    _foreground = state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (_amIHost &&
        _privateInviteExpiry != null &&
        !_isConversationActive &&
        !_isExiting) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden ||
          state == AppLifecycleState.detached) {
        unawaited(_setPrivateHostWaiting(true));
      } else if (state == AppLifecycleState.resumed) {
        unawaited(_setPrivateHostWaiting(false).then((ready) {
          if (!ready && _alive && _foreground && !_isConversationActive)
            _listenForPartnerJoined();
        }));
      }
      return;
    }
    if (!FFAppState().isGuestSession) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _scheduleGuestBackgroundExit(state.name);
    } else if (state == AppLifecycleState.detached) {
      _cancelGuestBackgroundExit('detached');
      unawaited(_handleAutoSaveAndExit('guest_app_detached'));
    } else if (state == AppLifecycleState.resumed) {
      final backgroundedAt = _guestBackgroundedAt;
      _cancelGuestBackgroundExit('resumed');
      if (backgroundedAt != null) {
        _lgDuo(
          '[DUO-LIFECYCLE]',
          'guest_resumed backgroundMs=${DateTime.now().difference(backgroundedAt).inMilliseconds}',
        );
      }
      _guestBackgroundedAt = null;
      unawaited(_probeDuoNetwork('guest_resumed'));
      if (_isExiting && mounted) context.goNamed('Intro');
    }
  }

  void _scheduleGuestBackgroundExit(String state) {
    if (_isExiting || _guestBackgroundExitTimer != null) return;
    _guestBackgroundedAt = DateTime.now();
    _lgDuo(
      '[DUO-LIFECYCLE]',
      'guest_background state=$state graceMs=${kDuoGuestBackgroundGrace.inMilliseconds}',
    );
    _guestBackgroundExitTimer = Timer(kDuoGuestBackgroundGrace, () {
      _guestBackgroundExitTimer = null;
      _lgDuo('[DUO-LIFECYCLE]', 'guest_background_grace_expired');
      unawaited(_handleAutoSaveAndExit('guest_background_timeout'));
    });
  }

  void _cancelGuestBackgroundExit(String reason) {
    final timer = _guestBackgroundExitTimer;
    if (timer == null) return;
    timer.cancel();
    _guestBackgroundExitTimer = null;
    _lgDuo(
        '[DUO-LIFECYCLE]', 'guest_background_grace_cancelled reason=$reason');
  }

  Future<void> _fetchKeys() async {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(minutes: 1)));
      await remoteConfig.fetchAndActivate();
      final String relayUrl = remoteConfig.getString('DuoRelayUrl').trim();
      final String relayToken = remoteConfig.getString('DuoRelayToken').trim();
      // 🔀 [DUO-TRANSPORT] **'relay'라고 정확히 적혀 있을 때만** 옛 경로로
      //   돌아간다. 그 외(빈 값·오타·모르는 값)는 전부 WebRTC다 — 정식
      //   구조가 그쪽이므로, 값을 잘못 넣었을 때 떨어질 곳도 그쪽이어야 한다.
      final String transport = remoteConfig
          .getString(kDuoTransportRemoteConfigKey)
          .trim()
          .toLowerCase();
      // 🔀 [INTERP-TRANSPORT] 통역 통로. **여기서는 읽어 두기만 한다** —
      //   실제 판단은 통화가 시작될 때 `_pinInterpTransport`가 한 번 한다.
      //   fetch가 실패해 이 줄에 못 닿아도 빈 문자열 그대로라, 빌드 타임
      //   기본값으로 조용히 떨어진다(통역이 안 켜지는 일은 없다).
      final String interpTransport = remoteConfig
          .getString(kDuoInterpTransportRemoteConfigKey)
          .trim()
          .toLowerCase();
      // 게스트는 초대받은 방, 비회원 초대자(홍보)는 자기가 연 방으로 자격을
      // 받는다. 서버는 그 방의 promoGuestRoom·hostUid로 초대자를 확인한다.
      final String? accessRoomId = _resolveGuestRoomId() ??
          ((widget.hostRoomId ?? '').trim().isEmpty
              ? null
              : widget.hostRoomId!.trim());
      final String gatewayToken = await SecureAiGateway.gatewayToken(
        duoRoomId: accessRoomId,
      );
      final String deepgramToken = await SecureAiGateway.deepgramToken(
        duoRoomId: accessRoomId,
      );
      if (mounted) {
        setState(() {
          _openAiKey = gatewayToken;
          // 📡 발화 경계 센서용. 글자는 만들지 않는다(`DuoDeepgramEndpointSensor`).
          _deepgramKey = deepgramToken;
          // Remote Config가 1순위, 비어 있으면 빌드 타임 값을 유지한다.
          if (relayUrl.isNotEmpty) _relayUrl = relayUrl;
          if (relayToken.isNotEmpty) _relayToken = relayToken;
          _directTransport = transport == kDuoTransportRelay
              ? kDuoTransportRelay
              : kDuoTransportWebrtc;
          // 이미 통화가 시작돼 통로가 박혔으면 **덮지 않는다.** 다음 통화부터다.
          _interpTransportRaw = interpTransport;
        });
        _lgDuo(
            '[DUO-TRANSPORT]', 'resolved=$_directTransport raw="$transport"');
        _lgDuo(
            '[INTERP-TRANSPORT]',
            'raw="$interpTransport" '
                'pinned=${_interpTransport ?? 'not_yet'}');
        // 🆔 [DUO-FID] 이 단말의 Firebase Installation ID.
        //
        //   Remote Config에서 **특정 테스트 기기만** 골라 조건을 걸려면 이
        //   값이 필요한데, 앱이 이걸 어디에도 찍지 않아 실기기에서 알아낼
        //   방법이 없었다. 통로 값 바로 옆에 두어 logcat 한 줄에서 "이 폰이
        //   무슨 통로로 돌고 있고 ID가 무엇인가"를 같이 읽게 한다.
        //
        //   ⚠️ **비밀값은 아니지만 고유 식별자다.** 앱을 지우면 바뀌긴 해도
        //   특정 설치본을 가리키므로, 운영 배포에서 무조건 남길 값은 아니다.
        //   WebRTC 검증이 끝나면 진단 게이트 뒤로 넣거나 지운다.
        //   실패해도 통화와 무관하므로 조용히 넘어간다.
        if (_isAiDuo) {
          unawaited(_prepareAiDuo());
          return;
        }
        unawaited(_logInstallationId());
        // 🧊 [DUO-ICE] TURN 자격증명을 통화 버튼 전에 미리 받아 둔다. 서버가 한동안 놀면 첫
        //   호출이 4~6초 걸려, 통화 시작 때 부르면 그만큼 연결이 늦거나 TURN 없이 붙는다.
        //   릴레이 통로(예전 경로)로 돌 때는 필요 없다. 실패해도 통화 시작 때 다시 시도한다.
        if (_directTransport != kDuoTransportRelay) {
          prefetchDuoIceConfig(onLog: _lgDuo);
        }
        // 🔵 [INTERP-LIVE] 키가 늦게 도착했을 때의 유일한 구제 지점이다.
        //   상대가 이미 들어와 있는데 키가 없어서 마이크를 못 열었다면
        //   (`start_blocked reason=no_api_key`) 다시 시도할 계기가 여기뿐이다
        //   — 게스트에게는 그 뒤로 아무 스냅샷도 떨어지지 않는다.
        _maybeAutoStartInterpreter('keys_ready');
        // 📞 [DIRECT-STT] 직접 통화도 같다. 게스트는 키보다 통화가 먼저 열리면
        //   `skipped reason=no_api_key`로 전사 없이 통화만 이어 간다. 여기서 한 번 더 연다.
        if (_directCallActive &&
            _directStt == null &&
            _isDirectGenerationCurrent(_directGeneration)) {
          _lgDuo('[DIRECT-STT]', 'retry reason=keys_ready');
          unawaited(_startDirectStt(_directGeneration));
        }
      }
    } catch (e) {
      _lgDuo('[CONFIG]', 'fetch_failed=${e.runtimeType}');
    }
  }

  bool _isDurableDuoLog(String tag) =>
      tag.contains('DUO-EXIT') ||
      tag.contains('DUO-LIFECYCLE') ||
      tag.contains('DUO-NETWORK') ||
      tag.contains('DUO-PERF') ||
      tag.contains('INTERP-LATENCY') ||
      tag.contains('INTERP-PREROLL');

  /// 릴리스에서도 logcat에 남기고, 핵심 운영 지표는 관리자 진단 장부에도 둔다.
  /// 대화 원문은 이 함수에 싣지 않는다(`_lgDuoDev`만 개발 진단에서 사용).
  void _lgDuo(String tag, String msg) {
    final line = '[Duo]$tag $msg';
    debugPrint(line);
    developer.log(line, name: 'StealthVox.Duo');
    if (_isDurableDuoLog(tag)) {
      AppLogLedger.instance.add('DUO', '$tag $msg');
    }
  }

  Future<void> _probeDuoNetwork(String reason) async {
    final startedAt = DateTime.now();
    try {
      final addresses = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 4));
      _lgDuo(
        '[DUO-NETWORK]',
        'status=online reason=$reason dnsMs=${DateTime.now().difference(startedAt).inMilliseconds} addresses=${addresses.length}',
      );
    } catch (error) {
      _lgDuo(
        '[DUO-NETWORK]',
        'status=offline reason=$reason dnsMs=${DateTime.now().difference(startedAt).inMilliseconds} error=${error.runtimeType}',
      );
    }
  }

  /// 🆔 [DUO-FID] Remote Config 조건에 넣을 이 설치본의 ID를 한 줄 남긴다.
  ///
  /// **지금은 진단 게이트를 걸지 않는다.** 테스트 기기를 고르는 데 필요한
  /// 값이라 진단 빌드가 아니어도 보여야 하기 때문이다.
  ///
  /// 🔻 **WebRTC 검증이 끝나면 이 줄을 [_lgDuoDev]로 내리거나 지운다.**
  /// 설치본을 가리키는 고유 식별자를 운영 로그에 계속 남길 이유가 없다.
  Future<void> _logInstallationId() async {
    try {
      final String id = await FirebaseInstallations.instance.getId();
      _lgDuo('🆔 [DUO-FID]', 'installationId=$id role=$_myRole');
    } catch (e) {
      _lgDuo('⚠️ [DUO-FID]', 'unavailable(${e.runtimeType})');
    }
  }

  /// 🔬 [DUO-DIAG] 진단이 켜져 있는가. **이 한 곳만 본다** — 여기저기서
  /// `kDebugMode`를 따로 물으면 나중에 한쪽만 바뀌어 반쪽만 켜진다.
  ///
  /// 평소에는 개발 빌드에서만 참이다. release에서 참이 되는 경우는
  /// `--dart-define=DUO_STT_DIAG=true`로 **일부러 켠 진단 빌드**뿐이고,
  /// 그 빌드는 진단이 끝나면 내린다([kDuoSttDiagForced] 주석 참고).
  static bool get _duoDiagOn => foundation.kDebugMode || kDuoSttDiagForced;

  /// 🔬 [DUO-DIAG] 진단 전용 로그. **전사문 원문이 실려 나간다.**
  /// 꺼져 있으면 한 글자도 찍지 않는다. 저장도 하지 않는다 — 이 줄들은
  /// `flutter run`/`adb logcat` 창에만 살고 어디에도 남지 않는다.
  void _lgDuoDev(String tag, String msg) {
    if (!_duoDiagOn) return;
    debugPrint('[Duo]$tag $msg');
  }

  /// 🔬 [DUO-DIAG] GPT가 돌려준 **가공 전** 전사문 한 줄.
  ///
  /// 이 로그의 존재 이유 하나다: `[DuoSTT-DECISION]`과 나란히 놓았을 때
  /// "GPT가 이미 틀렸다"와 "앱이 버렸다/고쳤다"가 갈려야 한다.
  void _lgDirectSttRaw({
    required String itemId,
    required String text,
    required int? voicedMs,
    required String voicedSrc,
    required String languageCode,
  }) {
    _lgDuoDev(
        '[DuoSTT-RAW]',
        'speaker=$_myRole language=${languageCode.isEmpty ? 'auto' : languageCode} '
            'voicedMs=${voicedMs ?? -1} voicedSrc=$voicedSrc '
            'item=$itemId len=${text.trim().length} text="${text.trim()}"');
  }

  /// 🔬 [DUO-DIAG] 그 전사문을 앱이 어떻게 했는가.
  /// [reason]은 [_kDirectDropReasons]의 값 중 하나다.
  void _lgDirectSttDecision({
    required String itemId,
    required bool accepted,
    required String reason,
    required String finalText,
  }) {
    _lgDuoDev(
        '[DuoSTT-DECISION]',
        'speaker=$_myRole item=$itemId accepted=$accepted reason=$reason '
            'finalText="${finalText.trim()}"');
  }

  /// 초대받아 들어온 방 id. null이면 이 화면을 직접 연 호스트다.
  /// widget.roomId 우선, 없으면 딥링크가 남긴 FFAppState 값을 본다.
  String? _resolveGuestRoomId() {
    final String? fromWidget = widget.roomId;
    if (fromWidget != null && fromWidget.isNotEmpty) return fromWidget;
    if (FFAppState().isGuestSession && FFAppState().duoRoomId.isNotEmpty) {
      return FFAppState().duoRoomId;
    }
    return null;
  }

  // 전사 세션이 요구하는 언어 코드. 직접 대화에서는 **내가 말하는 언어**,
  // 즉 내 ORIGIN(대화 언어)을 넘긴다.
  String _mapLanguageToCode(String lang) {
    switch (lang.trim().toLowerCase()) {
      case 'korean':
        return 'ko';
      case 'japanese':
        return 'ja';
      case 'chinese':
        return 'zh';
      case 'spanish':
        return 'es';
      case 'french':
        return 'fr';
      case 'german':
        return 'de';
      case 'italian':
        return 'it';
      case 'portuguese':
        return 'pt';
      case 'russian':
        return 'ru';
      case 'hindi':
        return 'hi';
      case 'dutch':
        return 'nl';
      case 'vietnamese':
        return 'vi';
      case 'indonesian':
        return 'id';
      default:
        return 'en';
    }
  }

  /// 두 사람이 같은 대화 언어를 쓰는가.
  ///
  /// ⚠️ **`_mapLanguageToCode`로 비교하면 안 된다.** 그 함수는 목록에 없는
  /// 언어를 전부 `'en'`으로 떨어뜨린다(위 `default`). 베트남어와 태국어를
  /// 넣으면 둘 다 `'en'`이 나와 "같은 언어"로 판정되고, 번역 없이 베트남어가
  /// 태국어 사용자 귀에 그대로 간다. 에러가 아니라 **조용히 틀리는** 종류라
  /// 실기기에서 원인을 못 찾는다. 여기서는 이름 문자열만 정규화해서 본다
  /// (히스토리의 `_normLangCode`와 같은 방식).
  bool _isSameChatLang(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();

  // ============================================================================
  // 📦 [4. 오디오 관리 로직 (AUDIO MANAGEMENT)]
  // TTS 재생, 취소 및 마이크 입력 감지
  // ============================================================================
  /// 소리를 끊는다. **재생기는 이제 하나다** — 만능 통역의 [TtsAdapter].
  ///
  /// 예전에는 여기서 Realtime 세션과 `audioplayers` 재생기 둘까지 함께 껐다.
  /// 그 둘로 소리를 내는 경로가 v150에서 통째로 사라져 같이 걷어냈다.
  void _cancelAudio() {
    // 방을 나가거나 화면이 내려가는 순간 상대 목소리가 계속 나오면 안 된다.
    _interpTts?.stopAll(reason: 'cancel_audio');
  }

  // ============================================================================
  // 📦 [4-D. 직접 대화 (DIRECT CALL)]
  // 마이크 PCM 한 줄기를 두 갈래로 나눈다.
  //
  //   record.startStream(pcm16 24kHz mono)
  //        ├─→ DuoPcmRelayClient  → 릴레이 → 상대 폰 AudioTrack (실제 목소리)
  //        └─→ OpenAiStreaming…   → 전사문 → 공유 채널 + History (화면 표시 없음)
  //
  // 두 갈래는 서로를 기다리지 않는다. 전사가 늦거나 죽어도 목소리는 그대로 간다.
  // 이 경로에는 GPT 번역·TTS-1·Realtime·Nova가 **하나도** 들어오지 않는다.
  // ============================================================================

  /// 🔇 [DUO-GHOST] 이 시간보다 짧게 소리 난 발화는 전사문이 뭐라고 나오든
  /// 버린다. **글자로는 못 거른다** — 지어낸 문장이 멀쩡한 한국어라서다.
  ///
  /// 2026-08-13 실기기(SM S931N) 65초 통화 9건 실측:
  ///   실제 말   1,323 / 2,200 / 2,999ms  → 14~23자
  ///   클릭 잡음    41 /    42 /    44ms  → 3~7자 ("급습했다." 등 전부 환청)
  /// 같은 방에서 두 폰을 스피커로 켜 두면 음향 되먹임이 생기고, 그 클릭 하나를
  /// Server VAD가 발화로 잡아 전사 모델이 문장을 지어낸다.
  ///
  /// 150ms는 잡음(44ms)의 3.4배이면서 짧은 실제 응답("네" 약 200~300ms)은
  /// 살리는 값이다. 유효 발화가 잘려 나가면 올리지 말고 **먼저 로그의
  /// `voicedMs`를 확인할 것** — 진짜 짧은 말인지 클릭인지 그 숫자가 가른다.
  static const int kDuoMinVoicedMs = 150;

  /// 🔎 [LEVEL] dBFS 한 칸을 로그에 적는 서식. **`n/a`와 값을 구별한다** —
  /// 못 잰 것과 0dB은 완전히 다른 뜻인데 둘 다 숫자로 적으면 섞인다.
  static String _fmtDb(double? v) => v == null ? 'n/a' : v.toStringAsFixed(1);

  /// 직접 대화 전사문 중 버릴 것. 만능 통역 쪽 필터는 건드리지 않는다.
  ///
  /// ⚠️ **글자 수로 버리지 않는다.** 예전에는 2자 이하를 무조건 잡음으로 봤는데,
  ///   "네"·"응"·"왜?" 같은 정상 대답이 1초 넘게 말해도 그대로 사라졌다
  ///   (2026-08-14 실측: 31건 중 5건 유실, order=3은 voicedMs=1164였다).
  ///   환청과 짧은 대답을 가르는 것은 글자 수가 아니라 **소리 난 시간**이고,
  ///   그건 호출부의 voicedMs 게이트가 이미 판단한다.
  /// ⚠️ **호출부가 없지만 지우지 않는다.** `duo_stt_diagnostics_test.dart`가
  /// 이 한 줄의 모양을 붙잡고 있다 — "듀오는 잡음 목록을 따로 갖지 않고 공용
  /// `noiseTranscriptReason`의 얇은 껍데기다"라는 규칙을 그 시험이 지킨다.
  /// 지우려면 그 규칙을 어디서 지킬지부터 정할 것.
  // ignore: unused_element
  bool _isNoiseTranscript(String raw) => noiseTranscriptReason(raw) != null;

  bool _isDirectGenerationCurrent(int generation) =>
      mounted &&
      !_isExiting &&
      _directCallActive &&
      generation == _directGeneration;

  /// 직접 대화 무대가 밝아져도 되는가.
  ///
  /// 상대 입장이나 통화 시작 시도만으로는 켜지지 않는다. 원음 전달 통로와
  /// 상대 오디오 연결, 실제 마이크 PCM, History용 STT 및 오디오 게이트까지
  /// 모두 준비되어야 "지금 말하면 소리와 글자가 함께 들어간다"는 뜻이 된다.
  bool get _directReady =>
      _isDirectMode &&
      !_isExiting &&
      duoDirectReadyToTalk(
        partnerOnline: _hasConversationPartner,
        callActive: _directCallActive,
        muted: _directMuted,
        transportConnected: _relayConnected,
        partnerAudioConnected: _partnerRelayConnected,
        micActive: _micActive,
        pcmFlowing: _directPcmFlowing,
        sttActive: _sttActive,
        sttConnected: _directStt?.isConnected ?? false,
        audioGateOpen: _directStt?.audioGateOpen ?? false,
      );

  /// 전사문을 저장해도 되는 세대인가. 통화 중이거나, **종료 직전 flush 창**이면
  /// 저장한다. `mounted`는 보지 않는다 — 저장은 Firestore 쓰기뿐이라 위젯이
  /// 살아 있을 필요가 없고, 그 조건을 걸면 마지막 문장을 또 잃는다.
  bool _canSaveDirectTranscript(int generation) =>
      generation == _directGeneration && (_directCallActive || _directFlushing);

  /// 🔴 [DUO-LIVE] 마이크 버튼. 통화가 붙어 있으면 **음소거 토글**이고,
  /// 안 붙어 있으면 **연결 재시도**다.
  ///
  /// 통화 시작은 상대가 들어오는 순간 자동으로 이뤄진다
  /// ([_maybeAutoStartDirectCall]). 그래도 이 버튼의 재시도 경로를 남기는
  /// 이유는 하나다 — **자동 연결이 실패하거나 마이크 권한이 거부되면 통화를
  /// 시작할 방법이 아예 사라지기 때문이다.** 그때 유저에게 남는 손잡이가 이것뿐이다.
  ///
  /// 통화를 끝내는 것은 이 버튼이 아니라 방을 나가는 것이다(대칭 종료).
  ///
  /// ⚠️ **지금은 호출부가 없다.** 직접 대화 화면에서 마이크 버튼을 걷어낸
  /// 뒤로(자동 연결이라 누를 일이 없다) 이 핸들러만 남았다. 지우지 않는 이유는
  /// 위 문단 그대로다 — 음소거와 수동 재연결은 버튼이 돌아오면 곧바로 필요한
  /// 동작이고, 로직은 지금도 맞다. 만능 통역 always-on 작업에서 직접 대화
  /// 동작을 바꾸지 않기 위해 그대로 둔다.
  // ignore: unused_element
  void _onDirectMicToggle() {
    if (!_directCallActive) {
      if (_directStarting || _directStopping) {
        _lgDuo('[DUO-LIVE]', 'retry_ignored reason=busy');
        return;
      }
      _lgDuo('[DUO-LIVE]',
          'manual_retry partnerOnline=$_isPartnerOnline role=$_myRole');
      unawaited(_startDirectCall());
      return;
    }
    setState(() => _directMuted = !_directMuted);
    // 🔇 [DUO-MUTE] 릴레이 경로는 팬아웃이 조각을 버려서 음소거한다. WebRTC는
    //   오디오가 Dart를 지나지 않으므로 트랙을 꺼야 실제로 소리가 멎는다.
    //   **전사 갈래는 어느 통로에서든 팬아웃이 계속 막는다** — 음소거 중에 한
    //   말이 History에 남으면 안 된다는 규칙은 그대로다.
    _webrtcCall?.setMuted(_directMuted);
    _lgDuo('[DUO-MUTE]', 'muted=$_directMuted transport=$_directTransport');
  }

  /// 🔴 [DUO-LIVE] 상대가 방에 있으면 양쪽이 알아서 붙고 송신을 시작한다.
  ///
  /// 혼자 있는 동안에는 마이크를 열지 않는다 — 들을 사람이 없는데 녹음할
  /// 이유가 없다.
  ///
  /// **재진입 차단이 핵심이다.** 양쪽이 거의 동시에 들어오면 Firestore 스냅샷이
  /// 연달아 떨어져 이 함수가 여러 번 불린다. `_startDirectCall`에 자체 가드가
  /// 있지만 그 앞에서 한 번 더 좁히고, 자동 시도는 방마다 한 번으로 묶는다
  /// (실패 후 무한 재시도로 권한 창이 반복해 뜨는 것을 막는다).
  void _maybeAutoStartDirectCall(String reason) {
    if (!_isDirectMode) return;
    if (!_isPartnerOnline) return;
    if (!mounted || _isExiting) return;
    if (_directCallActive || _directStarting || _directStopping) return;
    if (_autoStartAttempted) return;
    _autoStartAttempted = true;
    _lgDuo('[DUO-LIVE]', 'auto_start reason=$reason role=$_myRole');
    unawaited(_startDirectCall());
  }

  OriginSurfaceCopy get _surfaceCopy => OriginSurfaceCopy.forSystemLocale();

  Future<void> _startDirectCall() async {
    if (_directCallActive || _directStarting || _directStopping || _isExiting) {
      return;
    }
    // 🔀 [DUO-TRANSPORT] 릴레이 주소는 **릴레이 경로에서만** 필요하다.
    //   WebRTC는 신호를 Firestore로 주고받으므로 이 값이 비어 있어도 된다.
    if (!_useWebrtcTransport && _relayUrl.trim().isEmpty) {
      _lgDuo('[DIRECT]', 'start_blocked reason=no_relay_url');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_surfaceCopy['directServerMissing']),
        ));
      }
      return;
    }
    final String? roomId = _duoSessionRef?.id ?? widget.roomId;
    if (roomId == null || roomId.isEmpty) {
      _lgDuo('[DIRECT]', 'start_blocked reason=no_room');
      return;
    }
    if (!await _audioRecorder.hasPermission()) {
      _lgDuo('[DIRECT]', 'start_blocked reason=no_mic_permission');
      return;
    }

    // 🔒 [모드 잠금] 오디오 경로를 여는 마지막 순간에 방 문서를 다시 읽는다.
    //    호스트와 게스트가 서로 다른 모드로 파이프라인을 여는 일을 여기서 막는다.
    //    (리스너를 놓쳤거나 화면 진입 후 모드가 바뀐 경우가 여기 걸린다)
    try {
      final snap = await FirebaseFirestore.instance
          .collection('duo_sessions')
          .doc(roomId)
          .get();
      final room = snap.data();
      final String authoritative = _normalizeDuoMode(room?['mode']);
      final resolved = room?[kDuoResolvedModeField];
      final bool directAllowed = authoritative == kDuoModeDirect ||
          (authoritative == kDuoModeInterpreter && resolved == kDuoModeDirect);
      if (!directAllowed) {
        _lgDuo(
            '[MODE]',
            'direct_start_blocked session_mode=$authoritative '
                'resolved=${resolved ?? 'none'} (문서가 기준)');
        if (mounted) {
          setState(() {
            _duoMode = authoritative;
            _resolvedDuoMode =
                isKnownDuoResolvedMode(resolved) ? resolved as String : null;
          });
        }
        return;
      }
    } catch (e) {
      // 문서를 못 읽으면 통화를 열지 않는다. 모드가 어긋난 채 여는 것보다 낫다.
      _lgDuo('[MODE]', 'direct_start_blocked reason=mode_read_failed');
      return;
    }

    _directStarting = true;
    final int generation = ++_directGeneration;
    _directCallActive = true;
    if (mounted) {
      setState(() {
        _isConversationActive = true;
        _directPcmFlowing = false;
      });
    }
    _setDuoState('live');
    if (_billingStarted)
      _noteDuoBillingActivity('duo_direct_start');

    try {
      // 🔉 세기 계측기는 **진단 여부와 무관하게** 만든다. 게이트가 이 값을 본다.
      //    통로가 무엇이든 이 값은 내 마이크에서 나오므로 분기 밖에 둔다.
      _utteranceRms = DuoUtteranceRmsMeter();
      // 🩺 마이크 건강 계측기도 통로와 무관하게 돈다. 릴레이 경로의 값이
      //    WebRTC 경로를 견줄 기준선이 되므로 두 통로에서 모두 필요하다.
      _micLiveMeter = DuoMicLiveMeter(speakerRole: _myRole, onLog: _lgDuo);

      // ①② 통화 통로를 연다. **둘 중 하나만 산다.**
      //
      //   webrtc — 오디오가 앱 코드를 지나지 않는다. 재생기도 지터버퍼도
      //            없다(WebRTC가 안에서 한다). 그래서 네이티브 AudioTrack
      //            (`stealthvox/realtime_pcm`)을 열지 않고, 따라서
      //            MainActivity의 AudioManager 조작도 돌지 않는다 —
      //            이 구간의 오디오 세션 주인은 flutter_webrtc 하나다.
      //   relay  — 기존 경로 그대로. 재생기를 먼저 열고 소켓을 붙인다.
      bool useWebrtcNow = _useWebrtcTransport;
      bool transportOk = useWebrtcNow
          ? await _openWebrtcTransport(generation, roomId)
          : await _openRelayTransport(generation, roomId);
      if (!_isDirectGenerationCurrent(generation)) return;
      if (!transportOk && useWebrtcNow && _relayUrl.trim().isNotEmpty) {
        _directRelayFallback = true;
        useWebrtcNow = false;
        _lgDuo(
          '⚠️ [DUO-TRANSPORT]',
          'fallback from=webrtc to=relay reason=connect_failed',
        );
        transportOk = await _openRelayTransport(generation, roomId);
      }
      if (!_isDirectGenerationCurrent(generation)) return;
      if (!transportOk) {
        await _stopDirectCall('transport_connect_failed');
        return;
      }

      // ③ 전사 세션 — 실패해도 통화는 계속한다(History 텍스트만 포기).
      await _startDirectStt(generation);

      // ④ 마이크. **통로에 따라 여는 주체가 다르다.**
      //
      //   webrtc — 마이크는 ②에서 WebRTC가 이미 열었다. 여기서는 그 트랙에
      //            귀를 하나 더 붙일 뿐이다(`DuoWebrtcMicTap`). AudioRecord는
      //            앱을 통틀어 **하나**다.
      //   relay  — 기존대로 `record`가 연다.
      //
      // 어느 쪽이든 조각이 도착하는 자리는 `DuoMicPcmFanout` 하나로 같다.
      if (useWebrtcNow) {
        await _startWebrtcMicTap(generation);
        // 🔎 [계측] 직접통화는 여태 오디오 경로를 한 줄도 안 남겼다. 그래서
        //   마이크 무음·저음량 판이 블루투스 탓인지 가릴 수 없었다
        //   (2026-09-15). **라우팅은 손대지 않는다** — 무엇이 꽂혀 있는지만
        //   적는다. 만능 통역의 `audio_route=`와 같은 낱말을 써서 두 경로를
        //   나란히 읽을 수 있게 한다.
        unawaited(_logDirectAudioRoute());
        return;
      }
      final capture = await PreparedAudioCapture.start(
        recorder: _audioRecorder,
        // 🔇 [DUO-DIRECT] 통화라 상대가 말하는 동안에도 마이크를 닫을 수 없다.
        //   스피커로 나간 상대 목소리를 마이크가 도로 잡아 되먹임이 생기므로
        //   AEC로 지운다. 잡음 억제는 무음 구간에 실려 가던 생마이크
        //   노이즈("쉐" 소리)를 깎는다. 재생기를 먼저 통화 모드로 열어 둔
        //   뒤에 마이크를 여는 순서(①→④)를 지켜야 AEC가 참조를 잡는다.
        echoCancel: true,
        // 🎧 [STT-QUALITY] **잡음 억제는 끈다.** AEC와 NS는 별개 효과인데,
        //   글자를 망치는 쪽은 NS다 — 무엇이 잡음인지 추측해서 깎기 때문에
        //   ㅅ·ㅊ·ㅎ 같은 마찰음과 문장 끝을 같이 먹는다. 그 깎인 소리가
        //   그대로 gpt-4o-transcribe에 들어가 Circle Talk보다 전사가 나빴다
        //   (2026-08-14 실장님 확인). AEC는 "내가 방금 재생한 신호"라는 정답을
        //   알고 빼는 것이라 훨씬 덜 해치므로 되먹임 방지용으로 남긴다.
        //
        //   NS를 끄면 무음 구간 생마이크 노이즈가 늘 수 있으나, 그건
        //   voicedMs 150ms 게이트가 이미 막는다.
        noiseSuppress: false,
        onRecordingStarted: (at) => _lgDuo(
            '[PCM_CAPTURE]', 'recording_started at=${at.toIso8601String()}'),
        onFirstFrame: (at, byteCount) {
          _directCaptureFirstFrameAt = at;
          // 지터버퍼 크기를 정하려면 이 chunk 크기를 알아야 한다.
          _lgDuo(
              '[PCM_CAPTURE]',
              'first_frame_bytes=$byteCount (~${byteCount ~/ kDuoDirectBytesPerMs}ms) '
                  'at=${at.toIso8601String()}');
        },
      );
      if (!_isDirectGenerationCurrent(generation)) {
        await capture.stop();
        return;
      }
      _directCapture = capture;
      final fanout = _buildDirectFanout(kDuoSttPcmSourceLocalMic);
      _directFanout = fanout;
      _directCaptureSub = capture.stream.listen(
        (bytes) {
          if (generation != _directGeneration) return;
          if (!_directPcmFlowing && mounted) {
            setState(() => _directPcmFlowing = true);
          }
          fanout.add(bytes);
        },
        onError: (Object e) =>
            _lgDuo('[DIRECT]', 'capture_error=${e.runtimeType}'),
      );
      if (mounted) setState(() => _micActive = true);
      _maybeBillConnected();
      _logDirectCallStarted(generation, roomId);
    } catch (e) {
      _lgDuo('[DIRECT]', 'start_error=${e.runtimeType}');
      await _stopDirectCall('start_error');
    } finally {
      _directStarting = false;
    }
  }

  /// 🎙️ [DUO-FANOUT] 마이크 조각을 나누는 자리. **두 통로가 이것 하나를
  /// 공유한다** — 조각이 어디서 오든 그 뒤 경로는 완전히 같아야 한다.
  ///
  /// 나누는 규칙 자체는 위젯이 아니라 `DuoMicPcmFanout`에 있다(시험으로
  /// 지키기 위해서다). 여기서는 **이 단말 마이크 스트림만** 물린다 — 상대
  /// 오디오는 어느 통로에서도 이 자리에 닿지 않는다.
  DuoMicPcmFanout _buildDirectFanout(String sttSource) => DuoMicPcmFanout(
        speakerRole: _myRole,
        sampleRate: kStealthVoxSttSampleRate,
        // 🔇 [DUO-MUTE] 음소거는 **내 소리를 안 보내는 것**이다. 연결과 상대
        //   음성 수신은 그대로 살아 있다 — 여기서 내 조각만 버린다. 전사도
        //   같이 막는다. 안 그러면 음소거 중에 한 말이 History에 남는다.
        //   (WebRTC 경로는 트랙도 함께 끈다 — `_onDirectMicToggle`)
        isMuted: () => _directMuted,
        isSttOpen: () {
          final stt = _directStt;
          return stt != null && stt.audioGateOpen;
        },
        // 갈래 1 — 상대에게 보내는 실제 목소리.
        //
        //   🚫 [NO-GATE] **여기에 문턱을 두지 않는다.** 2026-08-28에 마이크
        //   세기로 여닫는 게이트를 걸었다가, 조용한 맞장구 두 건이 전사에는
        //   남고 상대에게는 한 조각도 못 갔다(`seq=4`·`seq=7`).
        //
        //   🔀 [DUO-TRANSPORT] **WebRTC 경로에서는 이 갈래가 비어 있다.**
        //   통화 오디오는 WebRTC 네이티브 파이프라인이 직접 보내므로 Dart를
        //   지나지 않는다(`_relayClient`가 null이라 자연히 no-op이 된다).
        //   전사 갈래는 **같은 마이크**를 계속 쓴다 — 그것이 1-mic 구조다.
        toCall: (bytes) => _relayClient?.sendPcm(bytes),
        // 갈래 2 — History용 전사. 실패해도 통화에 영향이 없다.
        toStt: (bytes) => _directStt?.appendAudio(bytes),
        // 갈래 3 — 세기 계측. **release에서도 돈다.** 이게 없으면 게이트가
        //   세기를 모르고, 모르면 통과시키므로 방어선이 사라진다.
        toLevel: (bytes) {
          _utteranceRms?.addPcm(bytes);
          _micLiveMeter?.addPcm(bytes);
        },
        // 갈래 4 — 통짜 녹음. 발화 단위 진단은 이제 소리를 따로 모으지 않고
        //   본선이 확정한 PCM을 건네받는다(`DuoSttAbProbe.observe`).
        toProbe: (bytes) {
          _sttAbCallRecorder?.add(bytes);
        },
        onLog: _duoDiagOn ? _lgDuo : null,
      );

  void _logDirectCallStarted(int generation, String roomId) {
    _lgDuo(
        '[DIRECT]',
        'call_started gen=$generation room=$roomId role=$_myRole '
            'transport=$_effectiveDirectTransport '
            'micActive=true sttActive=$_sttActive '
            'connected=$_relayConnected partnerAudio=$_partnerRelayConnected '
            'captureFirstFrameAt=${_directCaptureFirstFrameAt?.toIso8601String()}');
  }

  /// 🎙️ [DUO-MIC-TAP] WebRTC가 이미 연 마이크에 전사 갈래를 붙인다.
  ///
  /// **여기서 마이크를 새로 열지 않는다.** 그것이 이 구조의 전부다 —
  /// AudioRecord는 앱을 통틀어 하나이고, 통화와 전사가 같은 조각을 본다.
  ///
  /// 붙이지 못해도 **통화는 계속한다.** 잃는 것은 History 텍스트뿐이고,
  /// 그건 전사 소켓이 죽었을 때와 같은 취급이다.
  Future<void> _startWebrtcMicTap(int generation) async {
    final call = _webrtcCall;
    final trackId = call?.localAudioTrackId;
    if (call == null || trackId == null || trackId.isEmpty) {
      _lgDuo('⚠️ [DUO-MIC-TAP]', 'no_track — 전사 갈래 없이 통화만 진행한다');
      if (mounted) setState(() => _micActive = true);
      _maybeBillConnected();
      return;
    }

    final tap = DuoWebrtcMicTap(onLog: _lgDuo);
    _webrtcMicTap = tap;

    // 🔇 하드웨어 NS를 끈다. 기존 `noiseSuppress: false` 정책을 지키는 자리다.
    //   통화 쪽 잡음 억제는 소프트웨어 APM이 이 탭 **뒤에서** 계속 한다.
    await tap.disableHardwareNoiseSuppressor();
    if (!_isDirectGenerationCurrent(generation)) {
      await tap.stop();
      return;
    }

    final fanout = _buildDirectFanout(kDuoSttPcmSourceWebrtcMic);
    _directFanout = fanout;

    final ok = await tap.start(
      trackId: trackId,
      onPcm: (bytes) {
        if (generation != _directGeneration) return;
        if (!_directPcmFlowing && mounted) {
          setState(() => _directPcmFlowing = true);
        }
        fanout.add(bytes);
      },
    );
    if (!_isDirectGenerationCurrent(generation)) {
      await tap.stop();
      return;
    }
    if (!ok) {
      _lgDuo('⚠️ [DUO-MIC-TAP]', 'attach_failed — 전사 없이 통화만 진행한다');
      _webrtcMicTap = null;
    }
    if (mounted) setState(() => _micActive = true);
    _maybeBillConnected();
  }

  /// 🔀 [DUO-TRANSPORT] 기존 Cloud Run PCM 릴레이로 통화를 연다.
  ///
  /// 순서가 뜻이 있다. 재생기를 **먼저** 통화 모드로 열어야 뒤에 열리는
  /// 마이크의 AEC가 지울 대상(재생 신호)을 잡는다.
  Future<bool> _openRelayTransport(int generation, String roomId) async {
    _remotePcmMeter =
        _duoDiagOn ? DuoRemotePcmMeter(onLog: _lgDuo) : DuoRemotePcmMeter();
    final player = DuoPcmJitterPlayer(onLog: _lgDuo);
    final playerOk = await player.start();
    if (!_isDirectGenerationCurrent(generation)) {
      await player.stop();
      return false;
    }
    _jitterPlayer = playerOk ? player : null;
    if (!playerOk) {
      // Android 외 플랫폼은 PCM 재생 채널이 없다. 상대 목소리를 낼 방법이
      // 없으므로 반쪽짜리 통화를 여는 대신 시작 자체를 막는다.
      _lgDuo('[DIRECT]', 'start_failed reason=pcm_player_unavailable');
      await _stopDirectCall('pcm_player_unavailable');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_surfaceCopy['directUnsupported']),
        ));
      }
      return false;
    }

    // 회원이면 ID 토큰을 같이 보내 서버가 uid 소유를 확인한다.
    String idToken = '';
    try {
      idToken = await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    } catch (_) {}
    if (!_isDirectGenerationCurrent(generation)) return false;
    final relay = DuoPcmRelayClient(
      url: _relayUrl,
      roomId: roomId,
      uid: _myUid,
      role: _myRole,
      sessionId: '$roomId#$generation',
      token: _relayToken,
      idToken: idToken,
      onLog: _lgDuo,
      onPartnerPresence: (present) {
        if (!_isDirectGenerationCurrent(generation)) return;
        if (mounted) setState(() => _partnerRelayConnected = present);
        _maybeBillConnected();
        // 상대가 끊겼다 붙으면 밀린 조각은 버리고 새 소리부터 재생한다.
        if (!present) _jitterPlayer?.resetBuffer('partner_left');
      },
    );
    _relayClient = relay;
    _relayInboundSub = relay.inbound.listen((pcm) {
      if (!_isDirectGenerationCurrent(generation)) return;
      _noteInboundAudio(pcm);
      // 🚫 [NO-STT] 상대 PCM은 재생기까지만 간다. 전사 입력으로 넘기지 않는다 —
      //   상대 발화의 글자는 상대 단말이 자기 마이크로 만들어 채널에 올린다.
      _remotePcmMeter?.note(pcm);
      _jitterPlayer?.add(pcm);
    });
    final relayOk = await relay.connect();
    if (!_isDirectGenerationCurrent(generation)) {
      await relay.dispose();
      return false;
    }
    if (mounted) {
      setState(() {
        _relayConnected = relayOk;
        _partnerRelayConnected = relay.partnerPresent;
      });
    }
    if (!relayOk) {
      await _stopDirectCall('relay_connect_failed');
      return false;
    }
    return true;
  }

  /// 🔎 지금 어떤 출력 장치가 붙어 있는가. **아무것도 바꾸지 않는다.**
  Future<void> _logDirectAudioRoute() async {
    String route = 'unknown';
    try {
      final outs = await Helper.enumerateDevices('audiooutput');
      final ids = outs.map((d) => d.deviceId).toList();
      route = ids.contains('wired-headset')
          ? 'wired-headset'
          : ids.contains('bluetooth')
              ? 'bluetooth'
              : 'builtin';
      _lgDuo('[DIRECT]', 'audio_route=$route outputs=${ids.join(',')}');
    } catch (e) {
      _lgDuo('[DIRECT]', 'audio_route=$route failed=${e.runtimeType}');
    }
  }

  /// 🔀 [DUO-TRANSPORT] WebRTC로 통화를 연다. P2P 우선, 실패 시 TURN.
  ///
  /// **여기서는 재생기를 만들지 않는다.** 상대 목소리는 WebRTC가 자기
  /// 오디오 트랙으로 직접 낸다 — 우리 Dart 코드에 상대 PCM이 닿는 지점이
  /// 아예 없어지므로, "상대 오디오를 전사하지 않는다"는 규칙이 더 강하게
  /// 지켜진다.
  ///
  /// 상대가 없거나 신호가 안 맞아 못 붙으면 호출부가 명시적인 로그를 남기고
  /// 기존 Direct PCM 릴레이를 시도한다. 이 함수 자체는 WebRTC 자원만 정리한다.
  Future<bool> _openWebrtcTransport(int generation, String roomId) async {
    final call = DuoWebrtcCall(
      roomId: roomId,
      uid: _myUid,
      role: _myRole,
      sessionId: '$roomId#$generation',
      // 호스트가 offerer다. 역할이 방 문서로 이미 정해져 있어 다툴 일이 없다.
      isOfferer: _amIHost,
      onLog: _lgDuo,
      onPartnerPresence: (present) {
        if (!_isDirectGenerationCurrent(generation)) return;
        // ⚠️ 이 값은 **오디오 연결 상태**다. 통화 종료·과금·참가자 판정은
        //   여전히 Firestore lifecycle이 한다. 여기서 방을 닫지 않는다.
        if (mounted) setState(() => _partnerRelayConnected = present);
        _maybeBillConnected();
      },
      onFatal: (reason) {
        if (!_isDirectGenerationCurrent(generation)) return;
        _lgDuo('❌ [DIRECT]', 'webrtc_fatal=$reason');
        if (!_directStarting) {
          unawaited(_fallbackActiveWebrtcToRelay(reason));
        }
      },
      // 💰 [BILLING-IDLE] 릴레이 경로에서 `_noteInboundAudio`가 하던 일.
      //   상대 PCM이 앱에 오지 않으므로 통계로 같은 신호를 받는다. 이게
      //   없으면 상대만 말하는 동안 호스트가 유휴로 떨어져 과금이 멈춘다.
      onRemoteVoice: () {
        if (!_isDirectGenerationCurrent(generation)) return;
        _lastPartnerVoiceAt = DateTime.now();
        if (isBillingIdlePaused) _noteDuoBillingActivity('duo_peer_voice');
      },
    );
    _webrtcCall = call;
    final ok = await call.connect();
    if (!_isDirectGenerationCurrent(generation)) {
      await call.dispose();
      return false;
    }
    if (mounted) {
      setState(() {
        _relayConnected = ok;
        _partnerRelayConnected = call.partnerPresent;
      });
    }
    if (!ok) {
      if (identical(_webrtcCall, call)) _webrtcCall = null;
      await call.dispose();
      if (mounted && _isDirectGenerationCurrent(generation)) {
        setState(() {
          _relayConnected = false;
          _partnerRelayConnected = false;
        });
      }
      return false;
    }
    // 음소거 상태를 새 통화에 옮긴다(보통 false다).
    call.setMuted(_directMuted);
    return true;
  }

  /// 이미 붙었던 WebRTC가 ICE 재시도 뒤 죽은 경우에도 Direct 통화를 살린다.
  Future<void> _fallbackActiveWebrtcToRelay(String reason) async {
    if (_directFallbackInProgress || _isExiting || !_directCallActive) return;
    if (_relayUrl.trim().isEmpty) {
      await _stopDirectCall('webrtc_$reason');
      return;
    }
    _directFallbackInProgress = true;
    _directRelayFallback = true;
    _lgDuo(
      '⚠️ [DUO-TRANSPORT]',
      'fallback from=webrtc to=relay reason=$reason',
    );
    try {
      await _stopDirectCall('webrtc_fallback_$reason');
      if (mounted && !_isExiting && _isPartnerOnline) {
        await _startDirectCall();
      }
    } finally {
      _directFallbackInProgress = false;
    }
  }

  /// 🔬 [DUO-AB] 진단기를 세운다. **개발 빌드가 아니면 null을 돌려준다.**
  ///
  /// 발화마다 전사 요청이 한 번 더 나가므로 release에서는 절대 돌면 안 된다.
  /// 개발 중에도 끄고 싶으면 `--dart-define=DUO_STT_AB_PROBE=false`.
  Future<DuoSttAbProbe?> _createSttAbProbe(String languageCode) async {
    if (!_duoDiagOn || !kDuoSttAbProbeEnabled) return null;
    if (_openAiKey.isEmpty) return null;

    // 소리를 귀로 확인할 수 있게 WAV도 남긴다. 통화마다 비운다 — 지난 통화의
    // 파일이 섞이면 어느 발화의 소리인지 알 수 없다.
    Directory? wavDir;
    try {
      final Directory base = await getTemporaryDirectory();
      wavDir = Directory('${base.path}${Platform.pathSeparator}duo_stt_ab');
      if (await wavDir.exists()) {
        await wavDir.delete(recursive: true);
      }
      await wavDir.create(recursive: true);
      _sttAbWavDir = wavDir;
    } catch (e) {
      _lgDuo('🔬 [DuoSTT-AB]', 'wav_dir_failed(${e.runtimeType}) — 로그만 남긴다');
      wavDir = null;
    }

    final probe = DuoSttAbProbe(
      speakerRole: _myRole,
      // 최종 전사에 넘긴 것과 **같은 값**이어야 로그가 맞는다.
      languageCode: languageCode,
      sampleRate: kStealthVoxSttSampleRate,
      saveWavDir: wavDir,
      onLog: _lgDuoDev,
    );
    // 통짜 녹음. 발화 조각들이 다 같이 틀렸을 때 "소리가 나쁜가, 분절이
    // 나쁜가"를 이 파일 하나가 가른다.
    if (wavDir != null) {
      final recorder = DuoAbCallRecorder(
        file: File('${wavDir.path}${Platform.pathSeparator}'
            '_call_${_myRole.toLowerCase()}.wav'),
        sampleRate: kStealthVoxSttSampleRate,
        onLog: _lgDuoDev,
      );
      if (await recorder.start()) _sttAbCallRecorder = recorder;
    }

    _lgDuoDev(
        '[DuoSTT-AB]',
        'probe_started speaker=$_myRole language=$languageCode '
            'preRollMs=$kDuoAbPreRollMs wavDir=${wavDir?.path ?? 'none'} '
            'callWav=${_sttAbCallRecorder != null}');
    return probe;
  }

  Future<void> _startDirectStt(int generation) async {
    if (_openAiKey.isEmpty) {
      _lgDuo('[DIRECT-STT]', 'skipped reason=no_api_key');
      return;
    }
    // 스트리밍 소켓과 진단기가 **같은 언어 값**을 봐야 한다. 두 번 계산하면
    // 나중에 한쪽만 바뀌어 비교가 조용히 망가진다.
    final String sttLanguageCode = _mySttLangCode();
    // 📡 [DUO-ENDPOINT] 경계는 Deepgram이, 글자는 gpt-transcribe가 맡는다.
    //   Server VAD가 하던 두 일(경계 판정 + 전사)을 갈라 놓은 것이 이 줄이다.
    final session = DuoSttPipeline(
      openAiKey: _openAiKey,
      deepgramKey: _deepgramKey,
      idPrefix: 'duo_direct',
      mode: 'direct',
      // 🌐 직접 대화의 Origin은 로비 설정 그대로다. 통역과 달리 첫 발화로
      //   판정하지 않는다.
      originLanguageCode: () => sttLanguageCode,
      // 🌐 [TWO-LANG] 대화 언어·배울 언어를 섞어 말해도 둘 중에서 가려 듣는다.
      //   기타 언어(대화 언어 코드가 빈 값)는 여전히 완전 자동 감지다.
      alternateLanguageCode: () => _myTargetSttLangCode(),
      onLog: (tag, msg) => _lgDuo('[DIRECT-STT]$tag', msg),
    )..roleLabel = _myRole;
    // 🔁 소켓이 끊겨도 통화가 살아 있으면 다시 잇는다. 안 이으면 그 뒤의
    //   말이 통째로 History에 안 남는다.
    session.shouldReconnect = () => _isDirectGenerationCurrent(generation);
    // 🔉 다시 잇는 동안의 소리는 어느 발화의 것도 아니다. 장부를 비워,
    //   끊기기 전 세기가 다음 발화를 통과시키지 못하게 한다.
    session.onReconnecting = (attempt) {
      if (!_isDirectGenerationCurrent(generation)) return;
      _utteranceRms?.reset();
      if (mounted && _sttActive) {
        setState(() => _sttActive = false);
      }
    };
    session.onConnected = () {
      if (!_isDirectGenerationCurrent(generation)) return;
      if (mounted && !_sttActive) {
        setState(() => _sttActive = true);
      }
    };
    // 발화 순서는 전사 응답이 돌아온 순서가 아니라 **말을 시작한 시각** 기준이다.
    session.onSpeechStarted = (utteranceId) {
      if (!_isDirectGenerationCurrent(generation)) return;
      _noteDuoBillingActivity('duo_direct_speech_started');
      _directSpeechStartedAt = DateTime.now();
      // 🔉 여기서부터 세기를 쌓는다. 이전 발화의 누적은 버려진다.
      _utteranceRms?.beginUtterance();
    };
    // 🔬 소리가 닫히는 유일한 자리. 세기를 여기서 멈추고, 진단기는 **본선이
    //   확정한 바로 그 PCM**을 건네받는다(자기가 다시 모으지 않는다).
    // 🚪 [EXIT-FLUSH] 아래 판정은 `_isDirectGenerationCurrent`가 아니다. 거기엔
    //   `!_isExiting`이 들어 있는데 나갈 때는 `_isExiting`이 먼저 서고 그다음
    //   마지막 발화를 flush한다(`_stopDirectCall` ②). 그래서 매 통화 마지막
    //   발화가 여기서 물러나 PCM이 창고에 안 담겼다(2026-09-16 실기기,
    //   `DUO-FINAL no_audio`). 전사문 판정과 같은 `_canSaveDirectTranscript`를 쓴다.
    session.onUtteranceClosed = (utteranceId, utterance, voicedMs) {
      if (!_canSaveDirectTranscript(generation)) return;
      _utteranceRms?.commitUtterance(utteranceId);
      _sttAbProbe?.observe(utterance, voicedMs: voicedMs);
      _directVoicedMs[utteranceId] = voicedMs;
      // 💾 [ORIGIN-PCM] **소리는 게이트 앞에서 담는다.**
      //
      //   예전에는 수용 판정을 다 통과한 뒤에 담았다(`_handleDirectTranscript`).
      //   그러면 실시간 STT가 환청·저음량이라고 본 발화는 **소리까지 사라진다.**
      //   통화가 끝난 뒤 원본으로 다시 듣는 구조에서는 그 판단을 실시간 전사에
      //   맡기는 셈이라, "PCM이 원본 증거"라는 원칙이 성립하지 않는다.
      //
      //   여기는 소리가 확정된 유일한 자리이고 아직 아무 판정도 지나지 않았다.
      //   진단기(`_sttAbProbe`)가 이미 같은 바이트를 여기서 받고 있다.
      //
      //   ⚠️ **저장량이 는다.** 방당 40MB(내 발화 약 14분치) 상한에 더 빨리
      //   닿는다. 넘치면 발화마다 `[DUO-PCM] store_failed reason=capacity`가
      //   남는다.
      _stashDuoPcm(DuoSttResult(
        utteranceId: utteranceId,
        // 글자는 아직 없다. 창고는 소리만 본다.
        text: '',
        utterance: utterance,
        languageCode: sttLanguageCode,
        elapsedMs: 0,
        usedContext: false,
      ));
    };
    session.onFailed = (utteranceId, reason) {
      if (!_isDirectGenerationCurrent(generation)) return;
      _directVoicedMs.remove(utteranceId);
      _lgDuo('[DIRECT-STT]', 'transcribe_failed utt=$utteranceId $reason');
    };
    session.onTranscript = (result) {
      final String itemId = result.utteranceId;
      final String text = result.text;
      // PCM은 아래 수용 판정까지 통과한 뒤에만 보존한다. 버린 환청 때문에
      // 내용 없는 History가 생기거나 다음 세션의 pending PCM이 섞이면 안 된다.
      final voicedMs = _directVoicedMs.remove(itemId);
      // 옛 Server VAD의 `server`/`local` 두 갈래 중 로컬 폴백과 같은 식이다
      //   (`DuoSttPipeline._voicedMsOf`). 이름을 그대로 둬 로그가 이어진다.
      const String voicedSrc = 'local';
      // 🔬 [DUO-DIAG] **가장 먼저 찍는다.** 어떤 이유로 버려지든, GPT가
      //   무엇을 돌려줬는지는 남아야 앱 필터와 전사기를 갈라 볼 수 있다.
      _lgDirectSttRaw(
        itemId: itemId,
        text: text,
        voicedMs: voicedMs,
        voicedSrc: voicedSrc,
        languageCode: result.languageCode,
      );
      // 🔬 [DUO-OBSERVE] **어떤 판정보다 먼저 남긴다.** 앱이 버릴 발화일수록
      //   "GPT가 무엇을 들었는가"가 중요하다. 흘려보내므로 통화도 저장도
      //   이 요청을 기다리지 않는다.
      final probe = _sttAbProbe;
      if (probe != null) {
        unawaited(probe.noteTranscript(itemId, text).catchError((Object e) {
          _lgDuoDev('[DuoSTT-OBS]', 'note_failed(${e.runtimeType})');
        }));
      }
      if (!_canSaveDirectTranscript(generation)) {
        _lgDirectSttDecision(
            itemId: itemId,
            accepted: false,
            reason: DuoDropReason.staleGeneration,
            finalText: '');
        return;
      }
      // 🔎 [DIRECT-LEVEL] **받아들이든 버리든 여기서 한 줄 남긴다.**
      //
      //   예전에는 버릴 때만(`[DUO-DROP]`) 세기를 남겼다. 그래서 "가까운
      //   목소리는 몇 dBFS이고 먼 소리는 몇인가"를 알 방법이 없었고, 문턱을
      //   고치려면 감으로 해야 했다. 만능 통역의 `[INTERP-LEVEL]`과 같은
      //   모양으로 맞춰, 두 경로를 나란히 놓고 읽을 수 있게 한다.
      //
      //   **글자는 싣지 않는다** — 숫자만으로 충분하고, 로그가 대화록이
      //   되면 안 된다.
      //
      //   🚫 이 줄은 아무것도 가르지 않는다. 아래 게이트는 예전 그대로다.
      _lgDuo(
          '[DIRECT-LEVEL]',
          'item=$itemId len=${text.trim().length} '
              'voicedMs=${voicedMs ?? -1} src=$voicedSrc '
              'rmsDbfs=${_fmtDb(_utteranceRms?.rmsDbfsOf(itemId))} '
              'floorDbfs=${_fmtDb(_utteranceRms?.noiseFloorDbfsOf(itemId))} '
              'snrDb=${_fmtDb(_utteranceRms?.snrDbOf(itemId))}');

      // 🔇 [DUO-GHOST] 소리가 난 시간을 여기서 읽는다. 전사문이 도착한 뒤에는
      //   이 값이 유일하게 남은 "진짜 말이었는가"의 근거다.
      if (belowVoicedGate(voicedMs, minMs: kDuoMinVoicedMs)) {
        _lgDuo(
            '[DUO-GHOST]',
            'dropped item=$itemId voicedMs=$voicedMs src=$voicedSrc '
                'len=${text.trim().length}');
        _lgDirectSttDecision(
            itemId: itemId,
            accepted: false,
            reason: '${DuoDropReason.voicedMs}(voicedMs=$voicedMs '
                'min=$kDuoMinVoicedMs src=$voicedSrc)',
            finalText: '');
        return;
      }
      // 🔉 [DUO-LEVEL] 길이 다음은 세기다. **길이로는 못 거른다** —
      //   2026-08-30 실기기 두 통에서 환청 10건이 전부 1.3~2.0초였다.
      //   무음에 가까운 조각에 전사 모델이 문장을 지어내는 것을 여기서 막는다.
      //   세기를 못 잰 발화(null)는 통과시킨다 — 모르는 것으로 사람 말을
      //   버리지 않는다.
      final double? rmsDbfs = _utteranceRms?.rmsDbfsOf(itemId);

      // 🔉 [LEVEL-SCOPE] 2초를 넘긴 발화에는 세기 게이트를 대지 않는다.
      //   2026-09-16 실기기에서 이 게이트가 버린 것은 전부 2.1초 이상의
      //   사람 말이었고(게스트 3/3, 호스트 2/7), 환청은 하나도 없었다.
      //   문턱은 그대로다 — 게이트가 볼 수 있는 영역만 좁힌다.
      //   `[DIRECT-LEVEL]` 줄은 위에서 이미 남았으므로 세기는 계속 쌓인다.
      final bool levelScoped =
          levelGateApplies(voicedMs, maxVoicedMs: kDuoLevelGateMaxVoicedMs);
      if (!levelScoped &&
          belowLevelGate(rmsDbfs, minDbfs: kDuoMinUtteranceRmsDbfs)) {
        // 🔎 [계측] 예전 같으면 버렸을 발화. 이 줄이 환청을 통과시키는지
        //   실기기에서 세어야 2000ms가 맞는 자리인지 안다.
        _lgDuo(
            '[DUO-LEVEL-BYPASS]',
            'speaker=$_myRole item=$itemId '
                'rmsDbfs=${rmsDbfs!.toStringAsFixed(1)} '
                'threshold=${kDuoMinUtteranceRmsDbfs.toStringAsFixed(1)} '
                'voicedMs=${voicedMs ?? -1} '
                'maxVoicedMs=$kDuoLevelGateMaxVoicedMs len=${text.trim().length}');
      }
      if (levelScoped &&
          belowLevelGate(rmsDbfs, minDbfs: kDuoMinUtteranceRmsDbfs)) {
        // release에도 남긴다. **전사문은 싣지 않는다** — 숫자만으로 충분하고,
        // 문턱을 다시 잡을 근거는 이 숫자다.
        _lgDuo(
            '[DUO-DROP]',
            'reason=${DuoDropReason.lowLevel} speaker=$_myRole item=$itemId '
                'rmsDbfs=${rmsDbfs!.toStringAsFixed(1)} '
                'threshold=${kDuoMinUtteranceRmsDbfs.toStringAsFixed(1)} '
                'voicedMs=${voicedMs ?? -1}');
        _lgDirectSttDecision(
            itemId: itemId,
            accepted: false,
            reason: '${DuoDropReason.lowLevel}'
                '(rmsDbfs=${rmsDbfs.toStringAsFixed(1)} '
                'threshold=${kDuoMinUtteranceRmsDbfs.toStringAsFixed(1)})',
            finalText: '');
        return;
      }
      // 종료 대기가 이 future를 기다린다 — unawaited로 흘려보내면 안 된다.
      final save = _handleDirectTranscript(generation, text, itemId,
          voicedMs: voicedMs, pcmResult: result);
      _directSaves.add(save);
      unawaited(save.whenComplete(() => _directSaves.remove(save)));
    };
    session.onFatalError = (reason) {
      _lgDuo('[DIRECT-STT]', 'fatal=$reason (통화는 계속된다)');
      if (mounted && _isDirectGenerationCurrent(generation)) {
        setState(() => _sttActive = false);
      }
    };
    final ok = await session.connect();
    if (!_isDirectGenerationCurrent(generation)) {
      await session.dispose();
      return;
    }
    if (!ok) {
      await session.dispose();
      _lgDuo('[DIRECT-STT]', 'connect_failed (통화는 계속된다)');
      return;
    }
    // 진단기는 소켓이 붙은 뒤에 만든다. 못 붙었으면 견줄 live 쪽이 없다.
    _sttAbProbe = await _createSttAbProbe(sttLanguageCode);
    session.openAudioGate(reason: 'direct_call');
    _directStt = session;
    // 🧪 [STT-INJECT] 주입된 한 줄은 실제 전사문과 같은 입구로 들어간다.
    _debugSttInject?.cancel();
    _debugSttInject = startDebugSttInject((text) {
      // 🌐 [TWO-LANG] 주입 글자도 실제 전사와 같은 두 언어 판정을 거친다.
      final String primary = _mySttLangCode();
      final String alternate = _myTargetSttLangCode();
      final String spoken =
          primary.isNotEmpty && alternate.isNotEmpty && alternate != primary
              ? (pickDuoSpokenLanguage(text,
                      primary: primary, alternate: alternate) ??
                  primary)
              : '';
      _lgDuo('🧪 [STT-INJECT]',
          'text="$text" spoken=${spoken.isEmpty ? '-' : spoken}');
      final String injectId = 'inject-${DateTime.now().microsecondsSinceEpoch}';
      final save = _handleDirectTranscript(generation, text, injectId,
          injectedSpokenCode: spoken);
      _directSaves.add(save);
      unawaited(save.whenComplete(() => _directSaves.remove(save)));
    });
    if (mounted) setState(() => _sttActive = true);
  }

  /// 내 발화 전사문 하나. **화면에는 아무것도 그리지 않는다.**
  /// 상대 폰이 자기 History를 채울 수 있도록 기존 텍스트 채널로도 올린다.
  ///
  /// 순서 보장: 전사 응답 도착 순서가 아니라 발화 시작 시각(`spokenAt`)과
  /// 화자별 로컬 일련번호(`seq`)를 같이 남긴다. History는 나중에 이 둘로
  /// 두 사람의 발화를 하나의 대화 순서로 합칠 수 있다.
  Future<void> _handleDirectTranscript(
      int generation, String text, String itemId,
      {int? voicedMs,
      DuoSttResult? pcmResult,
      // 🧪 [STT-INJECT] 주입 글자의 두 언어 판정 결과(디버그 전용).
      String? injectedSpokenCode}) async {
    if (!_canSaveDirectTranscript(generation)) {
      _lgDirectSttDecision(
          itemId: itemId,
          accepted: false,
          reason: DuoDropReason.staleGeneration,
          finalText: '');
      return;
    }
    final String trimmed = text.trim();
    final String? noiseReason = noiseTranscriptReason(trimmed);
    if (noiseReason != null) {
      // 예전에는 여기서 로그 없이 사라졌다. 무엇이 왜 버려졌는지 남지 않아
      // 실기기에서 "빠진 대사"를 추적할 수가 없었다.
      _lgDuo(
          '[DUO-DROP]',
          'noise_gate=$noiseReason item=$itemId len=${trimmed.length} '
              'voicedMs=${voicedMs ?? -1}');
      _lgDirectSttDecision(
          itemId: itemId, accepted: false, reason: noiseReason, finalText: '');
      return;
    }
    // 중복 저장 가드. 같은 item이 두 번 오면(재전달·flush 겹침) 한 번만 남긴다.
    //
    // ⚠️ **item_id가 빈 채로 오면 이 가드가 통째로 비켜간다.** 전사 세션은
    //   `completed`와 `done`을 같은 발화로 둘 다 올리므로, 그때는 같은 말이
    //   두 번 저장된다(만능 통역 쪽은 [_isDuplicateEmptyIdTranscript]가 막는다).
    if (itemId.isNotEmpty && !_savedDirectItemIds.add(itemId)) {
      _lgDuo('[DIRECT-STT]', 'duplicate_skipped item=$itemId');
      _lgDirectSttDecision(
          itemId: itemId,
          accepted: false,
          reason: DuoDropReason.duplicateItem,
          finalText: '');
      return;
    }
    if (_savedDirectItemIds.length > 200) {
      _savedDirectItemIds.remove(_savedDirectItemIds.first);
    }
    // 💾 [ORIGIN-PCM] **여기서는 담지 않는다.** 소리는 게이트 앞
    //   (`onUtteranceClosed`)에서 이미 담았다 — 실시간 판정이 버린 발화의
    //   소리까지 남겨야 통화 후 재전사가 원본을 근거로 삼을 수 있다.
    // A debug text injection has no PCM-backed STT result.
    if (pcmResult != null) _noteHumanBoardSpeech();
    final int seq = ++_directSeq;
    final DateTime spokenAt = _directSpeechStartedAt ?? DateTime.now();
    _directSpeechStartedAt = null;
    _lgDuo(
        '[DIRECT-STT]',
        'completed seq=$seq item=$itemId len=${trimmed.length} '
            'voicedMs=${voicedMs ?? -1}');
    // 🌐 [TWO-LANG] 이 줄을 실제로 말한 언어. 채널의 `srcLang`은 여전히
    //   내 대화 언어다(상대가 내 대화 언어를 그 값으로 안다). 말한 언어는
    //   `spokenLang` 칸에 따로 싣는다.
    final String spokenLang = _spokenLangName(
        pcmResult?.spokenLanguageCode ?? injectedSpokenCode ?? '');
    // 상대 채널 업로드도 기다린다. 흘려보내면 종료 때 마지막 문장이
    // 내 History에만 남고 상대 History에는 안 간다.
    final String? channelId = await _uploadMyMessage(
      trimmed,
      _myNative(),
      mode: kDuoModeDirect,
      seq: seq,
      spokenAt: spokenAt,
      sttSource: _directSttSource,
      spokenLang: spokenLang,
    );
    // 원문 자리에 전사문을 넣는다. 타겟 문장과 소리는 히스토리에서 만든다.
    await _saveHistoryMessage(
      '',
      trimmed,
      'HOST',
      mode: kDuoModeDirect,
      seq: seq,
      spokenAt: spokenAt,
      speakerUid: _myUid,
      speakerRole: _myRole,
      // 💾 이 줄의 소리가 창고에 같은 이름으로 들어 있다.
      pcmKey: itemId,
      sttSource: _directSttSource,
      sourceLang: spokenLang,
      channelMsgId: channelId,
    );
    // 🧭 [DUO-CONTEXT] **수용된 말만** 다음 발화의 낱말 힌트가 된다.
    //   버려진 글자를 힌트로 주면 다음 전사가 그쪽으로 끌려간다.
    _directStt?.noteAccepted(trimmed);
    // 여기까지 오면 저장 판정은 전부 통과했다. 글자를 손대지 않았으므로
    // finalText는 GPT raw를 trim한 것과 같아야 한다 — 다르면 위 어딘가에서
    // 누가 문장을 고친 것이다.
    _lgDirectSttDecision(
        itemId: itemId,
        accepted: true,
        reason: channelId == null
            ? '${DuoDropReason.accepted}(channel_upload_failed)'
            : DuoDropReason.accepted,
        finalText: trimmed);
  }

  /// 통화를 끊는다. **순서가 전부다.**
  ///
  /// 예전에는 맨 먼저 `++_directGeneration`을 올리고 곧바로 STT를 dispose했다.
  /// 그러면 말하는 도중에 끈 발화는 전사문이 도착해도 세대가 어긋나 버려지고,
  /// 애초에 기다리지도 않아서 **마지막 문장이 통째로 사라졌다.**
  ///
  /// 지금 순서:
  ///   ① 마이크 PCM 추가 전송 차단 (구독 취소 + 녹음 정지)
  ///   ② 진행 중 발화가 있으면 마지막 버퍼를 확정하고 전사문을 최대 2초 대기
  ///   ③ 그 전사문의 History·채널 저장이 끝날 때까지 대기
  ///   ④ 그다음에야 세대 증가 + 세션 dispose
  /// 진행 중 발화가 없으면 ②③은 즉시 통과한다(말없이 끄면 안 느려진다).
  Future<void> _stopDirectCall(String reason) async {
    if (_directStopping) return; // 중복 종료 가드 (연속 두 번 탭)
    if (!_directCallActive &&
        _relayClient == null &&
        _webrtcCall == null &&
        _webrtcMicTap == null &&
        _directCapture == null) {
      return;
    }
    _directStopping = true;
    _directCaptureFirstFrameAt = null;

    // ① 추가 PCM부터 끊는다. 확정 직후 들어온 소리가 새 발화를 열면 안 된다.
    final captureSub = _directCaptureSub;
    _directCaptureSub = null;
    await captureSub?.cancel();

    final capture = _directCapture;
    _directCapture = null;
    await capture?.stop();

    // 🎙️ WebRTC 경로의 마이크 갈래도 여기서 끊는다. **트랙 자체는 아직
    //   살려 둔다** — 통화 종료는 아래 ④에서 PeerConnection을 접을 때다.
    //   전사로 가는 조각만 먼저 멈춰, 확정 뒤에 들어온 소리가 새 발화를
    //   열지 않게 한다(릴레이 경로의 구독 취소와 같은 뜻이다).
    final micTap = _webrtcMicTap;
    _webrtcMicTap = null;
    await micTap?.stop();

    // ②③ 마지막 발화 확정 → 전사문 대기 → 저장 완료까지.
    //     `_directCallActive`와 세대는 아직 그대로다. 이 창 안에서 도착한
    //     전사문은 정상 경로로 저장된다.
    _debugSttInject?.cancel();
    _debugSttInject = null;
    final stt = _directStt;
    _directStt = null;
    if (stt != null) {
      _directFlushing = true;
      try {
        final waited = await stt.flushPendingUtterance(reason: reason);
        if (waited) {
          await _awaitDirectSaves();
          // 상한을 넘겨 전사문이 끝내 안 왔으면 **그 문장은 어느 History에도
          // 없다.** 조용히 넘어가면 나중에 "왜 마지막 말이 없지"를 로그로
          // 못 찾는다. 여기서 분명히 남긴다.
          if (stt.hasPendingUtterance) {
            _lgDuo(
                '⚠️ [DIRECT-STT]',
                'last_utterance_lost reason=$reason — flush 상한 내 전사문 미도착. '
                    '이 발화는 내 History와 상대 채널 어디에도 저장되지 않았다.');
          }
        }
      } catch (e) {
        _lgDuo('[DIRECT]', 'flush_failed(${e.runtimeType}) — 종료는 계속한다');
      } finally {
        _directFlushing = false;
      }
    }

    // ④ 이제부터 도착하는 늦은 콜백은 전부 남의 세대다.
    ++_directGeneration;
    _directCallActive = false;
    await stt?.dispose();

    final relaySub = _relayInboundSub;
    _relayInboundSub = null;
    await relaySub?.cancel();

    final relay = _relayClient;
    _relayClient = null;
    await relay?.dispose();

    // 🔀 [DUO-TRANSPORT] WebRTC 통화도 같은 자리에서 접는다. 둘 중 하나만
    //   살아 있으므로 한쪽은 항상 null이다. dispose 안에서 오디오 세션
    //   (통화 모드·스피커폰)을 원래대로 돌려놓는다.
    final webrtc = _webrtcCall;
    _webrtcCall = null;
    await webrtc?.dispose();

    final player = _jitterPlayer;
    _jitterPlayer = null;
    await player?.stop();

    // 팬아웃·계측기는 통화 한 번짜리다. 다음 통화가 이전 통화의 셈을 물려받거나
    // 늦게 온 조각이 죽은 릴레이/세션을 두드리지 않도록 여기서 버린다.
    final fanout = _directFanout;
    _directFanout = null;
    final remoteMeter = _remotePcmMeter;
    _remotePcmMeter = null;

    // 🔉 세기 계측기도 통화 한 번짜리다. 다음 통화가 이전 세기를 물려받으면
    //   조용한 발화가 남의 세기로 통과한다.
    _utteranceRms?.reset();
    _utteranceRms = null;

    // 🩺 마이크 건강 요약. **두 AudioRecord가 실제로 공존했는지가 이 한 줄에서
    //   갈린다** — 조각은 왔는데 전부 0이었으면 경합이다.
    final micHealth = _micLiveMeter;
    _micLiveMeter = null;

    // 🔬 진단기도 통화 한 번짜리다. 버퍼를 놓고, 남긴 WAV 자리를 알려 준다.
    final abProbe = _sttAbProbe;
    _sttAbProbe = null;
    if (abProbe != null) {
      _lgDuoDev(
          '[DuoSTT-AB]',
          'probe_stopped savedWavFiles=${abProbe.savedFiles} '
              'pendingUtterances=${abProbe.pendingCount} '
              'wavDir=${_sttAbWavDir?.path ?? 'none'}');
      abProbe.dispose();
    }
    final callRecorder = _sttAbCallRecorder;
    _sttAbCallRecorder = null;
    if (callRecorder != null) unawaited(callRecorder.stop());

    // 🔇 [DUO-MUTE] 다음 통화는 음소거 아닌 상태로 시작한다. 이전 통화의
    //   음소거를 물려받으면 유저가 모르는 채로 말하게 된다.
    if (mounted && !_isExiting) {
      setState(() {
        _micActive = false;
        _directPcmFlowing = false;
        _sttActive = false;
        _relayConnected = false;
        _partnerRelayConnected = false;
        _directMuted = false;
      });
      _setDuoState('idle');
    } else {
      _micActive = false;
      _directPcmFlowing = false;
      _sttActive = false;
      _relayConnected = false;
      _partnerRelayConnected = false;
      _directMuted = false;
      _duoState = 'idle';
    }
    _lgDuo(
        '[DIRECT]',
        'call_stopped reason=$reason transport=$_effectiveDirectTransport '
            'relayRttMs=${relay?.lastRoundTripMs} '
            'playFirstLatencyMs=${player?.firstPlayLatencyMs} '
            'sentBytes=${relay?.sentBytes} recvBytes=${relay?.receivedBytes} '
            'playedBytes=${player?.writtenBytes} droppedBytes=${player?.droppedBytes} '
            // WebRTC 경로의 대응값. 바이트는 앱을 지나지 않으므로 셀 수 없고,
            // 대신 붙는 데 걸린 시간과 TURN 사용 여부가 진단의 근거가 된다.
            'rtcConnectMs=${webrtc?.connectMs} rtcTurn=${webrtc?.hasTurn}');
    // 오디오 내용은 남기지 않는다. 세는 값만 남겨 실기기 로그에서 두 갈래가
    // 각각 몇 조각씩 갔는지 대조할 수 있게 한다.
    if (fanout != null) _lgDuo('[DuoSTT]', 'call_summary ${fanout.summary()}');
    // 🩺 [DUO-MIC-HEALTH] 두 AudioRecord 공존 판정의 근거. 위 DUO-RTC-HEALTH
    //   줄과 **나란히 읽는다** — 어느 쪽 마이크가 죽었는지 그 둘이 가른다.
    if (micHealth != null) {
      _lgDuo('🩺 [DUO-MIC-HEALTH]', 'call_summary ${micHealth.summary()}');
    }
    if (remoteMeter != null) {
      _lgDuo(
          '[DuoAudio]',
          'call_summary direction=remote_playback '
              'bytes=${remoteMeter.bytes} seq=${remoteMeter.frames}');
    }
    _directStopping = false;
  }

  /// 진행 중인 History/채널 저장이 끝날 때까지 기다린다. 저장이 걸려도 통화
  /// 종료가 무한정 늦어지면 안 되므로 상한을 둔다.
  Future<void> _awaitDirectSaves() async {
    if (_directSaves.isEmpty) return;
    try {
      await Future.wait(List<Future<void>>.of(_directSaves))
          .timeout(kDuoDirectSaveTimeout);
    } catch (e) {
      _lgDuo(
          '⚠️ [DIRECT-STT]',
          'save_wait_timeout(${e.runtimeType}) — 마지막 문장의 History/채널 '
              '저장이 상한 안에 안 끝났다. 저장 자체는 계속 진행되지만 '
              '실패했을 수 있다.');
    }
  }

  /// 만능 통역의 전사 세션을 연다. **방 세션 내내 유지한다.**
  ///
  /// 턴마다 여닫는 것은 마이크와 오디오 게이트뿐이다. 소켓을 매 턴 새로 열면
  /// 연결 수립 비용이 턴마다 붙는다 — 세션 첫 요청이 유독 느린 이유가 그것이다.
  Future<bool> _ensureInterpreterStt() async {
    if (_isDirectMode || _openAiKey.isEmpty) return false;
    final existing = _interpStt;
    if (existing != null && existing.isConnected) return true;
    if (existing != null) {
      await existing.dispose();
      _interpStt = null;
    }
    final int generation = ++_interpGeneration;
    // 🔀 [INTERP-STT-KIND] **소켓 한 벌이 경계와 글자를 같이 맡는다.**
    //   09-06 이전으로 되돌린 갈래다. 마이크 경로(`DuoWebrtcMicTap` →
    //   `_feedInterpreterPcm`)와 게이트는 한 글자도 다르지 않고, PCM을 먹는
    //   쪽만 바뀐다. 전사문 뒤의 번역·TTS·History는 그대로 탄다.
    if (kDuoInterpUseSocketStt) {
      final socket = OpenAiStreamingTranscribeSession(
        apiKey: _openAiKey,
        vadSilenceDurationMs: kDuoVadSilenceDurationMs,
        // 비회원은 이 방으로 전사 토큰 자격을 받는다(게스트·홍보 초대자).
        duoRoomId: _duoSessionRef?.id,
        // 🌐 [INTERP-ORIGIN] **첫 발화부터 로비 언어를 박는다.** Deepgram
        //   갈래와 같은 규칙이다(`_startInterpreterCapture`의
        //   `originLanguageCode`).
        //
        //   예전에는 판정이 끝날 때까지 비워 두었다(자동 감지). 로비값이
        //   틀렸을 때 음차가 돌아와 불일치가 안 보인다는 이유였는데, 그
        //   대가로 **로비값이 맞는 흔한 경우에도** 첫 발화가 자동 감지로
        //   나갔고, 감지가 흔들리면 유저가 한 말이 다른 언어 문장으로 적혀
        //   기록에도 남고 상대에게도 건너갔다(2026-09-14 실기기).
        //
        //   🎙️ 판정은 **같은 소리를 언어 없이 한 번 더** 들어서 한다. 소켓
        //   갈래는 원래 원문 PCM을 앱에 안 남겼는데(서버가 잘라 간 덩이라),
        //   `DuoSocketPcmCapture`가 서버 경계에 맞춰 그 덩이를 만든다. 그래서
        //   Deepgram 갈래와 같은 규칙으로 판정이 돈다.
        languageCode: _mySttLangCode(),
        onLog: (tag, msg) => _lgDuo('[INTERP-STT]$tag', msg),
      );
      _lgDuo(
          '[INTERP-STT-KIND]',
          'kind=socket vadSilenceMs=$kDuoVadSilenceDurationMs '
              'declared=${_myNative()}');
      // 🌐 소켓 갈래는 언제나 `pinned`다. `probe=capture`는 같은 소리를 한 번
      //   더 들어 로비값을 따질 수 있다는 뜻이다(`DuoSocketPcmCapture`).
      _lgDuo(
          '[INTERP-ORIGIN]',
          'stt_open kind=socket mode=pinned probe=capture '
              'declared=${_myNative()} flag=${kDuoInterpOriginCheck ? 'on' : 'off'}');
      socket.shouldReconnect = () =>
          !_isExiting &&
          _isConversationActive &&
          generation == _interpGeneration;
      // 🎙️ [SOCKET-PCM] 이 갈래에도 발화 소리를 담는다. 경계는 여전히 서버가
      //   준다 — 여기서 판정하는 것은 하나도 없다.
      _interpSocketPcm = DuoSocketPcmCapture(
        idPrefix: 'duo_interp',
        onLog: _lgDuo,
      );
      socket.onSpeechStarted = () {
        if (generation != _interpGeneration) return;
        if (_isAiDuo &&
            !_aiDuoPlaybackLive &&
            (_interpStt?.audioGateOpen ?? false)) {
          _aiDuoInputSerial++;
          if (_aiDuoTtsPriming) {
            _aiDuoYieldedToSpeech = true;
            _interpTts?.stopAll(reason: 'ai_duo_wait_for_user');
            _lgDuo('[AI-DUO]', 'pending_playback_yielded_to_human');
          }
        }
        if (_interpStt?.audioGateOpen ?? false) {
          _noteDuoBillingActivity('duo_interp_speech_started');
        }
        _interpSpeechStartedAt = DateTime.now();
        _utteranceRms?.beginUtterance();
        // 🎧 서버의 speech_started는 왕복을 거쳐 **소리보다 늦게** 온다.
        //   고리에 담아 둔 앞 여유가 그 사이 첫 음절을 되살린다.
        _interpSocketPcm?.beginSpeech();
        if (_interpStt?.audioGateOpen ?? false) {
          _setInterpMicPhase(InterpMicPhase.speaking);
        }
      };
      // 🗣️ [INTERP-YIELD] 내 발화가 끝났다 = 미뤄 둔 상대 음성을 틀 때다.
      socket.onUtteranceCommitted = (itemId, voicedMs, voicedSource) {
        if (generation != _interpGeneration) return;
        _utteranceRms?.commitUtterance(itemId);
        // 🎙️ [SOCKET-PCM] **item_id가 정해지는 유일한 자리다.** 여기서 소리를
        //   확정해야 히스토리의 `pcm_key`·창고 열쇠와 같은 이름이 붙는다.
        final DuoCapturedUtterance? spoken =
            _interpSocketPcm?.commitSpeech(itemId);
        if (spoken != null) {
          if (_isAiDuo && itemId.isNotEmpty) {
            final actual =
                aiDuoStrongestSpeechDbfs(spoken.pcm, spoken.sampleRate);
            if (actual != null) {
              _aiDuoBufferedVoiceLevels[itemId] = actual;
              if (_aiDuoBufferedVoiceLevels.length > 12) {
                _aiDuoBufferedVoiceLevels
                    .remove(_aiDuoBufferedVoiceLevels.keys.first);
              }
            }
          }
          if (!_isAiDuo)
            _stashDuoPcm(DuoSttResult(
              utteranceId: spoken.utteranceId,
              // 글자는 아직 없다. 창고는 소리만 본다.
              text: '',
              utterance: spoken,
              languageCode: _mySttLangCode(),
              elapsedMs: 0,
              usedContext: false,
            ));
          // 🌐 [INTERP-ORIGIN] 판정이 아직이면 이 소리를 들고 있는다. 이제
          //   소켓 갈래에도 되들을 소리가 생겼다.
          if (!_isAiDuo &&
              kDuoInterpOriginCheck &&
              !OriginLanguageSession.instance.settled) {
            _interpOriginProbe = spoken;
            _interpOriginProbeUttId = spoken.utteranceId;
          }
        }
        if (_incomingQueue.isNotEmpty) {
          _lgDuo('[INTERP-YIELD]',
              'resume queued=${_incomingQueue.length} reason=utterance_committed');
          unawaited(_drainIncoming());
        }
      };
      socket.onSpeechStopped = () {
        if (generation != _interpGeneration) return;
        if (_interpMicPhase != InterpMicPhase.speaking) return;
        _setInterpMicPhase((_interpStt?.audioGateOpen ?? false)
            ? InterpMicPhase.listening
            : InterpMicPhase.gated);
      };
      // 🎧 **원문 PCM은 남기지 않는다.** 서버가 잘라 간 덩이라 앱에 없다.
      //   통역은 원문 복원 3단계를 타지 않으므로 이 갈래에서는 필요 없다.
      socket.onTranscriptCompleted = (itemId, text) {
        if (generation != _interpGeneration) return;
        unawaited(_onInterpreterTranscript(generation, itemId, text));
      };
      socket.onReconnecting = (attempt) {
        if (generation != _interpGeneration) return;
        _utteranceRms?.reset();
        if (mounted && !_interpSttReconnecting) {
          setState(() => _interpSttReconnecting = true);
        }
        if (_incomingQueue.isNotEmpty) unawaited(_drainIncoming());
      };
      socket.onConnected = () {
        if (generation != _interpGeneration) return;
        if (mounted && _interpSttReconnecting) {
          setState(() => _interpSttReconnecting = false);
        }
      };
      socket.onFatalError = (reason) {
        _lgDuo('⚠️ [INTERP-STT]', 'fatal=$reason — 재시도로는 안 풀린다');
        if (generation != _interpGeneration) return;
        unawaited(_stopInterpreterCapture('stt_fatal'));
        _interpAutoStartAttempted = false;
        if (mounted) {
          setState(() {
            _interpStartFailed = true;
            _interpSttReconnecting = false;
          });
        }
        _setInterpMicPhase(InterpMicPhase.preparing);
      };
      final socketOk = await socket.connect();
      if (generation != _interpGeneration || _isExiting) {
        await socket.dispose();
        return false;
      }
      if (!socketOk) {
        await socket.dispose();
        _lgDuo('⚠️ [INTERP-STT]', 'connect_failed kind=socket');
        return false;
      }
      _interpStt = _InterpSttHandle.socket(socket);
      return true;
    }

    // 📡 [DUO-ENDPOINT] 직접 대화와 **같은 파이프라인**이다. 두 모드가 같은
    //   마이크 PCM을 쓰고 같은 문제를 푼다 — 경계는 Deepgram이, 글자는
    //   gpt-transcribe가 맡는다. 갈리는 것은 이 뒤(번역·TTS·양보)뿐이다.
    final session = DuoSttPipeline(
      openAiKey: _openAiKey,
      deepgramKey: _deepgramKey,
      idPrefix: 'duo_interp',
      mode: 'interpreter',
      // 🌐 [INTERP-ORIGIN] **첫 발화부터 로비 언어를 박는다.**
      //
      //   예전에는 판정이 끝날 때까지 언어를 비워 두었다(자동 감지). 로비값이
      //   틀렸을 때 음차된 글자가 돌아와 불일치가 안 보인다는 이유였는데,
      //   그 대가가 너무 컸다 — **로비값이 맞는 흔한 경우에도** 첫 발화가
      //   자동 감지로 나갔고, 감지가 흔들리면 유저가 한 말이 **다른 언어
      //   문장으로 적혀** 기록에도 남고 상대에게도 그대로 건너갔다
      //   (2026-09-14 실기기, 호스트 첫 문장만 타겟 언어로 기록).
      //
      //   판정하려고 들어보는 일과 그 결과를 기록으로 삼는 일은 별개다.
      //   이제 **기록·전달은 로비 언어로 박은 전사**가 맡고, 로비값 검증은
      //   같은 소리를 자동 감지로 한 번 더 들어서 따로 한다
      //   (`_settleInterpreterOrigin`). 그쪽은 통화 한 통에 한 번뿐이고
      //   상대에게 가는 길 밖에 있어 지연에 얹히지 않는다.
      //
      //   🎧 소켓도 첫 발화부터 실제 언어로 열린다. 자동 감지(`multi`)로
      //   열던 동안에는 단어 확정이 흔들려 UtteranceEnd 경계까지 함께
      //   불안정했다.
      //
      //   ⚠️ 직접 대화(`_startDirectStt`)도 같은 규칙이다 — 두 모드가 이제
      //   한 가지로 움직인다.
      originLanguageCode: () => _mySttLangCode(),
      onLog: (tag, msg) => _lgDuo('[INTERP-STT]$tag', msg),
    )..roleLabel = _myRole;
    _lgDuo('[INTERP-STT-KIND]', 'kind=deepgram declared=${_myNative()}');
    // 🔎 [계측] 직접 대화(:2575)에는 있고 통역에만 없던 자리. 실패가 조용히
    //   사라져 이유를 볼 수 없었다.
    session.onFailed = (utteranceId, reason) {
      if (generation != _interpGeneration) return;
      _lgDuo('[INTERP-STT]', 'transcribe_failed utt=$utteranceId $reason');
    };
    // 🌐 [INTERP-ORIGIN] 소켓을 어떤 언어 상태로 열었는지 한 줄로 남긴다.
    //   `mode=pinned`이면 이번 세션에서 언어 판정은 더 돌지 않는다.
    _lgDuo(
        '[INTERP-ORIGIN]',
        'stt_open '
            'mode=${(!kDuoInterpOriginCheck || OriginLanguageSession.instance.settled) ? 'pinned' : 'auto'} '
            'declared=${_myNative()} flag=${kDuoInterpOriginCheck ? 'on' : 'off'}');
    // 발화 시작/종료는 **화면과 History 순서용**이다. 파이프라인은 여전히
    // 전사문이 도착할 때만 열린다(한 발화가 두 번 처리되지 않는다).
    session.onSpeechStarted = (utteranceId) {
      if (generation != _interpGeneration) return;
      if (_interpStt?.audioGateOpen ?? false) {
        _noteDuoBillingActivity('duo_interp_speech_started');
      }
      _interpSpeechStartedAt = DateTime.now();
      // 🔉 여기서부터 세기를 쌓는다. 직통화(:1931)와 같은 자리, 같은 뜻이다.
      _utteranceRms?.beginUtterance();
      if (_interpStt?.audioGateOpen ?? false) {
        _setInterpMicPhase(InterpMicPhase.speaking);
      }
    };
    // 🔬 소리가 닫히는 유일한 자리. 여기서 소리와 전사문을 잇는다.
    session.onUtteranceClosed = (itemId, utterance, voicedMs) {
      if (generation != _interpGeneration) return;
      _utteranceRms?.commitUtterance(itemId);
      _sttAbProbe?.observe(utterance, voicedMs: voicedMs);
      // 🗣️ [INTERP-YIELD] **내 발화가 끝났다 = 미뤄 둔 상대 음성을 틀 때다.**
      //   이 자리가 깨우는 훅이다. 별도 타이머로 큐를 들여다보지 않는 이유가
      //   이것이다 — 말이 끝나는 순간을 이미 서버가 알려 준다.
      //   (`isUserSpeaking`은 이 콜백 시점에 이미 거짓이다)
      if (_incomingQueue.isNotEmpty) {
        _lgDuo('[INTERP-YIELD]',
            'resume queued=${_incomingQueue.length} reason=utterance_committed');
        unawaited(_drainIncoming());
      }
    };
    // 🕰️ [STALE-SPEECH] 발화가 열린 채 단어가 안 잡혀 굳었다. **소리는 계속
    //   담기지만 "말하는 중"은 내려갔다.** 미뤄 둔 상대 목소리를 여기서 푼다.
    //
    //   2026-09-07 실기기: 마이크가 무음인데 발화가 열린 채 굳어
    //   (`started=3 ended=2`) INTERP-YIELD가 상대의 세 마디를 끝까지 안 틀었다.
    //   UtteranceEnd는 마지막 **단어** 뒤를 재므로 단어가 없으면 영영 안 온다.
    session.onSpeechStale = () {
      if (generation != _interpGeneration) return;
      if (_interpMicPhase == InterpMicPhase.speaking) {
        _setInterpMicPhase((_interpStt?.audioGateOpen ?? false)
            ? InterpMicPhase.listening
            : InterpMicPhase.gated);
      }
      if (_incomingQueue.isNotEmpty) {
        _lgDuo('[INTERP-YIELD]',
            'resume queued=${_incomingQueue.length} reason=speech_stale');
        unawaited(_drainIncoming());
      }
    };
    session.onSpeechStopped = () {
      if (generation != _interpGeneration) return;
      if (_interpMicPhase != InterpMicPhase.speaking) return;
      _setInterpMicPhase((_interpStt?.audioGateOpen ?? false)
          ? InterpMicPhase.listening
          : InterpMicPhase.gated);
    };
    session.onTranscript = (result) {
      if (generation != _interpGeneration) return;
      // 💾 [ORIGIN-PCM] 직접 대화와 같은 자리, 같은 규칙이다.
      _stashDuoPcm(result);
      // 🌐 [INTERP-ORIGIN] 판정이 아직이면 **이 소리를 들고 있는다.** 로비
      //   언어로 박아 전사한 글자로는 로비값이 틀렸는지 알 수 없어서
      //   (틀렸으면 음차로 돌아온다), 같은 소리를 자동 감지로 한 번 더
      //   들어야 한다. 창고를 다시 읽지 않고 방금 그 바이트를 그대로 쓴다 —
      //   파일 쓰기는 `unawaited`라 아직 안 끝났을 수 있다.
      if (kDuoInterpOriginCheck && !OriginLanguageSession.instance.settled) {
        _interpOriginProbe = result.utterance;
        _interpOriginProbeUttId = result.utteranceId;
      }
      unawaited(_onInterpreterTranscript(
          generation, result.utteranceId, result.text));
    };
    session.shouldReconnect = () =>
        !_isExiting && _isConversationActive && generation == _interpGeneration;
    // 🔁 [RECONNECT] 소켓이 끊겼다 붙는 동안 화면에 그 사실을 적는다.
    //   마이크는 **닫지 않는다** — 끊긴 동안 한 말은 서버에 안 닿지만, 붙는
    //   순간 다음 말을 바로 받아야 한다. 닫으면 스스로 안 돌아온다.
    session.onReconnecting = (attempt) {
      if (generation != _interpGeneration) return;
      _utteranceRms?.reset();
      if (mounted && !_interpSttReconnecting) {
        setState(() => _interpSttReconnecting = true);
      }
      // 소켓이 끊기면 `isUserSpeaking`이 참으로 굳을 수 있다. 그 상태로 두면
      // 미뤄 둔 상대 음성이 영영 안 나온다 — 여기서 한 번 깨워 둔다.
      if (_incomingQueue.isNotEmpty) unawaited(_drainIncoming());
    };
    session.onConnected = () {
      if (generation != _interpGeneration) return;
      if (mounted && _interpSttReconnecting) {
        setState(() => _interpSttReconnecting = false);
      }
    };
    session.onFatalError = (reason) {
      // 🚫 여기는 이제 **재시도로 안 풀리는 실패**에서만 온다 — 열쇠가
      //   틀렸거나(401) 권한이 없거나(403) 열쇠가 비었을 때다.
      //   통화 중 끊김은 위 `onReconnecting`이 받고, 재연결은 통화가 살아
      //   있는 동안 계속 돈다. 방을 나가면 `shouldReconnect`가 닫히고
      //   루프는 조용히 멈춘다 — 그때도 여기는 안 온다.
      _lgDuo('⚠️ [INTERP-STT]', 'fatal=$reason — 재시도로는 안 풀린다');
      if (generation != _interpGeneration) return;
      unawaited(_stopInterpreterCapture('stt_fatal'));
      _interpAutoStartAttempted = false;
      if (mounted) {
        setState(() {
          _interpStartFailed = true;
          // "다시 잇는 중"을 지운다. 더 잇지 않는다.
          _interpSttReconnecting = false;
        });
      }
      _setInterpMicPhase(InterpMicPhase.preparing);
    };
    final ok = await session.connect();
    if (generation != _interpGeneration || _isExiting) {
      await session.dispose();
      return false;
    }
    if (!ok) {
      await session.dispose();
      _lgDuo('⚠️ [INTERP-STT]', 'connect_failed');
      return false;
    }
    _interpStt = _InterpSttHandle.pipeline(session);
    return true;
  }

  // ==========================================================================
  // 📮 [INTERP-PENDING] 못 보낸 발화를 채널이 열릴 때 다시 민다
  // ==========================================================================

  /// 못 보낸 payload를 큐에 넣는다. **WebRTC 통화에서만 쓴다.**
  void _queueInterpPendingSend(Map<String, dynamic> payload) {
    if (!_useInterpWebrtc) return;
    final DuoInterpPendingSend item = DuoInterpPendingSend(
      payload: payload,
      queuedAt: DateTime.now(),
      generation: _interpGeneration,
    );
    final DuoInterpPendingSend? evicted = _interpPending.add(item);
    if (evicted != null) {
      _lgDuo(
          '[INTERP-DATA]',
          'pending_drop reason=overflow msgId=${evicted.msgId} '
              'ageMs=${evicted.ageMs(item.queuedAt)}');
    }
    _lgDuo('[INTERP-DATA]',
        'pending_added msgId=${item.msgId} queued=${_interpPending.length}');
  }

  /// 채널이 **실제로 열렸을 때** 큐를 민다.
  ///
  /// 🎯 기준은 peer connected가 아니라 **DataChannel OPEN**이다. 둘은 시점이
  ///   다르고, 그 사이가 바로 이 큐가 막으려는 창이다.
  void _flushInterpPendingSends(String reason) {
    if (!_useInterpWebrtc) return;
    if (_interpPending.isEmpty) return;
    final DuoWebrtcCall? call = _interpCall;
    if (call == null || !call.isDataChannelOpen) {
      _lgDuo('[INTERP-DATA]',
          'pending_flush_blocked reason=channel_closed queued=${_interpPending.length}');
      return;
    }
    _lgDuo('[INTERP-DATA]',
        'pending_flush_start reason=$reason queued=${_interpPending.length}');
    final DateTime now = DateTime.now();
    final DuoInterpPendingFlushResult result = _interpPending.flush(
      now: now,
      generation: _interpGeneration,
      send: call.sendData,
    );
    for (final DuoInterpPendingDropped d in result.dropped) {
      _lgDuo(
          '[INTERP-DATA]',
          'pending_drop reason=${d.reason.name} msgId=${d.item.msgId} '
              'ageMs=${d.item.ageMs(now)}');
    }
    for (final String id in result.sent) {
      _lgDuo('[INTERP-DATA]', 'pending_sent msgId=$id');
    }
    if (result.blocked) {
      _lgDuo('[INTERP-DATA]',
          'pending_flush_blocked reason=send_failed remaining=${result.remaining}');
    }
  }

  /// 큐를 비운다. 지난 통화의 말이 다음 통화로 넘어가면 안 된다.
  void _clearInterpPendingSends(String reason) {
    if (_interpPending.isEmpty) return;
    final int gone = _interpPending.clear().length;
    _lgDuo('[INTERP-DATA]', 'pending_cleared reason=$reason dropped=$gone');
  }

  /// 🔁 [INTERP-RETRY] 다음 재시도를 예약한다. **WebRTC 통화에서만 돈다.**
  ///
  /// [generation]은 예약 당시의 세대다. 시계가 울릴 때 이 값이 달라져 있으면
  /// 그 사이 방이 바뀐 것이므로 조용히 버린다.
  void _scheduleInterpRetry(int generation) {
    // 🔒 [INTERP-TRANSPORT] firestore로 박힌 통화는 이 실패 갈래 자체를 안
    //   타지만, 통로가 바뀌면 여기가 조용히 살아나므로 한 번 더 막는다.
    if (!_useInterpWebrtc) {
      _lgDuo('[INTERP-RETRY]', 'skipped reason=firestore_transport');
      return;
    }
    _cancelInterpRetry('reschedule');
    final Duration? delay = _interpRetry.takeNextDelay();
    if (delay == null) {
      _lgDuo('[INTERP-RETRY]',
          'exhausted attempts=${_interpRetry.attempts} — 수동 재시도만 남았다');
      if (mounted) setState(() {});
      return;
    }
    final int attempt = _interpRetry.attempts;
    _lgDuo(
        '[INTERP-RETRY]',
        'scheduled attempt=$attempt/${kDuoInterpRetryDelays.length} '
            'inMs=${delay.inMilliseconds} gen=$generation');
    _interpRetryTimer = Timer(delay, () {
      _interpRetryTimer = null;
      // 아래 넷 중 하나라도 걸리면 **아무것도 하지 않는다.** 늦게 울린 시계가
      // 나간 방이나 이미 도는 통역을 건드리면 안 된다.
      if (!mounted || _isExiting) {
        _lgDuo('[INTERP-RETRY]', 'dropped reason=disposed_or_exiting');
        return;
      }
      if (generation != _interpGeneration) {
        _lgDuo('[INTERP-RETRY]', 'dropped reason=stale_generation');
        return;
      }
      if (!_hasConversationPartner) {
        _lgDuo('[INTERP-RETRY]', 'dropped reason=partner_offline');
        return;
      }
      if (_interpCaptureLive || _interpStarting) {
        _lgDuo('[INTERP-RETRY]', 'dropped reason=already_live');
        return;
      }
      _lgDuo('[INTERP-RETRY]', 'firing attempt=$attempt');
      unawaited(_startInterpreterCapture('retry_$attempt'));
    });
    if (mounted) setState(() {});
  }

  /// 예약을 접는다. 붙었을 때·방을 나갈 때·상대가 나갔을 때 부른다.
  void _cancelInterpRetry(String reason) {
    final Timer? timer = _interpRetryTimer;
    if (timer == null) return;
    timer.cancel();
    _interpRetryTimer = null;
    _lgDuo('[INTERP-RETRY]', 'cancelled reason=$reason');
  }

  /// 붙었다. 예약을 접고 다음 실패를 위해 횟수를 되돌린다.
  void _noteInterpStartSucceeded() {
    _cancelInterpRetry('started');
    _interpRetry.reset();
  }

  /// 🔁 [INTERP-RETRY] 화면의 "다시 시도". 자동 3회가 끝난 뒤에만 보인다.
  ///
  /// 자동 경로와 **같은 문을 쓴다** — 횟수를 되돌리고 다시 처음부터 센다.
  /// 통로는 손대지 않는다(WebRTC로 박힌 통화에서만 이 버튼이 뜬다).
  void _retryInterpreterNow() {
    if (!_interpShowManualRetry) return;
    _cancelInterpRetry('manual');
    _interpRetry.reset();
    _lgDuo('[INTERP-RETRY]', 'manual role=$_myRole gen=$_interpGeneration');
    if (mounted) setState(() => _interpStartFailed = false);
    unawaited(_startInterpreterCapture('manual_retry'));
  }

  /// 🔵 [INTERP-LIVE] 상대가 방에 있으면 마이크를 자동으로 연다.
  ///
  /// 직접 대화의 [_maybeAutoStartDirectCall]과 같은 정책이다 — 혼자 있는
  /// 동안에는 열지 않고(들을 사람이 없는데 STT로 PCM을 보낼 이유가 없다),
  /// 자동 시도는 상대 한 명당 한 번으로 묶는다(실패 후 권한 창이 반복해서
  /// 뜨는 것을 막는다). 상대가 나가면 기록을 풀어 다음 상대에 다시 시도한다.
  void _maybeAutoStartInterpreter(String reason) {
    if (_isDirectMode) return;
    if (!_hasConversationPartner) return;
    if (!mounted || _isExiting) return;
    if (_interpCaptureLive || _interpStarting) return;
    if (_interpAutoStartAttempted) return;
    _interpAutoStartAttempted = true;
    // 🌐 [INTERP-ORIGIN] 이 방의 판정을 새로 시작한다. **반드시 소켓을 열기
    //   전이어야 한다** — `_ensureInterpreterStt`가 `settled`를 보고 언어를
    //   박을지 자동 감지로 둘지 정하기 때문이다. 여기서 안 비우면 직전
    //   서클톡 세션의 판정이 남아 이 방의 첫 발화를 그냥 지나친다.
    //
    //   꺼져 있으면 건드리지 않는다 — 서클톡이 쓰는 싱글턴이라, 안 쓰는
    //   기능이 남의 상태를 비우고 다니면 안 된다.
    if (kDuoInterpOriginCheck) OriginLanguageSession.instance.begin();
    if (kDuoInterpOriginCheck && _pinnedChat != null && !_roomOther) {
      OriginLanguageSession.instance.override(_myNative());
    }
    _lgDuo('[INTERP-LIVE]', 'auto_start reason=$reason role=$_myRole');
    unawaited(_startInterpreterCapture(reason));
  }

  Future<void> _askOriginalVoiceConsent() async {
    final roomId = _duoSessionRef?.id;
    if (!mounted ||
        _isExiting ||
        roomId == null ||
        FirebaseAuth.instance.currentUser?.isAnonymous != false ||
        _partnerIsMember != true ||
        !duoOriginalVoiceSupported ||
        !(const bool.fromEnvironment('DUO_ORIGINAL_VOICE') ||
            FirebaseRemoteConfig.instance.getBool('DuoOriginalVoice'))) {
      return;
    }
    final noticeLocale = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final displayed = appUiCodeOf(dialogContext) == 'ko' ? 'ko' : 'en';
        return AlertDialog(
          title: Text(extraUi('saveRealVoices')),
          content: SingleChildScrollView(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (appUiLanguageCode() != displayed) ...[
                Text(DuoOriginalVoiceHelp.forSystemLocale()
                    .answer
                    .split('\n\n')
                    .first),
                const SizedBox(height: 12),
                Text(extraUi('originalNotice'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
              Text(duoOriginalVoiceConsentNotice(displayed)),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(extraUi('noVoiceSaveCall')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, displayed),
              child: Text(extraUi('agreeCall')),
            ),
          ],
        );
      },
    );
    if (noticeLocale == null || !mounted || _isExiting) return;
    final upload = DuoOriginalVoiceUpload(roomId);
    _originalVoiceUpload = upload;
    const timeout = Duration(seconds: 5);
    try {
      await _ensureHistoryRef().timeout(timeout);
      final history = _myHistoryRef;
      if (history == null || _isExiting) return;
      await history.update({kDuoRoomIdField: roomId}).timeout(timeout);
      if (_isExiting) return;
      await upload.allow(history.id, noticeLocale: noticeLocale);
    } catch (error) {
      upload.close(discard: true);
      _lgDuo('[DUO-ORIGINAL-VOICE]', 'consent_failed=${error.runtimeType}');
    }
  }

  /// 🔵 [INTERP-LIVE] 마이크를 **한 번** 연다. 세션이 끝날 때까지 유지한다.
  ///
  /// 예전에는 탭 한 번이 한 턴이었고 턴마다 recorder를 stop/start 했다.
  /// 지금은 여기서 연 캡처가 방을 나갈 때까지 살아 있고, 턴 경계는 서버 VAD와
  /// 오디오 게이트가 전담한다. **화면의 마이크 등이 밝아지는 순간은 이 함수가
  /// 게이트를 여는 마지막 줄이다** — 그래야 "밝다 = 지금 말하면 들어간다"가
  /// 거짓이 되지 않는다.
  Future<void> _startInterpreterCapture(String reason) async {
    if (_isDirectMode || _isExiting || !mounted) return;
    if (_interpCaptureLive || _interpStarting) return;
    if (_openAiKey.isEmpty) {
      // 키는 Remote Config가 늦게 물어다 준다. 이건 실패가 아니라 "아직"이므로
      // 자동 시도 기록을 도로 풀어 `_fetchKeys`가 다시 부를 수 있게 둔다.
      _lgDuo('[INTERP-LIVE]', 'start_deferred reason=no_api_key');
      _interpAutoStartAttempted = false;
      return;
    }
    final aiMicGranted =
        !_isAiDuo || (await Permission.microphone.request()).isGranted;
    if (!mounted || _isExiting) return;
    if (!aiMicGranted || !await _audioRecorder.hasPermission()) {
      _lgDuo('⚠️ [INTERP-LIVE]', 'start_blocked reason=no_mic_permission');
      if (mounted) setState(() => _interpStartFailed = true);
      _setInterpMicPhase(InterpMicPhase.ended);
      return;
    }

    // 🔀 [INTERP-TRANSPORT] 리스너가 이미 박았으면 그 값을 그대로 쓴다.
    //   여기서 다시 정하면 캡처와 가드가 어긋날 수 있다.
    _pinInterpTransport('interp_capture');

    _interpStarting = true;
    // 🔉 세기 계측기는 **진단 여부와 무관하게** 만든다. 게이트가 이 값을 본다.
    //   직통화와 같은 물건이고, 두 모드는 동시에 돌지 않는다.
    _utteranceRms = DuoUtteranceRmsMeter();
    if (mounted) setState(() => _interpStartFailed = false);
    _setInterpMicPhase(InterpMicPhase.preparing);
    if (_billingStarted)
      _noteDuoBillingActivity('duo_mic_start');
    try {
      if (!_isAiDuo) {
        await (_originalVoiceConsent ??= _askOriginalVoiceConsent());
      }
      if (!mounted || _isExiting) return;
      final bool sttReady = await _ensureInterpreterStt();
      if (!sttReady) {
        _lgDuo('⚠️ [INTERP-LIVE]', 'start_failed reason=no_stt_session');
        if (mounted) setState(() => _interpStartFailed = true);
        _setInterpMicPhase(InterpMicPhase.preparing);
        return;
      }
      // ⚠️ 세대값은 `_ensureInterpreterStt` **뒤에** 읽는다. 그 안에서 소켓을
      //   새로 만들면 세대가 올라가므로, 먼저 읽으면 방금 만든 세션을 남의
      //   세대로 오인해 캡처를 곧바로 버린다.
      final int generation = _interpGeneration;

      // 📡 [INTERP-WEBRTC] 새 경로는 여기서 갈린다. 마이크를 여는 주체가
      //   `record`에서 WebRTC로 바뀌고, 그 뒤 처리는 그대로다.
      if (_useInterpWebrtc) {
        final bool ok = await _startInterpreterWebrtc(generation, reason);
        if (!ok) {
          // 🚫 조용히 옛 경로로 돌아가지 않는다. 돌아가면 실기기 로그에서
          //   어느 마이크로 만든 글자인지 못 가린다.
          _lgDuo('❌ [INTERP-WEBRTC]', 'start_failed — 통역을 시작하지 못했다');
          if (mounted) setState(() => _interpStartFailed = true);
          _setInterpMicPhase(InterpMicPhase.preparing);
          // 🔁 한 번 못 붙었다고 끝내지 않는다. 2·5·10초 뒤에 다시 붙어 본다.
          _scheduleInterpRetry(generation);
        }
        return;
      }

      final capture = await PreparedAudioCapture.start(
        recorder: _audioRecorder,
        // 🔇 [ECHO] always-on이라 상대 말이 재생되는 동안에도 마이크는 열려
        //   있다(게이트만 닫는다). 스피커폰으로 나간 앱 목소리가 마이크로
        //   돌아오는 것을 AEC가 지운다 — "방금 내가 재생한 신호"라는 정답을
        //   알고 빼므로 글자를 덜 해친다.
        echoCancel: true,
        // 🎧 [STT-QUALITY] 잡음 억제는 끈다 — 무엇이 잡음인지 추측해서 깎기
        //   때문에 마찰음과 문장 끝을 같이 먹는다(직접 대화와 같은 이유).
        noiseSuppress: false,
        onRecordingStarted: (at) => _lgDuo(
            '[INTERP-MIC]', 'recording_started at=${at.toIso8601String()}'),
        onFirstFrame: (at, byteCount) => _lgDuo('[INTERP-MIC]',
            'first_frame_bytes=$byteCount at=${at.toIso8601String()}'),
      );
      if (generation != _interpGeneration || _isExiting || !mounted) {
        await capture.stop();
        return;
      }
      _interpCapture = capture;
      _interpCaptureSub = capture.stream.listen(
        (bytes) => _feedInterpreterPcm(bytes, generation),
        onError: (Object e) =>
            _lgDuo('[INTERP-STT]', 'capture_error=${e.runtimeType}'),
      );
      // 마지막 줄에서 연다. 이 줄이 곧 화면이 밝아지는 순간이다.
      _openInterpGate('capture_started');
      _noteInterpStartSucceeded();
      if (_isAiDuo && !_billingStarted) {
        final billing = BillingTicker.instance;
        billing.setSessionIdentifiers();
        billing.setRate(billingRateFor(VoiceTierSession.active));
        billing.logMode('duo');
        billing.start();
        billing.resume();
        resetBillingIdle();
        _billingStarted = true;
        _aiDuoReadyForSpeech = true;
        _lgDuo('[AI-DUO]', 'waiting_for_human_first_turn');
      }
      _lgDuo(
          '[INTERP-LIVE]',
          'capture_started reason=$reason gen=$generation role=$_myRole '
              'ready=$_interpReady');
    } catch (e) {
      _lgDuo('⚠️ [INTERP-LIVE]', 'mic_start_failed=${e.runtimeType}');
      await _stopInterpreterCapture('mic_start_failed');
      if (mounted) setState(() => _interpStartFailed = true);
      _setInterpMicPhase(InterpMicPhase.preparing);
    } finally {
      _interpStarting = false;
    }
  }

  /// 📡 [INTERP-WEBRTC] 통역을 WebRTC 골격 위에서 연다.
  ///
  /// 직접 대화와 **같은 [DuoWebrtcCall]**을 쓴다. 다른 점은 둘뿐이다:
  ///   · `sendAudio: false` — 원어를 상대 스피커로 흘리지 않는다
  ///   · `withDataChannel: true` — 대신 글자를 보낸다
  ///
  /// 마이크 PCM은 [DuoWebrtcMicTap]이 24kHz로 맞춰 준다. 직접 대화가 쓰는
  /// 바로 그 탭이고, 여기서 새로 만들지 않는다.
  Future<bool> _startInterpreterWebrtc(int generation, String reason) async {
    final roomId = _duoSessionRef?.id;
    if (roomId == null || roomId.isEmpty) {
      _lgDuo('❌ [INTERP-WEBRTC]', 'no_room — 방 문서가 없다');
      return false;
    }

    final call = DuoWebrtcCall(
      roomId: roomId,
      uid: _myUid,
      role: _myRole,
      sessionId: '$roomId#interp$generation',
      isOfferer: _amIHost,
      onLog: _lgDuo,
      // 🎙️ 원어는 안 보낸다. 상대가 들을 것은 번역된 목소리뿐이다.
      sendAudio: false,
      withDataChannel: true,
      onDataChannelState: (open) {
        if (generation != _interpGeneration) return;
        _interpDataOpen = open;
        _maybeBillConnected();
        // 📮 [INTERP-PENDING] **여기가 flush의 유일한 기준이다.** peer가 붙은
        //   시점(`connect()` 반환)이 아니라 채널이 실제로 열린 이 순간이다.
        if (open) _flushInterpPendingSends('channel_open');
      },
      onData: (payload) {
        if (generation != _interpGeneration || _isExiting || !mounted) return;
        _onInterpreterData(payload);
      },
      onPartnerPresence: (present) {
        if (generation != _interpGeneration) return;
        // 문자열을 조립하지 않는다 — 로그를 grep으로 찾는 사람이 소스에서
        // 같은 낱말을 볼 수 있어야 한다.
        _lgDuo(
            '[INTERP-WEBRTC]',
            present
                ? 'connection_ready role=$_myRole'
                : 'connection_lost role=$_myRole');
      },
      onFatal: (r) {
        if (generation != _interpGeneration) return;
        _lgDuo('❌ [INTERP-WEBRTC]', 'fatal=$r');
      },
    );
    _interpCall = call;
    _lgDuo('[INTERP-WEBRTC]',
        'connection_started room=$roomId role=$_myRole offerer=$_amIHost');

    final ok = await call.connect();
    if (generation != _interpGeneration || _isExiting || !mounted) {
      await call.dispose();
      return false;
    }
    if (!ok) return false;

    await _routeInterpreterAudioOut();

    final trackId = call.localAudioTrackId;
    if (trackId == null || trackId.isEmpty) {
      _lgDuo('❌ [INTERP-WEBRTC]', 'no_track — 마이크 트랙이 없다');
      return false;
    }

    final tap = DuoWebrtcMicTap(onLog: _lgDuo);
    _interpMicTap = tap;
    // 🔇 하드웨어 NS는 끈다 — 기존 `noiseSuppress: false` 정책과 같은 자리다.
    //   통화 쪽 잡음 억제는 소프트웨어 APM이 이 탭 뒤에서 계속 한다.
    await tap.disableHardwareNoiseSuppressor();
    if (generation != _interpGeneration) {
      await tap.stop();
      return false;
    }

    final started = await tap.start(
      trackId: trackId,
      onPcm: (bytes) => _feedInterpreterPcm(bytes, generation),
    );
    if (generation != _interpGeneration) {
      await tap.stop();
      return false;
    }
    if (!started) {
      _lgDuo('❌ [INTERP-WEBRTC]', 'mic_tap_failed — 전사할 소리가 없다');
      _interpMicTap = null;
      return false;
    }

    _lgDuo(
        '[INTERP-WEBRTC]',
        'local_pcm source=$kDuoSttPcmSourceWebrtcMic rate=$kDuoMicTapSampleRate '
            'aec=requested ns=requested agc=requested '
            '(※ 실제 적용 여부는 플랫폼이 정하며 보고하지 않는다)');
    // 마지막 줄에서 연다 — 직접 경로와 같은 순서다.
    _openInterpGate('capture_started');
    // 🔁 붙었다. 예약된 재시도가 뒤늦게 울려 두 번째 시작을 얹지 않게 접는다.
    _noteInterpStartSucceeded();
    _lgDuo(
        '[INTERP-LIVE]',
        'capture_started reason=$reason gen=$generation role=$_myRole '
            'ready=$_interpReady transport=webrtc');
    if (mounted) setState(() => _micActive = true);
    _maybeBillConnected();
    return true;
  }

  /// 🔊 [INTERP-WEBRTC] 번역 음성이 나갈 곳을 정한다. **통역 경로 전용이다.**
  ///
  /// 왜 필요한가 — WebRTC가 마이크를 열면서 안드로이드 오디오 모드가 통화용으로
  /// 바뀌고, 통화 모드의 기본 출구는 **수화부**다. 직접 대화는 네이티브
  /// 재생기가 스피커폰을 켜 주지만(`MainActivity.kt`), 통역의 번역 음성은
  /// `flutter_sound`로 나가 그 경로를 안 탄다. 그냥 두면 번역이 수화부로 새어
  /// "소리가 안 난다"로 보인다.
  ///
  /// 🎧 **이어폰·블루투스를 밀어내지 않는다.** 붙어 있으면 시스템이 고른 곳을
  ///   그대로 둔다 — 헤드셋을 낀 사람의 소리를 스피커로 끌어내면 그게 더 나쁘다.
  ///   맨폰일 때만 스피커폰을 켠다.
  ///
  /// 🚫 직접 대화의 라우팅은 건드리지 않는다. 이 함수는 새 경로에서만 불린다.
  Future<void> _routeInterpreterAudioOut() async {
    String route = 'unknown';
    bool speakerOn = false;
    try {
      // 'wired-headset' / 'bluetooth' / 'speaker' / 'earpiece' 중 **쓸 수 있는**
      // 것들이 온다. 앞 둘은 꽂혀 있을 때만 나타난다.
      final outs = await Helper.enumerateDevices('audiooutput');
      final ids = outs.map((d) => d.deviceId).toSet();
      if (ids.contains('wired-headset')) {
        route = 'wired-headset';
      } else if (ids.contains('bluetooth')) {
        route = 'bluetooth';
      } else {
        await Helper.setSpeakerphoneOn(true);
        _interpForcedSpeaker = true;
        route = 'speaker';
        speakerOn = true;
      }
    } catch (e) {
      // 못 정해도 통화는 진행한다. 소리가 작으면 실기기에서 이 줄이 단서다.
      _lgDuo('⚠️ [INTERP-WEBRTC]', 'audio_route_failed(${e.runtimeType})');
    }
    _lgDuo('[INTERP-WEBRTC]', 'audio_route=$route speakerphone=$speakerOn');
  }

  /// 🔊 내가 켠 것만 되돌린다. 안 켰으면 아무것도 안 한다 — 남의 라우팅을
  /// 이 화면이 끄고 나가면 다음 화면의 소리가 엉뚱한 데서 난다.
  Future<void> _restoreInterpreterAudioOut() async {
    if (!_interpForcedSpeaker) return;
    _interpForcedSpeaker = false;
    try {
      await Helper.setSpeakerphoneOn(false);
      await Helper.clearAndroidCommunicationDevice();
      _lgDuo('[INTERP-WEBRTC]', 'audio_route=restored speakerphone=false');
    } catch (e) {
      _lgDuo('⚠️ [INTERP-WEBRTC]', 'audio_restore_failed(${e.runtimeType})');
    }
  }

  /// 📨 [INTERP-DATA] 상대가 DataChannel로 보낸 발화 한 건.
  ///
  /// **Firestore 리스너와 같은 모양의 맵**으로 넘긴다. 그래야 번역·TTS·큐·
  /// YIELD가 이미 검증된 경로 그대로 돈다 — 새 경로를 위해 두 번째 파이프라인을
  /// 만들지 않는다.
  void _onInterpreterData(Map<String, dynamic> payload) {
    final String text = payload['text']?.toString().trim() ?? '';
    if (text.isEmpty) return;
    final String role = payload['senderRole']?.toString() ?? '';
    // 내가 보낸 것이 되돌아오는 일은 없어야 하지만, 한 번 더 막는다.
    if (role == _myRole) return;

    // 📢 [PARTNER-ECHO] 발화가 아니라 "지금 이걸 소리 낸다"는 알림이다.
    //   **여기서 끝낸다** — 번역·재생·히스토리·과금 어디로도 가지 않는다.
    if (payload['kind']?.toString() == kInterpDataKindSpoke) {
      _notePartnerSpoke(text);
      return;
    }

    final String key = payload['msgId']?.toString() ?? '';
    if (key.isNotEmpty) {
      // 재전송이 와도 두 번 읽지 않는다. Firestore 경로의 `_processedMsgIds`와
      // 같은 장부를 쓴다 — 같은 발화가 두 통로로 오면 한 번만 처리된다.
      if (_processedMsgIds.contains(key)) return;
      _processedMsgIds.add(key);
    }

    _lgDuo(
        '[INTERP-DATA]',
        'receive seq=${payload['seq'] ?? -1} lang=${payload['srcLang'] ?? '-'} '
            'len=${text.length}');
    if (_billingStarted)
      _noteDuoBillingActivity('duo_data_received');
    _enqueueIncoming(payload);
  }

  /// 🎙️ 마이크 조각 하나를 전사 갈래로 흘린다.
  ///
  /// **두 마이크 경로가 공유한다** — `record`(기존)든 WebRTC 탭(새것)이든
  /// 조각이 도착한 뒤의 처리는 한 글자도 달라선 안 된다. 그래야 실기기에서
  /// 견줄 때 "마이크만 바뀌었다"가 참이 된다.
  void _interruptAiDuoPlayback(Uint8List onset, int generation) {
    if (!_aiDuoActive || _aiDuoBargingIn || !_aiDuoPlaybackLive) return;
    _aiDuoBargingIn = true;
    _aiDuoReplyWasInterrupted = true;
    _aiDuoPlaybackLive = false;
    _interpTts?.stopAll(reason: 'ai_duo_human_interrupt');
    _setInterpPartnerPhase(InterpPartnerPhase.idle);
    _lgDuo('[AI-DUO]', 'playback_interrupted_by_microphone');
    unawaited(Future<void>.delayed(const Duration(milliseconds: 140), () {
      if (generation == _interpGeneration && _aiDuoActive) {
        _interpGateReopenTimer?.cancel();
        _openInterpGate('ai_duo_barge_in');
        if (_interpStt?.audioGateOpen == true) {
          _interpStt?.appendAudio(onset);
        }
      }
      _aiDuoBargingIn = false;
    }));
  }

  Future<void> _runQaDuoPcmFixture() async {
    if (!_qaDuoPcmEnabled ||
        _isAiDuo ||
        _amIHost ||
        !_interpReady ||
        _qaDuoPcmFeeding) return;
    _qaDuoPcmFeeding = true;
    try {
      final folder = await getApplicationDocumentsDirectory();
      final file = File('${folder.path}/sv_qa_duo_guest_24k.pcm');
      if (!await file.exists()) return;
      final size = await file.length();
      if (size < 960 || size > 480000 || size.isOdd) {
        await file.delete();
        return;
      }
      final fixture = await file.readAsBytes();
      await file.delete();
      final generation = _interpGeneration;
      if (!_interpReady || _isExiting) return;
      const tick = Duration(milliseconds: 40);
      const frameBytes = kStealthVoxSttSampleRate * 2 * 40 ~/ 1000;
      _lgDuo('[QA-DUO-PCM]',
          'guest_fixture_begin_utc_ms=${DateTime.now().millisecondsSinceEpoch}');
      final clock = Stopwatch()..start();
      var index = 0;
      for (var i = 0; i < fixture.length; i += frameBytes) {
        if (!mounted || _isExiting || generation != _interpGeneration) return;
        final end = math.min(fixture.length, i + frameBytes);
        _feedInterpreterPcm(Uint8List.sublistView(fixture, i, end), generation,
            qaFixture: true);
        final remaining =
            (++index * tick.inMilliseconds) - clock.elapsedMilliseconds;
        if (remaining > 0)
          await Future<void>.delayed(Duration(milliseconds: remaining));
      }
      _lgDuo('[QA-DUO-PCM]',
          'guest_fixture_end_utc_ms=${DateTime.now().millisecondsSinceEpoch}');
      final silence = Uint8List(frameBytes);
      for (var i = 0; i < 48; i++) {
        if (!mounted || _isExiting || generation != _interpGeneration) return;
        _feedInterpreterPcm(silence, generation, qaFixture: true);
        await Future<void>.delayed(tick);
      }
    } catch (error) {
      _lgDuo('[QA-DUO-PCM]', 'fixture_failed type=${error.runtimeType}');
    } finally {
      _qaDuoPcmFeeding = false;
    }
  }

  void _feedInterpreterPcm(Uint8List bytes, int generation,
      {bool qaFixture = false}) {
    if (_qaDuoPcmEnabled && _qaDuoPcmFeeding && !qaFixture) return;
    if (bytes.isEmpty || generation != _interpGeneration) return;
    final stt = _interpStt;
    // 🎙️ [SOCKET-PCM] **문보다 앞에 선다.** 소켓 갈래는 PCM을 앱에 안 남기므로
    //   여기서 담지 않으면 그 발화의 소리가 어디에도 없다. 문이 닫혀 있어도
    //   담는다 — 문이 정하는 것은 "소켓으로 보낼 것인가"뿐이다.
    _interpSocketPcm?.addPcm(bytes);
    // 게이트가 닫혀 있으면 조각을 그냥 버린다. **캡처는 계속 돈다** —
    // 이것이 always-on과 "마이크를 껐다 켠다"의 차이다.
    final bool gateOpen = stt != null && stt.audioGateOpen;
    // 🎚️ [AEC-PROBE] 버려지는 조각도 세기는 잰다. 게이트가 닫혀 있는
    //   동안은 곧 상대 발화가 재생되는 동안이고(닫는 곳이 그 한 곳뿐이다),
    //   열려 있는데 내가 말하지 않는 동안은 잡음 바닥이다.
    if (gateOpen) {
      if (_interpMicPhase != InterpMicPhase.speaking) {
        _aecProbe.addIdle(bytes);
      }
      // 🔉 세기 계측. **release에서도 돈다.** 이게 없으면 게이트가
      //   세기를 모르고, 모르면 통과시키므로 방어선이 사라진다.
      //   (계측기는 발화 구간에서만 누적한다 — 스스로 걸러낸다.)
      _utteranceRms?.addPcm(bytes);
      stt.appendAudio(bytes);
    } else {
      _aecProbe.addDuringTts(bytes);
      if (_isAiDuo && _aiDuoPlaybackLive && !_aiDuoBargingIn) {
        final onset = _aiDuoBargeIn.observeMic(bytes);
        if (onset != null) _interruptAiDuoPlayback(onset, generation);
      }
    }
  }

  /// 마이크를 닫는다. **소켓은 그대로 둔다.**
  ///
  /// always-on에서는 턴 경계가 아니라 **세션 경계**에서만 불린다 —
  /// 상대 이탈, 방 나가기, dispose, STT 치명 오류 넷뿐이다.
  Future<void> _stopInterpreterCapture(String reason) async {
    // 🔁 마이크를 접는 자리다. 예약된 재시도가 살아 있으면 닫은 통역을 다시
    //   열려 든다.
    _cancelInterpRetry(reason);
    // 📮 못 보낸 말도 여기서 버린다. 다음 통화로 넘어가면 안 된다.
    _clearInterpPendingSends(reason);
    _interpGateReopenTimer?.cancel();
    _interpGateReopenTimer = null;

    // 📡 [INTERP-WEBRTC] 새 경로가 연 것들을 먼저 접는다. 탭이 통화보다 먼저다 —
    //   통화를 먼저 닫으면 탭이 사라진 트랙을 붙들고 있게 된다.
    final tap = _interpMicTap;
    _interpMicTap = null;
    if (tap != null) await tap.stop();
    final call = _interpCall;
    _interpCall = null;
    _interpDataOpen = false;
    if (call != null) {
      await call.dispose();
      // 통화가 닫힌 **뒤에** 되돌린다. 먼저 되돌리면 WebRTC가 정리하면서
      // 다시 통화 라우팅으로 덮어쓴다.
      await _restoreInterpreterAudioOut();
      _lgDuo('[INTERP-WEBRTC]', 'connection_closed reason=$reason');
    }

    final sub = _interpCaptureSub;
    _interpCaptureSub = null;
    await sub?.cancel();
    final capture = _interpCapture;
    _interpCapture = null;
    if (capture != null) {
      await capture.stop();
      if (!_isAiDuo && _billingStarted)
        _noteDuoBillingActivity('duo_mic_stop');
      _lgDuo('[INTERP-STT]', 'mic_closed reason=$reason');
    }
    // 📢 [PARTNER-ECHO] 앞 통화에서 상대가 낸 문장이 다음 통화까지 남으면
    //   엉뚱한 발화를 지운다. 통화 한 번짜리다.
    _partnerEcho.clear();
    // 🎚️ [AEC-PROBE] 마이크가 바뀌면 앞 통화의 소리가 다음 바닥에 섞이면 안 된다.
    _aecProbe.reset();
    // 🔉 세기 계측기도 통화 한 번짜리다. 다음 통화가 이전 세기를 물려받으면
    //   조용한 발화가 남의 세기로 통과한다.
    _utteranceRms?.reset();
    _utteranceRms = null;
    _interpStt?.closeAudioGate(reason: reason);
    // 마이크를 접었으니 "다시 잇는 중"도 지운다. 남겨 두면 닫힌 통역이
    // 계속 이어 붙는 중인 것처럼 보인다.
    if (_interpSttReconnecting) {
      if (mounted) {
        setState(() => _interpSttReconnecting = false);
      } else {
        _interpSttReconnecting = false;
      }
    }
    if (!_isDirectMode) _setInterpMicPhase(InterpMicPhase.ended);
  }

  /// 🔵 [INTERP-LIVE] 상대가 사라졌다. 마이크 등을 끄고 오디오 경로를 접는다.
  ///
  /// 직접 대화는 릴레이 presence가 이 일을 하지만 만능 통역에는 릴레이가
  /// 없다. 호출부는 둘 — 호스트의 세션 스냅샷(게스트 퇴장)과 게스트의 세션
  /// 스냅샷(문서 삭제 = 호스트 퇴장)이다.
  Future<void> _handleInterpreterPartnerLeft(String reason) async {
    if (_isDirectMode) return;
    _lgDuo('[INTERP-LIVE]', 'partner_left reason=$reason');
    _interpGateReopenTimer?.cancel();
    _interpGateReopenTimer = null;
    // 📝 [KEEP-ALL] **비우기 전에 남긴다.** 상대가 마지막 말을 하고 곧바로
    //   나가면 그 말은 아직 큐에 있다 — 앞 턴을 읽는 중이면 꺼내지도 못한다.
    //   2026-09-04 실기기: 게스트의 13글자 마지막 말(seq=10)이 도착 2초 뒤
    //   `partner_left`로 이 자리에서 지워졌다. 게스트 폰에는 남고 호스트
    //   폰에는 없었던 그 말이다.
    //
    //   소리는 내지 않는다(방이 끝났다). 번역도 하지 않는다 — 지금 GPT를
    //   부르면 정리가 그만큼 늦어지고, 못 옮긴 글자는 공부방이 맡는다.
    await _drainQueueToHistory(reason);
    _interpTts?.stopAll(reason: reason);
    _setInterpPartnerPhase(InterpPartnerPhase.idle);
    // 다음 상대가 들어오면 다시 자동으로 붙을 수 있게 기록을 푼다.
    _interpAutoStartAttempted = false;
    // 재시도 횟수도 상대마다 새로 센다. 앞 상대에게 세 번 실패했다고 다음
    // 상대에게 한 번도 안 걸어 보면 안 된다.
    _interpRetry.reset();
    if (mounted) {
      setState(() {
        _isPartnerOnline = false;
        _interpStartFailed = false;
      });
    }
    await _stopInterpreterCapture(reason);
  }

// ============================================================================
  // 📦 [5. 핵심 양방향 통역 파이프라인 (CORE INTERPRETER LOGIC)]
  // 내 발화: Server VAD → 전사 확정 → 공유 채널 업로드 → History(원문)
  // 상대 발화: 채널 리스너 수신 → 내 ORIGIN으로 통역 → 게이트 닫고 TTS 재생
  // ============================================================================
  /// 서버 VAD가 발화 끝을 보고 전사문을 돌려준 자리. **유저 턴은 여기서만
  /// 확정된다** — `speech_stopped`는 종료 신호일 뿐이라 파이프라인을 열지 않는다.
  ///
  /// 🔵 always-on: **여기서 마이크를 닫지 않는다.** 예전에는 전사가 확정될
  /// 때마다 캡처를 stop했고 다음 턴은 버튼이 열었다 — 그 한 줄이 연속 발화를
  /// 막던 장본인이다. 이제 캡처도 게이트도 그대로 두고 다음 발화를 받는다.
  Future<void> _onInterpreterTranscript(
      int generation, String itemId, String text) async {
    if (generation != _interpGeneration || _isExiting) return;
    final String trimmed = text.trim();

    // ── 한 발화는 한 번만 처리한다 ─────────────────────────────────────────
    // 전사 세션은 `transcription.completed`와 `transcription.done`을 **같은
    // 자리에서** 콜백으로 흘려보낸다. 둘 다 오는 스펙이면 같은 발화가 두 번
    // 들어오고, 그대로 두면 번역·TTS·Firestore가 두 벌씩 생긴다.
    // (강제 commit인 `flushPendingUtterance`는 전사문을 만들지 않는다 —
    //  버퍼를 일찍 확정시킬 뿐이라 completed는 여전히 서버에서 한 번 온다.)
    if (itemId.isNotEmpty) {
      if (!_interpHandledItemIds.add(itemId)) {
        _lgDuo('[INTERP-STT]', 'duplicate_skipped item=$itemId');
        return;
      }
      if (_interpHandledItemIds.length > 50) {
        _interpHandledItemIds.remove(_interpHandledItemIds.first);
      }
    } else if (_isDuplicateEmptyIdTranscript(trimmed)) {
      // item_id가 비어 오면 위 집합이 무력하다. 짧은 창 안의 같은 문장은
      // 중복으로 본다 — 사람이 같은 말을 두 번 하려면 VAD 침묵 구간을 지나야
      // 하므로 이 창보다 한참 오래 걸린다.
      _lgDuo('[INTERP-STT]',
          'duplicate_skipped item=<empty> len=${trimmed.length}');
      return;
    }

    // ── 🔇 소리의 근거로 먼저 거른다 ────────────────────────────────────
    // **글자보다 먼저다.** 글자는 짧아도 진짜일 수 있지만, 소리가 없었거나
    // 너무 조용했으면 그건 전사기가 지어낸 것이다. 여기까지 오는 동안
    // 만능 통역에는 이 방어선이 **아예 없었다** — `belowVoicedGate`와
    // `belowLevelGate`의 호출부가 직통화 두 줄뿐이었고,
    // `onTranscriptCompleted`가 `(itemId, text)`만 넘겨 음향 값이 이 함수에
    // 닿지도 않았다. 그래서 반 초짜리 잘린 조각이 정상 문장처럼 나갔다
    // (실측 2026-09-01: 492ms→6글자, 285ms→7글자가 상대에게 전송됐다).
    //
    // 판정은 직통화와 **같은 함수·같은 상수**를 쓴다. 두 경로가 다른 기준으로
    // 버리면 나중에 로그를 나란히 놓고 못 맞춘다.
    final session = _interpStt;
    final int? voicedMs = session?.utteranceVoicedMsOf(itemId);
    final String voicedSrc = session?.utteranceVoicedSourceOf(itemId) ?? 'none';
    final liveRms = _utteranceRms?.rmsDbfsOf(itemId);
    final bufferedRms =
        _isAiDuo ? _aiDuoBufferedVoiceLevels.remove(itemId) : null;
    final double? rmsDbfs =
        bufferedRms != null && (liveRms == null || bufferedRms > liveRms)
            ? bufferedRms
            : liveRms;
    if (_isAiDuo && bufferedRms != null) {
      _lgDuo('[AI-DUO]',
          'voice_level live=${_fmtDb(liveRms)} buffered=${_fmtDb(bufferedRms)}');
    }
    // 받아들이든 버리든 숫자를 남긴다. **전사문은 싣지 않는다** — 문턱을
    // 다시 잡을 근거는 이 숫자뿐이고, 숫자만으로 충분하다.
    _lgDuo(
        '[INTERP-LEVEL]',
        'item=$itemId len=${trimmed.length} voicedMs=${voicedMs ?? -1} '
            'src=$voicedSrc '
            'rmsDbfs=${_fmtDb(rmsDbfs)} '
            'floorDbfs=${_fmtDb(_utteranceRms?.noiseFloorDbfsOf(itemId))} '
            'snrDb=${_fmtDb(_utteranceRms?.snrDbOf(itemId))}');

    // 🔇 길이. 직통화와 같은 문턱이다.
    if (belowVoicedGate(voicedMs, minMs: kDuoMinVoicedMs)) {
      _lgDuo(
          '[INTERP-DROP]',
          'reason=${DuoDropReason.voicedMs} item=$itemId '
              'voicedMs=$voicedMs min=$kDuoMinVoicedMs src=$voicedSrc '
              'len=${trimmed.length}');
      if (_incomingQueue.isNotEmpty) _drainIncoming();
      return;
    }

    // 🔇 **길이를 못 쟀다(`src=none`)는 것이 만능 통역에서는 "모른다"가
    //   아니라 "잘렸다"는 뜻이다.** 직통화는 발화 도중에 마이크를 막지
    //   않으므로 그쪽에서는 통과시키는 것이 옳다(`duo_transcript_gate.dart`
    //   의 belowVoicedGate 주석). 여기서는 상대 발화가 재생되기 시작하면
    //   게이트가 `flush_on_close`로 말하던 중의 버퍼를 강제 확정시키고, 그
    //   조각이 VAD 침묵 시간(800ms)보다 짧으면 서버도 로컬도 길이를 못 잰다
    //   (`local_span_too_short`). 즉 이 값이 없다는 것 자체가 근거다.
    if (voicedMs == null) {
      _lgDuo(
          '[INTERP-DROP]',
          'reason=${DuoDropReason.voicedMs}(unmeasured_truncation) '
              'item=$itemId src=$voicedSrc len=${trimmed.length}');
      if (_incomingQueue.isNotEmpty) _drainIncoming();
      return;
    }

    // 🔉 길이 다음은 세기다. 직통화와 같은 문턱(-42.0dBFS)이다.
    //   세기를 못 잰 발화(null)는 통과시킨다 — 모르는 것으로 사람 말을
    //   버리지 않는다.
    if (belowLevelGate(rmsDbfs, minDbfs: kDuoMinUtteranceRmsDbfs)) {
      if (_isAiDuo && mounted)
        setState(() => _aiDuoQuietSpeechAt = DateTime.now());
      _lgDuo(
          '[INTERP-DROP]',
          'reason=${DuoDropReason.lowLevel} item=$itemId '
              'rmsDbfs=${rmsDbfs!.toStringAsFixed(1)} '
              'threshold=${kDuoMinUtteranceRmsDbfs.toStringAsFixed(1)} '
              'voicedMs=$voicedMs len=${trimmed.length}');
      if (_incomingQueue.isNotEmpty) _drainIncoming();
      return;
    }

    if (_billingStarted)
      _noteDuoBillingActivity('duo_stt_result');
    // 🧭 [DUO-CONTEXT] 소리의 근거를 통과한 말만 다음 발화의 낱말 힌트가 된다.
    _interpStt?.noteAccepted(trimmed);

    final String lowerRaw = trimmed.toLowerCase();
    final String lowerClean =
        lowerRaw.replaceAll(kTranscriptNonLetterPattern, '').trim();
    final String collapsed = lowerClean.replaceAll(' ', '');
    // whisper-1이 조용한 구간에서 자막 데이터를 흉내 내며 만들던 환청들이다.
    // gpt-4o-transcribe로 옮긴 뒤 줄어들 것으로 보지만, 줄어든 것을 확인하기
    // 전에 걷어내지는 않는다.
    const List<String> hardGhosts = [
      'thank you so much for watching',
      'thank you for watching',
      'thanks for watching',
      'please subscribe',
      'subtitles by',
      'share this video',
      '시청해 주셔서',
      '시청해주셔서',
      '구독과 좋아요',
      '감사합니다 시청',
    ];
    final bool isHardGhost = hardGhosts.any((g) => lowerRaw.contains(g));
    const List<String> shortGhosts = [
      'thank you',
      'yeah',
      'okay',
      'mbc',
      'you',
      'also',
      'i',
      '감사합니다',
    ];
    final bool isShortGhost = trimmed.length < 30 &&
        shortGhosts.any((g) => collapsed == g.replaceAll(' ', ''));
    // 🔇 [ECHO] 앱이 방금 읽은 문장과 거의 같으면 버린다. 이제 앱과 내가
    //   같은 대화 언어를 쓰므로, 언어만으로는 구분되지 않는 유일한 방어선이다.
    final bool isEcho = _looksLikeEcho(trimmed);
    // 🚫 [LEN] **글자 수로 버리지 않는다.** 예전에는 `trimmed.length <= 2`가
    //   여기 있었다. "네"·"응"·"왜"(1자)와 "맞아"·"그래"(2자)를 통째로
    //   버렸다 — 통역에서 가장 흔한 대답들이다.
    //
    //   같은 규칙이 직접 대화에는 없다(`noiseTranscriptReason`은 글자 수를
    //   안 본다). 한 앱의 두 모드가 다른 정책을 쓰고 있었고, 통역 쪽이
    //   2026-08-28에 못 박은 원칙("글자 수·단어 목록 기반 규칙 금지")을
    //   어기고 있었다.
    //
    //   짧은 대답과 환청을 가르는 것은 글자 수가 아니라 **소리 난 시간과
    //   세기**다. 그 판정은 위에서 이미 끝났다(voicedMs ≥ 150 · rmsDbfs ≥
    //   -42.0 · voicedMs가 null이면 잘린 것으로 보고 버림).
    if (lowerClean.isEmpty || isHardGhost || isShortGhost || isEcho) {
      // 버린 이유를 나중에 로그만 보고 가릴 수 있어야 한다. 특히 에코는
      // "이 폰이 언제 소리를 냈는가"가 유일한 근거이므로 그 값을 함께 남긴다.
      final DateTime? spokeAt = _latestTtsEnd();
      _lgDuo(
          '[INTERP-DROP]',
          'item=$itemId len=${trimmed.length} '
              'empty=${lowerClean.isEmpty} '
              'ghost=${isHardGhost || isShortGhost} echo=$isEcho '
              'sinceTtsMs=${spokeAt == null ? 'never' : DateTime.now().difference(spokeAt).inMilliseconds}');
      // 버린 발화다. 마이크는 그대로 열려 있고 다음 말을 계속 받는다.
      if (_incomingQueue.isNotEmpty) _drainIncoming();
      return;
    }
    _noteHumanBoardSpeech();
    if (_isAiDuo) {
      await _processAiDuoSpeech(trimmed);
      return;
    }
    await _processRelayPipeline(trimmed, pcmKey: itemId);
  }

  /// 상대 발화를 **내 대화 언어로** 읽어 준다.
  ///
  /// 예전에는 `/v1/audio/speech`의 mp3를 통째로 받아 다 받은 뒤에 틀었다.
  /// 여기서는 Circle Talk과 같은 `TtsAdapter`를 쓴다 — 같은 tts-1이지만 PCM을
  /// 받는 대로 틀기 때문에 첫 소리가 빠르다(프리롤만큼만 모으고 시작한다).
  ///
  /// 🔇 [ECHO] **에코 게이트가 여기 있다.** 소리를 내기 직전에 게이트를 닫고,
  /// 재생이 끝난 뒤 [kInterpGateReopenTail]만큼 지나서 연다. 마이크(캡처)는
  /// 그동안에도 계속 돌아간다 — 닫는 것은 STT로 가는 통로뿐이다.
  ///
  /// 이 창 동안 유저가 실제로 한 말은 잘린다. 1차 구현에서는 그것을 감수한다
  /// — 검증되지 않은 barge-in을 새로 만드는 것보다 무한 통역 루프를 확실히
  /// 막는 쪽이 먼저다.
  Future<void> _speakPartner(
    String text, {
    void Function()? onPlaybackStart,
    bool useDefaultAiVoice = false,
  }) async {
    final String spoken = text.trim();
    if (spoken.isEmpty || _openAiKey.isEmpty) return;
    final adapter = _ensureInterpreterTts();
    if (adapter == null) return;
    // 🔇 [ECHO] **여기서 닫지 않는다.** 게이트는 실제로 소리가 나기 시작하는
    //   순간, 즉 어댑터의 `onPlaybackStart`에서 닫는다([_ensureInterpreterTts]).
    //   번역이 끝나고 TTS를 기다리는 이 구간에는 스피커가 조용하므로 지울
    //   에코가 없다 — 마이크를 계속 열어 둔다. 화면의 마이크 등도 그동안
    //   밝은 채로 있고, 그게 사실이다.
    _setInterpPartnerPhase(InterpPartnerPhase.playing);
    if (_billingStarted)
      _noteDuoBillingActivity('duo_tts_start');
    final lat = _interpLatency;
    // ⏱️ 기존 경로는 번역이 끝난 뒤에야 여기 온다. 즉 이 시각이 곧
    //   "첫 TTS 요청"이고, 조각도 하나뿐이다.
    lat?.firstTtsChunkCommitted ??= DateTime.now();
    lat?.firstTtsRequestStart ??= DateTime.now();
    if (lat != null) lat.ttsChunks++;
    final ai = widget.aiBoardSession;
    final replyLanguage = _myListenLang();
    // The session pins the character's Chirp 3 HD voice. The requested speech
    // language is independent and always follows the caller's selection.
    final usePresetVoice = ai != null && !useDefaultAiVoice;
    var aiPlaybackBegan = false;
    if (ai != null) {
      _aiDuoYieldedToSpeech = false;
      if (_interpMicPhase == InterpMicPhase.speaking) {
        _aiDuoYieldedToSpeech = true;
        return;
      }
      _aiDuoTtsPriming = true;
      _aiDuoActualPlayback = () {
        if (aiPlaybackBegan || !_aiDuoActive) return;
        aiPlaybackBegan = true;
        _aiDuoTtsPriming = false;
        _aiDuoBargeIn.start();
        _aiDuoPlaybackLive = true;
        onPlaybackStart?.call();
      };
    }
    final utterance = adapter.speak(TtsRequest(
      aiInviteSessionId: usePresetVoice ? ai.sessionId : null,
      aiInviteVoice: usePresetVoice ? ai.invite.voice : null,
      text: spoken,
      voiceId: kInterpreterPartnerTtsVoice,
      speakerType: TtsSpeakerType.system,
      turnId: 'duo-partner-${++_interpTtsTurnSeq}',
      generationId: _interpGeneration,
      language: replyLanguage,
      playbackCategory: 'duo_partner',
      // 🎚️ [INTERP-PREROLL] 0.75초 → 0.5초. 모든 턴에 붙는 고정 비용이라
      //   여기를 줄이는 것이 체감에 가장 곧다. 값은 새로 지어낸 것이 아니라
      //   같은 링버퍼 위에서 이미 쓰이던 것이다(`fastFirstTurnPrerollBytes`).
      prerollBytes: TtsAdapterConfig.duoPartnerPrerollBytes,
    ));
    unawaited(utterance.firstAudio.then((_) {
      lat?.firstTtsAudioReady ??= DateTime.now();
      lat?.playbackStart ??= DateTime.now();
      if (ai == null) onPlaybackStart?.call();
    }).catchError((Object _) {}));
    try {
      await utterance.done.timeout(const Duration(seconds: 30));
    } on TimeoutException {
      utterance.cancel();
      _lgDuo('⚠️ [INTERP-TTS]', 'playback_timeout — 재생을 끊는다');
    } catch (e) {
      _lgDuo('⚠️ [INTERP-TTS]', 'playback_failed=${e.runtimeType}');
    }
    _interpTtsEndedAt = DateTime.now();
    if (_billingStarted)
      _noteDuoBillingActivity('duo_tts_end');
    // 재생이 어떻게 끝났든(정상·타임아웃·실패) 게이트는 반드시 다시 열린다.
    // 여기서 빠지면 마이크가 영원히 닫힌 채 화면만 밝아 보인다.
    _scheduleInterpGateReopen('tts_finished');
    if (ai != null) {
      _aiDuoActualPlayback = null;
      _aiDuoPlaybackLive = false;
      _aiDuoTtsPriming = false;
      if (!aiPlaybackBegan &&
          !_aiDuoYieldedToSpeech &&
          usePresetVoice &&
          _aiDuoActive) {
        _lgDuo('[AI-DUO]', 'preset_voice_failed_trying_duo_voice');
        await _speakPartner(spoken,
            onPlaybackStart: onPlaybackStart, useDefaultAiVoice: true);
      }
    }
  }

  /// 🌊 [INTERP-STREAM] 번역을 흘려 받으며 구절이 완성되는 대로 읽는다.
  ///
  /// 기존 경로와 다른 것은 **번역과 재생이 시간상 겹친다**는 하나뿐이다.
  /// 저장하는 글자, 게이트 정책, 실패 처리, 화면 표시는 전부 같다.
  ///
  ///   GPT 스트림 ──→ 청커 ──→ 구절 확정 ──→ prefetch(요청 먼저 띄움)
  ///        │                                    └→ speakPrefetched(큐에 붙임)
  ///        └→ (계속 읽는다. TTS를 기다리지 않는다)
  ///
  /// ⚠️ `speak`가 아니라 **`prefetch` + `speakPrefetched`**를 쓴다. 큐가
  ///   직렬이라 `speak`만 쓰면 뒤 조각의 **요청 자체**가 앞 조각이 큐에서
  ///   빠질 때까지 안 나가고, 그만큼 조각 사이에 공백이 생긴다.
  Future<void> _handleIncomingStreaming(
    Map<String, dynamic> data,
    String raw,
    String srcLang,
    String myNative,
    DuoInterpLatency lat,
  ) async {
    final adapter = _ensureInterpreterTts();
    if (adapter == null) {
      _setInterpPartnerPhase(InterpPartnerPhase.idle);
      return;
    }
    final int generation = _interpGeneration;
    final String turnId = 'duo-partner-${++_interpTtsTurnSeq}';
    final chunker = DuoSpeechChunker();
    final full = StringBuffer();
    final utterances = <TtsUtterance>[];
    bool firstChunkSent = false;

    /// 구절 하나를 TTS 큐에 붙인다. **요청은 지금 바로 나간다.**
    void enqueue(String chunk, {required bool expectsMore}) {
      if (chunk.trim().isEmpty) return;
      lat.ttsChunks++;
      if (!firstChunkSent) {
        firstChunkSent = true;
        lat.firstTtsChunkCommitted = DateTime.now();
        lat.firstTtsRequestStart = DateTime.now();
        // 🔇 [ECHO] 곧 소리가 날 문장을 미리 기억해 둔다. 첫 조각이
        //   재생되는 동안 마이크로 되돌아올 수 있다.
        _rememberGenerated(chunk);
      }
      final request = TtsRequest(
        text: chunk,
        voiceId: kInterpreterPartnerTtsVoice,
        speakerType: TtsSpeakerType.system,
        turnId: turnId,
        generationId: generation,
        language: myNative,
        playbackCategory: 'duo_partner',
        prerollBytes: TtsAdapterConfig.duoPartnerPrerollBytes,
        // 🔗 [SEGMENT] 앞 조각이 있으면 재생 세션을 이어 붙인다(공백 없음).
        continuesPreviousSegment: utterances.isNotEmpty,
        // 🔗 뒤에 더 오면 세션을 닫지 않는다. 마지막 조각만 false여야 한다.
        expectsMoreSegments: expectsMore,
      );
      final prefetch = adapter.prefetch(request);
      utterances.add(adapter.speakPrefetched(prefetch));
    }

    _setInterpPartnerPhase(InterpPartnerPhase.playing);
    if (_billingStarted)
      _noteDuoBillingActivity('duo_tts_start');
    lat.translationRequestStart = DateTime.now();

    try {
      // ── producer: 번역을 계속 읽는다. TTS를 기다리지 않는다 ──
      await for (final delta in DuoBrain.translateForSpeechStreaming(
        key: _openAiKey,
        text: raw,
        srcLang: srcLang,
        toLang: myNative,
      )) {
        if (generation != _interpGeneration || _isExiting) return;
        lat.firstTranslationDelta ??= DateTime.now();
        full.write(delta);
        for (final chunk in chunker.add(delta)) {
          // 아직 스트림이 살아 있으므로 뒤에 더 올 수 있다고 본다.
          enqueue(chunk, expectsMore: true);
        }
      }
      lat.translationComplete = DateTime.now();
      DuoBrain.rememberContextLine('Partner', raw);

      // 남은 꼬리가 **마지막 조각**이다. 여기서만 세션이 닫힌다.
      final tail = chunker.flush();
      if (tail != null) {
        enqueue(tail, expectsMore: false);
      } else if (utterances.isNotEmpty) {
        // 꼬리가 없다 = 마지막으로 보낸 조각이 사실은 마지막이었다.
        // 세션을 닫기 위해 빈 마무리 조각을 보내는 대신, 어댑터가 턴이
        // 끝난 것을 알도록 여기서 재생 완료를 기다린 뒤 정리한다.
        _lgDuo('[INTERP-STREAM]', 'no_tail turnId=$turnId — 마지막 조각이 곧 끝이다');
      }
    } catch (e) {
      _lgDuo('⚠️ [INTERP-STREAM]',
          'translate_failed=${e.runtimeType} turnId=$turnId');
    }

    final String spoken = full.toString().trim();

    // ⚠️ 번역이 비면 **원문을 읽지 않는다**(기존 정책 그대로). 다만 이미
    //   재생된 조각이 있으면 그것까지 되돌리지는 않는다 — 뒤가 실패했다고
    //   앞에서 들린 말을 없던 일로 만들 수는 없다(지시 13번).
    if (spoken.isEmpty) {
      _lgDuo(
          '⚠️ [INTERP-TRANSLATE]',
          'failed src=$srcLang to=$myNative rawLen=${raw.trim().length} '
              'path=stream — 이 턴은 재생하지 않는다');
      for (final u in utterances) {
        u.cancel();
      }
      _setInterpPartnerPhase(InterpPartnerPhase.idle);
      _lgDuo('⏱️ [INTERP-LATENCY]', lat.summary());
      return;
    }

    _lgDuo('[INTERP-TURN]',
        'incoming src=$srcLang mine=$myNative same=false gptCalls=1 path=stream');

    // 🔇 [ECHO] 전체 문장도 기억한다. 조각 단위로만 두면 마이크로 돌아온
    //   통문장이 목록의 어느 항목과도 안 맞아 에코로 못 걸린다.
    _rememberGenerated(spoken);
    // 📢 [PARTNER-ECHO] 같은 문장을 상대에게도 건넨다. 내 스피커 소리가
    //   상대 마이크로 들어가도 상대가 그것을 알아보고 버릴 수 있게.
    _announceSpokenToPartner(spoken);

    if (!mounted || _isExiting) return;

    // 📚 History는 **전체 번역문 하나**다(지시 10번). 조각을 따로 남기지 않는다.
    // 📝 원문은 **수정이 끝나기 전까지 히스토리에 앉히지 않는다.** 상대가 말한
    //   언어가 마침 내 배울 언어일 때 그 원문을 그대로 배울글로 싣던 길이
    //   있었다. 공부방이 API를 부를 일이 없다는 이점 때문이었는데, 그러면
    //   한 줄에 원문과 번역이 나란히 떠서 어느 쪽이 내가 들은 말인지를
    //   읽는 사람이 못 가린다(2026-09-11 실기기, 게스트 폰).
    //
    //   본문은 언제나 **내가 들은 말 하나뿐**이다. 배울글 자리는 복원·수정이
    //   끝난 뒤에 채운다.
    //
    //   ⚠️ 원문을 **버리는 것은 아니다.** `partner_origin_text`에 그대로 남긴다 —
    //   저장과 표시를 갈라 두는 것이지, 예전처럼 표시 문제를 데이터를 지워서
    //   푸는 길로 돌아가지 않는다(위 [ORIGIN 보존] 주석).
    await _saveHistoryMessage(
      '',
      spoken,
      'SYSTEM',
      mode: kDuoModeInterpreter,
      seq: (data['seq'] as num?)?.toInt(),
      spokenAt: (data['spokenAt'] as num?) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (data['spokenAt'] as num).toInt()),
      sourceLang: myNative,
      deferTarget: true,
      // 화면에는 안 떠지만 기록에는 남는다.
      partnerOriginText: raw,
      partnerOriginLang: srcLang,
      originalVoiceId: data[kDuoOriginalVoiceId]?.toString(),
    );

    // ── consumer 마무리: 마지막 조각까지 재생이 끝나기를 기다린다 ──
    //   게이트는 이 뒤에 열린다(지시 14번: 조각 사이에 열리지 않는다).
    if (utterances.isNotEmpty) {
      lat.firstTtsAudioReady ??= DateTime.now();
      try {
        await utterances.first.firstAudio.timeout(const Duration(seconds: 20));
        lat.playbackStart = DateTime.now();
      } catch (_) {}
      try {
        await utterances.last.done.timeout(const Duration(seconds: 30));
      } on TimeoutException {
        utterances.last.cancel();
        _lgDuo('⚠️ [INTERP-STREAM]', 'playback_timeout turnId=$turnId');
      } catch (e) {
        _lgDuo('⚠️ [INTERP-STREAM]', 'playback_failed=${e.runtimeType}');
      }
      lat.lastPlaybackComplete = DateTime.now();
    }

    _interpTtsEndedAt = DateTime.now();
    if (_billingStarted)
      _noteDuoBillingActivity('duo_tts_end');
    _scheduleInterpGateReopen('tts_finished');
    _setInterpPartnerPhase(InterpPartnerPhase.idle);
    _lgDuo('⏱️ [INTERP-LATENCY]', lat.summary());
  }

  // ==========================================================================
  // 🌐 [INTERP-ORIGIN] 로비 ORIGIN이 실제 발화 언어와 어긋났는지 확인한다
  // --------------------------------------------------------------------------
  // **만능 통역 전용이다.** 직접 대화는 건드리지 않는다 — 그쪽은 WebRTC 검증
  // 중이라 STT 개방 방식을 같이 흔들면 다음 실패의 원인을 못 가른다.
  //
  // 여기가 필요한 이유: ORIGIN이 틀리면 통역은 **번역 방향 자체가 틀린다.**
  // 한국어로 설정한 사람이 영어를 말하면 상대는 영어를 영어로 옮긴 말을
  // 듣는다. 직접 대화에서는 History 글자만 어긋나지만 여기서는 대화가 깨진다.
  //
  // 판정은 **세션당 한 번**이다(`OriginLanguageSession.settled`). 대화 도중
  // 일부러 다른 언어를 섞는 것까지 감시하지 않는다 — 그건 사용자의 자유다.
  //
  // 🚫 **자동으로 바꾸지 않는다.** 기준은 언제나 유저가 로비에서 확정한
  //   ORIGIN이고, 판정은 확인 창을 띄우는 근거일 뿐이다. 일부러 다른 언어를
  //   연습하는 경우가 있어 묻지 않고 뒤집으면 안 되고, 조용히 뒤집으면
  //   유저가 고르지도 않은 언어가 히스토리에 남는다.
  //   3모드(서클톡·시나리오톡·만능통역)가 같은 규칙을 쓴다.
  // ==========================================================================

  /// 언어 확인 오버레이를 띄울 것인가. 띄운 언어가 담긴다.
  String? _originMismatchDetected;

  // ==========================================================================
  // 🔀 [INTERP-TRANSPORT] 이 통화의 글자 통로를 한 번만 정한다
  // ==========================================================================

  /// Remote Config에서 읽은 원문. **판단에 직접 쓰지 않는다.**
  /// `_pinInterpTransport`가 이 값을 한 번 읽어 [_interpTransport]에 박는다.
  String _interpTransportRaw = '';

  /// 이 통화가 실제로 쓰는 통로. **한 번 박히면 통화가 끝날 때까지 안 바뀐다.**
  /// null이면 아직 안 박혔다는 뜻이고, 그때는 빌드 타임 기본값으로 읽는다.
  String? _interpTransport;

  /// Remote Config를 못 읽었을 때 떨어질 자리.
  String get _fallbackInterpTransport => kDuoInterpWebrtc
      ? kDuoInterpTransportWebrtc
      : kDuoInterpTransportFirestore;

  /// 🎯 **통로를 묻는 자리는 여기 하나뿐이다.**
  ///
  /// 캡처 분기·Firestore 스킵 가드·업로드 경로가 전부 이 게터를 본다.
  /// 어느 하나라도 `kDuoInterpWebrtc`를 직접 보면 두 값이 어긋날 수 있고,
  /// 그 순간 한 발화가 두 번 읽히거나 아예 안 온다.
  bool get _useInterpWebrtc =>
      (_interpTransport ?? _fallbackInterpTransport) ==
      kDuoInterpTransportWebrtc;

  bool get _useInterpCallable =>
      _interpreterProtocol == kDuoInterpreterProtocolCallablePcV2 &&
      (kDuoCallablePcV2RolloutEnabled || kDuoCallablePcV2InternalTest);

  /// 통로를 **한 번만** 박는다. 두 번째 호출부터는 아무것도 하지 않는다.
  ///
  /// 부르는 자리가 둘인 것은 순서 때문이다. 메시지 리스너는 마이크보다 먼저
  /// 붙으므로(방을 만들 때), 리스너가 스냅샷을 보기 전에 값이 있어야 한다.
  void _pinInterpTransport(String reason) {
    if (_interpTransport != null) return;
    final String raw = _interpTransportRaw;
    final String resolved = (raw == kDuoInterpTransportWebrtc ||
            raw == kDuoInterpTransportFirestore)
        ? raw
        : _fallbackInterpTransport;
    _interpTransport = resolved;
    _lgDuo(
        '[INTERP-TRANSPORT]',
        'pinned=$resolved raw="$raw" reason=$reason '
            'buildDefault=$_fallbackInterpTransport');
  }

  /// 첫 발화로 ORIGIN을 판정한다. **세션당 한 번만 돈다.**
  Future<void> _settleInterpreterOrigin(String transcript) async {
    // 🚧 꺼져 있으면 **아무것도 하지 않는다.** GPT 판정도, 세션 상태도,
    //   `switchLanguage`도 여기서 멈춘다 — 꺼진 빌드는 기존 동작 그대로다.
    if (!kDuoInterpOriginCheck) return;
    if (_isDirectMode) return; // 직접 대화는 이번 범위가 아니다
    final session = OriginLanguageSession.instance;
    if (session.settled) return;

    // 🌍 [OTHER-LANG] 기타 언어: 확인 창 없이 실제 언어를 판정해 저장한다.
    if (_pinnedChat != null) {
      if (_roomOther && transcript.trim().length >= kOtherLangDetectMinChars) {
        final detected = await detectSpokenLanguage(
            apiKey: _openAiKey, transcript: transcript);
        if (_alive && detected != null && !session.settled) {
          _pinnedNative = detected.name;
          session.adopt(null);
        }
      }
      return;
    }
    if (_roomOther) {
      //   짧은 말이거나 판정이 실패하면 닫지 않고 다음 발화에서 다시 본다.
      if (await settleOtherChatLanguage(
        apiKey: _openAiKey,
        transcript: transcript,
        onLog: (tag, msg) => _lgDuo(tag, msg),
      )) {
        session.adopt(null);
      }
      return;
    }

    final String lobbyOrigin = _myNative();
    final String pinned = transcript.trim();

    // 📏 짧은 말·고유명사·코드스위칭으로는 판정하지 않는다. 위 게이트를
    //   통과한 글자만 여기 오지만, 그래도 한두 낱말짜리는 근거가 못 된다.
    //   같은 문턱을 상대 발화 판정에도 쓴다(`kDuoSrcLangOverrideMinChars`).
    if (pinned.length < kDuoSrcLangOverrideMinChars) {
      _lgDuo('[INTERP-ORIGIN]',
          'skipped reason=insufficient textLen=${pinned.length}');
      return;
    }

    // 🎧 [ORIGIN-PROBE] **판정은 로비 언어로 박은 글자로 하지 않는다.**
    //
    //   로비값이 틀렸으면 그 글자는 음차로 돌아온다(한국어로 박힌 채 영어를
    //   말하면 한글 음차). 그걸 보고 판정하면 언제나 "로비값이 맞다"가 나와
    //   이 기능이 통째로 꺼진 것과 같아진다. 그래서 **같은 소리를 언어 없이
    //   한 번 더** 듣고, 그 글자로 판정한다.
    //
    //   ⚠️ 이 글자는 **판정에만 쓰고 어디에도 저장하지 않는다.** 기록과 상대
    //   전달은 이미 로비 언어로 박은 전사가 맡았다.
    //
    //   소리가 없으면(창고 쓰기 전 세대가 바뀌는 등) 예전처럼 박힌 글자로
    //   판정한다 — 판정을 아예 건너뛰면 로비값이 틀린 통화를 못 잡는다.
    String judged = pinned;
    String judgeSource = 'pinned';
    final DuoCapturedUtterance? probe = _interpOriginProbe;
    if (probe != null && probe.pcm.isNotEmpty) {
      final probeWatch = Stopwatch()..start();
      final String? auto = await OpenAiTranscribeService.transcribePcm16(
        apiKey: _openAiKey,
        pcm: probe.pcm,
        sampleRate: probe.sampleRate,
        // 🌐 **언어를 넘기지 않는다.** 이 호출의 존재 이유가 그것이다.
        language: null,
        model: OpenAiTranscribeService.duoFinalModel,
        timeout: kDuoTranscribeTimeout,
        trimLeadingSilence: false,
        onLog: (tag, msg) => _lgDuo('[INTERP-ORIGIN]$tag', msg),
      );
      probeWatch.stop();
      _lgDuo(
          '[INTERP-ORIGIN]',
          'probe=auto utt=$_interpOriginProbeUttId '
              'audioMs=${probe.durationMs} len=${auto?.trim().length ?? -1} '
              'elapsedMs=${probeWatch.elapsedMilliseconds}');
      if (auto != null && auto.trim().length >= kDuoSrcLangOverrideMinChars) {
        judged = auto.trim();
        judgeSource = 'auto';
      }
    }
    final String text = judged;

    // 스크립트만으로 끝나는지, GPT까지 가는지 로그로 가른다.
    final scriptVerdict = detectOriginScript(text);
    final sw = Stopwatch()..start();
    final detected = await resolveOriginFromFirstUtterance(
      apiKey: _openAiKey,
      transcript: text,
      lobbyOrigin: lobbyOrigin,
      onLog: _lgDuo,
    );
    sw.stop();
    if (scriptVerdict.decisive) {
      _lgDuo(
          '[INTERP-ORIGIN]',
          'judge=script source=$judgeSource '
              'result=${scriptVerdict.language ?? 'none'}');
    } else {
      _lgDuo(
          '[INTERP-ORIGIN]',
          'judge=gpt source=$judgeSource elapsedMs=${sw.elapsedMilliseconds} '
              'result=${detected ?? 'none'}');
    }

    // 근거가 약해도 확정은 해 둔다 — 안 그러면 매 턴 판정이 다시 돈다.
    // 여기서 ORIGIN이 바뀌지는 않는다. 판정값을 적어 둘 뿐이다.
    session.adopt(detected);

    // 🎧 소리를 언제까지 들고 있을 것인가.
    //
    //   불일치가 없으면(흔한 경우) 여기서 곧바로 놓는다 — 30초짜리 발화가
    //   1.4MB이고 더 쓸 데가 없다. 불일치가 있으면 안내 창이 뜨고, 유저가
    //   "바꾸기"를 누르면 이 소리를 새 언어로 다시 들어야 하므로 그 창이
    //   닫힐 때까지 들고 있는다(`_releaseOriginProbe`).

    // 🔇 **여기서 `switchLanguage`를 부르지 않는다.** 소켓은 첫 발화부터
    //   이미 로비 언어로 열려 있다(`originLanguageCode`). 예전에는 자동
    //   감지로 열었다가 여기서 갈아 끼웠는데, 지금 그 호출은 같은 언어로
    //   Deepgram 소켓을 끊었다 다시 여는 일밖에 하지 않는다 — 그 사이에 한
    //   말은 경계를 못 받는다. 언어가 실제로 바뀌는 자리는
    //   `_applyOriginChange` 하나뿐이다.

    if (detected == null) {
      _releaseOriginProbe('no_mismatch');
      _lgDuo('[INTERP-ORIGIN]',
          'detected=$lobbyOrigin declared=$lobbyOrigin mismatch=false');
      return; // 로비값과 같거나 근거가 약하다
    }
    _lgDuo(
        '[INTERP-ORIGIN]',
        'detected=$detected declared=$lobbyOrigin mismatch=true '
            'confidence=${scriptVerdict.decisive ? 'script' : 'gpt'}');

    // 안내는 세션당 한 번. `takeNoticeSlot`이 그 빗장이다.
    if (!session.takeNoticeSlot()) {
      _releaseOriginProbe('notice_already_used');
      _lgDuo('[INTERP-ORIGIN]', 'suppressed reason=notice_already_used');
      return;
    }
    if (!mounted || _isExiting) return;
    _lgDuo('[INTERP-ORIGIN]',
        'overlay_shown detected=$detected declared=$lobbyOrigin');
    setState(() => _originMismatchDetected = detected);
  }

  /// Apply — 새 언어를 **영구 반영**하고 통화는 그대로 잇는다.
  ///
  /// 사용자가 직접 누른 것이므로 다음 Duo에서 같은 문제가 되풀이되지 않도록
  /// 로비 설정(`FFAppState().chatLang`)까지 바꾼다. 세션 한정으로 두면
  /// 방을 나갈 때마다 같은 경고를 다시 보게 된다.
  /// [target]이 null이면 **배울 언어는 손대지 않는다.** 사용자가 그 드롭다운을
  /// 만졌을 때만 값이 넘어온다 — 이 창은 ORIGIN을 고치자고 띄운 것이지 배울
  /// 언어를 건드리자는 것이 아니다.
  Future<void> _applyOriginChange(String native, String? target) async {
    final String previous = _myNative();
    FFAppState().chatLang = native;
    if (target != null) FFAppState().targetLang = target;
    // 이 방의 ORIGIN도 고른 값으로 다시 잡는다 — 판정과 다른 언어를 고를 수
    // 있고(일부러 다른 언어를 연습하는 경우), 그러면 전사기가 판정값에
    // 묶여 있으면 안 된다.
    OriginLanguageSession.instance.override(native);
    // 통화를 끊지 않는다. 소켓 언어만 갈아 끼운다.
    final ok =
        await _interpStt?.switchLanguage(_mapLanguageToCode(native)) ?? false;
    // 📚 이미 만들어진 히스토리 방 문서의 언어값도 같이 맞춘다.
    await _syncHistoryRoomLanguages();
    // 🎧 [ORIGIN-PROBE] 로비값이 틀렸다는 것이 지금 확정됐다. 그러면 **첫
    //   발화는 틀린 언어로 박아 전사된 글자**다(음차). 그 소리를 새 언어로
    //   다시 들어 기록을 고친다 — 이 창을 띄운 뜻이 그것이다.
    unawaited(_retranscribeOriginProbe(native));
    _lgDuo(
        '[INTERP-ORIGIN]',
        'apply origin=$previous->$native '
            'target=${target ?? 'unchanged'} '
            'switchLanguage=$ok persisted=true');
    if (!mounted) return;
    setState(() => _originMismatchDetected = null);
  }

  /// 🎧 [ORIGIN-PROBE] 첫 발화를 **확정된 언어로 다시 전사해** 기록을 고친다.
  ///
  /// 유저가 안내 창에서 "바꾸기"를 눌렀을 때만 돈다. 그 순간 비로소 첫 발화가
  /// 틀린 언어로 적혔다는 것이 확정되기 때문이다.
  ///
  /// ⚠️ **고치는 것은 내 기록뿐이다.** 상대는 그 말을 이미 들었고, 상대 폰의
  /// 기록도 통화 중에 만들어졌다. 뒤늦게 글자를 고쳐도 들린 소리는 되돌릴 수
  /// 없으므로, 여기서 채널 문서까지 쫓아가 고치지는 않는다.
  ///
  /// ⚠️ **못 고쳐도 통화는 그대로다.** 소리가 없거나 전사가 실패하면 원래
  /// 글자가 남는다 — 빈 글자로 덮지 않는다.
  Future<void> _retranscribeOriginProbe(String native) async {
    final DuoCapturedUtterance? probe = _interpOriginProbe;
    final String uttId = _interpOriginProbeUttId;
    final ref = _myHistoryRef;
    if (probe == null || probe.pcm.isEmpty || uttId.isEmpty || ref == null) {
      _lgDuo(
          '[INTERP-ORIGIN]',
          'retranscribe_skipped reason=no_audio '
              'utt=${uttId.isEmpty ? '-' : uttId}');
      return;
    }
    try {
      final String? fixed = await OpenAiTranscribeService.transcribePcm16(
        apiKey: _openAiKey,
        pcm: probe.pcm,
        sampleRate: probe.sampleRate,
        language: _mapLanguageToCode(native),
        model: OpenAiTranscribeService.duoFinalModel,
        timeout: kDuoTranscribeTimeout,
        trimLeadingSilence: false,
        onLog: (tag, msg) => _lgDuo('[INTERP-ORIGIN]$tag', msg),
      );
      final String next = (fixed ?? '').trim();
      if (next.isEmpty) {
        _lgDuo('[INTERP-ORIGIN]',
            'retranscribe_failed utt=$uttId reason=empty_text');
        return;
      }
      // 그 발화의 줄은 소리 열쇠로 찾는다. 통역도 직접 대화와 같은 규칙으로
      // `pcm_key`를 적어 두므로 한 줄로 집힌다.
      final snap = await ref
          .collection('messages')
          .where(kMessagePcmKeyField, isEqualTo: uttId)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        _lgDuo('[INTERP-ORIGIN]', 'retranscribe_no_row utt=$uttId');
        return;
      }
      final doc = snap.docs.first;
      final String before =
          (doc.data()['original_text'] ?? '').toString().trim();
      if (before == next) {
        _lgDuo('[INTERP-ORIGIN]', 'retranscribe_same utt=$uttId');
        return;
      }
      await doc.reference.update(<String, dynamic>{
        'original_text': next,
        // 🔤 처음 들린 글자를 남긴다. 무엇이 어떻게 들렸는지가 사라지면
        //   안 된다 — canonical 경로가 쓰는 칸과 같은 자리다.
        if (before.isNotEmpty) kOriginalRawField: before,
        'source_lang': native,
      });
      _lgDuo(
          '[INTERP-ORIGIN]',
          'retranscribe_applied utt=$uttId lang=$native '
              'beforeLen=${before.length} afterLen=${next.length}');
    } catch (e) {
      _lgDuo('[INTERP-ORIGIN]', 'retranscribe_error=${e.runtimeType}');
    } finally {
      _interpOriginProbe = null;
      _interpOriginProbeUttId = '';
    }
  }

  /// 📚 [HISTORY-LANG] 이미 만들어진 히스토리 방 문서의 언어값을 지금 설정에
  /// 맞춘다. 방을 먼저 만들고 나중에 설정을 고쳤을 때, 저장된 값이 옛 설정에
  /// 머무는 것을 막는다.
  ///
  /// 방 문서가 아직 없으면 아무것도 하지 않는다 — `_ensureHistoryRef`가
  /// 만들 때 지금 설정을 그대로 적는다.
  Future<void> _syncHistoryRoomLanguages() async {
    final ref = _myHistoryRef;
    if (ref == null) return;
    try {
      await ref.update({
        'native_lang': _myNative(),
        'target_lang': _myTarget(),
      });
      _lgDuo('[HISTORY-LANG]',
          'room=${ref.id} native=${_myNative()} target=${_myTarget()}');
    } catch (e) {
      _lgDuo('⚠️ [HISTORY-LANG]', 'sync_failed=${e.runtimeType}');
    }
  }

  /// Keep Current — **아무것도 바꾸지 않는다.**
  ///
  /// ORIGIN은 로비 설정 그대로다. 감지된 언어는 이 창을 띄우려고 쓴 정보일
  /// 뿐이라, 유저가 두겠다고 하면 세션에도 히스토리에도 한 글자도 남지
  /// 않는다 — 고르지도 않은 언어가 기록에 남으면 안 된다.
  ///
  /// 재경고가 없는 근거는 `takeNoticeSlot()`이다. 이미 한 번 썼으므로 같은
  /// 세션에서는 두 번째 슬롯이 나오지 않는다.
  void _keepCurrentOrigin() {
    // 🎧 로비값을 그대로 두기로 했다. 첫 발화도 그 언어로 박아 전사돼 있으므로
    //   다시 들을 이유가 없다.
    _releaseOriginProbe('keep_current');
    _lgDuo('[INTERP-ORIGIN]', 'keep_current origin=${_myNative()} reask=false');
    if (!mounted) return;
    setState(() => _originMismatchDetected = null);
  }

  /// 🎧 [ORIGIN-PROBE] 들고 있던 소리를 놓는다. 발화 하나가 최대 1.4MB다.
  void _releaseOriginProbe(String reason) {
    if (_interpOriginProbe == null && _interpOriginProbeUttId.isEmpty) return;
    _lgDuo('[INTERP-ORIGIN]',
        'probe_released reason=$reason utt=${_interpOriginProbeUttId.isEmpty ? '-' : _interpOriginProbeUttId}');
    _interpOriginProbe = null;
    _interpOriginProbeUttId = '';
  }

  TtsAdapter? _ensureInterpreterTts() {
    if (_isDirectMode) return null;
    final existing = _interpTts;
    if (existing != null) return existing;
    // 🔊 [INTERP-PLAY] 통역만 통화 경로로 소리를 낸다. 서클톡·시나리오톡은
    //   주입하지 않으므로 예전 그대로 flutter_sound로 나간다.
    //   되돌리려면 이 인자 한 줄을 지우면 된다.
    final sink = DuoInterpPcmPlayer(
      onLog: (tag, msg) => _lgDuo('[INTERP-TTS]$tag', msg),
      // AI invites do not open a WebRTC audio session. Let Android route
      // media to the speaker or the currently selected accessory.
      useSystemMediaRoute: _isAiDuo,
      onPlaybackPcm: _isAiDuo ? _aiDuoBargeIn.noteFarEnd : null,
    );
    _interpPcmSink = sink;
    final adapter = TtsAdapter(
      pcmSink: sink,
      apiKeyProvider: () => _openAiKey,
      onLog: (tag, msg) => _lgDuo('[INTERP-TTS]$tag', msg),
      // 🔇 [ECHO] **게이트는 여기서 닫힌다.** 예전에는 `speak`를 부르기 직전에
      //   닫았는데, 그 시점은 TTS를 큐에 넣는 순간이지 소리가 나는 순간이
      //   아니다. 그 사이 1~3초(요청·연결·프리롤)는 스피커가 조용한데도
      //   마이크가 막혀 있었고, 그때 한 말은 어디에도 남지 않고 사라졌다
      //   (실측 2026-09-01: 두 통에서 15.6초, 잃은 마이크 시간의 45%).
      //
      //   이 콜백은 첫 PCM이 플레이어에 **닿기 전에** 불린다
      //   (`tts_adapter.dart`의 두 재생 시작 경로 모두 `onPlaybackStart` →
      //   `_pcmPlayer.feed` 순서다). 그래서 소리보다 항상 먼저 닫힌다.
      onPlaybackStart: (request) => _closeInterpGate('tts_playing'),
      // 🎚️ [INTERP-PREROLL] 프리롤을 줄인 대가(언더런)를 같은 줄에서 본다.
      //   실기기에서는 이 숫자밖에 볼 것이 없으므로, "빨라졌나"와 "끊겼나"가
      //   한 줄에 같이 있어야 판단이 선다.
      onPrerollReport: (r) => _lgDuo(
          '[INTERP-PREROLL]',
          'turn=${r.turnId} targetMs=${r.targetPrerollMs} '
              'actualMs=${r.actualPrerollMs} bufferedMs=${r.bufferedMsAtStart} '
              'ttsTtfbMs=${r.ttsTtfbMs} playbackStartMs=${r.playbackStartMs} '
              'underruns=${r.underrunCount} recoveries=${r.recoveryCount} '
              // 🚰 공급이 재생에 밀리는가 / 버퍼가 쌌이는가. 두 값이면
              //   백프레셔가 살아 있는지 계속 감시할 수 있다.
              'feedMaxMs=${_interpPcmSink?.feedMaxMs ?? -1} '
              'bufferedPeakMs=${_interpPcmSink?.bufferedPeakMs ?? -1}'),
    );
    _interpTts = adapter;
    return adapter;
  }

  /// 🚀 [내 발화 처리] 내가 한 말을 상대에게 넘기고, 화면과 히스토리에 남긴다.
  ///
  /// **내 말을 나에게 다시 읽어주지 않는다.** 방금 내가 한 말이다. 예전에는
  /// 여기서 GPT로 내 배울 언어를 만들고 TTS로 읽어줬는데, 그 두 번의 왕복이
  /// 끝날 때까지 다음 말을 할 수 없었고 상대에게 가는 것도 늦어졌다.
  /// 배울 언어는 이제 공부방(히스토리)이 맡는다.
  ///
  /// 순서가 중요하다 — **업로드가 가장 먼저다.** 상대가 기다리는 건 그것뿐이고,
  /// 화면·히스토리는 내 폰 사정이라 상대를 붙잡을 이유가 없다.
  /// [pcmKey]는 이 발화의 소리를 가리키는 열쇠다. 통역 경로도 내 마이크에서
  /// 나온 말이라, 직접 대화와 같은 규칙으로 창고와 이어 둔다.
  String _immutableInterpreterUtteranceId(String itemId, int seq) {
    final key = itemId.isNotEmpty ? itemId : 'seq:$seq';
    return _interpreterUtteranceIds.putIfAbsent(key, _newInterpreterUuid);
  }

  String _newInterpreterUuid() {
    final bytes =
        List<int>.generate(16, (_) => math.Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  Future<Map<String, dynamic>> _submitCallableUtterance({
    required String utteranceId,
    required String sourceText,
  }) async {
    final roomId = _duoSessionRef?.id;
    if (roomId == null || roomId.isEmpty) {
      throw StateError('callable interpreter has no room');
    }
    final client = _interpreterCallable ??= DuoInterpreterCallableClient();
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        return await client.submit(
          roomId: roomId,
          utteranceId: utteranceId,
          sourceText: sourceText,
        );
      } catch (error) {
        lastError = error;
        if (attempt == 3) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 250 * attempt));
      }
    }
    throw lastError ?? StateError('callable submit failed');
  }

  Future<void> _processRelayPipeline(String finalTranscript,
      {String pcmKey = ''}) async {
    _turnCounter++;
    final int currentTurnId = _turnCounter;
    ++_duoConversationTurnCounter;
    final String myNative = _myNative();
    final String spoken = finalTranscript.trim();
    if (spoken.isEmpty) return;

    // 🌐 [INTERP-ORIGIN] 이 발화가 **내 마이크**에서 나온 첫 충분한 말이면,
    //   여기서 로비 ORIGIN이 맞는지 한 번 따진다. 위 게이트(voicedMs·rms·
    //   잡음 필터)를 다 통과한 글자만 여기 오므로, 짧은 감탄사나 잘린 조각은
    //   애초에 판정 대상이 되지 않는다.
    //
    //   ⚠️ 상대 발화는 이 함수에 오지 않는다(`_handleIncomingMessage`가 따로
    //   받는다). 그래서 내 언어 판정이 상대 말에 오염될 길이 없다.
    unawaited(_settleInterpreterOrigin(spoken));

    // 🔵 always-on: 마이크가 계속 열려 있어 발화가 연달아 확정된다. 순서를
    //    시각으로만 복원하면 Firestore 서버 시각의 해상도에 기대게 되므로,
    //    화자별 일련번호와 발화 시작 시각을 함께 싣는다(직접 대화와 같은 규칙).
    final int seq = ++_interpSeq;
    final DateTime spokenAt = _interpSpeechStartedAt ?? DateTime.now();
    final clipId = _useInterpCallable
        ? _immutableInterpreterUtteranceId(pcmKey, seq)
        : '$_myRole-$seq-${spokenAt.millisecondsSinceEpoch}';
    final originalVoiceId = _originalVoiceUpload?.publish(pcmKey, clipId);
    _lgDuo(
      '[DUO-PERF][STT]',
      'turn=$seq engine=${kDuoInterpUseSocketStt ? 'socket' : 'deepgram_openai'} '
          'speechToTranscriptMs=${DateTime.now().difference(spokenAt).inMilliseconds} '
          'textLen=${spoken.length}',
    );
    _interpSpeechStartedAt = null;

    // 1. 상대에게 넘긴다. 번역하지 않은 내 말 그대로 — 상대 폰이 자기 대화
    //    언어로 옮긴다(두 사람의 대화 언어가 다를 수 있으므로 내가 옮기면 안 된다).
    if (_useInterpCallable) {
      final utteranceId = clipId;
      final requestStartedAt = DateTime.now();
      try {
        final result = await _submitCallableUtterance(
          utteranceId: utteranceId,
          sourceText: spoken,
        );
        _lgDuo(
          '[INTERP-CALLABLE]',
          'accepted utterance=$utteranceId seq=${result['seq'] ?? seq} '
              'status=${result['status'] ?? 'processing'} '
              'requestMs=${DateTime.now().difference(requestStartedAt).inMilliseconds}',
        );
        // Phase 1B keeps the existing personal History write temporarily. The
        // server-owned utterance remains the live source for callable rooms.
        unawaited(_saveHistoryMessage(
          '',
          spoken,
          _myRole,
          mode: kDuoModeInterpreter,
          seq: (result['seq'] as num?)?.toInt() ?? seq,
          spokenAt: spokenAt,
          sourceLang: myNative,
          pcmKey: pcmKey,
          deferTarget: true,
        ));
      } catch (error) {
        _lgDuo(
          '[INTERP-CALLABLE]',
          'submit_failed utterance=$utteranceId error=${error.runtimeType}',
        );
      }
    } else if (_useInterpWebrtc) {
      // 📨 [INTERP-DATA] 실시간 통로는 DataChannel이다. Firestore는 기록으로만
      //   남기고 **기다리지 않는다** — 기록이 느리다고 상대 목소리가 늦어지면
      //   안 된다는 것이 이 구조의 핵심이다.
      final String msgId = clipId;
      final DateTime sendStartedAt = DateTime.now();
      // 📮 payload를 **변수로 먼저 만든다.** 못 보내면 이것을 그대로 큐에
      //   넣고, 채널이 열릴 때 같은 것을 다시 민다 — `msgId`도 그대로다.
      final Map<String, dynamic> payload = <String, dynamic>{
        'msgId': msgId,
        'senderUid': _myUid,
        'senderRole': _myRole,
        'text': spoken,
        'srcLang': myNative,
        'duoMode': kDuoModeInterpreter,
        'seq': seq,
        'spokenAt': spokenAt.millisecondsSinceEpoch,
        'transcriptReadyAt': DateTime.now().millisecondsSinceEpoch,
        'sentAt': sendStartedAt.millisecondsSinceEpoch,
        if (originalVoiceId != null) kDuoOriginalVoiceId: originalVoiceId,
      };
      final bool sent = _interpCall?.sendData(payload) ?? false;
      // 🚫 못 보냈다고 Firestore로 갈아타지 않는다. 받는 쪽이 그 스냅샷을
      //   건너뛰므로 소용이 없고, 통로 고정 원칙도 깨진다.
      if (!sent) _queueInterpPendingSend(payload);
      DuoBrain.rememberContextLine('Me', spoken);
      _lgDuo(
          '[INTERP-DATA]',
          'send ok=$sent seq=$seq lang=$myNative len=${spoken.length} '
              'sendMs=${DateTime.now().difference(sendStartedAt).inMilliseconds} '
              'channelOpen=$_interpDataOpen');
      // 기록은 뒤에서 따로 간다. 실패해도 통화는 계속된다.
      unawaited(_uploadMyMessage(
        spoken,
        myNative,
        mode: kDuoModeInterpreter,
        seq: seq,
        spokenAt: spokenAt,
        originalVoiceId: originalVoiceId,
      ));
      unawaited(_saveHistoryMessage(
        '',
        spoken,
        'HOST',
        mode: kDuoModeInterpreter,
        seq: seq,
        spokenAt: spokenAt,
        sourceLang: myNative,
        pcmKey: pcmKey,
        deferTarget: true,
      ));
    } else {
      final DateTime uploadStartedAt = DateTime.now();
      await _uploadMyMessage(
        spoken,
        myNative,
        mode: kDuoModeInterpreter,
        seq: seq,
        spokenAt: spokenAt,
        originalVoiceId: originalVoiceId,
      );
      _lgDuo(
          '[INTERP-TURN]',
          'outgoing turn=$_duoConversationTurnCounter seq=$seq lang=$myNative '
              'len=${spoken.length} '
              'uploadMs=${DateTime.now().difference(uploadStartedAt).inMilliseconds}');

      if (!_isConversationActive || _turnCounter != currentTurnId) return;

      // 2. 히스토리 — 오리지널(내가 말한 대화 언어)만. 배울글(타겟)과 배울소리는
      //    공부방에서 만든다. 화면에는 아무것도 띄우지 않는다.
      await _saveHistoryMessage(
        '',
        spoken,
        'HOST',
        mode: kDuoModeInterpreter,
        seq: seq,
        spokenAt: spokenAt,
        sourceLang: myNative,
        pcmKey: pcmKey,
        deferTarget: true,
      );
    }

    // 내 발화는 앱이 소리 내지 않으므로 에코 목록에 넣을 이유가 없다.
    // 그래도 남겨 둔다 — 상대 폰의 TTS가 스피커폰으로 내 마이크에 되돌아오는
    // 경우가 있고, 그 문장은 내가 한 말과 같은 언어다.
    _rememberGenerated(spoken);

    // 🔵 always-on: 쿨다운도 대기 복귀도 없다. 마이크는 내내 열려 있고 다음
    //    말은 서버 VAD가 알아서 잡는다.
    if (_incomingQueue.isNotEmpty) _drainIncoming();
  }

  /// 💾 [ORIGIN-PCM] 이 발화의 소리를 복원이 끝날 때까지 남긴다.
  ///
  /// **발화 id를 그대로 열쇠로 쓴다.** Duo는 이미 `duo_direct_utt_7` 같은
  /// 이름으로 발화를 가리키고 있어서, 창고 전용 번호를 새로 매길 이유가 없다.
  /// 대화 기록의 `pcm_key`가 같은 값을 적으므로 둘이 어긋날 여지도 없다.
  ///
  /// 기다리지 않는다 — 통화도 전사도 창고를 기다릴 이유가 없다.
  void _stashDuoPcm(DuoSttResult result) {
    if (!_isDirectMode) {
      _originalVoiceUpload?.capture(result.utteranceId, result.utterance.pcm);
    }
    final ref = _myHistoryRef;
    // 이번 pending 보강은 Direct 전용이다. Interpreter의 기존 저장 시점과
    // 수명은 이 작업에서 바꾸지 않는다.
    if (ref == null && !_isDirectMode) return;
    final pcm = result.utterance.pcm;
    if (pcm.isEmpty) return;
    final write = OriginPcmStore.instance
        .putKeyed(ref?.id ?? '', result.utteranceId, pcm);
    if (ref == null) {
      _pendingDuoPcmWrite = write;
    } else {
      unawaited(write);
    }
  }

  // 🔍 [ORIGIN-RESTORE] **통화가 끝나는 자리에서 시작하지 않는다.**
  //
  //   서클톡·시나리오톡은 나가면서 복원을 걸지만 Duo는 다르다. 여기서는
  //   공유 정돈(`buildDuoCanonical`)이 이제 막 시작됐고, 그것이 개인 기록을
  //   갈아 끼우기 전에 복원이 먼저 돌면 **곧 덮일 글을 고치게 된다.**
  //
  //   그래서 Duo의 복원은 공부방이 연다 — canonical이 내 방에 적용된 것을
  //   확인한 뒤에(`chat_history_master._syncDuoCanonical`).
  //
  //   ⚠️ 공유 canonical 자체는 어느 쪽도 건드리지 않는다. 두 폰이 각자 자기
  //   소리로 자기 개인 기록만 손본다 — 상대 발화에는 `pcm_key`가 없어 손댈
  //   수도 없다.

  // 🆕 [채널 업로드] 내 원문을 duo_sessions/{roomId}/messages 에 기록
  //
  // mode/seq/spokenAt은 직접 대화에서만 채워진다(기존 통역 경로는 호출부가
  // 그대로라 필드가 붙지 않는다 — 기존 문서 모양을 깨지 않는다).
  /// 채널에 올린 문서 id를 돌려준다. **canonical이 개인 방 줄과 채널 원본을
  /// 잇는 고리라서** 이 값이 필요하다. 못 올렸으면 null.
  Future<String?> _uploadMyMessage(
    String raw,
    String srcLang, {
    String? mode,
    int? seq,
    DateTime? spokenAt,
    String? originalVoiceId,
    // 이 글자를 만든 PCM의 출처. 직접 대화만 채운다 —
    // [kDuoSttPcmSourceLocalMic]이 아니면 마이크가 아닌 소리를 전사한 것이다.
    String? sttSource,
    // 🌐 [TWO-LANG] 직접 대화에서 이 줄을 실제로 말한 언어.
    String? spokenLang,
  }) async {
    if (_duoSessionRef == null || raw.trim().isEmpty) return null;
    final startedAt = DateTime.now();
    try {
      // 🆕 내 메시지 doc id를 업로드 전에 _processedMsgIds에 선등록한다.
      //    → 리스너(605행)가 내 발화를 항상 스킵하므로, 내 글이 절대
      //      상대(SYSTEM/좌측) 말풍선으로 되돌아오지 않는다. 역할/계정 무관.
      final docRef = _duoSessionRef!.collection('messages').doc();
      _processedMsgIds.add(docRef.id);
      await docRef.set({
        'senderUid': _myUid,
        'senderRole': _myRole,
        'text': raw,
        'srcLang': srcLang,
        'createdAt': FieldValue.serverTimestamp(),
        if (mode != null) 'duoMode': mode,
        if (seq != null) 'seq': seq,
        if (spokenAt != null) 'spokenAt': spokenAt.millisecondsSinceEpoch,
        if (originalVoiceId != null) kDuoOriginalVoiceId: originalVoiceId,
        if (spokenLang != null && spokenLang.isNotEmpty)
          'spokenLang': spokenLang,
        // ↓ 직접 대화에서만 붙는다. 기존 통역 경로의 문서 모양은 그대로다.
        //   방 id는 경로에도 있지만, 상대 폰이 받은 글자 하나만 떼어 봐도
        //   어느 방·누구·무슨 소리에서 나왔는지 알 수 있어야 한다.
        if (sttSource != null && sttSource.isNotEmpty) ...<String, dynamic>{
          'sttSource': sttSource,
          'roomId': _duoSessionRef!.id,
        },
      });
      _lgDuo(
        '[DUO-NETWORK]',
        'operation=firestore_message_write status=ok '
            'elapsedMs=${DateTime.now().difference(startedAt).inMilliseconds}',
      );
      return docRef.id;
    } catch (e) {
      _lgDuo(
        '[DUO-NETWORK]',
        'operation=firestore_message_write status=failed '
            'elapsedMs=${DateTime.now().difference(startedAt).inMilliseconds} '
            'error=${e.runtimeType}',
      );
      unawaited(_probeDuoNetwork('message_write_failed'));
      return null;
    }
  }

  // 🆕 [상대 발화 리스너] 공유 채널 구독 → 상대(senderRole≠나) 메시지만 처리
  void _listenForCallableUtterances() {
    final ref = _duoSessionRef;
    if (ref == null) return;
    _utteranceSubscription?.cancel();
    _utterancesPrimed = false;
    _utteranceSubscription = ref
        .collection('utterances')
        .orderBy('seq')
        .snapshots()
        .listen((snapshot) {
      if (_isExiting || !mounted) return;
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['__utteranceDocId'] = doc.id;
        _callableUtterances[doc.id] = data;
      }
      if (!_utterancesPrimed) {
        var baseline = _callableLastConsumedTargetSeq;
        for (final data in _callableUtterances.values) {
          if (data['toUid']?.toString() != _myUid) continue;
          final seq = (data['seq'] as num?)?.toInt() ?? 0;
          if (seq > baseline) baseline = seq;
        }
        _callableLastConsumedTargetSeq = baseline;
        _utterancesPrimed = true;
      }
      if (mounted) setState(() {});
      unawaited(_drainCallableTts());
    });
  }

  List<Map<String, dynamic>> _callableIncomingInOrder() {
    final values = _callableUtterances.values
        .where((data) => data['toUid']?.toString() == _myUid)
        .where((data) =>
            ((data['seq'] as num?)?.toInt() ?? 0) >
            _callableLastConsumedTargetSeq)
        .toList();
    values.sort((a, b) => ((a['seq'] as num?)?.toInt() ?? 0).compareTo(
          (b['seq'] as num?)?.toInt() ?? 0,
        ));
    return values;
  }

  Future<void> _drainCallableTts() async {
    if (_callableTtsDraining || !_useInterpCallable) return;
    _callableTtsDraining = true;
    try {
      while (!_isExiting && mounted) {
        final pending = _callableIncomingInOrder();
        if (pending.isEmpty) break;
        final data = pending.first;
        final id = data['__utteranceDocId']?.toString() ?? '';
        final status = data['status']?.toString() ?? '';
        final seq = (data['seq'] as num?)?.toInt() ?? 0;
        if (id.isEmpty || seq <= 0) break;
        if (_callableTtsReserved.contains(id)) break;
        if (status == 'processing') break;
        if (status == 'failed') {
          _callableLastConsumedTargetSeq = seq;
          continue;
        }
        if (status != 'ready') break;
        final targetText = data['targetText']?.toString().trim() ?? '';
        if (targetText.isEmpty) {
          _callableLastConsumedTargetSeq = seq;
          continue;
        }
        _callableTtsReserved.add(id);
        var playbackStarted = false;
        await _speakPartner(
          targetText,
          onPlaybackStart: () {
            playbackStarted = true;
            if (seq > _callableLastConsumedTargetSeq) {
              _callableLastConsumedTargetSeq = seq;
            }
            unawaited(_saveHistoryMessage(
              '',
              targetText,
              'SYSTEM',
              mode: kDuoModeInterpreter,
              seq: seq,
              sourceLang: _myListenLang(),
              deferTarget: true,
              partnerOriginText: data['sourceText'] as String?,
              partnerOriginLang: data['sourceLanguage'] as String?,
              originalVoiceId: id,
            ));
          },
        );
        if (!playbackStarted) {
          _callableTtsReserved.remove(id);
          break;
        }
      }
    } finally {
      _callableTtsDraining = false;
    }
  }

  void _listenForMessages() {
    if (_duoSessionRef == null) return;
    if (_useInterpCallable && !_isDirectMode) {
      _listenForCallableUtterances();
      return;
    }
    // 🔀 [INTERP-TRANSPORT] **스냅샷을 보기 전에** 통로를 박는다. 리스너는
    //   마이크보다 먼저 붙으므로, 여기서 안 박으면 첫 상대 발화를 빌드 타임
    //   기본값으로 판단하게 된다 — 그 값이 Remote Config와 다르면 그 한 건이
    //   두 번 읽히거나 사라진다.
    _pinInterpTransport('listen_messages');
    _messageSubscription?.cancel();
    _messagesPrimed = false;
    _messageSubscription = _duoSessionRef!
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .listen((snap) {
      if (_isExiting || !mounted) return;

      // 첫 스냅샷: 기존 메시지는 '이미 본 것'으로 처리만 하고 렌더하지 않음 (replay 방지)
      if (!_messagesPrimed) {
        for (final d in snap.docs) {
          _processedMsgIds.add(d.id);
        }
        _messagesPrimed = true;
        return;
      }

      for (final change in snap.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        final doc = change.doc;
        if (_processedMsgIds.contains(doc.id)) continue;
        _processedMsgIds.add(doc.id);

        final raw = doc.data();
        if (raw == null) continue;
        // canonical이 개인 방 줄을 찾으려면 채널 문서 id가 끝까지 따라가야 한다.
        final data = <String, dynamic>{...raw, '__channelMsgId': doc.id};

        final String msgRole = data['senderRole']?.toString() ?? '';
        if (msgRole == _myRole) continue; // 내가 올린 것 — 이미 로컬 렌더됨, 스킵

        // 📡 [INTERP-WEBRTC] 새 통역 경로에서는 이 채널이 **기록용일 뿐**이다.
        //   실제 전달은 DataChannel이 한다. 여기서 다시 큐에 넣으면 같은
        //   발화를 두 번 번역하고 두 번 읽는다.
        //   (직접 대화는 어느 경우에도 이 문을 지난다 — 거기 글자는 이 채널로만 온다)
        if (_useInterpWebrtc && !_isDirectMode) {
          _lgDuo('[INTERP-DATA]',
              'firestore_skipped reason=webrtc_transport seq=${data['seq'] ?? -1}');
          continue;
        }

        if (_billingStarted)
          _noteDuoBillingActivity('duo_message_received');
        _enqueueIncoming(data);
      }
    }, onError: (Object error, StackTrace stackTrace) {
      _lgDuo(
        '[DUO-NETWORK]',
        'operation=message_stream status=failed error=${error.runtimeType}',
      );
      unawaited(_probeDuoNetwork('message_stream_error'));
    });
  }

  // 🆕 상대 메시지 순차 처리 큐 (음성 겹침/순서 꼬임 방지)
  void _enqueueIncoming(Map<String, dynamic> data) {
    _incomingQueue.add(data);
    _drainIncoming();
  }

  /// 상대 메시지를 **한 번에 하나씩** 처리한다. 재생이 겹치지 않는 근거는
  /// 이 while 루프의 직렬성이다(`_handleIncomingMessage`를 await한다).
  ///
  /// 🔵 always-on: 예전에는 여기서 `_duoState != 'idle'`이면 큐를 멈췄다.
  /// 마이크가 세션 내내 열려 있는 지금 그 조건을 두면 **내가 말하는 동안
  /// 상대 말이 큐에 갇힌 채 영영 안 나온다** — 내 마이크 사정으로 상대 턴을
  /// 막지 않는다. 내 마이크는 재생 구간에 게이트로만 닫힌다.
  /// 🗣️ [INTERP-YIELD] **지금 내가 말하는 중인가.**
  ///
  /// 참이면 상대 음성을 재생하지 않고 큐에 둔다. 재생을 시작하면 게이트가
  /// 닫히고(`_closeInterpGate`), 그 순간 진행 중이던 내 발화가
  /// `flush_on_close`로 강제 확정돼 **문장이 통째로 찢어지기 때문**이다.
  ///
  /// 2026-09-03 실기기 실측 — 영어 한 문장이 이렇게 갈라졌다:
  ///   11:48:12  speech_started            내가 말하기 시작
  ///   11:48:15  partner=playing           상대 번역 재생 시작
  ///   11:48:18  flush_on_close            말하던 중에 마이크가 닫힘
  ///   → 74자 + 57자 + 5자 세 조각이 각각 따로 올라가 각각 번역됐다.
  ///
  /// 판단은 전사 파이프라인의 [DuoSttPipeline.isUserSpeaking]
  /// 하나만 본다(`speech_started` 뒤 `committed` 전). `hasPendingUtterance`는
  /// 쓰지 않는다 — 그건 "전사 대기 중"까지 포함해서, 이미 말을 마친 뒤에도
  /// 참이라 상대 음성이 필요 이상으로 늦어진다.
  ///
  /// 🚫 직접 대화에는 걸지 않는다. 그쪽 `_handleIncomingMessage`는 History에
  ///   글자만 적고 소리를 내지 않으므로 미룰 이유가 없고, 미루면 저장만 늦는다.
  bool get _shouldYieldIncomingToMySpeech {
    if (_isDirectMode) return false;
    final stt = _interpStt;
    return stt != null && stt.isUserSpeaking;
  }

  Future<void> _drainIncoming() async {
    if (_isDrainingIncoming) return;
    _isDrainingIncoming = true;
    while (_incomingQueue.isNotEmpty) {
      // 🗣️ 내가 말하는 중이면 **꺼내지 않고** 멈춘다. 큐에 그대로 남으므로
      //   순서도 내용도 잃지 않는다. 내 발화가 확정되면
      //   `onUtteranceCommitted`가 이 함수를 다시 부른다.
      if (_shouldYieldIncomingToMySpeech) {
        _lgDuo('[INTERP-YIELD]',
            'deferred queued=${_incomingQueue.length} reason=user_speaking');
        break;
      }
      final data = _incomingQueue.removeAt(0);
      await _handleIncomingMessage(data);
    }
    _isDrainingIncoming = false;
  }

  /// 상대 발화가 무슨 언어인지. **적혀 온 값 → 글자 → 세션 문서 → 내 대화 언어**
  /// 순으로 본다.
  ///
  /// 예전에는 값이 없으면 곧장 'English'로 넘겨짚었다. 그 넘겨짚은 값이 마침
  /// 내 **배울 언어**이면 "상대가 배울 언어로 말했다"로 읽혀, 상대 원문이
  /// 배울글 자리에 그대로 실린다. 마지막 자리는 내 대화 언어다 — 모르면
  /// "배울 언어"라고 말하지 않는다.
  String _resolvePartnerSrcLang(Map<String, dynamic> data, String raw) {
    final String declared = (data['srcLang'] ?? '').toString().trim();

    // 글자가 확정되면 선언보다 우선이다. 상대가 로비에 영어라고 적어 두고
    // 한국어로 말하면 `srcLang='English'`가 실려 오는데, 그 값을 그대로
    // 저장하면 내 배울 언어(English)와 같아져 공부방이 "번역할 게 없다"고
    // 본다. 공부방도 같은 규칙으로 읽는다(`_sourceLangForMessage`).
    //
    // ⚠️ **단, 짧은 글자로는 선언을 뒤집지 않는다.**
    //   `detectOriginScript`의 문턱은 4글자다. 그건 **자기 전사문**을 볼 때의
    //   기준이고(그때는 달리 믿을 근거가 없다), 여기서는 상대가 실어 보낸
    //   선언값이라는 더 나은 근거가 이미 있다.
    //
    //   2026-09-03 실기기: 호스트(ORIGIN=English)의 9글자 발화가 아주 작게
    //   말해져(rmsDbfs=-40.7) 전사기가 한글을 뱉었고, 게스트가 그걸 한국어로
    //   확정해 `same=true`로 읽었다. 그래서 **번역을 통째로 건너뛰고 원문을
    //   한국어 목소리로 읽었다** — 유저에게는 "짧은 말이 전달 안 된다"로 보였다.
    //   같은 통화의 19·109글자 발화는 정상이었다.
    if (raw.trim().length >= kDuoSrcLangOverrideMinChars || declared.isEmpty) {
      final verdict = detectOriginScript(raw);
      if (verdict.decisive && verdict.language != null) {
        return verdict.language!;
      }
    }
    if (declared.isNotEmpty) return declared;
    final String partner = (_partnerChatLang ?? '').trim();
    if (partner.isNotEmpty) return partner;
    return _myNative();
  }

  // 🆕 [상대 발화 처리] 원문을 내 언어쌍으로 통역 → 좌측 말풍선 + 내 타겟 TTS
  Future<void> _handleIncomingMessage(Map<String, dynamic> data) async {
    if (!mounted || _isExiting) return;
    final String raw = data['text']?.toString() ?? '';
    if (raw.trim().isEmpty) return;
    final String srcLang = _resolvePartnerSrcLang(data, raw);
    // 🌐 [SRC-LANG] 무엇을 근거로 이 언어를 골랐는지 남긴다. 번역을 건너뛰는
    //   판단(`same=true`)이 여기서 갈리므로, 틀렸을 때 이 한 줄이 유일한
    //   단서다. **글자는 싣지 않는다** — 길이와 근거만 남긴다.
    _lgDuo(
        '[SRC-LANG]',
        'resolved=$srcLang declared=${(data['srcLang'] ?? '').toString()} '
            'len=${raw.trim().length} '
            'overrideAllowed=${raw.trim().length >= kDuoSrcLangOverrideMinChars}');
    // 세션 문서에 언어가 없던 옛 방을 위한 폴백.
    _notePartnerChatLang(srcLang, 'message');

    // 🆕 [직접 대화] 상대 목소리는 이미 릴레이로 실시간 재생됐다. 여기 오는 건
    // 그 발화의 전사문뿐이므로 번역·TTS·말풍선 없이 History에만 남긴다.
    if (_isDirectMode) {
      final int? seq = (data['seq'] as num?)?.toInt();
      final int? spokenMs = (data['spokenAt'] as num?)?.toInt();
      await _saveHistoryMessage(
        '',
        raw.trim(),
        'SYSTEM',
        mode: kDuoModeDirect,
        channelMsgId: data['__channelMsgId']?.toString(),
        seq: seq,
        spokenAt: spokenMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(spokenMs),
        speakerUid: data['senderUid']?.toString(),
        // 상대 줄에도 방에서의 자리와 소리 출처를 그대로 옮긴다. 상대 글자는
        // **상대 단말의 마이크**에서 나온 것이지 내가 받은 PCM에서 나온 것이
        // 아니라는 사실이 내 기록에도 남아야 한다.
        speakerRole: data['senderRole']?.toString(),
        sttSource: data['sttSource']?.toString(),
        // 상대가 말한 언어. 🌐 [TWO-LANG] 상대 폰이 가려 실어 보낸
        //   `spokenLang`이 있으면 그것이 우선이다(배울 언어를 섞어 말한 줄).
        sourceLang: (data['spokenLang'] ?? '').toString().trim().isNotEmpty
            ? data['spokenLang'].toString().trim()
            : srcLang,
      );
      return;
    }

    // 🔵 always-on: 여기서 마이크를 닫지 않는다. 번역이 도는 동안에는 아직
    //   소리가 나지 않으므로 내 말은 계속 받는다. 게이트는 실제로 소리를 내는
    //   [_speakPartner]가 그 직전에 닫는다 — 마이크가 막히는 구간을 재생
    //   구간으로만 좁히기 위해서다.
    _setInterpPartnerPhase(InterpPartnerPhase.translating);

    final String myNative = _myListenLang();
    ++_duoConversationTurnCounter;

    // 대화 중에는 **내 대화 언어**로 듣는다. 배울 언어는 공부방이 맡는다.
    //
    // 상대가 이미 내 대화 언어로 말했으면 번역할 것이 없다 — GPT 왕복을
    // 통째로 건너뛴다(첫 토큰까지만 0.6~1.4초가 걸리던 자리다).
    // 선언보다 글자가 우선이다. 상대가 로비에 적어 둔 언어와 다른 언어로
    // 말하면 여기서 한국어를 한국어로 옮기는 헛돌이가 돈다.
    final bool sameLang =
        _isSameChatLang(srcLang, myNative) || textIsLanguage(raw, myNative);

    // ⏱️ [INTERP-LATENCY] 이 턴의 시각표. 두 경로가 같은 자를 쓴다.
    final lat = DuoInterpLatency(
      turnId: 'duo-partner-${_interpTtsTurnSeq + 1}',
      path: kDuoInterpStreamingTts && !sameLang ? 'stream' : 'blocking',
      translationModel: sameLang ? '' : kDuoLiveTranslationModel,
      remoteSpeechStarted: _duoEpochDateTime(data['spokenAt']),
      remoteTranscriptReady: _duoEpochDateTime(data['transcriptReadyAt']),
      remoteSent: _duoEpochDateTime(data['sentAt']),
    )..sameLangSkip = sameLang;
    _interpLatency = lat;

    // 🌊 [INTERP-STREAM] 번역을 흘려 받으며 구절이 완성되는 대로 읽는다.
    //   같은 언어면 번역 자체가 없으므로 이 경로로 오지 않는다(지시 12번).
    if (kDuoInterpStreamingTts && !sameLang) {
      await _handleIncomingStreaming(data, raw, srcLang, myNative, lat);
      return;
    }

    String spoken = raw.trim();
    if (!sameLang) {
      lat.translationRequestStart = DateTime.now();
      final translated = await DuoBrain.translateForSpeech(
        key: _openAiKey,
        text: raw,
        srcLang: srcLang,
        toLang: myNative,
      );
      lat.translationComplete = DateTime.now();
      DuoBrain.rememberContextLine('Partner', raw);
      // ⚠️ **원문을 그대로 재생하지 않는다.** 예전에는 "못 알아들을지언정
      //   원문이라도 남기는 편이 낫다"고 보고 raw를 그대로 읽었다. 그런데
      //   raw는 상대의 언어이고 TTS 목소리는 내 언어다 — 한국어 문장을
      //   영어 목소리로 읽는 소리가 났다. 실기기에서 두 세션 연속 나왔고
      //   게스트 쪽에서는 **받은 첫 마디**가 이것이었다(2026-09-01).
      //   재시도까지 빈 응답이면 이 발화는 옮길 수 없다는 뜻이고, 틀린
      //   언어로 읽는 것보다 이 턴을 접는 편이 낫다.
      //
      // 📝 **그렇다고 글자까지 버리지는 않는다.** 소리를 못 내는 것과 말이
      //   없었던 것으로 하는 것은 다르다. 2026-09-04 실기기에서 게스트의
      //   5글자 발화(seq=2)가 이 자리에서 통째로 사라졌다 — 게스트 폰에는
      //   있고 호스트 폰에는 없었다.
      //
      //   원문 자리에 **상대 언어 그대로** 넣고 `sourceLang`에 그 언어를
      //   적는다. 직접 대화가 상대 발화를 저장하는 모양과 같다. 그러면
      //   공부방이 "이건 내 언어가 아니다"를 알고 제대로 옮긴다 — 예전에
      //   걱정하던 '한국어가 배울글 자리에 앉는' 길이 아니다.
      if (translated == null || translated.trim().isEmpty) {
        _lgDuo(
            '⚠️ [INTERP-TRANSLATE]',
            'failed src=$srcLang to=$myNative rawLen=${raw.trim().length} '
                '— 재생은 접고 글자만 남긴다');
        _setInterpPartnerPhase(InterpPartnerPhase.idle);
        await _saveUntranslatedIncoming(data, raw, srcLang, 'translate_failed');
        return;
      }
      spoken = translated.trim();
    }
    _lgDuo('[INTERP-TURN]',
        'incoming src=$srcLang mine=$myNative same=$sameLang gptCalls=${sameLang ? 0 : 1}');
    // 🔬 [DUO-DIAG] 내가 실제로 **들은 문장**. 통역은 화면에 말풍선을 만들지
    //   않으므로, 상대 말이 내 언어로 무엇이 되어 도착했는지가 여기 말고는
    //   어디에도 안 남는다. 진단 빌드에서만 찍는다 — 대화 내용이라 release
    //   에서는 한 글자도 나가지 않는다(`_lgDuoDev`).
    _lgDuoDev('[INTERP-HEARD]', 'src=$srcLang text="$spoken"');

    if (!mounted || _isExiting) return;

    // 상대 말은 소리로만 전한다 — 화면에 말풍선을 만들지 않는다.
    // 히스토리 — 원문 자리에는 내가 들은 말(내 대화 언어)을 넣는다.
    // 상대가 말한 언어가 마침 내 배울 언어면 그 원문이 곧 배울 문장이므로
    // 타겟까지 여기서 채운다. 번역의 번역이 아니라 상대가 실제로 한 말이
    // 배울글이 되고, 공부방이 API를 부를 일도 없다.
    //   ⚠️ 선언만 믿지 않는다. 글자가 배울 언어와 어긋나면 배울글로 싣지
    //   않고 예전처럼 공부방에 넘긴다 — 한국어가 배울글 자리에 앉는 길이다.
    // 📝 원문은 **수정이 끝나기 전까지 히스토리에 앉히지 않는다.** 상대가 말한
    //   언어가 마침 내 배울 언어일 때 그 원문을 그대로 배울글로 싣던 길이
    //   있었다. 공부방이 API를 부를 일이 없다는 이점 때문이었는데, 그러면
    //   한 줄에 원문과 번역이 나란히 떠서 어느 쪽이 내가 들은 말인지를
    //   읽는 사람이 못 가린다(2026-09-11 실기기, 게스트 폰).
    //
    //   본문은 언제나 **내가 들은 말 하나뿐**이다. 배울글 자리는 복원·수정이
    //   끝난 뒤에 채운다.
    //
    //   ⚠️ 원문을 **버리는 것은 아니다.** `partner_origin_text`에 그대로 남긴다 —
    //   저장과 표시를 갈라 두는 것이지, 예전처럼 표시 문제를 데이터를 지워서
    //   푸는 길로 돌아가지 않는다(위 [ORIGIN 보존] 주석).
    await _saveHistoryMessage(
      '',
      spoken,
      'SYSTEM',
      mode: kDuoModeInterpreter,
      // 상대가 실어 보낸 순서 정보를 그대로 옮긴다. 없으면(옛 방) 생략된다.
      seq: (data['seq'] as num?)?.toInt(),
      spokenAt: (data['spokenAt'] as num?) == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (data['spokenAt'] as num).toInt()),
      sourceLang: myNative,
      deferTarget: true,
      // 화면에는 안 떠지만 기록에는 남는다.
      partnerOriginText: raw,
      partnerOriginLang: srcLang,
      originalVoiceId: data[kDuoOriginalVoiceId]?.toString(),
    );

    // 🔇 [ECHO] 앱이 소리 낼 문장을 기억해 둔다. 스피커폰에서 이 소리가
    //   마이크로 되돌아오면 내 발화로 오인되는데, 이제 나와 같은 언어라
    //   언어만으로는 구분되지 않는다.
    _rememberGenerated(spoken);
    // 📢 [PARTNER-ECHO] 같은 문장을 상대에게도 건넨다. 내 스피커 소리가
    //   상대 마이크로 들어가도 상대가 그것을 알아보고 버릴 수 있게.
    //   ⚠️ **재생이 실제로 도는 갈래는 여기다.** 위 `path=stream` 쪽에도
    //   같은 줄이 있지만 실기기 로그에는 그 갈래가 안 나온다
    //   (2026-09-04: `incoming ... gptCalls=1`에 `path=stream`이 없다).
    _announceSpokenToPartner(spoken);
    if (_isConversationActive && !_isExiting) {
      // 게이트 열고 닫기는 `_speakPartner` 안에 있다. 재생이 어떻게 끝나든
      // 거기서 재개 예약까지 걸고 돌아온다.
      await _speakPartner(spoken);
    }
    _setInterpPartnerPhase(InterpPartnerPhase.idle);
    // ⏱️ 기존 경로도 **같은 자로** 잰다. 그래야 A/B가 성립한다.
    lat.lastPlaybackComplete = DateTime.now();
    _lgDuo('⏱️ [INTERP-LATENCY]', lat.summary());
  }

// ============================================================================
  // 📦 [6. 데이터베이스 (DB)]
  // 히스토리 저장. 화면에 글자를 띄우지 않으므로 스크롤 제어가 없다.
  // ============================================================================

  /// 🔴 [DUO-LIVE] 직접 대화의 상태 문구. 연결은 자동이라 유저가 할 일이
  /// 없고, 그래서 화면은 "지금 왜 소리가 안 가는지"를 말해 줘야 한다.
  String _pttLabel() {
    if (!_directCallActive) {
      if (_directStarting) return modePickerTextForSystemUi()['connecting']!;
      // 상대가 없으면 기다리는 게 정상이다 — 실패가 아니다.
      if (!_hasConversationPartner)
        return modePickerTextForSystemUi()['waiting']!;
      return _surfaceCopy['interpReconnecting'];
    }
    if (_directMuted) return extraUi('muted');
    if (!_relayConnected || !_micActive || !_directPcmFlowing) {
      return modePickerTextForSystemUi()['connecting']!;
    }
    if (!_partnerRelayConnected) return modePickerTextForSystemUi()['waiting']!;
    // 전사가 끊겨도 통화는 계속된다. 다만 불빛과 Live는 소리·녹음·글자가
    // 모두 가능할 때만 표시해야 한다.
    return _directReady ? extraUi('live') : extraUi('liveNoRecord');
  }

  /// 🔵 [INTERP-LIVE] 만능 통역 상태등의 문구.
  ///
  /// **[_interpReady]와 어긋나면 안 된다.** "대화를 시작하세요"는 오직
  /// 게이트가 실제로 열려 있을 때만 나온다.
  String _interpStatusLabel() {
    if (_isExiting) return _surfaceCopy['interpEnding'];
    if (!_hasConversationPartner) {
      return _interpMicPhase == InterpMicPhase.ended
          ? _surfaceCopy['interpPartnerLeft']
          : _surfaceCopy['interpWaitingPartner'];
    }
    // 🔁 소켓이 끊겨 다시 붙는 중이면 그 사실을 먼저 말한다. 마이크는 열려
    //   있고 재연결도 돌고 있으므로 "준비 중"이라고 적으면 유저가 멈춘 줄 안다.
    if (_interpSttReconnecting) return _surfaceCopy['interpReconnecting'];
    if (_interpStartFailed) {
      // 재시도가 예약돼 있으면 "실패"가 아니라 "다시 붙는 중"이다.
      return _interpRetryTimer != null
          ? _surfaceCopy['interpRetrying']
          : _surfaceCopy['interpMicFailed'];
    }
    if (_isAiDuo) {
      final ko = appUiLanguageCode() == 'ko';
      if (_interpPartnerPhase == InterpPartnerPhase.playing) {
        return _surfaceCopy['aiPlaying'];
      }
      if (_aiDuoTurnBusy) return extraUi('aiReplying');
      if (_aiDuoReplyUnavailable) {
        return extraUi('aiReplyFailed');
      }
      final quietAt = _aiDuoQuietSpeechAt;
      if (_interpReady &&
          quietAt != null &&
          DateTime.now().difference(quietAt) < const Duration(seconds: 15)) {
        return extraUi('speakCloser');
      }
      if (_interpReady) {
        if (widget.aiBoardSession?.hadVoice == false) {
          return extraUi('aiConversation') + ' · ' + extraUi('youSpeakFirst');
        }
        return extraUi('listening');
      }
    }
    if (_interpPartnerPhase == InterpPartnerPhase.playing) {
      return _surfaceCopy['interpRelaying'];
    }
    if (_interpReady) return _surfaceCopy['interpReady'];
    return _surfaceCopy['interpPreparing'];
  }

  /// 지금 통화의 방 id. 호스트·게스트 어느 경로로 들어왔든 하나로 모은다.
  String? get _currentRoomId {
    final id = _duoSessionRef?.id ??
        widget.roomId ??
        _pendingJoinRoomId ??
        (FFAppState().duoRoomId.isNotEmpty ? FFAppState().duoRoomId : null);
    return (id == null || id.isEmpty) ? null : id;
  }

  Future<void> _ensureHistoryRef() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_myHistoryRef == null && user != null) {
      _myHistoryRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('chat_history')
          .doc();
      await _myHistoryRef!.set({
        'created_at': FieldValue.serverTimestamp(),
        'last_active': FieldValue.serverTimestamp(),
        'last_message_time': FieldValue.serverTimestamp(),
        'room_name': "Duo Connect Mode",
        'is_pinned': false,
        'msg_count': 0,
        // 세션 생성 당시 언어 식별값 보존(History 동일 언어 판정용)
        // 🌐 [HISTORY-LANG] 로비값을 그대로 박지 않는다. 이 값은 히스토리가
        //   **어느 언어에서 배울글을 만들지**를 정하는 값이라, 통역이 실제로
        //   쓰는 언어(`_myNative`)와 반드시 같아야 한다. 어긋나면 원문이
        //   배울글 자리에 그대로 복사된다.
        //   방을 만든 뒤에 언어 확인 창에서 설정을 바꾸면
        //   `_syncHistoryRoomLanguages`가 이 두 줄을 다시 맞춘다.
        'native_lang': _myNative(),
        'target_lang': _myTarget(),
        // 🔗 이 방이 어느 통화였는지. **이 값이 있어야 나중에 공유 결과를
        //   찾아 옮길 수 있다.** 게스트는 입장 순서 때문에 이 시점에 아직
        //   없을 수 있어, 종료 때 한 번 더 채운다.
        if (_currentRoomId != null) kDuoRoomIdField: _currentRoomId,
        // 🏷️ 어느 방식의 통화였나. 두 방식은 같은 이름(`Duo Connect Mode`)으로
        //   저장되지만 **남는 글이 다르다** — 직접 대화는 두 사람이 실제로 한
        //   말이고, 만능 통역은 내가 들은 번역문이다. 히스토리 목록이 이 값을
        //   보고 Replay가 붙는 방을 가린다.
        kDuoModeField: _effectiveDuoMode,
        'duo_requested_mode': _duoMode,
        if (_duoResolutionReason != null)
          'duo_resolution_reason': _duoResolutionReason,
        // 📝 새 방은 검수 대기다. 공부방 첫 화면에서 사용자가 원문을 확정해야
        //   배울글·연습 자료가 만들어진다.
        ...historyDraftSeed(),
      });
      // 첫 발화가 방 문서보다 먼저 끝났다면 pending에 저장돼 있다. 쓰기 완료를
      // 기다린 뒤 옮겨야 pending 디렉터리 삭제와 파일 쓰기가 경합하지 않는다.
      await _pendingDuoPcmWrite;
      await OriginPcmStore.instance.adoptPending(_myHistoryRef!.id);
      BillingTicker.instance.setSessionIdentifiers(
        sessionDocId: _myHistoryRef?.id,
        roomId: _duoSessionRef?.id ?? widget.roomId ?? _pendingJoinRoomId,
      );
    }
  }

  /// 히스토리 메시지 한 줄.
  ///
  /// **듀오 두 방식이 같은 규칙을 쓴다.** 대화 중에는 각자 자기 대화 언어로
  /// 말하고 들을 뿐이고, 배울 언어(타겟)는 히스토리를 열 때 그 방의
  /// `target_lang`으로 만든다 — 나머지 세 모드와 같다.
  /// (chat_history_master의 `_scheduleMissingTargetGeneration`이 받는다)
  ///
  /// ⚠️ 예전에는 예외가 하나 있었다 — 상대가 말한 언어가 마침 내 배울
  /// 언어와 같으면 그 원문을 `target`에 실어 `deferTarget`을 끓는 길이다.
  /// 공부방이 API를 부를 일이 없다는 이점 때문이었는데, 그러면 한 줄에
  /// 원문과 번역이 나란히 떠서 어느 쪽이 내가 들은 말인지를 못 가린다.
  /// 2026-09-11 실기기에서 걸러 걷어냈다. 지금은 **수정이 끝나기 전까지
  /// 본문은 내가 들은 말 하나뿐**이고, 상대 원문은 화면이 안 읽는
  /// `partner_origin_text`에 따로 남는다.
  Future<void> _saveHistoryMessage(
    String target,
    String original,
    String role, {
    String? mode,
    int? seq,
    DateTime? spokenAt,
    String? speakerUid,
    // 방에서의 자리('HOST'/'GUEST'). 첫 인자 [role]과 다르다 — 그쪽은
    // **내 히스토리에서 누구 줄인가**(내 말이면 HOST, 상대 말이면 SYSTEM)라서
    // 두 사람의 기록이 같은 발화에 서로 다른 값을 갖는다. 이 값은 양쪽이 같다.
    String? speakerRole,
    // 이 글자를 만든 PCM의 출처. 직접 대화는 언제나 로컬 마이크다.
    String? sttSource,
    // 💾 이 줄의 소리를 가리키는 열쇠(발화 id). **내 마이크에서 나온 줄에만
    //   있다.** 상대 발화는 그 폰이 전사해 글자만 건너오므로 비어 있고,
    //   그래서 복원이 남의 말을 소리 없이 고치는 일이 생기지 않는다.
    String? pcmKey,
    String? sourceLang,
    bool? deferTarget,
    // 🗄️ 상대가 **실제로 말한 원문**과 그 언어. 화면은 이 칸을 읽지
    //   않는다 — 저장과 표시를 갈라 둔다. 복원·수정·학습문 생성이
    //   나중에 이걸 가져다 쓴다.
    String? partnerOriginText,
    String? partnerOriginLang,
    String? originalVoiceId,
    // 🔗 이 줄이 나온 채널 원본 문서 id. canonical이 이 값으로 개인 방 줄을
    //   찾아 결과를 옮긴다. 없으면 그 줄은 canonical 적용에서 빠진다.
    String? channelMsgId,
  }) async {
    // 호출부가 명시하지 않으면 예전 규칙(직접 대화만 미룸)을 그대로 따른다.
    final bool defer = deferTarget ?? (mode == kDuoModeDirect);
    // 타겟을 미루는 줄은 원문이 본문이다. 아니면 타겟이 본문이다.
    if (defer ? original.trim().isEmpty : target.trim().isEmpty) return;
    if (_discardReportedCall) return;
    // 방을 나간 뒤 늦게 도착한 전사가 지워진 히스토리를 되살리지 않게 막는다.
    if (_isExiting && !(mode == kDuoModeDirect && _directFlushing)) {
      _lgDuo('[HISTORY]', 'save_skipped reason=exiting role=$role');
      return;
    }
    await _ensureHistoryRef();
    if (_myHistoryRef == null) return;
    try {
      await _myHistoryRef!.collection('messages').add({
        'role': role,
        'translated_text': defer ? '' : target,
        // 🔤 [ORIGIN 보존] **언어 조합과 무관하게 실제 발화를 그대로 남긴다.**
        //
        //   예전에는 ORIGIN == TARGET일 때 이 자리를 빈 문자열로 저장했다.
        //   히스토리 화면의 "비어 있으면 안 그림" 규칙을 이용해 자막을 한 줄만
        //   보이게 하려던 것인데(2026-06-06 `6b30e66b`), **표시 문제를 저장
        //   데이터를 지워서 푼 것**이라 원문이 어디에도 남지 않았다.
        //
        //   같은 편법이 여러 모드에 들어갔다가 `88dc179e`(2026-08-02)에서
        //   Roleplay·Anyone은 걷어냈고 Duo만 남아 있었다. 이제
        //   그 셋과 같은 모양으로 맞춘다. 중복 표시를 피하는 일은 표시 계층이
        //   한다 — 히스토리는 방 문서의 `native_lang`/`target_lang`으로 이미
        //   동일 언어를 판정한다(`chat_history_master._recordSameLang`).
        //
        //   ⚠️ `translated_text`의 `defer`는 그대로 둔다. 그쪽은 편법이 아니라
        //   "배울글은 공부방이 만든다"는 실제 정책이다.
        'original_text': original,
        'created_at': FieldValue.serverTimestamp(),
        // ↓ 듀오에서만 붙는 필드. 다른 모드의 문서 모양은 그대로다.
        //   `duo_mode`는 지금 읽는 곳이 없지만, 두 방식이 한 컬렉션에 섞이므로
        //   나중에 "어느 방식에서 생긴 줄인지"를 데이터만 보고 가릴 수 있어야 한다.
        if (mode != null) 'duo_mode': mode,
        if (seq != null) 'speaker_seq': seq,
        if (spokenAt != null) 'spoken_at_ms': spokenAt.millisecondsSinceEpoch,
        if (speakerUid != null && speakerUid.isNotEmpty)
          'speaker_uid': speakerUid,
        if (speakerRole != null && speakerRole.isNotEmpty)
          'speaker_role': speakerRole,
        // `source_lang`(말한 언어)과 다른 축이다. 이쪽은 **소리의 출처**다.
        if (sttSource != null && sttSource.isNotEmpty) 'stt_source': sttSource,
        // 발화자마다 말한 언어가 다르다(내 ORIGIN ≠ 상대 ORIGIN). 나중에
        // 타겟을 만들 때 출발 언어를 추측하지 않도록 줄마다 남긴다.
        if (sourceLang != null && sourceLang.isNotEmpty)
          'source_lang': sourceLang,
        if (channelMsgId != null && channelMsgId.isNotEmpty)
          'channel_msg_id': channelMsgId,
        // 🗄️ 표시용이 아니다. 어느 렌더러도 이 칸을 읽지 않는다 —
        //   수정·확정 단계가 원문을 찾을 때만 쓴다.
        if (partnerOriginText != null && partnerOriginText.trim().isNotEmpty)
          'partner_origin_text': partnerOriginText.trim(),
        if (partnerOriginLang != null && partnerOriginLang.isNotEmpty)
          'partner_origin_lang': partnerOriginLang,
        if (originalVoiceId != null) kDuoOriginalVoiceId: originalVoiceId,
        // 💾 내 마이크에서 나온 줄에만 붙는다. 이 칸이 곧 "복원해도 되는
        //   줄"이라는 표시다.
        if (pcmKey != null && pcmKey.trim().isNotEmpty)
          kMessagePcmKeyField: pcmKey.trim(),
      });
      _historyMessageCount++;
      // Validated incoming transcript, not local transcript or UI/system copy.
      if (role == 'SYSTEM' &&
          seq != null &&
          (speakerRole == 'HOST' ||
              (partnerOriginText?.trim().isNotEmpty ?? false)) &&
          original.trim().isNotEmpty) {
        _humanBoardPreference()?.markSavedRemoteSpeech();
      }
      // 나갈 때 만들 한 줄 요약의 재료. 화면에 쓰지 않으므로 그리지 않는다.
      // 저장에 성공한 줄만 담아 실제 히스토리와 어긋나지 않게 한다.
      _rememberSummaryLine(role, defer ? original : target);
      await _myHistoryRef!.update({
        'last_message': defer ? original : target,
        'last_active': FieldValue.serverTimestamp(),
        'last_message_time': FieldValue.serverTimestamp(),
        'msg_count': FieldValue.increment(1),
      });
    } catch (e) {
      // 예전에는 여기가 빈 catch였다. Firestore 쓰기가 실패하면 그 발화는
      // 어느 화면에도 안 남는데 **로그조차 없어서** 실기기에서 "빠진 대사"의
      // 원인을 전사 쪽으로 오해하게 된다. 통화는 계속한다.
      _lgDuo('⚠️ [HISTORY]',
          'save_failed(${e.runtimeType}) role=$role mode=${mode ?? '-'}');
      _lgDuoDev(
          '[DuoSTT-DECISION]',
          'speaker=$_myRole accepted=false '
              'reason=${DuoDropReason.historyWriteFailed} '
              'finalText="${(defer ? original : target).trim()}"');
    }
  }

  /// 🔁 [DUO-HANDOFF] **익명 게스트만** 표를 남긴다.
  ///
  /// 회원 게스트는 처음부터 자기 uid 아래 기록이 쌓였으므로 되찾을 것이 없다.
  /// 익명 게스트 중에도 되찾아야 하는 사람은 "로그아웃 상태로 초대받은 기존
  /// 회원"뿐인데, 지금 시점에는 그가 회원인지 알 방법이 없다. 그래서 표는
  /// 익명 전원에게 남기고, 실제 복구 여부는 로그인 뒤에 가린다 —
  /// 익명 그대로 승격한 사람(uid 유지)은 표만 지워지고 끝난다.
  ///
  /// 근거가 되는 공유 결과(canonical)는 직접 대화에만 있다. 만능 통역은
  /// 되살릴 자리가 없어 표를 남기지 않는다.
  void _rememberGuestHandoffClaim(String? roomId) {
    if (roomId == null || roomId.isEmpty || !_isDirectMode) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.isAnonymous) return;
    rememberDuoGuestClaim(DuoGuestClaim(
      roomId: roomId,
      uid: user.uid,
      role: _myRole,
      savedAtMs: DateTime.now().millisecondsSinceEpoch,
      nativeLang: _myNative(),
      targetLang: _myTarget(),
    ));
  }

  /// 요약 재료 한 줄. 통화가 길어져도 메모리와 토큰이 함께 늘지 않도록
  /// 최근 [_kSummaryMaxLines]줄만 들고 있는다 — 미리보기 한 줄을 만드는 데
  /// 통화 첫머리의 인사까지 필요하지는 않다.
  void _rememberSummaryLine(String role, String text) {
    final String line = text.trim();
    if (line.isEmpty) return;
    _summaryLines.add('${role == 'HOST' ? '나' : '상대'}: '
        '${line.length > 200 ? '${line.substring(0, 200)}…' : line}');
    if (_summaryLines.length > _kSummaryMaxLines) {
      _summaryLines.removeRange(0, _summaryLines.length - _kSummaryMaxLines);
    }
  }

  /// 목록 미리보기를 "마지막 한 마디"에서 "무슨 얘기를 했는지"로 바꾼다.
  ///
  /// **나가는 길을 붙잡지 않는다.** 위젯이 사라진 뒤에 끝나도 되는 일이라
  /// `static`으로 두고 `unawaited`로 던진다. 실패하면 아무것도 쓰지 않는다 —
  /// 그러면 `_saveHistoryMessage`가 넣어 둔 마지막 원문이 그대로 남아서
  /// 미리보기가 빈 칸이 되는 일은 없다.
  static Future<void> _writeConversationSummary({
    required DocumentReference ref,
    required String key,
    required List<String> lines,
    required String lang,
  }) async {
    // 두세 마디짜리 통화는 요약해 봐야 원문보다 나을 게 없다.
    if (key.isEmpty || lines.length < 4) return;
    final String? summary = await DuoBrain.summarizeConversation(
      key: key,
      lines: lines,
      lang: lang,
    );
    if (summary == null || summary.isEmpty) return;
    try {
      await ref
          .update({'last_message': summary, 'conversation_summary': summary});
      debugPrint('[Duo][Summary] written len=${summary.length}');
    } catch (e) {
      debugPrint('[Duo][Summary] write failed=${e.runtimeType}');
    }
  }

  /// 🧹 오간 대화를 **읽기 좋게 정돈한다. 고르지 않는다.**
  ///
  /// 화자와 시간 순서는 그대로 둔다. 실패하면 원문을 잃지 않도록 보수적인
  /// 로컬 폴백을 쓴다. 만능 통역에는 이 경로가 적용되지 않는다.
  Future<void> _curateDirectHistoryForStudy() async {
    final historyRef = _myHistoryRef;
    if (!_isDirectMode || historyRef == null) return;

    try {
      final snapshot = await historyRef
          .collection('messages')
          .get()
          .timeout(const Duration(seconds: 6));
      final docs = snapshot.docs.where((doc) {
        final data = doc.data();
        return data['duo_mode']?.toString() == kDuoModeDirect &&
            data['original_text']?.toString().trim().isNotEmpty == true;
      }).toList();
      if (docs.isEmpty) return;

      int spokenAt(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
        final data = doc.data();
        final directTime = (data['spoken_at_ms'] as num?)?.toInt();
        if (directTime != null) return directTime;
        return (data['created_at'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
      }

      docs.sort((a, b) => spokenAt(a).compareTo(spokenAt(b)));
      final turns = <Map<String, dynamic>>[
        for (int i = 0; i < docs.length; i++)
          {
            'index': i,
            'role': docs[i].data()['role']?.toString() ?? 'UNKNOWN',
            'text': docs[i].data()['original_text']?.toString().trim() ?? '',
          }
      ];

      final fallback = DuoBrain.filterDirectStudyTurns(turns);
      Map<int, DuoCleanedTurn> kept = <int, DuoCleanedTurn>{
        for (final e in fallback.entries) e.key: DuoCleanedTurn(text: e.value)
      };
      if (_openAiKey.isNotEmpty && fallback.length >= 2) {
        final curated = await DuoBrain.curateDirectStudyTurns(
          key: _openAiKey,
          turns: [
            for (final turn in turns)
              if (fallback.containsKey(turn['index'])) turn,
          ],
        ).timeout(kDuoDirectCurateTimeout, onTimeout: () => null);
        if (curated != null) kept = curated;
      }

      // 🧭 [FAIL-OPEN] **모델이 뺀 줄도 숨기지 않는다.**
      //   지금 응답은 남길 index만 돌려주므로, 빠진 index가 "기계 잡음이라
      //   판단했다"인지 "그냥 흘렸다"인지 구별할 근거가 없다. 근거 없이 사람이
      //   한 말을 감추지 않는다 — 판단이 애매하면 보이는 쪽이다.
      //
      //   그래서 이번 단계의 정돈은 **글자만 다듬고 줄은 하나도 감추지 않는다.**
      //   되먹임·중복 판정은 양쪽 타임라인을 합치는 다음 단계에서, 모든 source
      //   index에 상태와 사유를 명시적으로 받아 붙인다.
      final restored = Map<int, DuoCleanedTurn>.of(kept);
      final omitted = <int>[];
      for (var i = 0; i < turns.length; i++) {
        final String raw = (turns[i]['text'] as String).trim();
        if (raw.isEmpty) continue;
        if ((restored[i]?.text ?? '').trim().isNotEmpty) continue;
        restored[i] = DuoCleanedTurn(text: raw);
        omitted.add(i);
      }
      if (omitted.isNotEmpty) {
        _lgDuo('[DIRECT-CLEANUP]',
            'kept_omitted count=${omitted.length} indexes=${omitted.join(',')}');
      }
      // 되살린 줄은 뒤에 붙는다. 아래에서 마지막 줄을 목록 미리보기로 쓰므로
      // **반드시 말한 순서로 되돌린다** — 안 그러면 첫마디가 마지막 줄로 간다.
      kept = <int, DuoCleanedTurn>{
        for (final i in restored.keys.toList()..sort()) i: restored[i]!
      };

      // 🔬 [3칸 비교] 실제 말 → 전사가 준 글자 → 정돈이 내놓은 글자.
      //   어느 층에서 망가졌는지는 이 세 칸을 나란히 놓아야 갈린다. 전사가
      //   이미 딴 소리를 적었으면 1차(gpt-4o-transcribe) 문제이고, 전사는
      //   멀쩡한데 최종이 이상하면 2차(정돈) 문제다. 실기기 확인용이다.
      for (var i = 0; i < turns.length; i++) {
        final String raw = (turns[i]['text'] as String).trim();
        if (raw.isEmpty) continue;
        final DuoCleanedTurn? out = kept[i];
        final String state = out == null
            ? kStudyStateHiddenArtifact
            : (out.hesitation
                ? kStudyStateHiddenHesitation
                : kStudyStateIncluded);
        final String after = out == null ? '' : out.text;
        _lgDuo(
            '[DIRECT-CLEANUP]',
            'i=$i role=${turns[i]['role']} state=$state '
                'raw="$raw" -> "${after == raw ? '(same)' : after}"');
      }
      // 📚 [SOURCE 보존] **정돈에서 빠진 줄을 지우지 않는다.**
      //   예전에는 빠진 줄을 `batch.delete`로 문서째 지웠다. 실기기 한 통화에서
      //   14줄 중 7줄이 영구히 사라졌다(2026-08-28). "읽기 좋게 정돈한다"와
      //   "원본을 지운다"는 전혀 다른 일인데 하나로 구현돼 있었다.
      //
      //   이제 표시 여부만 [kStudyStateField]로 적는다. 원본 줄은 그대로 남고,
      //   공부방은 보이는 줄만 그린다(`chat_history_master._visibleMessages`).
      //   글을 갈아 끼울 때도 원문을 [kOriginalRawField]에 남긴다 — 히스토리
      //   교정 경로가 이미 쓰는 방식과 같게 맞춘다.
      //
      //   필드가 아예 없는 옛 문서는 보이는 것으로 친다. 마이그레이션은 없다.
      for (int start = 0; start < docs.length; start += 400) {
        final batch = FirebaseFirestore.instance.batch();
        final int end = start + 400 < docs.length ? start + 400 : docs.length;
        for (int i = start; i < end; i++) {
          final DuoCleanedTurn? out = kept[i];
          final String cleaned = out?.text.trim() ?? '';
          if (cleaned.isEmpty) {
            // 위 FAIL-OPEN을 지나고도 빈 줄이면 애초에 글이 없던 문서다.
            continue;
          }
          if (out!.hesitation) {
            // 말 고르던 발성. **글은 손대지 않는다** — 원본 그대로 두고
            // 화면에서만 감춘다.
            batch.update(docs[i].reference, <String, dynamic>{
              'study_curated': true,
              kStudyStateField: kStudyStateHiddenHesitation,
            });
            continue;
          }
          final data = docs[i].data();
          final String source = (data['original_text'] ?? '').toString().trim();
          final bool rewritten = cleaned != source;
          final bool rawAlreadyKept =
              (data[kOriginalRawField] ?? '').toString().trim().isNotEmpty;
          batch.update(docs[i].reference, <String, dynamic>{
            'original_text': cleaned,
            'translated_text': '',
            'study_curated': true,
            kStudyStateField: kStudyStateIncluded,
            // 원문은 한 번만 박아 둔다. 정돈이 두 번 돌아도 첫 전사가 남는다.
            if (rewritten && !rawAlreadyKept && source.isNotEmpty)
              kOriginalRawField: source,
          });
        }
        await batch.commit();
      }

      // 목록에 보이는 줄만 센다. 감춘 줄은 문서로 남아 있지만 사용자가
      // 읽는 대화에는 없으므로 미리보기·개수에 끼면 안 된다.
      final shown = <String>[
        for (final e in kept.entries)
          if (!e.value.hesitation) e.value.text
      ];
      _historyMessageCount = shown.length;
      final lastText = shown.isEmpty ? '의미 있는 대화가 없습니다' : shown.last;
      final int hidden = kept.length - shown.length;
      await historyRef.update({
        'msg_count': shown.length,
        'last_message': lastText,
        'direct_study_curated': true,
        'direct_study_curated_at': FieldValue.serverTimestamp(),
        // 지운 개수가 아니라 **감춘 개수**다. 문서는 하나도 안 지운다.
        'direct_study_hidden_count': hidden,
      });
      _lgDuo(
          '[DIRECT-CLEANUP]',
          'done total=${docs.length} shown=${shown.length} '
              'hesitation=$hidden model=$kDuoCanonicalModel');
    } catch (e) {
      // 정리에 실패했다고 원본 공부방까지 막으면 안 된다.
      _lgDuo('[DIRECT-CURATE]', 'failed=${e.runtimeType} — 원문 유지');
    }
  }

  /// 📣 [PROMO] 비회원이 Intro 게시판에서 "비회원으로 초대 올리기"를 눌러
  /// 들어온 자리. 방식 선택·초대 방법 선택을 건너뛰고 만능 통역 방을 연 뒤
  /// 곧장 주제 입력 창을 띄운다. 올리지 않고 닫으면 Intro로 돌아간다.
  Future<void> _startGuestHostInvite(
    DuoBoardWriteOrigin origin,
    GuestFunnelSource funnelSource,
  ) async {
    final fromLobby = origin == DuoBoardWriteOrigin.lobby;
    if (!fromLobby) _normalizeGuestLangs();
    final posted = await _shareInviteCode(
        forcedMode: kDuoModeInterpreter,
        guestBoard: true,
        funnelSource: funnelSource);
    if (!mounted) return;
    if (fromLobby) {
      await _finalizeDuoSession(
          posted ? 'guest_host_posted' : 'guest_host_cancelled');
      if (!mounted || _exitForDeferredDuoInvite()) return;
      // The Lobby page is still on the stack. Return to its board instead
      // of leaving the user on the Duo mode-selection screen.
      if (Navigator.canPop(context)) {
        context.pop(true);
      } else {
        context.goNamed('Lobby');
      }
      return;
    }
    if (posted) {
      // 올린 뒤에는 방에서 기다리지 않는다. 방과 글은 그대로 두고(게시 중인
      // 방은 정리에서 지우지 않는다) 게시판 첫 화면으로 돌아간다. 요청을
      // 수락하면 `hostRoomId`로 이 방에 다시 들어온다.
      _lgDuo('[PROMO]', 'guest_host_posted → board');
      DuoGuestHostLaunch.requestBoardReturn();
      await _handleAutoSaveAndExit('guest_host_posted');
      return;
    }
    _lgDuo('[PROMO]', 'guest_host_post_cancelled');
    await _handleAutoSaveAndExit('guest_host_cancelled');
  }

  /// 인트로에서는 언어만 고르면 작성할 수 있다. 무료 시간은 게시할 때
  /// 확인하며, 검사에 실패해도 작성한 주제는 그대로 남긴다.
  Future<String?> _prepareGuestBoardPublish(GuestFunnelSource source) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'failed';
    if (!user.isAnonymous || TasteTrial.active) return null;
    try {
      final result = await TasteTrial.start(funnelSource: source);
      if (result.deviceUsed) return 'deviceUsed';
      if (result.remainingSeconds <= 0) return 'noTime';
      final app = FFAppState();
      app.remainingTime = result.remainingSeconds;
      app.remainingTimeLoaded = true;
      LobbyBrain.lastSyncedUid = user.uid;
      BillingTicker.instance.remainingSecondsNotifier.value =
          result.remainingSeconds;
      return null;
    } catch (error) {
      debugPrint('[DuoBoard] publish taste check failed: ${error.runtimeType}');
      return 'failed';
    }
  }

  /// 반환값: 비회원 게시판 경로에서 글이 올라갔는가. 다른 경로는 늘 false.
  Future<bool> _shareInviteCode(
      {String? forcedMode,
      bool guestBoard = false,
      GuestFunnelSource funnelSource = GuestFunnelSource.inApp}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !_alive || _restoring) return false;
    // 🆕 [모드 결정권] 대화 방식은 **초대를 만드는 호스트가 세션당 한 번** 정한다.
    //    고른 값은 세션 문서의 `mode` 필드로 들어가고, 그 문서가 모드의 유일한
    //    기준이 된다(딥링크 파라미터는 기준이 아니다).
    //
    // ⚠️ 세션이 살아 있는 동안에는 방식을 바꾸지 않는다. 바꾸려면 방을 나가
    //    새 초대를 만들어야 한다 — 통화 도중 모드가 갈리면 두 사람의 오디오
    //    경로가 어긋나기 때문이다. 그래서 재초대(같은 방에 링크를 다시 공유)
    //    에서는 선택 창을 띄우지 않는다.
    final bool isNewSession = _duoSessionRef == null;
    String chosenMode = _duoMode;
    if (isNewSession) {
      final String? picked = forcedMode ?? await _showHostModePicker();
      if (picked == null || !_alive || _duoSessionRef != null)
        return false; // 사용자가 취소
      chosenMode = picked;
      if (mounted) setState(() => _duoMode = picked);
    }
    try {
      // 1) 세션이 없으면 생성 — `mode`는 **이 순간에만** 쓰인다.
      if (isNewSession) {
        _duoSessionRef =
            FirebaseFirestore.instance.collection('duo_sessions').doc();
        await _duoSessionRef!.set({
          'hostUid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'isDuoEnabled': false,
          'isPartnerJoined': false,
          'mode': chosenMode,
          // 🎙️ [VOICE-TIER] 통역 음성 등급. 게스트 폰도 이 값을 따른다.
          'voice_tier': VoiceTierSession.active.name,
          // 💰 [DUO-PAY] 회원끼리면 각자, 한쪽만 회원이면 그 회원이 낸다.
          'hostIsMember': _iAmMember,
          // This field is present from the room's first write, so a joined
          // partner can distinguish a protocol-aware host from an old app.
          // Callable rollout is disabled in this release.
          if (chosenMode == kDuoModeInterpreter)
            kDuoHostCallablePcV2Field: duoInterpreterCallableCapability(
              remoteCandidate: _interpTransportRaw,
            ),
          if (chosenMode == kDuoModeInterpreter)
            kDuoHostSameOriginDirectV1Field: duoSameOriginDirectCapability(),
          // 상대 화면의 언어쌍 표시용. 첫 메시지 전에도 알아야 하므로
          // 세션 문서로 주고받는다.
          'hostLang': _myRoomLang(),
          'hostNativeLang': _myNative(),
          'hostTargetLang': _myTarget(),
        });
      } else {
        // 같은 방에 다시 초대: 저장된 모드를 그대로 따른다(덮어쓰지 않는다).
        try {
          final snap = await _duoSessionRef!.get();
          chosenMode = _normalizeDuoMode(
              (snap.data() as Map<String, dynamic>?)?['mode']);
          if (mounted && chosenMode != _duoMode) {
            setState(() => _duoMode = chosenMode);
          }
        } catch (e) {
          _lgDuo('[MODE]', 'reinvite_mode_read_failed(${e.runtimeType})');
        }
      }
      // 역할은 여기서 바꾸지 않는다. 이 버튼은 호스트에게만 보이고, 호스트는
      // 방 진입 시점부터 이미 _amIHost=true다. UI 액션으로 역할이 승격되는
      // 경로를 남겨 두면 게스트가 호스트로 뒤집힐 수 있다.
      if (!_alive) return false;
      _myUid = user.uid;
      // 2) listener 항상 재등록 (cancel 후 재등록으로 중복 구독 방지)
      _listenForPartnerJoined();
      _listenForMessages(); // 🆕 공유 메시지 채널 리스너 시작
      // 3) 세션 활성화 — `mode`는 건드리지 않는다(생성 시 값이 끝까지 간다).
      if (!_alive) return false;
      if (_privateInviteExpiry == null)
        await _duoSessionRef!.update({
          'isDuoEnabled': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      // 4) OneLink URL 생성 (roomId 정상 주입)
      final String roomId = _duoSessionRef!.id;
      BillingTicker.instance.setSessionIdentifiers(
        sessionDocId: _myHistoryRef?.id,
        roomId: roomId,
      );
      final Map<String, String> params = {
        'deep_link_value': 'duo_chat',
        'invite_type': 'duo',
        'entry_mode': 'guest',
        'room_id': roomId,
        'duo_room_id': roomId,
        'deep_link_sub1': user.uid,
        'deep_link_sub2': roomId,
        'inviter_id': user.uid,
        'af_dp': 'stealthvox://duo',
        'af_force_deeplink': 'true',
        'pid': 'friend_invite',
        'c': 'in_app_share',
      };
      debugPrint('[Duo] inviteLink roomId: $roomId');
      final String inviteLink =
          Uri.parse('https://stealthvox.onelink.me/31o1/fipsp75p')
              .replace(queryParameters: params)
              .toString();

      // 5) 배포 방법 선택. 시스템 공유 시트 안에는 앱 전용 버튼을 넣을 수
      // 없으므로 복사·공유·Duo 게시판 등록을 먼저 앱 팝업에서 고른다.
      final t = modePickerTextForSystemUi();
      final inviteCopy = DuoInviteCopy.forSystemLocale();
      if (!mounted) return false;
      if (guestBoard) {
        await _ensureHistoryRef();
        if (_myHistoryRef == null) {
          throw StateError('history unavailable');
        }
        if (!mounted) return false;
        final posted = await showDuoBoardComposer(
          context,
          roomId: roomId,
          historyPath: _myHistoryRef!.path,
          mode: chosenMode,
          directLanguage: _myNative(),
          beforePublish: () => _prepareGuestBoardPublish(funnelSource),
        );
        if (posted && mounted) {
          final schedule = duoBoardLastPostedPushSchedule;
          _showDuoSnack(
            icon: Icons.check_circle_rounded,
            accent: const Color(0xFFFBBF24),
            title: inviteCopy['guestPostedTitle'],
            detail: schedule != null
                ? duoBoardPushSlotText(schedule)
                : duoBoardLastPostedPushHours > 0
                    ? DuoBuddyCopy.forSystemLocale().fill('guestPostedPush',
                        {'n': '$duoBoardLastPostedPushHours'})
                    : extraUi('keepOpen'),
          );
        }
        return posted;
      }
      final destination = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.white,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(inviteCopy['inviteMethod'],
                  style: const TextStyle(
                      color: Sv.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.copy_rounded, color: Sv.purple),
                title: Text(inviteCopy['copyLink'],
                    style: const TextStyle(color: Sv.ink)),
                onTap: () => Navigator.pop(sheetContext, 'copy'),
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded, color: Sv.purple),
                title: Text(inviteCopy['share'],
                    style: const TextStyle(color: Sv.ink)),
                onTap: () => Navigator.pop(sheetContext, 'share'),
              ),
              if (chosenMode == kDuoModeInterpreter &&
                  _privateInviteExpiry == null &&
                  FirebaseAuth.instance.currentUser?.isAnonymous == false)
                ListTile(
                  leading: const Icon(Icons.forum_outlined, color: Sv.teal),
                  title: Text(inviteCopy['postToBoard'],
                      style: const TextStyle(
                          color: Sv.ink, fontWeight: FontWeight.w700)),
                  subtitle: Text(inviteCopy['postToBoardDetail'],
                      style: const TextStyle(color: Sv.muted, fontSize: 12)),
                  onTap: () => Navigator.pop(sheetContext, 'board'),
                ),
            ]),
          ),
        ),
      );
      if (!mounted || destination == null) return false;
      final personalLink = destination == 'copy' || destination == 'share';
      bool personalPushEnabled = false;
      // Never turn a published board room into a private waiting room.
      final posted = personalLink
          ? await FirebaseFirestore.instance
              .collection('duo_board_posts')
              .doc(roomId)
              .get()
          : null;
      if (personalLink && posted?.data()?['active'] != true) {
        // Register this device for the same FCM service used by board invitations.
        try {
          personalPushEnabled =
              await DuoBoardPushService.enableForCurrentUser();
        } catch (error) {
          _lgDuo('[PrivateDuo]',
              'push permission unavailable: ${error.runtimeType}');
        }
        if (!mounted) return false;
        final ref = _duoSessionRef!;
        final room =
            await FirebaseFirestore.instance.runTransaction((tx) async {
          final data = (await tx.get(ref)).data() as Map<String, dynamic>?;
          if (!_alive ||
              data == null ||
              data['hostUid'] != user.uid ||
              data['isPartnerJoined'] == true ||
              data['isDuoEnabled'] != true ||
              data['ended_at'] != null) throw StateError('Inactive room');
          if (data['privateInviteExpiresAt'] != null) {
            if (!PrivateDuoLease.live(data, user.uid, DateTime.now()) ||
                (data['privateHostOwner'] != null &&
                    data['privateHostOwner'] != _attemptId))
              throw StateError('Expired invitation');
            return data;
          }
          final fields = {
            'privateInviteExpiresAt': Timestamp.fromDate(
                DateTime.now().add(const Duration(minutes: 30))),
            'privateInviteWaiting': true,
            'privateHostOwner': _attemptId,
          };
          tx.update(ref, fields);
          return {...data, ...fields};
        });
        if (!_alive || ref != _duoSessionRef) return false;
        _pinHost(room);
        final expiry = (room['privateInviteExpiresAt'] as Timestamp).toDate();
        await PrivateDuoLease.save(user.uid, roomId, expiry);
        if (!_alive || _duoSessionRef != ref || !expiry.isAfter(DateTime.now()))
          return false;
        _privateInviteExpiry = expiry;
        DuoBoardPushService.activatePrivateRoom(roomId, _attemptId);
        DuoBoardPushService.watchPrivateInvite(roomId, expiry);
        if (WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.resumed) {
          await _setPrivateHostWaiting(true);
        }
      }
      if (!_alive || (_privateInviteExpiry?.isAfter(DateTime.now()) == false))
        return false;
      if (destination == 'copy') {
        await Clipboard.setData(ClipboardData(text: inviteLink));
      } else if (destination == 'share') {
        // 직접 대화 초대는 호스트(ORIGIN) 언어의 안내문을 그대로 쓴다.
        // 만능 통역 초대만은 초대받는 사람이 먼저 읽을 문구이므로, 호스트가
        // 고른 TARGET 언어로 코드 위의 안내문을 만든다.
        final shareIntro = chosenMode == kDuoModeInterpreter
            ? modePickerTextFor(_myTarget())['inviteShareText']
            : t['inviteShareText'];
        await Share.share('$shareIntro\n$inviteLink',
            subject: t['inviteShareSubject']);
      } else if (destination == 'board') {
        await _ensureHistoryRef();
        if (_myHistoryRef == null) {
          throw StateError('history unavailable');
        }
        if (!mounted) return false;
        await showDuoBoardSheet(
          context,
          composeDraft: DuoBoardComposeDraft(
            roomId: roomId,
            historyPath: _myHistoryRef!.path,
            mode: chosenMode,
            directLanguage: _myNative(),
          ),
        );
        if (!mounted) return false;
      }
      if (mounted) {
        // 방식 선택 팝업과 같은 로비 Chat Lang 문구를 쓴다.
        _showDuoSnack(
          icon: Icons.check_circle_rounded,
          accent: Sv.purple,
          title: chosenMode == kDuoModeDirect
              ? t['inviteDoneDirect']!
              : t['inviteDoneInterp']!,
          detail: personalLink && _privateInviteExpiry != null
              ? (personalPushEnabled
                  ? inviteCopy.privateShareNotice
                  : inviteCopy['notifyBody'])
              : t['inviteDoneDetail']!,
        );
      }
    } catch (e) {
      debugPrint('[Duo] Share invite error: $e');
      if (mounted) {
        final t = modePickerTextForSystemUi();
        _showDuoSnack(
          icon: Icons.error_outline_rounded,
          accent: Sv.error,
          title: t['inviteFailTitle']!,
          detail: t['inviteFailDetail']!,
        );
      }
    }
    return false;
  }

  /// Duo 안내 스낵바 한 벌.
  ///
  /// 예전에는 파란 바탕(`0xFF2563EB`)에 테마 기본 글자색이 얹혀 검은 글씨가
  /// 나왔다. 어두운 카드 + 강조선 + 흰 글씨로 바꿔 대비를 살린다.
  /// 화면 밑에 붙지 않고 떠 있게(floating) 두어 하단 버튼을 가리지 않는다.
  void _showDuoSnack({
    required IconData icon,
    required Color accent,
    required String title,
    String? detail,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        backgroundColor: Colors.white,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.2),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(icon, color: accent, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Sv.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25)),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(detail,
                        style: const TextStyle(
                            color: Sv.muted, fontSize: 12, height: 1.3)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ));
  }

  Future<void> _joinAsGuest(String roomId) async {
    if (!_alive || _duoSessionRef != null) return;
    final ref =
        FirebaseFirestore.instance.collection('duo_sessions').doc(roomId);
    // 초대 상태는 여기서 지우지 않음 — Firestore 업데이트 성공 후에만 삭제
    try {
      _duoSessionRef = ref;
      final snap = await ref.get(const GetOptions(source: Source.server));
      if (!_alive || _duoSessionRef != ref) return;
      if (!snap.exists) {
        debugPrint('[Duo] _joinAsGuest: session not found ($roomId)');
        if (FFAppState().duoRoomId == roomId) {
          AppsFlyerManager.clearPendingDuoInvite();
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            // 게스트 입장 경로의 안내는 팝업과 같은 영어로 맞춘다.
            SnackBar(content: Text(_surfaceCopy['roomNotFound'])),
          );
          StealthRoomMaster.exitCurrentMode?.call();
        }
        return;
      }
      final data = snap.data();
      if (data == null || data['isDuoEnabled'] != true) {
        debugPrint('[Duo] _joinAsGuest: isDuoEnabled is not true ($roomId)');
        if (FFAppState().duoRoomId == roomId) {
          AppsFlyerManager.clearPendingDuoInvite();
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_surfaceCopy['roomUnavailable'])),
          );
          StealthRoomMaster.exitCurrentMode?.call();
        }
        return;
      }

      _guestRoomRead = true;
      _privateGuestInvite = data['privateInviteExpiresAt'] is Timestamp;
      final guestUid = _myUid;
      _leasedGuest = _privateGuestInvite && data['privateHostOwner'] != null;
      // 🆕 게스트 식별 확정
      _amIHost = false;
      _myUid = guestUid;
      BillingTicker.instance.setSessionIdentifiers(
        sessionDocId: _myHistoryRef?.id,
        roomId: roomId,
      );

      // 🆕 대화 방식의 최종값은 **방 문서**다. 게스트는 쓰지 않고 읽기만 한다.
      //    (딥링크 파라미터가 유실·변조돼도 여기서 바로잡힌다)
      final String sessionMode = _normalizeDuoMode(data['mode']);
      if (sessionMode != _duoMode) {
        _lgDuo('[MODE]', 'guest_sync $_duoMode → $sessionMode');
      }
      _applyDuoVoiceTier(data, 'duo_guest_join');
      _duoMode = sessionMode;

      // Claim the guest seat atomically. A direct invite can be opened on
      // multiple phones at nearly the same time; only the first seat wins.
      // Atomically reserve a waiting seat or enter the normal call. A
      // private waiting guest does not set isPartnerJoined until host return.
      while (mounted && !_isExiting) {
        final waitUntil = await FirebaseFirestore.instance
            .runTransaction<DateTime?>((tx) async {
          final current = await tx.get(ref);
          if (!_alive || _duoSessionRef != ref) throw StateError('Cancelled');
          if (!current.exists) {
            throw StateError('Duo room no longer exists');
          }
          final currentData = current.data();
          if (currentData == null ||
              currentData['isDuoEnabled'] != true ||
              currentData['hostUid']?.toString() == guestUid ||
              currentData['isPartnerJoined'] == true) {
            throw StateError('Duo room is already occupied');
          }
          final privateExpiry = currentData['privateInviteExpiresAt'];
          if ((privateExpiry is Timestamp) != _privateGuestInvite ||
              currentData['hostUid'] != data['hostUid']) {
            throw StateError('Invitation changed');
          }
          if (privateExpiry is Timestamp) {
            final now = DateTime.now();
            final expiry = privateExpiry.toDate();
            if (!expiry.isAfter(now) || currentData[kDuoEndedAtField] != null) {
              throw StateError('Private invite expired');
            }
            final pendingUid = currentData['privatePendingGuestUid'];
            final pendingUntil = currentData['privatePendingGuestUntil'];
            final liveReservation =
                pendingUntil is Timestamp && pendingUntil.toDate().isAfter(now);
            if (_privateGuestWaiting && currentData['privateHostOwner'] != null)
              _leasedGuest = true;
            if (_leasedGuest != (currentData['privateHostOwner'] != null) ||
                (_privateGuestWaiting &&
                    !PrivateDuoLease.owns(currentData, guestUid, _attemptId)) ||
                (liveReservation &&
                    (pendingUid != guestUid ||
                        currentData['privateReservationId'] != _attemptId))) {
              throw StateError('Private invite reserved');
            }
            if (currentData['privateInviteWaiting'] == true ||
                (_leasedGuest && !liveReservation)) {
              if (liveReservation && pendingUid == guestUid)
                return pendingUntil.toDate();
              // A single shared deadline: both sides have until the invitation expires.
              final until = expiry;
              tx.update(ref, {
                'privateReservationId': _attemptId,
                if (_leasedGuest) 'privateInviteWaiting': true,
                'privatePendingGuestUid': guestUid,
                'privatePendingGuestUntil': Timestamp.fromDate(until),
              });
              return until;
            }
          }
          final reservedPartner = currentData['partnerUid']?.toString() ?? '';
          final boardReserved = currentData['boardReservedAt'] != null;
          if (boardReserved &&
              reservedPartner.isNotEmpty &&
              reservedPartner != guestUid) {
            throw StateError('Duo room is reserved for another guest');
          }
          final latestMode = _normalizeDuoMode(currentData['mode']);
          if (latestMode != sessionMode) {
            throw StateError('Duo room mode changed');
          }
          tx.update(ref, <String, dynamic>{
            if (_privateGuestInvite) 'privateAdmissionId': _attemptId,
            'isPartnerJoined': true,
            'partnerUid': guestUid,
            if (sessionMode == kDuoModeInterpreter)
              kDuoPartnerCallablePcV2Field: duoInterpreterCallableCapability(
                remoteCandidate: _interpTransportRaw,
              ),
            if (sessionMode == kDuoModeInterpreter)
              kDuoPartnerSameOriginDirectV1Field:
                  duoSameOriginDirectCapability(),
            'partnerJoinedAt': FieldValue.serverTimestamp(),
            'partnerLang': _myRoomLang(),
            // 💰 [DUO-PAY] 초대자가 내 몫까지 낼지 정하는 값. 비회원 초대자는
            //   내 등급을 따라 듣는다.
            'partnerIsMember': _iAmMember,
            'partnerVoiceTier': VoiceTierSession.active.name,
          });
          return null;
        });
        if (waitUntil == null) {
          if (!_alive) {
            if (_privateGuestInvite) await _cancelPrivateGuestWait(ref);
            return;
          }
          if (_leasedGuest) {
            await FirebaseFirestore.instance.runTransaction((tx) async {
              final seat = (await tx.get(ref)).data();
              if (!_alive ||
                  seat == null ||
                  !PrivateDuoLease.owns(seat, guestUid, _attemptId) ||
                  seat['isPartnerJoined'] != true ||
                  seat['isDuoEnabled'] != true) throw StateError('Seat lost');
              tx.update(ref, {'privateConfirmed': _attemptId});
            });
            if (!_alive) {
              await _cancelPrivateGuestWait(ref);
              return;
            }
          }
          _privateGuestAdmitted = true;
          _privateGuestWaiting = false;
          break;
        }
        _privateGuestWaiting = true;
        if (!_alive) {
          await _cancelPrivateGuestWait(ref);
          return;
        }
        setState(() {});
        final remaining = waitUntil.difference(DateTime.now());
        if (remaining <= Duration.zero)
          throw TimeoutException('Private invite waiting');
        final wait = _roomWait = DuoWait<DocumentSnapshot>();
        final next = await wait
            .first(ref.snapshots(includeMetadataChanges: true), (event) {
          if (event.metadata.isFromCache) return false;
          final info = event.data() as Map<String, dynamic>?;
          return info == null ||
              info['isDuoEnabled'] != true ||
              !PrivateDuoLease.owns(info, guestUid, _attemptId) ||
              info['privateInviteWaiting'] != true;
        }, remaining);
        if (!_alive) {
          await _cancelPrivateGuestWait(ref);
          return;
        }
        final updated = next.data() as Map<String, dynamic>?;
        if (updated == null ||
            updated['isDuoEnabled'] != true ||
            !PrivateDuoLease.owns(updated, guestUid, _attemptId) ||
            !waitUntil.isAfter(DateTime.now())) {
          throw StateError('Private invite waiting ended');
        }
      }
      if (!_alive || !_privateGuestAdmitted) return;
      // 호스트 언어는 방 문서에 이미 있다(옛 방에는 없을 수 있다 — 그때는
      // 첫 메시지의 srcLang이 채운다).
      _notePartnerChatLang(data['hostLang']?.toString(), 'session_doc');
      await AppsFlyerManager.markDuoInviteCompleted(roomId);
      if (!_alive) return;

      // 입장 성공 후 방 초대 정보만 정리한다. isGuestSession은 대화 종료 뒤에도
      // Intro 복귀를 강제하는 세션 경계이므로 사용자가 Intro에서 새 흐름을
      // 시작할 때까지 유지한다.
      if (FFAppState().duoRoomId == roomId) {
        FFAppState().duoRoomId = '';
        FFAppState().pendingInviteType = '';
        debugPrint(
          '[AppState] duo invite room state cleared; guest session kept',
        );
      }

      debugPrint(
          '[Duo] _joinAsGuest success — guestUid: $guestUid, roomId: $roomId');

      if (sessionMode == kDuoModeInterpreter) {
        if (!data.containsKey(kDuoHostSameOriginDirectV1Field)) {
          final existing = data[kDuoInterpreterProtocolField];
          if (isKnownDuoInterpreterProtocol(existing)) {
            if (!_adoptCallResolution(
              DuoLockedCallResolution(
                mode: kDuoModeInterpreter,
                reason: kDuoResolutionCompatibilityFallback,
                interpreterProtocol: existing as String,
              ),
              'guest_join_existing_protocol',
            )) {
              return;
            }
          } else if (!data.containsKey(kDuoHostCallablePcV2Field)) {
            // Truly old hosts cannot lock any protocol. The only safe
            // compatibility baseline is the documented legacy path.
            _adoptOldRoomInterpreterProtocol('guest_join_old_host');
          } else {
            // Protocol-aware releases immediately before this feature still
            // own the lock, but know nothing about resolvedMode.
            final protocol = await _waitForLegacyInterpreterProtocol();
            if (!_alive || protocol == null) return;
            if (!_adoptCallResolution(
              DuoLockedCallResolution(
                mode: kDuoModeInterpreter,
                reason: kDuoResolutionCompatibilityFallback,
                interpreterProtocol: protocol,
              ),
              'guest_join_previous_host',
            )) {
              return;
            }
          }
        } else {
          // A resolution-aware host is the sole writer. Do not start either
          // audio path until the room-scoped decision is visible.
          final resolution = await _waitForCallResolution();
          if (!_alive || resolution == null) return;
          if (!_adoptCallResolution(resolution, 'guest_join_locked')) {
            return;
          }
        }
      }

      // 🆕 공유 메시지 채널 리스너 시작 (게스트도 상대=호스트 발화 수신)
      _listenForMessages();

      if (mounted) {
        setState(() {
          _isConversationActive = true;
          _isPartnerOnline = true;
        });
      }
      // Each side starts billing only after transport readiness.
      // 🔴 [DUO-LIVE] **게스트 쪽 자동 시작은 여기가 유일한 자리다.**
      //   게스트는 `_listenForPartnerJoined`를 걸지 않는다(호스트만 건다).
      //   입장에 성공한 이 시점이 곧 "상대(호스트)가 있다"는 확정이다.
      _maybeAutoStartDirectCall('guest_joined');
      // 💰 [DUO-PAY] 초대자가 회원인지 본다(옛 앱 방이면 모른다 → 안 낸다).
      _partnerIsMember = data.containsKey('hostIsMember')
          ? data['hostIsMember'] == true
          : null;
      _hostCoversPartner = data['hostCoversPartner'] == true;
      if (_iAmMember && _partnerIsMember == false) {
        _notifyNonMemberHostPay();
      }
      // 초대 링크로 콜드 시작하면 로비를 건너뛰어 잔액을 읽은 적이 없다.
      // 그대로 두면 화면은 00:00이고 차감도 되지 않는다.
      if (_iAmMember && !FFAppState().remainingTimeLoaded) {
        await _loadRemainingTimeForInvite();
        if (_isExiting || !mounted) return;
      }
      _guestBalanceReady = true;
      _maybeBillConnected();
      // 🔵 [INTERP-LIVE] 만능 통역도 여기서 자동으로 붙는다. 예전에는 소켓만
      //   미리 열고 마이크는 버튼을 기다렸다.
      _maybeAutoStartInterpreter('guest_joined');
      // 🔵 만능 통역 게스트에게만 세션 문서 리스너를 건다 — 호스트 이탈을
      //   알 방법이 이것뿐이다.
      _listenForHostExitAsInterpreterGuest();
      // 🟢 직접 대화 게스트는 이쪽이다. 릴레이 presence는 소리 길이 끊겼다는
      //   것만 알려줄 뿐 "통화가 끝났다"를 뜻하지 않는다.
      _listenForHostExitAsDirectGuest();
    } catch (e) {
      if (_privateGuestInvite && !_privateGuestAdmitted) {
        await _cancelPrivateGuestWait(ref);
        if (!_alive) return;
        if (FFAppState().duoRoomId == roomId)
          AppsFlyerManager.clearPendingDuoInvite();
        _privateGuestWaiting = false;
        _duoSessionRef = null;
      }
      debugPrint('[Duo] Guest join error: ${e.runtimeType}');
      if (_privateGuestAdmitted && _alive) {
        await _handleAutoSaveAndExit('join_failed');
        return;
      }
      if (_alive) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_surfaceCopy['connectionFailed'])),
        );
        StealthRoomMaster.exitCurrentMode?.call();
      }
    }
  }

  /// 🔵 [INTERP-LIVE] **만능 통역 게스트 전용** 호스트 이탈 감지.
  ///
  /// 호스트는 방을 나갈 때 세션 문서를 지운다(1:1 대칭 종료). 직접 대화는
  /// 릴레이 presence가 그 사실을 즉시 알려주지만 만능 통역에는 릴레이가
  /// 없어서, 게스트는 호스트가 사라진 줄도 모른 채 마이크를 열어 두고 있었다.
  ///
  /// ⚠️ **직접 대화에서는 걸지 않는다.** 그쪽 종료 경로를 건드리지 않기 위해
  /// 호스트용 [_listenForPartnerJoined]와 구독 필드만 공유하고 로직은 나눈다
  /// (게스트에게 `isPartnerJoined`는 자기 자신을 가리키므로 그대로 못 쓴다).
  void _listenForHostExitAsInterpreterGuest() {
    if (_isDirectMode || _amIHost || _duoSessionRef == null) return;
    _partnerJoinedSubscription?.cancel();
    _partnerJoinedSubscription = _duoSessionRef!.snapshots().listen((snap) {
      if (_isExiting || !mounted) return;
      if (!snap.exists) {
        _lgDuo('[INTERP-LIVE]', 'host_left reason=session_deleted');
        unawaited(_handleInterpreterPartnerLeft('host_left').then((_) {
          if (mounted && !_isExiting) {
            _handleAutoSaveAndExit('host_session_deleted');
          }
        }));
        return;
      }
      final data = snap.data() as Map<String, dynamic>?;
      if (data == null) return;
      // 게스트에게 상대는 호스트다. 호스트의 ORIGIN은 `hostLang`에 있다.
      _notePartnerChatLang(data['hostLang']?.toString(), 'session_doc');
      _onGuestSessionDoc(data);
    });
  }

  /// 🟢 [DIRECT-LIVE] **직접 대화 게스트 전용** 호스트 이탈 감지.
  ///
  /// 직접 대화는 통화가 끝나도 세션 문서를 **지우지 않는다** — 원본 발화와
  /// 공유 결과가 그 아래 살아야 하기 때문이다. 그래서 만능 통역처럼
  /// "문서가 사라졌다"로는 알 수 없고, 호스트가 남기는 [kDuoEndedAtField]를
  /// 본다.
  ///
  /// 예전에는 이 리스너가 없어서 **호스트가 나가도 게스트는 통화 화면에
  /// 그대로 앉아 있었다.** 상대는 이미 없는데 화면은 통화 중이었다.
  ///
  /// 릴레이 presence로 대신하지 않는 이유: presence는 소리 길이 끊겼다는
  /// 뜻이라 잠깐의 네트워크 끊김에도 내려간다. 그것으로 통화를 끝내면
  /// 멀쩡한 통화가 혼자 종료된다. 호스트 앱이 그냥 죽은 경우는 이 표시가
  /// 안 찍히므로 여전히 게스트가 직접 나가야 한다 — 남은 구멍이다.
  void _listenForHostExitAsDirectGuest() {
    if (!_isDirectMode || _amIHost || _duoSessionRef == null) return;
    _hostExitSubscription?.cancel();
    _hostExitSubscription = _duoSessionRef!.snapshots().listen((snap) {
      if (_isExiting || !mounted) return;
      final data = snap.data() as Map<String, dynamic>?;
      // 문서가 통째로 사라진 경우도 끝난 것으로 본다(옛 방·정리 작업).
      if (!snap.exists || data == null) {
        _lgDuo('[DIRECT-LIVE]', 'host_left reason=session_gone');
        unawaited(_handleAutoSaveAndExit('host_session_gone'));
        return;
      }
      _onGuestSessionDoc(data);
      if (data[kDuoEndedAtField] == null) return;
      _lgDuo('[DIRECT-LIVE]', 'host_left reason=ended_at');
      unawaited(_handleAutoSaveAndExit('host_ended'));
    });
  }

  void _adoptOldRoomInterpreterProtocol(String reason) {
    if (_interpreterProtocol != null) return;
    _adoptCallResolution(
      const DuoLockedCallResolution(
        mode: kDuoModeInterpreter,
        reason: kDuoResolutionCompatibilityFallback,
        interpreterProtocol: kDuoInterpreterProtocolLegacyWebrtcV1,
      ),
      reason,
    );
    _interpreterProtocol = kDuoInterpreterProtocolLegacyWebrtcV1;
    // An old host cannot publish a room lock. The only protocol a new client
    // may safely infer is the documented compatibility baseline.
    _interpTransport = kDuoInterpTransportWebrtc;
    _lgDuo(
      '[INTERP-PROTOCOL]',
      'compat_old_room protocol=$kDuoInterpreterProtocolLegacyWebrtcV1 '
          'transport=$_interpTransport '
          'reason=$reason',
    );
  }

  bool _adoptCallResolution(DuoLockedCallResolution resolution, String reason) {
    if (!isKnownDuoResolvedMode(resolution.mode) ||
        !isKnownDuoResolutionReason(resolution.reason)) {
      return false;
    }
    final current = _resolvedDuoMode;
    if (current != null && current != resolution.mode) {
      _lgDuo(
        '❌ [DUO-RESOLUTION]',
        'lock_changed old=$current new=${resolution.mode} reason=$reason',
      );
      return false;
    }
    _resolvedDuoMode = resolution.mode;
    _duoResolutionReason = resolution.reason;
    // 💰 같은 ORIGIN이면 통역 초대가 직접통화로 잠긴다 — 배율도 따라간다.
    if (_billingStarted) _startDuoBilling();
    final protocol = resolution.interpreterProtocol;
    if (resolution.mode == kDuoModeInterpreter && protocol != null) {
      if (!_adoptInterpreterProtocol(protocol, reason)) return false;
    }
    _lgDuo(
      '[DUO-RESOLUTION]',
      'adopted requested=$_duoMode resolved=${resolution.mode} '
          'reason=${resolution.reason} source=$reason',
    );
    final history = _myHistoryRef;
    if (history != null) {
      unawaited(history.set(<String, dynamic>{
        kDuoModeField: resolution.mode,
        'duo_requested_mode': _duoMode,
        'duo_resolution_reason': resolution.reason,
      }, SetOptions(merge: true)).catchError((Object error) {
        _lgDuo('[DUO-RESOLUTION]', 'history_sync_failed=${error.runtimeType}');
      }));
    }
    if (mounted) setState(() {});
    return true;
  }

  bool _adoptInterpreterProtocol(String protocol, String reason) {
    if (!isKnownDuoInterpreterProtocol(protocol)) return false;
    final String? current = _interpreterProtocol;
    if (current != null && current != protocol) {
      _lgDuo(
        '❌ [INTERP-PROTOCOL]',
        'lock_changed old=$current new=$protocol reason=$reason',
      );
      return false;
    }
    _interpreterProtocol = protocol;
    if (protocol == kDuoInterpreterProtocolCallablePcV2 &&
        !kDuoCallablePcV2InternalTest &&
        !kDuoCallablePcV2RolloutEnabled) {
      // The room can only choose this after a future rollout enables both
      // capabilities. Refuse it in this release rather than silently running
      // one side on a different transport.
      _lgDuo(
        '❌ [INTERP-PROTOCOL]',
        'unsupported protocol=$protocol reason=$reason',
      );
      if (mounted) setState(() => _interpStartFailed = true);
      return false;
    }
    // A protocol-aware room overrides the phone-local Remote Config choice.
    // Both peers now enter the exact same verified legacy implementation.
    _interpTransport = kDuoInterpTransportWebrtc;
    _lgDuo(
      '[INTERP-PROTOCOL]',
      'adopted protocol=$protocol transport=$_interpTransport reason=$reason',
    );
    return true;
  }

  Future<Map<String, dynamic>> _waitForNegotiation(bool legacy) async {
    final wait = _roomWait = DuoWait<DocumentSnapshot>();
    final snap = await wait.first(
        _duoSessionRef!.snapshots(includeMetadataChanges: true), (event) {
      if (event.metadata.isFromCache) return false;
      final data = event.data() as Map<String, dynamic>?;
      if (data == null ||
          data['isPartnerJoined'] != true ||
          data['ended_at'] != null) throw StateError('Room closed');
      final protocol =
          isKnownDuoInterpreterProtocol(data[kDuoInterpreterProtocolField]);
      if (legacy) return protocol;
      final mode = data[kDuoResolvedModeField];
      return isKnownDuoResolvedMode(mode) &&
          isKnownDuoResolutionReason(data[kDuoResolutionReasonField]) &&
          (mode != kDuoModeInterpreter || protocol);
    }, const Duration(seconds: 60));
    return snap.data() as Map<String, dynamic>;
  }

  Future<DuoLockedCallResolution?> _waitForCallResolution() async {
    final data = await _waitForNegotiation(false);
    return DuoLockedCallResolution(
        mode: data[kDuoResolvedModeField],
        reason: data[kDuoResolutionReasonField],
        interpreterProtocol: data[kDuoInterpreterProtocolField]);
  }

  Future<String?> _waitForLegacyInterpreterProtocol() async =>
      (await _waitForNegotiation(true))[kDuoInterpreterProtocolField];

  Future<DuoLockedCallResolution?> _lockHostCallResolution(
      Map<String, dynamic> snapshotData) {
    final existingMode = snapshotData[kDuoResolvedModeField];
    final existingReason = snapshotData[kDuoResolutionReasonField];
    final existingProtocol = snapshotData[kDuoInterpreterProtocolField];
    if (isKnownDuoResolvedMode(existingMode) &&
        isKnownDuoResolutionReason(existingReason) &&
        (existingMode == kDuoModeDirect ||
            isKnownDuoInterpreterProtocol(existingProtocol))) {
      return Future<DuoLockedCallResolution?>.value(DuoLockedCallResolution(
        mode: existingMode as String,
        reason: existingReason as String,
        interpreterProtocol: isKnownDuoInterpreterProtocol(existingProtocol)
            ? existingProtocol as String
            : null,
      ));
    }
    final inFlight = _callResolutionLock;
    if (inFlight != null) return inFlight;
    final ref = _duoSessionRef;
    if (ref == null || !_amIHost) {
      return Future<DuoLockedCallResolution?>.value();
    }

    final lock = FirebaseFirestore.instance
        .runTransaction<DuoLockedCallResolution?>((transaction) async {
      final snap = await transaction.get(ref);
      if (!snap.exists) return null;
      final data = snap.data() as Map<String, dynamic>?;
      if (!_alive ||
          ref != _duoSessionRef ||
          data == null ||
          data['privateHostOwner'] != snapshotData['privateHostOwner'] ||
          data['privateReservationId'] !=
              snapshotData['privateReservationId'] ||
          data['partnerUid'] != snapshotData['partnerUid'] ||
          data['mode']?.toString() != kDuoModeInterpreter ||
          data['isPartnerJoined'] != true ||
          data['hostUid']?.toString() != _myUid) {
        return null;
      }
      final alreadyMode = data[kDuoResolvedModeField];
      final alreadyReason = data[kDuoResolutionReasonField];
      final alreadyProtocol = data[kDuoInterpreterProtocolField];
      if (isKnownDuoResolvedMode(alreadyMode) &&
          isKnownDuoResolutionReason(alreadyReason) &&
          (alreadyMode == kDuoModeDirect ||
              isKnownDuoInterpreterProtocol(alreadyProtocol))) {
        return DuoLockedCallResolution(
          mode: alreadyMode as String,
          reason: alreadyReason as String,
          interpreterProtocol: isKnownDuoInterpreterProtocol(alreadyProtocol)
              ? alreadyProtocol as String
              : null,
        );
      }

      // A protocol written by an older negotiation is already an irreversible
      // Interpreter decision. Never reinterpret that room as Direct.
      final DuoCallResolution resolution =
          isKnownDuoInterpreterProtocol(alreadyProtocol)
              ? const DuoCallResolution(
                  mode: kDuoModeInterpreter,
                  reason: kDuoResolutionCompatibilityFallback,
                )
              : chooseDuoCallResolution(
                  hostLanguage: data['hostLang'],
                  partnerLanguage: data['partnerLang'],
                  hostSameOriginDirectV1:
                      data[kDuoHostSameOriginDirectV1Field] == true,
                  partnerSameOriginDirectV1:
                      data[kDuoPartnerSameOriginDirectV1Field] == true,
                );
      String? protocol;
      final update = <String, dynamic>{
        kDuoResolvedModeField: resolution.mode,
        kDuoResolvedModeLockedAtField: FieldValue.serverTimestamp(),
        kDuoResolutionReasonField: resolution.reason,
      };
      if (!resolution.isDirect) {
        protocol = isKnownDuoInterpreterProtocol(alreadyProtocol)
            ? alreadyProtocol as String
            : chooseDuoInterpreterProtocol(
                hostCallablePcV2: data[kDuoHostCallablePcV2Field] == true,
                partnerCallablePcV2: data[kDuoPartnerCallablePcV2Field] == true,
              );
        if (!isKnownDuoInterpreterProtocol(alreadyProtocol)) {
          update[kDuoInterpreterProtocolField] = protocol;
          update[kDuoInterpreterProtocolLockedAtField] =
              FieldValue.serverTimestamp();
        }
      }
      transaction.update(ref, update);
      return DuoLockedCallResolution(
        mode: resolution.mode,
        reason: resolution.reason,
        interpreterProtocol: protocol,
      );
    }).catchError((Object error) {
      _lgDuo(
        '❌ [DUO-RESOLUTION]',
        'lock_failed reason=${error.runtimeType}',
      );
      return null;
    });
    _callResolutionLock = lock;
    unawaited(lock.whenComplete(() {
      // Share one in-flight transaction across repeated snapshots, but do not
      // cache a failed/null result forever. A later room snapshot may retry.
      if (identical(_callResolutionLock, lock)) {
        _callResolutionLock = null;
      }
    }));
    return lock;
  }

  int _partnerEpoch = 0;
  void _listenForPartnerJoined() {
    if (_duoSessionRef == null) return;
    _partnerJoinedSubscription?.cancel();
    _partnerJoinedSubscription = _duoSessionRef!
        .snapshots(includeMetadataChanges: true)
        .listen((snap) async {
      if (!_alive || snap.id != _duoSessionRef?.id || snap.metadata.isFromCache)
        return;
      final epoch = ++_partnerEpoch;

      // 세션 문서가 삭제된 경우 (호스트가 먼저 나가 세션 delete됨)
      if (!snap.exists) {
        _handleAutoSaveAndExit('session_deleted');
        return;
      }

      final data = snap.data() as Map<String, dynamic>?;
      if (data == null) return;
      if (data['privateInviteExpiresAt'] != null) {
        if (!_alive ||
            snap.metadata.isFromCache ||
            snap.metadata.hasPendingWrites ||
            data['privateHostOwner'] != _attemptId ||
            data['isDuoEnabled'] != true) return;
        final id = PrivateDuoLease.reservation(data);
        if (!_isPartnerOnline &&
            data['isPartnerJoined'] != true &&
            id == null &&
            data['privateInviteWaiting'] != true) {
          await _setPrivateHostWaiting(true);
          return;
        }
        if (!_isPartnerOnline &&
            data['isPartnerJoined'] != true &&
            _foreground &&
            data['privateInviteWaiting'] == true &&
            id != null) {
          await _setPrivateHostWaiting(false,
              expected: PrivateDuoLease.requestKey(data));
          return;
        }
        if (data['isPartnerJoined'] == true &&
            !_foreground &&
            !_isConversationActive) return;
        if (data['isPartnerJoined'] == true &&
            data['privateReservationId'] != null &&
            data['privateConfirmed'] != id) return;
        _peerConnected = data['privateReservationId'] == null ||
            data['privateConnected'] == id;
      }
      final bool partnerJoined = data['isPartnerJoined'] == true;
      // 게스트가 입장하며 자기 대화 언어를 남긴다. 호스트는 여기서 받는다.
      _notePartnerChatLang(data['partnerLang']?.toString(), 'session_doc');
      // 💰 [DUO-PAY] 게스트가 입장하며 남긴 회원 여부(옛 앱 게스트면 없다).
      _partnerIsMember = data.containsKey('partnerIsMember')
          ? data['partnerIsMember'] == true
          : null;
      _hostCoversPartner = data['hostCoversPartner'] == true;

      // 🛡️ [방어 전용] 정상 UX에서는 세션 도중 mode가 바뀌지 않는다 —
      //    방식은 초대를 만들 때 한 번 정해지고, 바꾸려면 방을 나가 새 초대를
      //    만들어야 한다. 그래도 문서가 밖에서(콘솔·다른 기기·이상 동작)
      //    바뀌면 문서 값을 따르고 직전 모드의 오디오 경로를 즉시 끊는다.
      _applyDuoVoiceTier(data, 'duo_session_sync');
      final String sessionMode = _normalizeDuoMode(data['mode']);
      if (sessionMode != _duoMode) {
        _lgDuo('[MODE]',
            '⚠️ unexpected_session_mode_change $_duoMode → $sessionMode');
        unawaited(_stopDirectCall('mode_changed'));
        if (mounted) setState(() => _duoMode = sessionMode);
      }
      if (partnerJoined && sessionMode == kDuoModeInterpreter) {
        final resolution = await _lockHostCallResolution(data);
        if (!_alive || resolution == null || epoch != _partnerEpoch) return;
        if (!_adoptCallResolution(resolution, 'host_partner_joined')) {
          return;
        }
      }
      debugPrint(
          '[Duo][Billing] partnerJoined=$partnerJoined amIHost=$_amIHost '
          'paused=${BillingTicker.instance.isPaused} '
          'billingState=${BillingTicker.instance.billingState.value} '
          'billingStarted=$_billingStarted');

      // 게스트 퇴장 감지: _isPartnerOnline이 true → false로 떨어지는 순간
      final bool guestJustLeft = _isPartnerOnline && !partnerJoined;

      final bool shouldStartRecording = partnerJoined && !_isConversationActive;
      if (mounted) {
        setState(() {
          _isPartnerOnline = partnerJoined;
          if (shouldStartRecording) _isConversationActive = true;
        });
        // 🆕 [과금정책] 게스트 입장 확정 시 과금 시작 / 퇴장 시 정지
        if (partnerJoined) {
          print('[DUO-DIAG] hostDoc partnerBalanceEmpty='
              '${data['partnerBalanceEmpty']} member=$_iAmMember '
              'covers=$_hostCoversPartner prompted=$_partnerEmptyPromptShown');
          _maybeBillConnected();
          // 💰 [DUO-PAY] 상대 회원 잔액이 없다 — 대신 낼지 한 번 묻는다.
          if (_iAmMember &&
              data['partnerBalanceEmpty'] == true &&
              !_hostCoversPartner &&
              !_partnerEmptyPromptShown) {
            _partnerEmptyPromptShown = true;
            unawaited(_askCoverPartner());
          }
          if (!_activeCallNetworkProbed) {
            _activeCallNetworkProbed = true;
            unawaited(_probeDuoNetwork('partner_joined'));
          }
        } else {
          _stopDuoBilling();
        }
        // 🔴 [DUO-LIVE] 상대가 들어오면 양쪽이 자동으로 붙는다. 각자 마이크를
        //   눌러야 소리가 가던 구조는 라이브 통화가 아니라 "각자 통화 참가"였다.
        //   마이크 버튼은 이제 음소거 토글이다(연결 실패 시에는 재시도).
        if (partnerJoined) {
          _maybeAutoStartDirectCall('partner_joined');
          // 🔵 [INTERP-LIVE] 만능 통역도 여기서 마이크까지 자동으로 연다.
          _maybeAutoStartInterpreter('partner_joined');
        } else {
          // 상대가 없는 동안 자동 시도 기록을 놓는다. 다음에 상대가 들어오면
          // 그때 한 번 더 자동으로 붙는다.
          _autoStartAttempted = false;
          _interpAutoStartAttempted = false;
        }
        // 게스트 퇴장 → 호스트 강제 종료 (1:1 대칭 종료 모델).
        // 재통화는 새 초대로 시작한다 — 과금도 그 기준에 맞춰져 있다.
        if (guestJustLeft) {
          // 🔵 [INTERP-LIVE] 방을 닫기 전에 마이크 등부터 끈다. 종료 처리가
          //   도는 동안 화면이 "대화를 시작하세요"로 남아 있으면 안 된다.
          unawaited(_handleInterpreterPartnerLeft('guest_left'));
          _handleAutoSaveAndExit('guest_left');
        }
      }
    });
  }

  /// 🚪 [DUO-EXIT] **나가면서 반드시 끝내야 하는 일.** 화면 이동은 없다.
  ///
  /// 예전에는 이 일이 [_handleAutoSaveAndExit] 안에만 있었고, 그 함수는
  /// 화면의 나가기 버튼 하나에서만 불렸다. 그래서 시스템 뒤로가기나 화면이
  /// 그냥 사라지는 경로로 나가면 **공유 정돈(canonical)이 만들어지지
  /// 않았다**(실기기 2026-09-08). 정돈이 없으면 두 사람의 기록이 갈리고,
  /// 그 뒤에 붙는 원문 복원도 시작되지 못한다.
  ///
  /// 그래서 저장·정돈만 떼어 여기 둔다. 나가는 경로가 무엇이든 이 함수를
  /// 지나간다 — 버튼, 시스템 뒤로가기, [dispose] 셋 다.
  ///
  /// **한 번만 돈다.** 두 번 돌면 빈 방 삭제와 정돈이 겹친다.
  Future<void> _finalizeDuoSession(String reason) =>
      _sessionFinalization ??= _performFinalizeDuoSession(reason);

  Future<void> _performFinalizeDuoSession(String reason) async {
    final ai = widget.aiBoardSession;
    if (ai != null) {
      await _finishAiDuo(ai);
      return;
    }
    final finalizeStartedAt = DateTime.now();
    _lgDuo('[DUO-EXIT]', 'finalize reason=$reason');
    if (_isExiting) return;
    _isExiting = true;
    // 🚪 [EXIT-BUSY] 정리에 3초 넘게 걸린다. 눌렸다는 것을 먼저 그린다 —
    //   이 한 줄이 없으면 화면이 멈춘 것처럼 보여 유저가 계속 누르고,
    //   그 탭은 위의 `if (_isExiting) return`이 전부 삼킨다.
    if (!_disposed && mounted) setState(() {});
    _roomWait?.cancel();
    if (_amIHost &&
        _privateInviteExpiry != null &&
        !_isConversationActive &&
        reason == 'dispose') {
      await _setPrivateHostWaiting(true);
      return;
    }
    final bool isInviteGuest = !_amIHost;
    _exitWasInviteGuest = isInviteGuest;
    if (isInviteGuest &&
        !_privateGuestAdmitted &&
        (!_guestRoomRead || _privateGuestInvite)) {
      _exitRoomId = _duoSessionRef?.id ?? widget.roomId ?? _pendingJoinRoomId;
      if (_privateGuestInvite) await _cancelPrivateGuestWait();
      if (FFAppState().duoRoomId == _exitRoomId) {
        AppsFlyerManager.clearPendingDuoInvite();
      }
      _stopDuoBilling();
      _duoSessionRef = null;
      return;
    }
    if (!isInviteGuest &&
        _privateInviteExpiry != null &&
        !_isConversationActive) {
      final ref = _duoSessionRef!;
      try {
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final data = (await tx.get(ref)).data() as Map<String, dynamic>?;
          if (data?['hostUid'] == _myUid &&
              data?['privateHostOwner'] == _attemptId) {
            tx.update(ref, {'isDuoEnabled': false, 'isPartnerJoined': false});
          }
        });
      } catch (error) {
        _lgDuo('[PrivateDuo]', 'cancel failed: ${error.runtimeType}');
      }
      return;
    }
    final String? guestRoomId =
        _duoSessionRef?.id ?? widget.roomId ?? _pendingJoinRoomId;
    _exitRoomId = guestRoomId;
    bool preservePublishedRoom = false;
    if (!isInviteGuest && guestRoomId != null) {
      try {
        final post = await FirebaseFirestore.instance
            .collection('duo_board_posts')
            .doc(guestRoomId)
            .get();
        preservePublishedRoom = post.exists && post.data()?['active'] == true;
      } catch (error) {
        // A transient Firestore/DNS failure must not be treated as proof that
        // the published board room is gone. Preserve the room and avoid the
        // destructive cleanup branch until the state can be checked again.
        preservePublishedRoom = true;
        _lgDuo(
          '[DUO-NETWORK]',
          'operation=post_preservation_check status=unknown '
                  'error=' +
              error.runtimeType.toString(),
        );
        unawaited(_probeDuoNetwork('post_preservation_check_failed'));
      }
    }
    if (isInviteGuest) {
      await AppsFlyerManager.markDuoInviteCompleted(guestRoomId);
      // 🚩 신고한 통화는 나중에 로그인해도 되찾지 않는다.
      if (!_discardReportedCall) _rememberGuestHandoffClaim(guestRoomId);
    }
    _stopDuoBilling();

    // listener 즉시 해제 — 본인의 Firestore 업데이트가 listener를 재트리거하지 않도록
    _partnerJoinedSubscription?.cancel();
    _partnerJoinedSubscription = null;
    _hostExitSubscription?.cancel();
    _hostExitSubscription = null;
    _messageSubscription?.cancel(); // 🆕 메시지 채널 구독도 해제
    _messageSubscription = null;

    // 🆕 [직접 대화] 방을 나가는 순간 PCM 송수신을 먼저 끊는다. 이 뒤에 도착하는
    //    릴레이 프레임·전사 완료는 세대값이 달라 전부 무시된다.
    await _stopDirectCall('room_exit');

    final exitingSession = _duoSessionRef;
    var peerNotified = false;

    // 🧩 [CANONICAL] 같은 통화는 **하나의 대화 기록**을 가진다.
    //
    //   예전에는 두 폰이 각자 자기 방에서 GPT를 불러 정돈했고, 같은 통화인데
    //   호스트와 게스트의 기록이 서로 달랐다. 이제 공유 자리에서 한 번만 만들고
    //   양쪽이 그것을 읽어 자기 방에 옮긴다.
    //
    //   ⚠️ **이 자리에서 기다리지 않는다.** 만드는 쪽은 상대의 마지막 한마디가
    //   올라올 때까지 기다려야 하는데(최대 20초), 그동안 나가기 화면을 붙잡고
    //   있으면 안 된다. 내 마지막 발화는 위 `_stopDirectCall`이 이미 흘려보냈다.
    final String? canonRoomId = _isDirectMode ? _currentRoomId : null;
    if (_discardReportedCall) {
      // 🚩 지울 기록이라 정돈하지 않는다.
    } else if (canonRoomId != null && _myUid.isNotEmpty) {
      // 게스트는 방을 만들 때 roomId를 몰랐을 수 있다. 여기서 채운다.
      final history = _myHistoryRef;
      if (history != null) {
        unawaited(history
            .update(<String, dynamic>{kDuoRoomIdField: canonRoomId}).catchError(
                (Object error) {
          _lgDuo('[DUO-EXIT]',
              'history_room_link_failed type=${error.runtimeType}');
        }));
      }
      // 🚩 내 몫은 다 올렸다는 표시. 상대가 이걸 보고 만들기 시작한다.
      await markDuoFlushDone(roomId: canonRoomId, uid: _myUid);
      // 🧩 [CANONICAL] 정돈은 **여기 한 곳에서 끝난다.** 결과는 개인 히스토리
      //   줄에 그대로 들어가고, 공부방은 그 한 판만 읽는다.
      //
      //   예전에는 이 뒤에 `buildDuoReplay`를 이어 붙여 `replay/current`에
      //   두 번째 판을 만들고 화면에서 `Original Call ↔ Conversation Replay`로
      //   골라 보게 했다. 그건 지시를 잘못 읽은 것이라 걷어냈다(2026-09-04) —
      //   손봐야 할 것은 원본 자체이지 그 옆에 두는 사본이 아니다.
      unawaited(buildDuoCanonical(
        roomId: canonRoomId,
        uid: _myUid,
        isHost: _amIHost,
        apiKey: _openAiKey,
        model: kDuoCanonicalModel,
      ).catchError((Object e) {
        // History는 이미 확정돼 있다. 여기서 잃는 것은 없다.
        _lgDuo('[CANONICAL]', 'build_failed=${e.runtimeType}');
      }));
    } else {
      // 옛 방(공유 고리가 없는 통화)은 예전 방식으로 각자 정돈한다.
      await _curateDirectHistoryForStudy();
    }

    // Let the host start closing once the guest's final speech has been
    // flushed and marked complete. Study cleanup does not gate this signal.
    if (_isDirectMode &&
        isInviteGuest &&
        !_amIHost &&
        _isPartnerOnline &&
        exitingSession != null) {
      try {
        await exitingSession.update({
          'isPartnerJoined': false,
          'partnerLeftAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 2));
        peerNotified = true;
      } catch (e) {
        // The existing scoped cleanup below can still retry.
        _lgDuo('[DUO-EXIT]', 'early_peer_notice_failed=${e.runtimeType}');
      }
    }

    // 🆕 [만능 통역] 같은 이유로 마이크와 전사 소켓을 여기서 내린다. 세대를
    //    먼저 올려야 늦게 오는 전사 완료가 나간 방의 히스토리를 되살리지 않는다.
    // 📮 세대를 올리기 **전에** 비운다. 올린 뒤에 비우면 로그의 세대가
    //   버려진 항목의 세대와 어긋나 보인다.
    _clearInterpPendingSends('generation_changed');
    ++_interpGeneration;
    // 🎙️ [SOCKET-PCM] 통화 한 통짜리다. 다음 통화가 이전 소리를 물려받으면
    //   안 된다.
    _interpSocketPcm?.reset();
    _interpSocketPcm = null;
    // 🎧 안내 창이 떠 있는 채로 나가면 판정용 소리가 남는다. 여기서 놓는다.
    _releaseOriginProbe('room_exit');
    await _stopInterpreterCapture('room_exit');
    final interpStt = _interpStt;
    _interpStt = null;
    await interpStt?.dispose();
    _originalVoiceUpload?.close(discard: _discardReportedCall);

    // 🎧 [DUO-FINAL] 통화가 끝났다. 보존해 둔 소리로 원문을 다시 확정한다.
    //
    //   **기다리지 않는다.** 화면은 이미 나가는 중이고 이 일은 발화 수만큼
    //   걸린다. 러너는 싱글턴이라 이 위젯이 사라져도 계속 돈다.
    //
    //   ⚠️ **통역 전용이다.** 직접 대화는 canonical이 개인 기록을 갈아 끼우므로
    //   (`buildDuoCanonical`) 여기서 걸면 곧 덮일 글을 고치게 된다 — 그쪽은
    //   canonical이 적용된 뒤에 자리를 잡아야 하고, 이번 판 범위가 아니다.
    if (!_discardReportedCall &&
        !_isDirectMode &&
        _myHistoryRef != null &&
        _openAiKey.isNotEmpty) {
      DuoFinalTranscriptionRunner.instance.start(
        historyRef: _myHistoryRef!,
        apiKey: _openAiKey,
        caller: 'room_exit',
      );
    }

    _cancelAudio();
    if (mounted) setState(() => _isConversationActive = false);

    // 호스트/게스트 분기: duo_sessions 처리
    if (_duoSessionRef != null && !preservePublishedRoom && !peerNotified) {
      try {
        final snap = await _duoSessionRef!.get();
        if (snap.exists) {
          final data = snap.data() as Map<String, dynamic>?;
          final String? hostUid = data?['hostUid']?.toString();
          final String? myUid = FirebaseAuth.instance.currentUser?.uid;
          if (hostUid != null && myUid != null && hostUid == myUid) {
            // 🧩 [CANONICAL] 직접 대화는 **문서를 지우지 않는다.**
            //   원본 발화(`messages`)와 공유 결과(`canonical/current`)가 이
            //   문서 아래 산다. 지우면 하위 컬렉션이 고아로 남아, 나중에 공부방
            //   에서 결과를 되찾을 근거가 사라진다. 끝났다는 표시만 남긴다.
            if (_isDirectMode) {
              await _duoSessionRef!.set(<String, dynamic>{
                'isPartnerJoined': false,
                if (_privateInviteExpiry != null) 'isDuoEnabled': false,
                kDuoEndedAtField: FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
            } else {
              // 만능 통역은 예전 그대로 — 남길 결과가 없다.
              await _duoSessionRef!.delete();
            }
          } else {
            final ref = _duoSessionRef!;
            await FirebaseFirestore.instance.runTransaction((tx) async {
              final current =
                  (await tx.get(ref)).data() as Map<String, dynamic>?;
              if (current?['partnerUid'] != _myUid ||
                  (_privateGuestInvite &&
                      current?['privateAdmissionId'] != _attemptId)) return;
              tx.update(ref, {
                'isPartnerJoined': false,
                'partnerLeftAt': FieldValue.serverTimestamp()
              });
            });
          }
        }
      } catch (e) {
        _lgDuo(
          '[DUO-NETWORK]',
          'operation=session_cleanup status=failed error=${e.runtimeType}',
        );
        unawaited(_probeDuoNetwork('session_cleanup_failed'));
      }
    }

    if (_discardReportedCall) {
      await _discardReportedHistory(keepRoom: preservePublishedRoom);
    } else if (_myHistoryRef != null && !preservePublishedRoom) {
      final history = _myHistoryRef!;
      final hasSavedLines = _historyMessageCount > 0;
      final historyFinalized = await finalizeDuoHistoryBestEffort(
        write: () {
          if (!hasSavedLines) return history.delete();
          return history.update({
            'last_message_time': FieldValue.serverTimestamp(),
            'last_active': FieldValue.serverTimestamp(),
            if (TasteTrial.active)
              TasteTrial.duoEndedAtField: FieldValue.serverTimestamp(),
          });
        },
        onFailure: (error) => _lgDuo(
          '[DUO-EXIT]',
          'history_finalize_failed error=${error.runtimeType}',
        ),
      );
      if (historyFinalized && hasSavedLines) {
        // The summary updates the list preview; it never gates call exit.
        unawaited(_writeConversationSummary(
          ref: history,
          key: _openAiKey,
          lines: List<String>.of(_summaryLines),
          lang: _myNative(),
        ));
      }
    }
    _lgDuo(
      '[DUO-EXIT]',
      'finalize_complete reason=$reason '
          'elapsedMs=${DateTime.now().difference(finalizeStartedAt).inMilliseconds} '
          'historyLines=$_historyMessageCount',
    );
  }

  /// 🚩 신고한 통화의 내 기록을 지운다. 게시판에 올린 글이 아직 살아 있으면
  /// 그 글이 이 방 문서를 가리키므로 문서는 두고 대화 줄만 지운다.
  Future<void> _discardReportedHistory({required bool keepRoom}) async {
    // 나가는 화면이 이 값으로 "남은 대화 없음"을 판단한다.
    _historyMessageCount = 0;
    _summaryLines.clear();
    final ref = _myHistoryRef;
    if (ref == null) return;
    try {
      final lines = await ref
          .collection('messages')
          .get()
          .timeout(const Duration(seconds: 6));
      await Future.wait(lines.docs.map((doc) => doc.reference.delete()))
          .timeout(const Duration(seconds: 6));
      if (keepRoom) {
        await ref.update({'msg_count': 0, 'last_message': ''});
      } else {
        await ref.delete();
      }
    } catch (error) {
      _lgDuo('[REPORT]', 'discard_failed=${error.runtimeType}');
    }
  }

  void _releasePartnerPays() {
    _releaseGuestBilling();
  }

  /// The active call owns only its invite; never clear a different pending room.
  void _clearFinishedDuoInvite({bool keepGuestSession = false}) {
    final appState = FFAppState();
    if (appState.pendingInviteType == 'duo' &&
        appState.duoRoomId.isNotEmpty &&
        appState.duoRoomId != _exitRoomId) {
      return;
    }
    appState.inviterUid = '';
    appState.duoRoomId = '';
    appState.pendingInviteType = '';
    appState.isGuestSession = keepGuestSession;
    appState.update(() {});
  }

  bool _exitForDeferredDuoInvite() {
    if (!AppsFlyerManager.hasDeferredDuoInvite) return false;
    // The user already chose a new invitation. Leave the old room before
    // any study/promo navigation; its saved history stays available.
    _clearFinishedDuoInvite();
    final exitMode = StealthRoomMaster.exitCurrentMode;
    if (exitMode != null) {
      exitMode();
    } else {
      context.goNamed('StealthRoom');
    }
    return true;
  }

  Future<void> _handleAutoSaveAndExit([String reason = 'user_exit']) =>
      _exitFlow ??= _leaveOrEndDuo(reason);

  Future<void> _leaveOrEndDuo(String reason) async {
    if ((reason == 'user_exit' || reason == 'system_back') &&
        _amIHost &&
        !_isConversationActive &&
        _privateInviteExpiry != null &&
        await _setPrivateHostWaiting(true)) {
      // This is a departure from the screen, not a call cancellation.
      _isExiting = true;
      _sessionFinalization = Future<void>.value();
      _stopDuoBilling();
      if (!mounted) return;
      final exitMode = StealthRoomMaster.exitCurrentMode;
      if (exitMode != null) {
        exitMode();
      } else if (Navigator.canPop(context)) {
        context.pop();
      } else {
        context.goNamed('Lobby');
      }
      return;
    }
    await _runAutoSaveAndExit(reason);
  }

  Future<void> _runAutoSaveAndExit(String reason) async {
    print('[DUO-DIAG] autoSaveAndExit reason=$reason');
    _lgDuo(
      '[DUO-EXIT]',
      'requested reason=$reason role=$_myRole mode=$_effectiveDuoMode '
          'guestSession=${FFAppState().isGuestSession}',
    );
    // 정리 전에 판단한다. 정리가 몇 초 걸리는 사이에 시계가 더 간다.
    _releasePartnerPays();
    final preference = _humanBoardPreference();
    await _finalizeDuoSession(reason);
    if (preference != null && preference.markNormalCompletion(reason)) {
      DuoBoardPreference.record(
        event: 'session_complete',
        kind: 'human',
        language: preference.language,
        topic: 'unspecified',
      );
    }
    // Restore the member's own board post after an incoming call ends.
    try {
      if (!_isAiDuo)
        await DuoBoardHostPresence.instance
            .resumePausedPostAfterIncomingInvite();
    } catch (error) {
      _lgDuo('[DUO-EXIT]', 'board_resume_failed type=${error.runtimeType}');
    }
    if (!mounted) return;
    final bool isInviteGuest = _exitWasInviteGuest;
    if (_exitForDeferredDuoInvite()) return;
    final historyRef = _myHistoryRef;
    final bool hasLines = historyRef != null && _historyMessageCount > 0;

    // 🍬 [TASTE] 맛보기 체험자는 비회원 안내 카드·5분 공부방 대신 대화방과
    //   같은 길을 간다: [공부방에서 연습] / [그만하기] → 모드 메뉴로.
    //   통화는 이미 끝났으므로 바깥을 눌러 닫아도 공부방으로 간다(대화를 지키는 쪽).
    if (TasteTrial.active) {
      _clearFinishedDuoInvite();
      if (hasLines) {
        final choice =
            await TasteTrial.askExitChoice(context, allowLater: true);
        if (!mounted || _exitForDeferredDuoInvite()) return;
        if (choice == TasteExitChoice.quit) {
          await finalizeDuoHistoryBestEffort(
            write: () => TasteTrial.deleteRoom(historyRef),
            onFailure: (error) => _lgDuo(
              '[DUO-EXIT]',
              'taste_history_delete_failed type=${error.runtimeType}',
            ),
          );
        } else if (choice == TasteExitChoice.studyRoom) {
          context.pushNamed(
            'ChatDetail',
            queryParameters: {
              'historyRef':
                  serializeParam(historyRef, ParamType.DocumentReference),
            }.withoutNulls,
          );
        }
      }
      if (!mounted) return;
      _lgDuo('[TASTE]', 'exit reason=$reason lines=$_historyMessageCount');
      if (StealthRoomMaster.exitCurrentMode != null) {
        StealthRoomMaster.exitCurrentMode!();
      } else if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        context.goNamed('Intro');
      }
      return;
    }

    final bool anonymousNow =
        FirebaseAuth.instance.currentUser?.isAnonymous == true;

    // 🎫 익명 통역 통화는 나중에 **기존 회원 계정**으로 로그인해도 되찾을 수
    //   있게 표를 받아 둔다(직접 대화는 공유 결과로 따로 되찾는다).
    if (anonymousNow && hasLines && !_isDirectMode) {
      unawaited(issueDuoInterpHandoffTicket(historyRef.id));
    }

    // 📣 [PROMO] 비회원이고 남은 대화가 있으면 안내 카드를 띄운다. 비회원은
    //   초대자·게스트 모두 같은 끝(Intro)으로 가고, 공부방 체험은 고를 때만.
    final bool showPromoCard = anonymousNow && hasLines;
    if (showPromoCard) {
      // 상한 타이머와 상대 퇴장이 거의 같이 온다. 카드와 화면 이동은 한 번만.
      if (_promoEndCardShown) return;
      _promoEndCardShown = true;
      final choice = await _showPromoEndCard(
        fullTime: false,
        offerStudyTrial: hasLines,
      );
      _lgDuo(
          '[PROMO]',
          'end_card choice=$choice anonymous=$anonymousNow '
              'lines=$_historyMessageCount');
      if (!mounted || _exitForDeferredDuoInvite()) return;
      if (anonymousNow) {
        _clearFinishedDuoInvite(
          keepGuestSession: choice == 'signup' && FFAppState().isGuestSession,
        );
        if (choice == 'trial' && historyRef != null) {
          // 공부방 5분 체험. 초대자(호스트)도 게스트와 똑같이 5분으로 막는다.
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DuoGuestStudyPage(
                historyRef: historyRef,
                forceLimitedStudy: true,
              ),
            ),
          );
          return;
        }
        // 가입은 Intro의 로그인 화면이 맡는다. 처음 가입이면 익명 계정에
        // 그대로 붙어(uid 유지) 방금 대화가 남고, 기존 계정이면 위 표로 옮긴다.
        context.goNamed('Intro');
        return;
      }
    }

    if (mounted) {
      if (isInviteGuest) {
        final guestUser = FirebaseAuth.instance.currentUser;
        _clearFinishedDuoInvite(
          keepGuestSession: guestUser == null || guestUser.isAnonymous,
        );
        if (_isDirectMode && guestUser != null && !guestUser.isAnonymous) {
          // The saved call remains in Study Room. Don't block a fresh invite
          // by opening Intro or the previous call's study view automatically.
          _lgDuo('[GUEST-EXIT]', 'member direct — return to mode selection');
          final exitMode = StealthRoomMaster.exitCurrentMode;
          if (exitMode != null) {
            exitMode();
          } else {
            context.goNamed('StealthRoom');
          }
          return;
        }
        // 🚪 [GUEST-EXIT] **방금 한 대화를 보여주고 끝낸다.**
        //   예전에는 곧장 Intro였다. 초대받아 처음 써 본 사람에게 남는
        //   마지막 화면이 로그인 창이었고, 방금 나눈 대화는 어디에도
        //   없었다. 남길 줄이 있으면 공부방으로 보낸다. 익명 비회원은
        //   5분 동안 공부 기능까지 체험한 뒤 가입 안내를 받는다.
        final guestHistoryRef = _myHistoryRef;
        if (guestHistoryRef != null && _historyMessageCount > 0) {
          _lgDuo('[GUEST-EXIT]', 'study_room lines=$_historyMessageCount');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DuoGuestStudyPage(historyRef: guestHistoryRef),
            ),
          );
          return;
        }
        // 한 마디도 오가지 않았으면 열어 봐야 빈 방이다.
        _lgDuo('[GUEST-EXIT]', 'intro reason=no_lines');
        context.goNamed('Intro');
        return;
      } else if (anonymousNow) {
        // 📣 [PROMO] 비회원 초대자. 볼 수 있는 메뉴·로비가 없다. 올린 글이
        //   살아 있으면 Intro에서 기다리다 요청이 오면 이 방으로 돌아온다.
        _lgDuo('[PROMO]', 'guest_host_exit reason=$reason');
        context.goNamed('Intro');
        return;
      }
      if (StealthRoomMaster.exitCurrentMode != null) {
        StealthRoomMaster.exitCurrentMode!();
      } else if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        context.goNamed('Lobby');
      }
    }
  }

  // ============================================================================
  // 📦 [7. UI 빌더 (UI BUILDERS)]
  // 화면 레이아웃 (TopBar, Stage, ControlArea)
  // ============================================================================
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final effectiveBottomPadding =
        MediaQuery.of(context).viewPadding.bottom == 0
            ? 24.0
            : MediaQuery.of(context).viewPadding.bottom + 8.0;

    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await _handleAutoSaveAndExit('system_back');
        },
        child: Stack(children: [
          Container(
            width: widget.width,
            height: widget.height,
            color: Sv.canvas,
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  // 🖼️ 두 방식 모두 자막을 만들지 않는다. 화면은 그림 한 장이다.
                  //   직접 대화 — 두 폰이 붙어 있다는 것만 보여준다.
                  //   만능 통역 — 각자 자기 대화 언어로 말하고 듣는다. 화면에
                  //     글자를 띄우지 않는다. 오간 말은 오리지널만 히스토리로
                  Expanded(
                      child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: _isDirectMode
                              ? _buildDirectStage()
                              : _buildInterpreterStage())),
                  _buildControlArea(effectiveBottomPadding),
                ],
              ),
            ),
          ),
          if (_showLangOverlay) _buildGuestLangOverlay(),
          // 🌐 [INTERP-ORIGIN] 로비 ORIGIN이 실제 발화와 어긋났다는 확인 창.
          //   **통화를 끊지 않는다** — 이 막 뒤에서 대화는 계속 돈다.
          //   꺼진 빌드에서는 판정 자체가 안 돌아 이 값이 늘 null이지만,
          //   플래그를 여기서도 본다 — 화면에 뜨는 것만은 한 눈에 보이게.
          if (kDuoInterpOriginCheck && _originMismatchDetected != null)
            _buildOriginMismatchOverlay(_originMismatchDetected!),
          // 🚪 [EXIT-BUSY] 나가기는 한 번에 끝나지 않는다 — 마지막 발화를
          //   흘려보내고, 대화를 추리고, 방을 닫는 데까지 실기기에서 3.1초가
          //   걸렸다(2026-08-28 실측: 08:26:27.06 → 08:26:30.2). 그동안 화면이
          //   그대로라 유저는 안 눌린 줄 알고 네 번을 더 눌렀다. 첫 탭이 먹었다는
          //   것을 바로 보여주고, 그 위의 탭은 이 막이 받아 삼킨다.
          if (_isExiting) _buildExitingOverlay(),
        ]));
  }

  /// 나가는 동안 덮는 막. 진행을 막으려는 게 아니라 **눌렸다는 것을 보이려는**
  /// 것이다. 여기서 시간을 줄이지는 못한다 — 정리를 건너뛰면 공부방에 원시
  /// 전사가 그대로 남는다.
  Widget _buildExitingOverlay() => Positioned.fill(
        child: AbsorbPointer(
          child: Container(
            color: Sv.canvas.withValues(alpha: 0.72),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Sv.muted),
                  ),
                  SizedBox(height: 16),
                  Text(
                    _surfaceCopy['wrappingUp'],
                    style: TextStyle(
                        color: Sv.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  // 🖼️ 무대 그림은 `duo_stage.dart`에 있다. Firebase도 앱 상태도 모르는
  //   순수 위젯이라 화면 없이 띄워 눈으로 확인할 수 있다.
  Widget _buildDirectStage() => _hasConversationPartner
      ? DuoDirectStage(
          ready: _directReady,
          partnerOnline: _hasConversationPartner,
        )
      : _buildWaitingStage('assets/images/duo_direct_call.png');

  // 무대 그림도 마이크 등과 같은 값을 본다. 화면 어디를 봐도 "지금 말해도
  // 되는가"에 대한 대답이 하나여야 한다.
  Widget _buildInterpreterStage() => _hasConversationPartner
      ? DuoInterpreterStage(
          ready: _interpReady,
          partnerSpeaking: _interpPartnerPhase == InterpPartnerPhase.playing,
        )
      : _buildWaitingStage('assets/images/duo_interpreter.png');

  /// 📡 상대가 아직 안 들어왔다. 두 방식 모두 같은 화면을 쓴다 — 기다리는
  ///   동안에는 직접 대화든 통역이든 유저가 할 일이 똑같이 없다.
  Widget _buildWaitingStage(String backdropAsset) {
    final t = modePickerTextForSystemUi();
    return Column(
      children: [
        Expanded(child: DuoWaitingStage(backdropAsset: backdropAsset)),
        const SizedBox(height: 18),
        Text(
          t['waiting']!,
          style: const TextStyle(
            color: Sv.ink,
            fontSize: 25,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        // 📐 좌우 여백을 준다. 없으면 기기 글자 크기를 키웠을 때 이 한 줄이
        //   화면 양 끝에 닿아 글자가 가장자리에 붙어 버린다(실기기 2.0배
        //   확인, 2026-08-27).
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            _privateGuestWaiting
                ? DuoInviteCopy.forSystemLocale().privateWaitNotice
                : t['connecting']!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Sv.muted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  /// 게스트 팝업 전용 영어 표시명. 초대받는 쪽은 아직 자기 언어를 고르기
  /// 전이라 로비 ORIGIN을 쓸 수 없어서 영어로 고정한다. 호스트가 보는 쪽
  /// (방식 선택 시트·초대 알림)은 [kModePickerText]가 ORIGIN으로 맞춘다.
  /// 저장 id(`kDuoModeDirect`/`kDuoModeInterpreter`)는 어느 쪽도 건드리지 않는다.
  static String _modeTitleEn(String mode) => modePickerTextForSystemUi()[
      mode == kDuoModeDirect ? 'directTitle' : 'interpTitle']!;

  static String _modeDescEn(String mode) => modePickerTextForSystemUi()[
      mode == kDuoModeDirect ? 'directDesc' : 'interpDesc']!;

  /// 🆕 [모드 선택 — 호스트 전용] 초대장을 만들기 직전에 뜬다.
  /// 여기서 고른 값만이 세션 문서의 `mode`가 된다.
  Future<String?> _showHostModePicker() {
    String picked = _duoMode;
    // 글자는 로비 Chat Lang을 따른다 — 초대 흐름 셋이 같은 말을
    // 쓴다(팝업 · 초대 완료 알림 · 실패 알림).
    final Map<String, String> t = modePickerTextForSystemUi();
    return showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Widget tile(String mode) {
          final bool selected = picked == mode;
          final bool isDirect = mode == kDuoModeDirect;
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setS(() => picked = mode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: selected ? Sv.lavender : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? Sv.purple : Sv.line,
                  width: selected ? 1.8 : 1.0,
                ),
              ),
              // 📐 아이콘·글·표시를 **세로 가운데**로 맞춘다. 예전에는 위로
              //   붙여 놓아서, 설명이 두 줄이 되면 아이콘만 덩그러니 위에
              //   남고 칸이 길어졌다. 가운데로 모으면 칸이 짧아지고 세 요소가
              //   한 줄로 읽힌다.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected ? Sv.purple : Sv.lavender,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      isDirect ? Icons.call_rounded : Icons.graphic_eq_rounded,
                      size: 23,
                      color: selected ? Colors.white : Sv.muted,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDirect ? t['directTitle']! : t['interpTitle']!,
                          style: const TextStyle(
                            color: Sv.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isDirect ? t['directDesc']! : t['interpDesc']!,
                          style: const TextStyle(
                            color: Sv.muted,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                        // 💰 통역은 초대자가 양쪽 몫을 낸다(2026-11-09). 작은 글씨.
                        if (!isDirect && t['interpPayNote'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            t['interpPayNote']!,
                            style: const TextStyle(
                              color: Sv.muted,
                              fontSize: 11,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      key: ValueKey(selected),
                      size: 24,
                      color: selected ? Sv.purple : Sv.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // 📐 라벨만 있는 고르는 자리라 배율에 천장을 씌운다. 글꼴을 크게
        //   써 둔 기기에서는 두 칸과 버튼이 한 화면에 안 들어와 팝업 안이
        //   스크롤됐다(실기기 확인, 2026-08-27).
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Sv.line),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 32,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 제목과 부제는 가운데. 고를 것이 둘뿐이라 왼쪽으로
                      // 붙이면 팝업이 한쪽으로 쏠려 보인다.
                      Text(
                        t['title']!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Sv.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t['subtitle']!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Sv.muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      tile(kDuoModeDirect),
                      tile(kDuoModeInterpreter),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: Sv.muted,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              t['note']!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Sv.muted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Sv.muted,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(
                                t['cancel']!,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: Sv.purple,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: () => Navigator.pop(ctx, picked),
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 19,
                              ),
                              label: Text(
                                t['invite']!,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// 🆕 [모드 표시 — 게스트 전용] 호스트가 정한 방식을 **읽기 전용**으로 보여준다.
  /// 게스트는 이 값을 바꿀 수 없다. 언어만 고른다.
  Widget _buildInvitedModeBadge() {
    final bool loading = _pendingModeLoading;
    final bool direct = _isDirectMode;
    final t = modePickerTextForSystemUi();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Sv.purple.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Sv.purple, width: 1.2),
      ),
      child: Row(children: [
        Icon(direct ? Icons.record_voice_over : Icons.graphic_eq_rounded,
            size: 20, color: Sv.purple),
        const SizedBox(width: 12),
        Expanded(
          child: loading
              ? Text(_surfaceCopy['checkingInvitation'],
                  style: TextStyle(color: Sv.muted, fontSize: 13))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${direct ? t['directTitle'] : t['interpTitle']} ${_surfaceCopy['invitation']}',
                        style: const TextStyle(
                            color: Sv.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(direct ? t['directDesc']! : t['interpDesc']!,
                        style: const TextStyle(
                            color: Sv.muted, fontSize: 12, height: 1.3)),
                  ],
                ),
        ),
      ]),
    );
  }

  // 🆕 [게스트 언어 오버레이] 초대 게스트 입장 전 ORIGIN/TARGET 선택 게이트
  /// 🌐 [INTERP-ORIGIN] "지금 말씀하시는 언어가 설정과 다릅니다" 확인 창.
  ///
  /// 게스트 입장 오버레이와 **같은 모양**을 쓴다 — 유저가 이미 한 번 본
  /// 화면이라 무엇을 고르는 자리인지 설명이 필요 없다. 다른 것은 제목과
  /// 버튼 둘뿐이다.
  ///
  /// ⚠️ 통화를 끊지 않는다. 이 막 뒤에서 마이크도 재생도 계속 돈다.
  Widget _buildOriginMismatchOverlay(String detected) {
    const List<String> langs = _kGuestLangs;
    String native = langs.contains(FFAppState().chatLang)
        ? FFAppState().chatLang
        : _kGuestDefaultNativeLang;
    String target = langs.contains(FFAppState().targetLang)
        ? FFAppState().targetLang
        : _kGuestDefaultTargetLang;
    // 감지된 언어를 ORIGIN 자리에 **미리 골라 둔다** — 유저가 눌러야 할
    // 것이 보통 이 값이고, 그대로 Apply만 누르면 끝나야 한다.
    if (langs.contains(detected)) native = detected;

    // 🎯 [TARGET] **사용자가 실제로 만졌을 때만 저장한다.**
    //
    //   안 만졌는데 위 `target` 값을 그대로 되쓰면 두 가지가 조용히 망가진다.
    //     ① 목록(12개) 밖의 배울 언어를 쓰던 사람은 기본값으로 덮인다
    //        (`_kGuestDefaultTargetLang`으로 보정한 표시값이 저장된다)
    //     ② 바꾸지도 않은 값이 prefs에 다시 쓰인다
    //   이 창은 ORIGIN을 고치자고 띄운 것이지 배울 언어를 건드리자는 것이
    //   아니다. 만진 것만 저장한다.
    bool targetTouched = false;

    Widget dropdown(String label, String value, Color color,
        void Function(String?) onChanged) {
      return Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                dropdownColor: Colors.white,
                style: const TextStyle(color: Sv.ink, fontSize: 15),
                items: langs
                    .map((l) =>
                        DropdownMenuItem<String>(value: l, child: Text(l)))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      );
    }

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        child: Center(
          child: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setLocal) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: const Color(0xFFF59E0B), width: 1.5)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 감지된 언어로 적는다 — 로비값으로 적으면 읽어야 할
                    // 사람이 못 읽는다(서클톡 안내가 같은 이유로 그렇다).
                    Text(originLanguageCheckPromptLine(detected),
                        style: const TextStyle(
                            color: Sv.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    // "재설정하셔도 됩니다" — 위 줄과 한 쌍이라 같은 언어로 적는다.
                    //   영어로 박아 두었더니 안내만 감지된 언어고 설명은 영어인
                    //   잡탕이었다.
                    Text(originLanguageResetHintLine(detected),
                        style: const TextStyle(
                            color: Sv.muted, fontSize: 13, height: 1.35)),
                    const SizedBox(height: 22),
                    dropdown(
                        _surfaceCopy['languageLabelOrigin'], native, Sv.purple,
                        (val) {
                      if (val != null) setLocal(() => native = val);
                    }),
                    const SizedBox(height: 18),
                    dropdown(
                        _surfaceCopy['languageLabelLearning'], target, Sv.teal,
                        (val) {
                      if (val == null) return;
                      setLocal(() {
                        target = val;
                        targetTouched = true;
                      });
                    }),
                    const SizedBox(height: 26),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Sv.purple,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      // 만지지 않은 Target은 넘기지 않는다(null = 그대로 둔다).
                      onPressed: () => unawaited(_applyOriginChange(
                          native, targetTouched ? target : null)),
                      child: Text(_surfaceCopy['apply'],
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _keepCurrentOrigin,
                      child: Text(_surfaceCopy['keepCurrent'],
                          style: TextStyle(color: Sv.muted, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuestLangOverlay() {
    const List<String> langs = _kGuestLangs;
    // 열릴 때 이미 보정했지만, 다른 경로로 값이 바뀐 채 다시 그려질 수도 있다.
    String native = langs.contains(FFAppState().chatLang)
        ? FFAppState().chatLang
        : _kGuestDefaultNativeLang;
    String target = langs.contains(FFAppState().targetLang)
        ? FFAppState().targetLang
        : _kGuestDefaultTargetLang;

    Widget dropdown(String label, String value, Color labelColor,
        ValueChanged<String?> onChanged,
        {String? subtitle, bool subtitleBelow = false}) {
      Widget labelWidget;
      if (subtitle != null && !subtitleBelow) {
        labelWidget = Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(label,
                    style: TextStyle(
                        color: labelColor,
                        fontSize: 12,
                        letterSpacing: 1,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(subtitle,
                    style: const TextStyle(
                        color: Sv.muted, fontSize: 10, letterSpacing: 0.5)),
              ),
            ]);
      } else if (subtitle != null && subtitleBelow) {
        labelWidget =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: labelColor,
                  fontSize: 12,
                  letterSpacing: 1,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: const TextStyle(
                  color: Sv.muted, fontSize: 10, letterSpacing: 0.3)),
        ]);
      } else {
        labelWidget = Text(label,
            style: TextStyle(
                color: labelColor,
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.bold));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          labelWidget,
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
                color: Sv.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Sv.line)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: value,
                dropdownColor: Colors.white,
                icon: const Icon(Icons.unfold_more_rounded,
                    color: Sv.muted, size: 20),
                style: const TextStyle(
                    color: Sv.ink, fontSize: 15, fontWeight: FontWeight.w600),
                items: langs
                    .map((l) =>
                        DropdownMenuItem<String>(value: l, child: Text(l)))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      );
    }

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 28),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Sv.purple, width: 1.5)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_surfaceCopy['conversationLanguages'],
                      style: TextStyle(
                          color: Sv.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  _buildInvitedModeBadge(),
                  if (!_boardGuestLanguagesConfirmed) ...[
                    const SizedBox(height: 6),
                    Text(_surfaceCopy['guestLanguageHint'],
                        style: TextStyle(color: Sv.muted, fontSize: 13)),
                    const SizedBox(height: 22),
                    dropdown(
                        _surfaceCopy['languageLabelOrigin'], native, Sv.purple,
                        (val) {
                      if (val != null) {
                        setState(
                            () => FFAppState().selectConversationLanguage(val));
                      }
                    }, subtitleBelow: false),
                    const SizedBox(height: 18),
                    dropdown(
                        _surfaceCopy['languageLabelLearning'], target, Sv.teal,
                        (val) {
                      if (val != null) {
                        setState(() => FFAppState().targetLang = val);
                      }
                    }, subtitleBelow: true),
                  ],
                  const SizedBox(height: 28),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Sv.purple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    onPressed: () {
                      final String? roomId = _pendingJoinRoomId;
                      // 손대지 않은 드롭다운의 표시값을 그대로 확정한다.
                      FFAppState().selectConversationLanguage(native);
                      FFAppState().targetLang = target;
                      _lgDuo('[GUEST-LANG]',
                          'entered origin=$native target=$target sttLang=${_mapLanguageToCode(native)}');
                      setState(() {
                        _showLangOverlay = false;
                        _pendingJoinRoomId = null;
                      });
                      if (roomId != null && roomId.isNotEmpty) {
                        _joinAsGuest(roomId);
                      }
                    },
                    child: Text(_surfaceCopy['enter'],
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerIndicator() {
    if (!_hasConversationPartner) return const SizedBox.shrink();
    if (_isAiDuo) return const SizedBox.shrink();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.person, color: Sv.muted, size: 20),
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF34D399),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 다른 대화 모드와 같은 자리의 이전 버튼. 상대를 기다리는 중에도
              // 항상 보인다. 아래 Cancel Connection과 같은 저장·종료 경로다.
              IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Sv.muted),
                  tooltip: _surfaceCopy['back'],
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  // 아이콘 모양은 그대로 두고 오른쪽의 빈 공간까지 눌리게 한다.
                  // 통화를 마친 뒤 엄지로 누를 때 56dp는 가장자리에서 빗나갔다.
                  constraints:
                      const BoxConstraints(minWidth: 56, minHeight: 56),
                  onPressed: _handleAutoSaveAndExit),
              // 초대는 방을 만든 호스트만 낼 수 있다. 게스트에게는 버튼 자체를
              // 노출하지 않는다 — 눌러서 역할이 뒤집히는 경로를 없앤다.
              //
              // 👆 [터치 영역] 36×36이라 눌리는 자리가 아이콘보다 겨우 컸다.
              //   안드로이드 권장 최소가 48이고, 방을 시작하려면 반드시 거쳐야
              //   하는 버튼이라 뒤로가기와 같은 56으로 넓힌다. 어디를 눌러야
              //   하는지 보이도록 옅은 원도 깐다 — 아이콘만 떠 있으면 눌러도
              //   되는 곳인지 알기 어렵다.
              // Once the partner joins, the back button appears in this same
              // row. Keeping the invite button too overflows narrow phones.
              // An already connected room does not need another invite action.
              if (_amIHost && !_hasConversationPartner)
                IconButton(
                  icon: AnimatedBuilder(
                    animation: _invitePulse,
                    builder: (context, child) => Opacity(
                      opacity: 0.35 + (_invitePulse.value * 0.65),
                      child: Transform.scale(
                        scale: 0.92 + (_invitePulse.value * 0.16),
                        child: child,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1,
                      color: Sv.ink,
                      size: 24,
                    ),
                  ),
                  tooltip: _surfaceCopy['issueDuoInvite'],
                  onPressed: _shareInviteCode,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 56, minHeight: 56),
                  style: IconButton.styleFrom(
                    backgroundColor: Sv.purple.withValues(alpha: 0.22),
                    shape: const CircleBorder(),
                    minimumSize: const Size(48, 48),
                  ),
                ),
              const SizedBox(width: 4),
              _buildPartnerIndicator(),
              // 🚩 신고는 상대가 있을 때만. 초대 버튼이 사라진 자리를 쓴다.
              if (_hasConversationPartner && !_isExiting && !_isAiDuo)
                IconButton(
                  icon: const Icon(Icons.outlined_flag_rounded,
                      color: Sv.error, size: 22),
                  tooltip: DuoInviteCopy.forSystemLocale()['reportTooltip'],
                  onPressed: _reportPartner,
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                ),
            ],
          ),
          const Spacer(),
          // 📚 [STUDY-PEEK] 통화 중에 공부방을 잠깐 들여다보는 문.
          //
          //   초대받아 들어온 사람은 스텔스룸을 거치지 않아서 히스토리로 가는
          //   길이 아예 없었다. 방금 오간 말이 글로 쌓이는데도 볼 수가 없다.
          //
          //   **`pushNamed`다 — 통화를 끊지 않는다.** 이 화면은 아래에 그대로
          //   살아 있고, 마이크도 릴레이도 돌아간다. 뒤로 나오면 하던 통화가
          //   그 자리에 있다. `goNamed`로 갈아치우면 통화가 끊긴다.
          if (!_isAiDuo) _buildStudyRoomPill(),
          const Spacer(),
          // 글자 크기·원어 보기 버튼은 없다. 두 방식 다 화면에 글자를 띄우지
          // 않으므로 조절할 대상 자체가 없다.
          const SizedBox(width: 4),
          // ⏳ [SESSION] 10분 세션이 끝나 가는 것을 여기서도 알린다.
          //
          //   예전에는 이 배지가 보유시간만 보여 줬다. 세 대화 모드 중
          //   Duo만 세션 잔여 초를 구독하지 않아, 통화하다 10분이 끝나도
          //   미리 알 방법이 없었다. Circle Talk·Scenario Talk가 쓰는 그
          //   위젯을 그대로 쓴다 — 같은 신호가 모드마다 다르면 안 된다.
          //     · 30초 전 — 시간 칸이 남은 초를 센다
          //     · 10초 전 — 점이 주황으로 깜빡인다
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                BillingSessionDot(onTapWhenPaused: () {
                  if (_billingStarted) resetBillingIdle();
                }),
                const SizedBox(width: 6),
                const BillingTimeLabel(
                    style:
                        TextStyle(color: Sv.ink, fontWeight: FontWeight.bold)),
              ])),
        ],
      ),
    );
  }

  /// 🏫 [SR] 공부방으로 가는 알약. **모양은 다른 화면과 똑같다** — 설정
  /// 페이지·대화방·공부방에 단 것과 같은 알약이라 어디서 보든 같은 문이다.
  ///
  /// 다만 여기만 `pushNamed`다. 다른 화면은 자리를 내주고 가지만(과금이 도는
  /// 방이라 정리돼야 차감이 멈춘다), 통화는 **끊으면 안 된다.** 이 화면을
  /// 아래에 살려 둔 채 위에 얹고, 뒤로 나오면 하던 통화가 그 자리에 있다.
  Widget _buildStudyRoomPill() {
    return Tooltip(
      message: _surfaceCopy['studyRoom'],
      child: GestureDetector(
        onTap: () => context.pushNamed('ChatHistory'),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Sv.line),
          ),
          child: const Text(
            "SR",
            maxLines: 1,
            style: TextStyle(
              color: Sv.ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlArea(double bottomPadding) {
    // 📡 기다리는 동안에는 상태 문구가 무대에 이미 크게 적혀 있다. 여기에
    //   또 적으면 같은 말이 두 번이라, 그 자리를 유일하게 할 수 있는 일에
    //   내준다 — 그만두기. 위 `<`와 같은 곳으로 가지만, 기다리는 화면에서
    //   구석의 화살표는 눈에 잘 안 띈다.
    if (!_hasConversationPartner) {
      final t = modePickerTextForSystemUi();
      return Container(
        padding: EdgeInsets.fromLTRB(24, 8, 24, bottomPadding),
        decoration: const BoxDecoration(color: Sv.canvas),
        child: SizedBox(
          height: 76,
          child: Center(
            child: OutlinedButton.icon(
              onPressed: () =>
                  unawaited(_handleAutoSaveAndExit('cancel_button')),
              icon: const Icon(Icons.cancel_outlined, size: 19),
              label: Text(
                t['cancelConnection']!,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Sv.purple,
                side: const BorderSide(color: Sv.purple),
                backgroundColor: Colors.white.withValues(alpha: 0.5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      );
    }

    // 직접 통화는 게스트 입장 시 마이크가 자동으로 열린다. 이 자리에 마이크
    // 버튼을 두면 눌러야 통화가 시작되는 화면으로 오해할 수 있으므로 상태
    // 문구만 남긴다. 기존 버튼 높이는 유지해 화면의 세로 배치가 흔들리지 않는다.
    if (_isDirectMode) {
      return Container(
        margin: EdgeInsets.fromLTRB(24, 14, 24, bottomPadding),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: Sv.card(color: Sv.mint),
        child: SizedBox(
          height: 76,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _pttLabel(),
              style: const TextStyle(
                color: Sv.teal,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.fromLTRB(24, 14, 24, bottomPadding),
      padding: const EdgeInsets.all(14),
      decoration: Sv.card(color: Sv.mint),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              _interpStatusLabel(),
              style: TextStyle(
                color: _interpReady ? Sv.teal : Sv.muted,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          // 🔁 [INTERP-RETRY] 자동 3회가 다 끝났을 때만 나온다. 그 전에는
          //   시계가 알아서 다시 걸므로 누를 것이 없다.
          if (_interpShowManualRetry) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: _retryInterpreterNow,
              style: TextButton.styleFrom(
                foregroundColor: Sv.purple,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 48),
              ),
              child: Text(_surfaceCopy['retry'],
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ],
          const SizedBox(width: 12),
          _buildInterpreterMicIndicator(),
        ],
      ),
    );
  }

  /// 🔵 [INTERP-LIVE] 마이크 **상태등**. 버튼이 아니다.
  ///
  /// 누를 수 없게 만든 것이 핵심이다 — `GestureDetector`가 없으므로 탭해도
  /// 아무 일도 일어나지 않고, 그래서 "눌러야 시작되는 화면"으로 오해할 수
  /// 없다. 밝기의 근거는 오직 [_interpReady] 하나이고, 그 값은 PCM이 실제로
  /// STT로 갈 수 있는 조건과 같은 것을 본다.
  Widget _buildInterpreterMicIndicator() {
    final bool ready = _interpReady;
    final bool speaking = _interpMicPhase == InterpMicPhase.speaking;
    final bool playing = _interpPartnerPhase == InterpPartnerPhase.playing;

    // 발화 중 초록 / 준비 완료 파랑 / 그 외 회색.
    final Color accent =
        speaking ? const Color(0xFF34D399) : (ready ? Sv.purple : Sv.line);
    // 상대 말이 나가는 동안에는 glow를 줄여 "지금은 내 차례가 아니다"를 보인다.
    final double glow = speaking ? 0.30 : (ready ? 0.18 : 0.0);

    return AnimatedBuilder(
      animation: _interpPulse,
      builder: (context, child) {
        // 맥박은 발화 중에만 돈다(`_setInterpMicPhase`가 켜고 끈다).
        final double pulse = speaking ? _interpPulse.value : 0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: ready ? 0.14 : 0.06),
            shape: BoxShape.circle,
            border: Border.all(color: accent, width: ready ? 2.4 : 1.4),
            boxShadow: glow <= 0
                ? null
                : [
                    BoxShadow(
                      color:
                          accent.withValues(alpha: playing ? glow * 0.4 : glow),
                      blurRadius: 18 + pulse * 8,
                      spreadRadius: 2 + pulse * 3,
                    ),
                  ],
          ),
          child: Icon(
            ready ? Icons.mic_rounded : Icons.mic_off_rounded,
            color: accent,
            size: 34,
          ),
        );
      },
    );
  }
}

// ============================================================================
// 📦 [Box 7-1: 듀오 전용 AI 뇌 (DuoBrain)]
// 통역 전용 클래스 — 원문 1개를 받아 [내 타겟 + 내 오리지널] 동시 생성 (단일 GPT 호출)
// ⚠️ 절대 대화에 끼어들지 않음. 오직 번역만 수행 (양방향 통역폰 규칙).
// ============================================================================
class DuoBrain {
  static final http.Client client = http.Client();

  /// 네트워크가 없거나 AI 정리가 실패했을 때 쓰는 보수적인 직접 통화 필터.
  /// 짧다는 이유만으로 "네/아니요" 같은 실제 답변을 버리지는 않는다.
  /// 🧹 [CLEANUP] 모델을 못 부를 때 쓰는 규칙 폴백.
  ///
  /// **고르지 않는다.** 예전에는 인사·추임새 목록과 "직전과 같은 글"을
  /// 정규식으로 쳐냈다. 그러면 "네"·"응"·"안녕"처럼 실제로 오간 말이 중요도가
  /// 낮다는 이유로 사라진다. 대화에서 무엇이 중요한지는 판단하지 않는 것이
  /// 원칙이다(2026-08-28 실장님 지시).
  ///
  /// 여기서 거르는 것은 **글이 아예 없는 줄 하나뿐**이다. 기술적 중복은 저장
  /// 단계의 `_savedDirectItemIds`가 item id로 이미 막고, 되먹임 중복 판정은
  /// 양쪽 타임라인을 함께 봐야 하므로 이 자리에서 하지 않는다.
  static Map<int, String> filterDirectStudyTurns(
      List<Map<String, dynamic>> turns) {
    final kept = <int, String>{};
    for (final turn in turns) {
      final index = turn['index'] as int?;
      final text = turn['text']?.toString().trim() ?? '';
      if (index == null || text.isEmpty) continue;
      kept[index] = text;
    }
    return kept;
  }

  /// 🧹 오간 대화를 **읽기 좋게 정돈한다. 고르지 않는다.**
  ///
  /// 두 사람이 실제로 한 말은 짧든 평범하든 전부 남긴다. 빼는 것은 되먹임,
  /// 중복 전사, 사람 소리가 아닌 전사 잡음뿐이다 — 무엇이 중요한 말인지는
  /// 판단하지 않는다(2026-08-28 실장님 지시).
  ///
  /// null은 호출/파싱 실패, 빈 map은 남길 줄이 하나도 없다는 뜻이다.
  static Future<Map<int, DuoCleanedTurn>?> curateDirectStudyTurns({
    required String key,
    required List<Map<String, dynamic>> turns,
  }) async {
    if (key.isEmpty || turns.isEmpty) return null;
    try {
      final uri = SecureAiGateway.openAiUri('/v1/chat/completions');
      const prompt =
          '''You prepare a two-person DIRECT VOICE CALL transcript for a language-study room.

Your job is CLEANUP, not selection. You never decide what matters in a conversation. Two real people spoke; keep what they said and tidy only the mess speech-to-text made.

KEEP EVERY TURN A PERSON ACTUALLY SPOKE, however short or ordinary:
questions, answers, agreements, refusals, backchannels, reactions, self-corrections, repeated words, greetings, hesitations that carry meaning. "Yeah." "No." "Really?" "Wait." "Okay." "Hey." are real conversation and stay. Never drop a turn because it looks unimportant, low-value, obvious, or not worth studying. Importance is not yours to judge.

Judge every turn by its CONVERSATIONAL FUNCTION in context, never by its length or its wording. A one-syllable turn is often a real reply.

  "Are you going tomorrow?" / "어." -> agreement. included.
  "Not today, Friday."      / "아." -> realization. included.
  "What did you say?"       / "어?" -> asking again. included.
  "I think that..."         / "음... 흠..." while holding your own turn -> only thinking aloud. hesitation.

Mark a turn "hesitation" ONLY when the speaker was filling their own pause and the turn carries no reply, question, reaction, or agreement. When the turn answers, asks, reacts, corrects, or changes what happens next, it is "included" however short. If you are unsure, choose "included".

Leave a turn out of your answer entirely only for machine noise: the identical final transcript stored twice for the same moment, or text with no speech behind it. A person genuinely repeating themselves is NOT a duplicate; matching words alone never justify removal.

For every turn, tidy only the surface: spacing and punctuation, and an unmistakable mis-hearing that the surrounding turns settle. Never add facts, merge different speakers, reorder the conversation, complete an uncertain fragment, fix the speaker's grammar, or make anyone sound more fluent than they were. Do not summarize, compress, or translate.

Return strict JSON only:
{"turns":[{"index":0,"text":"cleaned original-language utterance","state":"included"}]}
"state" is "included" or "hesitation". Use only supplied indexes, at most once each, in original order. Return every index you were given unless it is machine noise.''';
      final response = await client
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $key',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode({
              'model': kDuoCanonicalModel,
              'reasoning_effort': kHistoryTextReasoningEffort,
              'max_completion_tokens': 6000,
              'response_format': {'type': 'json_object'},
              'messages': [
                {'role': 'system', 'content': prompt},
                {
                  'role': 'user',
                  'content': jsonEncode({'turns': turns})
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        debugPrint('[Duo][DirectCurate] status=${response.statusCode}');
        return null;
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      logCompletionBudget('[Duo][DirectCurate]', body);
      final content = body['choices']?[0]?['message']?['content']?.toString();
      if (content == null || content.trim().isEmpty) return null;
      final decoded = jsonDecode(_cleanJsonString(content));
      final output = decoded['turns'];
      if (output is! List) return null;

      final supplied = <int, String>{
        for (final turn in turns)
          if (turn['index'] is int)
            (turn['index'] as int): turn['text']?.toString().trim() ?? '',
      };
      final curated = <int, DuoCleanedTurn>{};
      int lastIndex = -1;
      for (final item in output) {
        if (item is! Map) return null;
        final index = (item['index'] as num?)?.toInt();
        final text = item['text']?.toString().trim() ?? '';
        final original = index == null ? null : supplied[index];
        if (index == null ||
            original == null ||
            index <= lastIndex ||
            text.isEmpty ||
            text.length > (original.length * 2 + 40).clamp(80, 600)) {
          return null;
        }
        // 모르는 값은 보이는 쪽으로 친다 — 감추는 쪽이 기본이 되면 안 된다.
        final bool hesitation =
            item['state']?.toString().trim().toLowerCase() == 'hesitation';
        curated[index] = DuoCleanedTurn(text: text, hesitation: hesitation);
        lastIndex = index;
      }
      return curated;
    } catch (e) {
      debugPrint('[Duo][DirectCurate] failed=${e.runtimeType}');
      return null;
    }
  }

  /// 통화 중 **재생용** 번역. 한 언어만 만든다.
  ///
  /// `processTranslation`은 배울 언어와 대화 언어를 JSON 두 칸으로 한꺼번에
  /// 만든다. 통화 중에 필요한 건 **내 대화 언어 한 칸뿐**이다(배울 언어는
  /// 공부방이 히스토리를 열 때 만든다). 그래서 여기서는 JSON도 쓰지 않고
  /// 평문 한 줄만 받는다 — 나올 글자가 절반 이하로 줄고, 파싱 실패라는
  /// 실패 모드 자체가 없어진다.
  /// 💬 [말투 문맥] 도착 언어에 존댓말·경어 구분이 있을 때만 번역에 붙인다.
  ///
  /// 문장 하나만 보내면 모델이 앞 대화의 말투를 모른다. 2026-11-07 실기기
  /// A/B(영→한 20턴 중 6턴이 반말로 섞임 → 문맥 6줄을 붙이자 10턴 모두 존댓말,
  /// 번역 지연 차이는 오차 범위)에서 확인했다. 영어처럼 구분이 없는 도착
  /// 언어는 효과가 없어 붙이지 않는다 — 입력만 늘기 때문이다.
  /// 일본어는 시험하지 않았다. 같은 문제가 있을 것으로 보고 넣었다.
  static const Set<String> _kRegisterLangs = <String>{'Korean', 'Japanese'};
  static const int _kContextLines = 6;
  static final List<String> _contextLines = <String>[];

  /// 방금 오간 한 줄을 기억한다. [who]는 'Me'(내가 한 말) 또는 'Partner'.
  /// 메모리에만 두고 로그·저장은 하지 않는다.
  static void rememberContextLine(String who, String line) {
    final String clean = line.trim();
    if (clean.isEmpty) return;
    _contextLines.add('$who: $clean');
    while (_contextLines.length > _kContextLines) {
      _contextLines.removeAt(0);
    }
  }

  static void clearContext() => _contextLines.clear();

  /// 시스템 프롬프트 뒤에 붙일 블록. 붙일 이유가 없으면 빈 문자열.
  @foundation.visibleForTesting
  static String contextBlock(String toLang) {
    if (!_kRegisterLangs.contains(toLang) || _contextLines.isEmpty) return '';
    return "\n\nRECENT CONVERSATION (reference only — use it to resolve what "
        "pronouns and short replies refer to, and keep the same politeness "
        "level the speakers already use. Do NOT translate, answer, or repeat "
        "these lines. Translate ONLY the utterance in the user message):\n"
        "${_contextLines.join("\n")}";
  }

  static Future<String?> translateForSpeech({
    required String key,
    required String text,
    required String srcLang,
    required String toLang,
    // 빈 응답이 한 번 나오는 것은 흔하다. 두 번 나오면 그건 이 발화 자체다.
    int maxAttempts = 2,
  }) async {
    final String source = text.trim();
    if (key.isEmpty || source.isEmpty) return null;
    // 🔁 빈 응답·오류는 **한 번 더** 물어본다. 여기서 포기하면 호출부가
    //   그 턴을 통째로 접는다 — 원문 재생 폴백은 제거했다.
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final Uri uri = SecureAiGateway.openAiUri('/v1/chat/completions');
        final String prompt =
            "You are a translation engine for a live interpreter app.\n"
            "You are NOT a chat assistant. NEVER reply, comment, answer, or ask "
            "questions. NEVER continue the conversation.\n\n"
            "Translate the utterance from $srcLang into natural spoken $toLang.\n"
            "Preserve tone, intent, names, and numbers exactly. Do not add or "
            "remove meaning.\n"
            "WHO THE UTTERANCE IS ABOUT: $srcLang leaves out a subject that is "
            "already understood; $toLang cannot. Two people are talking, so almost "
            "every utterance is about one of them. The speaker is \"I\". The one "
            "being spoken to is \"you\". NEVER call either of them \"he\", \"she\", "
            "or \"they\".\n"
            "When the utterance really is about somebody else, $srcLang says so out "
            "loud, so name that person the way it named them: the teacher, my "
            "friend, your mom, or their name. Never invent a gender. Use \"he\" or "
            "\"she\" only when the utterance says which one, and \"they\" only when "
            "it gives you no such word to reuse.\n"
            "Always translate whatever words are present — a fragment, a "
            "single word, or something you are unsure of. Make your best "
            "attempt and still return a translation.\n"
            "Return an empty response ONLY if the input contains no words "
            "at all.\n"
            "Return ONLY the translated sentence — no quotes, no label, no "
            "explanation."
            "${contextBlock(toLang)}";
        final res = await client
            .post(uri,
                headers: {
                  'Authorization': 'Bearer $key',
                  'Content-Type': 'application/json; charset=utf-8'
                },
                body: jsonEncode({
                  ...kDuoLiveTranslationModelOptions,
                  // 한 문장이면 충분하다. 400은 JSON 두 칸 시절의 값이다.
                  'max_completion_tokens': 200,
                  'messages': [
                    {'role': 'system', 'content': prompt},
                    {'role': 'user', 'content': source},
                  ]
                }))
            .timeout(const Duration(seconds: 10));
        if (res.statusCode != 200) {
          debugPrint('[Duo][SpeechTranslate] status=${res.statusCode} '
              'attempt=$attempt/$maxAttempts');
          continue;
        }
        final body =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final choices = body['choices'] as List? ?? const <dynamic>[];
        // ⚠️ 예전에는 아래 두 갈래가 **로그 한 줄 없이** null을 냈다.
        //   그래서 실기기 로그만 보고는 API가 죽은 것인지 모델이 침묵한
        //   것인지 가릴 수 없었다. 둘을 갈라 남긴다.
        if (choices.isEmpty) {
          debugPrint('[Duo][SpeechTranslate] empty_choices '
              'attempt=$attempt/$maxAttempts');
          continue;
        }
        final message = (choices.first as Map<String, dynamic>)['message']
            as Map<String, dynamic>?;
        final out = (message?['content'] ?? '').toString().trim();
        if (out.isEmpty) {
          debugPrint('[Duo][SpeechTranslate] empty_content '
              'attempt=$attempt/$maxAttempts srcLen=${source.length}');
          continue;
        }
        return out;
      } catch (e) {
        debugPrint('[Duo][SpeechTranslate] failed=${e.runtimeType} '
            'attempt=$attempt/$maxAttempts');
      }
    }
    return null;
  }

  /// 🌊 [INTERP-STREAM] 같은 번역을 **흘려 받는** 변형.
  ///
  /// 위 [translateForSpeech]와 **모델·프롬프트·온도·상한이 모두 같다.** 다른
  /// 것은 응답을 한 번에 받느냐 델타로 받느냐뿐이다 — 그래야 지연이 줄어든
  /// 원인을 "스트리밍"으로만 돌릴 수 있다. 모델을 같이 바꾸면 무엇 덕분인지
  /// 영영 못 가린다.
  ///
  /// 기존 함수는 **그대로 둔다.** A/B 비교와 폴백에 쓰인다.
  ///
  /// ⚠️ 재시도가 없다. 스트림이 이미 일부 흘러갔는데 다시 물으면 앞 조각을
  ///   두 번 읽게 된다. 실패는 호출부가 판단한다(빈 결과면 그 턴을 접는다).
  static Stream<String> translateForSpeechStreaming({
    required String key,
    required String text,
    required String srcLang,
    required String toLang,
    Duration timeout = const Duration(seconds: 15),
  }) async* {
    final String source = text.trim();
    if (key.isEmpty || source.isEmpty) return;

    // 프롬프트는 위 함수와 **한 글자도 다르지 않아야 한다.**
    final String prompt =
        "You are a translation engine for a live interpreter app.\n"
        "You are NOT a chat assistant. NEVER reply, comment, answer, or ask "
        "questions. NEVER continue the conversation.\n\n"
        "Translate the utterance from $srcLang into natural spoken $toLang.\n"
        "Preserve tone, intent, names, and numbers exactly. Do not add or "
        "remove meaning.\n"
        "WHO THE UTTERANCE IS ABOUT: $srcLang leaves out a subject that is "
        "already understood; $toLang cannot. Two people are talking, so almost "
        "every utterance is about one of them. The speaker is \"I\". The one "
        "being spoken to is \"you\". NEVER call either of them \"he\", \"she\", "
        "or \"they\".\n"
        "When the utterance really is about somebody else, $srcLang says so out "
        "loud, so name that person the way it named them: the teacher, my "
        "friend, your mom, or their name. Never invent a gender. Use \"he\" or "
        "\"she\" only when the utterance says which one, and \"they\" only when "
        "it gives you no such word to reuse.\n"
        "Always translate whatever words are present — a fragment, a "
        "single word, or something you are unsure of. Make your best "
        "attempt and still return a translation.\n"
        "Return an empty response ONLY if the input contains no words "
        "at all.\n"
        "Return ONLY the translated sentence — no quotes, no label, no "
        "explanation."
        "${contextBlock(toLang)}";

    final request = http.Request(
      'POST',
      SecureAiGateway.openAiUri('/v1/chat/completions'),
    );
    request.headers.addAll(<String, String>{
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json; charset=utf-8',
    });
    request.body = jsonEncode(<String, dynamic>{
      ...kDuoLiveTranslationModelOptions,
      'stream': true,
      'max_completion_tokens': 200,
      'messages': <Map<String, String>>[
        {'role': 'system', 'content': prompt},
        {'role': 'user', 'content': source},
      ],
    });

    // 앱 수명 공유 클라이언트를 쓴다 — 매번 새로 열면 TLS 수립에 1~2초가 나간다.
    final response = await client.send(request).timeout(timeout);
    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      debugPrint('[Duo][SpeechTranslateStream] status=${response.statusCode} '
          'body=${body.length > 200 ? body.substring(0, 200) : body}');
      return;
    }

    await for (final line in response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      if (!line.startsWith('data: ') || line == 'data: [DONE]') continue;
      try {
        final decoded = jsonDecode(line.substring(6));
        final delta = decoded['choices'][0]['delta']['content'];
        if (delta != null) yield delta.toString();
      } catch (_) {
        // 잘린 JSON 조각은 건너뛴다.
      }
    }
  }

  /// 통화 전체를 공부방 목록의 미리보기 한 줄로 줄인다.
  ///
  /// 요약은 **읽는 사람의 대화 언어**로 만든다 — 목록을 보는 건 나 하나뿐이고,
  /// 상대가 무슨 언어로 말했든 나는 내 말로 읽어야 방을 알아본다.
  /// 통화 중이 아니라 나간 뒤에 한 번 도는 호출이라 지연은 문제가 되지 않는다.
  static Future<String?> summarizeConversation({
    required String key,
    required List<String> lines,
    required String lang,
  }) async {
    if (key.isEmpty || lines.isEmpty) return null;
    try {
      final Uri uri = SecureAiGateway.openAiUri('/v1/chat/completions');
      final String prompt =
          "You label a finished two-person conversation for a history list.\n"
          "Write ONE short phrase in $lang naming what they talked about — "
          "the topic, not the wording. Aim for 6 to 15 words.\n"
          "Do not quote any line, do not name the speakers, do not translate "
          "the transcript, do not add commentary or punctuation at the end.\n"
          "If the conversation has no discernible topic, output nothing.\n"
          "Return ONLY the phrase.";
      final res = await client
          .post(uri,
              headers: {
                'Authorization': 'Bearer $key',
                'Content-Type': 'application/json; charset=utf-8'
              },
              body: jsonEncode({
                'model': kPostProcessModel,
                'reasoning_effort': kPostProcessReasoningEffort,
                'max_completion_tokens': 80,
                'messages': [
                  {'role': 'system', 'content': prompt},
                  {'role': 'user', 'content': lines.join('\n')},
                ]
              }))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        debugPrint('[Duo][Summary] status=${res.statusCode}');
        return null;
      }
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final choices = body['choices'] as List? ?? const <dynamic>[];
      if (choices.isEmpty) return null;
      final message = (choices.first as Map<String, dynamic>)['message']
          as Map<String, dynamic>?;
      String out = (message?['content'] ?? '').toString().trim();
      // 목록 카드는 한 줄만 그린다. 줄바꿈이 섞이면 잘려 보인다.
      out = out
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(RegExp(r"""^["“”']|["“”']$"""), '')
          .trim();
      if (out.length > 80) out = '${out.substring(0, 80)}…';
      return out.isEmpty ? null : out;
    } catch (e) {
      debugPrint('[Duo][Summary] failed=${e.runtimeType}');
      return null;
    }
  }

  static Future<Map<String, String>?> processTranslation({
    required String key,
    required String text,
    required String srcLang,
    required String myTargetLang,
    required String myNativeLang,
  }) async {
    try {
      Uri uri = SecureAiGateway.openAiUri('/v1/chat/completions');

      String prompt =
          "You are a translation engine for a live interpreter app.\n"
          "You receive ONE utterance and render it into TWO languages.\n"
          "You are NOT a chat assistant. NEVER reply, comment, answer, or ask questions.\n"
          "NEVER continue the conversation. Translate the utterance only.\n\n"
          "Utterance language: $srcLang\n"
          "Output A (target): $myTargetLang\n"
          "Output B (native): $myNativeLang\n\n"
          "Rules:\n"
          "1. \"target\" = the utterance translated into $myTargetLang.\n"
          "2. \"original\" = the utterance translated into $myNativeLang.\n"
          "3. If the utterance is already in one of these languages, just clean it up (fix spacing/typos) for that field.\n"
          "4. Preserve tone, intent, names, and numbers exactly. Do not add or remove meaning.\n"
          "5. If the utterance is unclear or empty, output an empty string for both fields. Never invent content.\n"
          "6. Output strict JSON only, nothing else.\n\n"
          "Output format:\n"
          "{\n"
          "  \"target\": \"<utterance in $myTargetLang>\",\n"
          "  \"original\": \"<utterance in $myNativeLang>\"\n"
          "}\n\n"
          "Utterance: \"$text\"";

      var res = await client
          .post(uri,
              headers: {
                'Authorization': 'Bearer $key',
                'Content-Type': 'application/json; charset=utf-8'
              },
              body: jsonEncode({
                ...kDuoLiveTranslationModelOptions,
                'max_completion_tokens': 400,
                'response_format': {'type': 'json_object'},
                'messages': [
                  {'role': 'user', 'content': prompt}
                ]
              }))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        String cleanJson = _cleanJsonString(
            jsonDecode(utf8.decode(res.bodyBytes))['choices'][0]['message']
                ['content']);
        var parsed = jsonDecode(cleanJson);
        return {
          'target': parsed['target']?.toString() ?? "",
          'original': parsed['original']?.toString() ?? "",
        };
      }
    } catch (e) {
      debugPrint("DuoBrain Error: $e");
    }
    return null;
  }

  static String _cleanJsonString(String text) {
    String clean = text.trim();
    if (clean.startsWith('```json')) {
      clean = clean.substring(7);
    } else if (clean.startsWith('```')) {
      clean = clean.substring(3);
    }
    if (clean.endsWith('```')) {
      clean = clean.substring(0, clean.length - 3);
    }
    return clean.trim();
  }
}

/// 정돈이 한 줄에 대해 내놓은 결과.
///
/// [hesitation]은 **사람이 실제로 낸 소리인데 대화 기능이 없다**는 뜻이다.
/// 전사 잡음과 다르고, 글자 수나 단어 목록이 아니라 앞뒤 문맥으로 정해진다.
/// 기본은 false — 모르면 보이는 쪽이다.
class DuoCleanedTurn {
  const DuoCleanedTurn({required this.text, this.hesitation = false});

  final String text;
  final bool hesitation;
}
