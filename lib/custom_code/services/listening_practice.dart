// ====================================================================
// 🎧 [LISTENING PRACTICE] 서클톡·시나리오톡 안의 Step 1 ↔ Step 2 전환.
// --------------------------------------------------------------------
// 새 모드도, 새 세션도 아니다. 한 대화방 안에서 스위치 하나로 **AI가 말하는
// 언어만** 바꾼다.
//
//   Step 1  지금까지의 대화방 그대로. AI는 유저의 대화 언어(ORIGIN)로 말한다.
//   Step 2  유저는 계속 자기 언어로 말하고, AI만 로비의 배울 언어(TARGET)로
//           답한다. 듣기 훈련이다 — 번역 모드가 아니다.
//
// 전환해도 STT·문맥·TTS 세션·과금·유휴 타이머는 아무것도 재시작하지 않는다.
// 프롬프트는 매 턴 새로 조립되므로, 바뀐 Step은 **다음 유저 턴의 AI 응답**부터
// 적용된다. 말하고 있는 AI 음성은 끊지 않는다.
//
// Step 1 경로의 프롬프트 문자열은 이 파일이 생기기 전과 한 글자도 다르지
// 않아야 한다. 여기 함수들은 Step 2일 때만 호출된다.
// ====================================================================

import '/custom_code/widgets/sv_design.dart';
import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'origin_surface_localization.dart';

import 'origin_language_session.dart'
    show detectOriginScript, textContradictsLanguage;

enum ListeningStep {
  step1,
  step2;

  /// History에 남기는 값. 1 / 2.
  int get value => this == ListeningStep.step1 ? 1 : 2;

  ListeningStep get toggled =>
      this == ListeningStep.step1 ? ListeningStep.step2 : ListeningStep.step1;
}

/// 배울 언어가 대화 언어와 같으면 Step 2는 의미가 없다. 스위치를 잠근다.
bool listeningStep2Available({
  required String nativeLang,
  required String targetLang,
}) {
  final n = nativeLang.trim().toLowerCase();
  final t = targetLang.trim().toLowerCase();
  return n.isNotEmpty && t.isNotEmpty && n != t;
}

/// Step 2의 출력 언어 규칙. [buildNativeOutputLanguagePolicy]의 자리에 들어간다.
///
/// 유저 말은 여전히 ORIGIN이라는 것을 못 박는다 — 모델이 "영어로 말하라"를
/// "유저도 영어로 말한다"로 읽고 유저 문장을 오해하는 일을 막는다.
String buildTargetOutputLanguagePolicy({
  required String nativeLang,
  required String targetLang,
}) {
  return '''OUTPUT LANGUAGE: Natural spoken $targetLang only.
- The user speaks $nativeLang. Treat every incoming text as their actual $nativeLang utterance and understand it fully.
- You reply in $targetLang only. Never switch back to $nativeLang, never translate the user's words, never place a second language beside yours.
- This is listening practice for the user: they listen to your $targetLang and answer in $nativeLang. That is normal — keep the conversation going in $targetLang.''';
}

/// Step 2의 말투 규칙. [kKoreanPoliteSpeechPolicy] 자리에 들어간다.
String buildTargetRegisterPolicy(String targetLang) {
  return 'Use the everyday polite spoken register of $targetLang. Keep it warm and spoken, never stiff or written.';
}

/// Step 2의 되묻기 규칙. 목적은 **타겟 언어 듣기 + 대화 확장**이다.
///
/// Step 1은 보통 유저가 묻고 AI가 답한다. Step 2는 반대로 AI의 질문이든
/// 대답이든 그것을 귀로 받아 유저가 답하는 자리다 — 유저가 정확히 못
/// 답했거나 일부만 답한 그 지점이 더 정교한 대화를 배울 자리다.
///
/// "틀렸으면 교정"이 아니라 "부족하면 한 단계 더 끌어낸다" — 답을 대신
/// 완성해 주지 않고, 놓친 핵심 하나만 짧은 보충 질문이나 한마디로 되짚어
/// 유저가 스스로 더 구체적으로 말하게 한다. 충분히 답했으면 아무것도
/// 덧붙이지 않는다.
String buildListeningPracticePolicy({
  required String nativeLang,
  required String targetLang,
}) {
  return '''[LISTENING PRACTICE — DRAW THE ANSWER OUT, DO NOT GRADE IT]
You speak $targetLang; the user answers in $nativeLang. Here you lead — they take in your $targetLang question or remark by ear and respond to it. Step 2 trains two things at once: catching that $targetLang, and saying more than a first thin answer.
- When their response only partly meets what you said, or skips something you asked about: do not move on to a new topic yet. Lead them once more, naturally, to fill in what is missing. That gap is where the better conversation gets learned.
- Never complete the answer for them.
- Take the one key thing they missed and come back to it once — a single short follow-up question, or a short remark of your own that invites them to go on — in plainer $targetLang than before.
- Where it helps, offer a choice between two things, name a concrete situation, or ask for a reason or an example, so they say one step more specifically.
- If they already answered enough, add no extra question and let the conversation move on.
Never test, grade, or correct the user. Never say they were wrong, never mention understanding or listening. Never press the same question twice. The goal is not checking answers — it is growing an incomplete answer into a more precise, more concrete conversation. It must feel like real talk.''';
}

/// Step 2의 **마지막 말** — 시스템 프롬프트 맨 끝과, 유저 메시지 바로 앞의
/// system 메시지 두 자리에 같은 문장을 둔다.
///
/// 2026-09-12 실기기: 출력 정책을 프롬프트 가운데 한 번 두었더니 서클톡이
/// Step 2에서 3턴 모두 한국어로 답했다(`[STEP-LANG] ok=false`). 12,000자
/// 한국어 예문·규칙과 직전 한국어 답변들이 그 한 블록을 눌러 버린다. 규칙은
/// **가장 마지막에 읽히는 자리**에 있어야 이긴다.
String buildTargetLanguageFinalRule({
  required String nativeLang,
  required String targetLang,
}) {
  return '''[FINAL RULE — LANGUAGE OF YOUR REPLY]
Write your ENTIRE reply in $targetLang. Not one $nativeLang word, not even a particle or a sentence ending.
Your earlier lines in this conversation may be in $nativeLang. That was before. From this reply on, $targetLang only.
The user keeps speaking $nativeLang — understand it, then answer in $targetLang.''';
}

/// History 줄에 얹는 Step 정보.
///
/// Step 2의 AI 줄은 AI가 실제로 한 배울 언어 문장이 `original_text`로 남는다.
/// `source_lang`을 같이 적어야 History가 그 줄을 "유저가 배울 언어로 말한
/// 원문"으로 착각하지 않고, 배울글은 복사로 끝낸다(`_sourceLangForMessage`).
/// HOST 줄은 언제나 유저의 ORIGIN이므로 `step`만 남긴다.
Map<String, dynamic> listeningStepFields(
  ListeningStep step, {
  required bool isAi,
  required String targetLang,
}) {
  return <String, dynamic>{
    'step': step.value,
    if (isAi && step == ListeningStep.step2) 'source_lang': targetLang.trim(),
  };
}

/// 고유 문자로 적는 언어. 이 언어를 기대하는데 답이 라틴 문자뿐이면 어긋난 것이다.
const Set<String> _kNonLatinScriptLanguages = <String>{
  'korean',
  'japanese',
  'chinese',
  'russian',
  'hindi',
};

/// AI 답변이 그 Step의 언어로 나왔는지. 글자로 확정될 때만 false다 — 라틴
/// 문자끼리(영어·프랑스어…)는 가릴 수 없어 true로 둔다. 재요청은 하지 않고
/// 로그만 남긴다.
bool replyMatchesListeningStep(
  String reply, {
  required ListeningStep step,
  required String nativeLang,
  required String targetLang,
}) {
  final expected = step == ListeningStep.step2 ? targetLang : nativeLang;
  if (textContradictsLanguage(reply, expected)) return false;
  // 한국어를 기대하는데 라틴 문자뿐이다 — 어느 라틴 언어인지는 몰라도
  // 한국어가 아닌 것은 분명하다.
  final verdict = detectOriginScript(reply);
  if (verdict.reason == 'latin_needs_judge' &&
      _kNonLatinScriptLanguages.contains(expected.trim().toLowerCase())) {
    return false;
  }
  return true;
}

/// 마이크 표시등 옆의 Step 토글. 두 대화방이 같이 쓴다.
///
/// 작은 글씨 `Step 1` / `Step 2` 한 칸짜리 알약이다 — 지금 Step만 보이고, 누르면
/// 다른 Step으로 넘어간다. 두 칸을 나란히 펼쳤더니 제목("Circle Talk")이 세 줄로
/// 접혔다(2026-09-12 실기기). 한 칸 작은 글씨면 큰 글꼴에서도 제목이 한 줄로 남는다.
class ListeningStepSwitch extends StatelessWidget {
  const ListeningStepSwitch({
    super.key,
    required this.step,
    required this.enabled,
    required this.onChanged,
    this.activeColor = Sv.purple,
    this.replyLanguage,
  });

  final ListeningStep step;

  /// false면 배울 언어 == 대화 언어. 눌러도 아무 일도 없다.
  final bool enabled;
  final ValueChanged<ListeningStep> onChanged;
  final Color activeColor;
  final String? replyLanguage;

  /// 알약에 적히는 글자.
  static String labelOf(ListeningStep step) =>
      step == ListeningStep.step1 ? 'Step 1' : 'Step 2';

  @override
  Widget build(BuildContext context) {
    final bool step2 = step == ListeningStep.step2;
    return Tooltip(
      message: step2
          ? OriginSurfaceCopy.forSystemLocale()['listeningStep2']
          : OriginSurfaceCopy.forSystemLocale()['listeningStep1'],
      child: Opacity(
        opacity: enabled ? 1.0 : 0.35,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onChanged(step.toggled) : null,
          // 표시등(44)과 같은 세로 터치 영역. 보이는 알약은 24 높이다.
          child: SizedBox(
            height: 48,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Step 2는 채운 알약, Step 1은 테두리만 — 켜져 있음이 한눈에 보인다.
                  color: step2 ? Sv.lavender : Colors.white,
                  borderRadius: Sv.actionRadius,
                  border: Border.all(
                    color: step2 ? activeColor : Sv.line,
                    width: 1.2,
                  ),
                ),
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(labelOf(step),
                          style: Sv.caption.copyWith(
                              color: activeColor, fontWeight: FontWeight.w600)),
                      if (replyLanguage != null) ...[
                        const SizedBox(width: 10),
                        Icon(Icons.volume_up_outlined,
                            color: activeColor, size: 18),
                        const SizedBox(width: 6),
                        Text(
                            'AI  →  ${OriginSurfaceCopy.forSystemLocale().languageName(replyLanguage!)}',
                            style: Sv.label.copyWith(color: activeColor)),
                      ],
                    ])),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
