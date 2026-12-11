import '/custom_code/services/secure_ai_gateway.dart';
// ====================================================================
// 🎧 [STEP-2 → ORIGIN] AI가 배울 언어로 한 말을 대화 언어로 옮겨 원문 자리에 둔다.
// --------------------------------------------------------------------
// 공부방 대사는 **전부 대화 언어**여야 한다(실장님 2026-09-12). Step 2는 두
// 오리지널이다 — 내가 말하는 오리지널(로비 설정)과 내가 듣는 말(배울 언어를
// 빌려 옴). 공부방 첫 페이지도 확정 전이라 그냥 저장된 글자를 보여 주므로,
// 배울글을 만드는 확정 단계까지 기다리면 그 사이 영어가 그대로 보인다.
// 그래서 **방을 나갈 때** 바로 옮긴다. 기다리지 않는다 — 공부방은 Firestore
// 스트림이라 옮겨지는 대로 화면이 바뀐다.
//
// 결과 줄:
//   original_text      대화 언어로 옮긴 문장   ← 공부방 원문 자리
//   translated_text    AI가 실제로 한 문장     ← 배울글 자리 (이미 배울 언어)
//   original_text_raw  AI가 실제로 한 문장     (근거)
//   source_lang        대화 언어
//   target_generated_by 'step2_native_render'
// ====================================================================

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'completion_budget.dart';
import 'history_text_model.dart';

const String kStep2NativeRenderMarker = 'step2_native_render';

/// 🌐 [TWO-LANG] Duo 직접 대화에서 배울 언어로 말한 줄을 대화 언어로 옮긴 표시.
const String kDuoNativeRenderMarker = 'duo_native_render';

/// ✨ [SAME-LANG] Duo 직접 대화에서 대화 언어 == 배울 언어일 때, 말한 문장을
///   자연스럽게 다듬어 배울글로 만든 표시.
const String kDuoSameLangPolishMarker = 'duo_same_lang_polish';

/// 🌐 [TWO-LANG] 서클톡·시나리오톡(기본 모드)에서 배울 언어가 섞인 유저 줄 표시.
///   공부방은 원문 칸이 대화 언어라서 이 줄은 대화 언어로 옮긴다.
const String kTwoLangField = 'two_lang';

/// 글자로 보아 [text]에 **배울 언어가 섞여 있는가.**
///
/// 대화 언어와 배울 언어가 글자 계열이 달라야 가를 수 있다(한국어↔영어 등).
/// 둘 다 라틴 문자(영어↔스페인어)이거나 일본어↔중국어면 글자로 못 가르므로
/// false다 — 근거 없이 줄을 옮기지 않는다. 라틴 문자는 상표·약어("iPhone",
/// "Wi-Fi")로 어느 언어에나 섞이므로, 낱말 둘 이상에 글자 여섯 이상일 때만
/// 섞였다고 본다.
bool textMixesTarget(String text, String native, String target) {
  final String nativeScript = _scriptOfLanguage(native);
  final String targetScript = _scriptOfLanguage(target);
  if (nativeScript.isEmpty || targetScript.isEmpty) return false;
  if (nativeScript == targetScript) return false;
  switch (targetScript) {
    case 'latin':
      final words = RegExp(r'[A-Za-z\u00C0-\u024F]{2,}').allMatches(text);
      int letters = 0;
      for (final m in words) {
        letters += m.end - m.start;
      }
      return words.length >= 2 && letters >= 6;
    case 'hangul':
      return RegExp(r'[\uAC00-\uD7A3]').allMatches(text).length >= 2;
    case 'cjk':
      return RegExp(r'[\u3040-\u30FF\u4E00-\u9FFF]').allMatches(text).length >=
          2;
    case 'cyrillic':
      return RegExp(r'[\u0400-\u04FF]').allMatches(text).length >= 3;
    case 'devanagari':
      return RegExp(r'[\u0900-\u097F]').allMatches(text).length >= 3;
  }
  return false;
}

/// 언어 이름 → 글자 계열. 모르는 언어는 빈 값이다.
String _scriptOfLanguage(String language) {
  switch (language.trim().toLowerCase()) {
    case 'korean':
      return 'hangul';
    case 'japanese':
    case 'chinese':
      return 'cjk';
    case 'russian':
      return 'cyrillic';
    case 'hindi':
      return 'devanagari';
    case 'english':
    case 'spanish':
    case 'french':
    case 'german':
    case 'portuguese':
    case 'italian':
    case 'dutch':
    case 'vietnamese':
    case 'indonesian':
      return 'latin';
  }
  return '';
}

/// 이 줄이 Step 2에서 AI가 배울 언어로 한 말인가.
bool isStep2AiLine(Map<String, dynamic>? data) {
  if (data == null) return false;
  final role = (data['role'] ?? '').toString().toUpperCase();
  return role == 'SYSTEM' && data['step'] == 2;
}

/// 아직 대화 언어로 안 옮긴 Step 2 AI 줄인가.
bool step2AiLineNeedsNativeRender(Map<String, dynamic>? data) {
  if (!isStep2AiLine(data)) return false;
  return (data!['target_generated_by'] ?? '').toString() !=
      kStep2NativeRenderMarker;
}

/// 한 줄을 대화 언어로 옮긴다. 실패하면 null.
Future<String?> renderStep2LineToNative({
  required String apiKey,
  required String source,
  required String nativeLang,
  required String targetLang,
  String context = '',
  bool duoCall = false,
  bool talkRoomUser = false,
}) async {
  if (apiKey.isEmpty || source.trim().isEmpty) return null;
  // 🌐 [TWO-LANG] 사람끼리 통화한 줄은 그 사람의 말투(반말·존댓말)를 지킨다.
  final String registerRule = duoCall || talkRoomUser
      ? "Keep the speaker's own register: casual stays casual, polite stays polite."
      : nativeLang == 'Korean'
          ? 'Korean must be 해요체 존댓말 (-요/-세요/-네요/-죠), warm and spoken, never -습니다.'
          : 'Use the everyday polite spoken register of $nativeLang.';
  final String situation = talkRoomUser
      ? 'In a speaking practice conversation held in $nativeLang, the user said this line wholly or partly in $targetLang. The review screen shows every line in $nativeLang, so render this line into natural spoken $nativeLang — what the same user would have said in $nativeLang at that moment.\n'
          '- Same meaning, same tone, same viewpoint: the user speaking is "I", the partner being spoken to is "you".'
      : duoCall
      ? 'During a voice call between two people, the speaker said this line in $targetLang while the call otherwise ran in $nativeLang. The review screen shows every line in $nativeLang, so render this line into natural spoken $nativeLang — what the same speaker would have said in $nativeLang at that moment.\n'
          '- Same meaning, same tone, same viewpoint: the speaker is "I", the person spoken to is "you".'
      : 'During listening practice the AI conversation partner spoke this line in $targetLang while the user answered in $nativeLang. The review screen shows every line in $nativeLang, so render this line into natural spoken $nativeLang — what the same partner would have said in $nativeLang at that moment.\n'
          '- Same meaning, same tone, same viewpoint: the partner speaking is "I", the user being spoken to is "you".';
  try {
    final response = await http
        .post(
          SecureAiGateway.openAiUri('/v1/chat/completions'),
          headers: <String, String>{
            'Authorization': 'Bearer $apiKey',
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
                'content':
                    '''You are preparing ONE line of a saved voice conversation for a language-learning review screen.

$situation
- Do not add, drop, or explain anything. One line in, one line out.
- $registerRule
Reply as JSON: {"native": "<the line in $nativeLang>"}''',
              },
              <String, String>{
                'role': 'user',
                'content': context.trim().isEmpty
                    ? 'LINE: $source'
                    : 'SURROUNDING CONVERSATION:\n$context\n\nLINE: $source',
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      debugPrint('[STEP2-NATIVE] status=${response.statusCode}');
      return null;
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    logCompletionBudget('[STEP2-NATIVE]', body);
    final choices = body['choices'] as List? ?? const <dynamic>[];
    if (choices.isEmpty) return null;
    final message = (choices.first as Map<String, dynamic>)['message']
        as Map<String, dynamic>?;
    final content = (message?['content'] ?? '').toString().trim();
    String native = '';
    try {
      native = ((jsonDecode(content) as Map<String, dynamic>)['native'] ?? '')
          .toString()
          .trim();
    } catch (_) {
      native = content;
    }
    return native.isEmpty ? null : native;
  } catch (e) {
    debugPrint('[STEP2-NATIVE] failed=${e.runtimeType}');
    return null;
  }
}

/// 문서 하나를 옮겨 쓴다. 대화 언어 == 배울 언어면 호출 없이 배울글만 채운다.
/// [duoCall]이면 배울글은 비워 두고 확정 뒤에 새로 만든다.
Future<bool> renderStep2MessageToNative({
  required DocumentReference messageRef,
  required String source,
  required String apiKey,
  required String nativeLang,
  required String targetLang,
  String context = '',
  bool duoCall = false,
  bool talkRoomUser = false,
}) async {
  if (nativeLang.trim().toLowerCase() == targetLang.trim().toLowerCase()) {
    await messageRef.update(<String, dynamic>{
      'translated_text': source,
      'target_generated_by': 'copy',
      'target_generated_at': FieldValue.serverTimestamp(),
    });
    return true;
  }
  final String? native = await renderStep2LineToNative(
    apiKey: apiKey,
    source: source,
    nativeLang: nativeLang,
    targetLang: targetLang,
    context: context,
    duoCall: duoCall,
    talkRoomUser: talkRoomUser,
  );
  if (native == null) return false;
  await messageRef.update(<String, dynamic>{
    'original_text': native,
    'original_text_raw': source,
    // 🌐 [TWO-LANG] 듀오 직접 대화는 배울글을 **비워 둔다.** 확정 뒤 이 대화
    //   언어 원문에서 새로 만든다(`original_text_raw`는 그때 "내가 실제로 한
    //   말"로 참고된다). 말한 그대로를 싣지 않는 까닭: 배울 언어를 조금 틀리게
    //   말했다면 그 틀린 문장이 모범 문장 자리에 앉기 때문이다. Step 2 AI 줄은
    //   AI가 한 말이 이미 바른 문장이라 그대로 싣는다.
    'translated_text': duoCall || talkRoomUser ? '' : source,
    'source_lang': nativeLang.trim(),
    'target_generated_by': duoCall || talkRoomUser
        ? kDuoNativeRenderMarker
        : kStep2NativeRenderMarker,
    'target_generated_at': FieldValue.serverTimestamp(),
  });
  debugPrint('[STEP2-NATIVE] rendered msg=${messageRef.id} '
      '$targetLang→$nativeLang "$native"');
  return true;
}

/// 방을 나갈 때 — 아직 안 옮긴 Step 2 AI 줄을 전부 옮긴다. 앞뒤 대화를
/// 문맥으로 같이 준다. 실패한 줄은 공부방 확정 때 한 번 더 시도된다.
Future<void> renderRoomStep2LinesToNative({
  required DocumentReference historyRef,
  required String apiKey,
  required String nativeLang,
  required String targetLang,
}) async {
  if (apiKey.isEmpty) return;
  try {
    final snap =
        await historyRef.collection('messages').orderBy('created_at').get();
    final docs = snap.docs;
    final pending = docs.where((d) => step2AiLineNeedsNativeRender(d.data()));
    if (pending.isEmpty) return;
    final String context = docs
        .map((d) {
          final data = d.data();
          final text = (data['original_text'] ?? '').toString().trim();
          if (text.isEmpty) return '';
          final role = (data['role'] ?? '').toString().toUpperCase();
          return '${role == 'HOST' ? 'USER' : 'AI'}: $text';
        })
        .where((line) => line.isNotEmpty)
        .join('\n');
    int done = 0;
    for (final doc in pending) {
      final ok = await renderStep2MessageToNative(
        messageRef: doc.reference,
        source: (doc.data()['original_text'] ?? '').toString().trim(),
        apiKey: apiKey,
        nativeLang: nativeLang,
        targetLang: targetLang,
        context: context,
      );
      if (ok) done++;
    }
    debugPrint('[STEP2-NATIVE] room=${historyRef.id} '
        'rendered=$done/${pending.length}');
  } catch (e) {
    debugPrint('[STEP2-NATIVE] room failed=${e.runtimeType}');
  }
}
