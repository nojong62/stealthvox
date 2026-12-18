import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_original_voice_help.dart';
import 'package:stealth_vox/custom_code/services/guide_ui_localization.dart';
import 'package:stealth_vox/custom_code/services/intro_faq_copy.dart';

void main() {
  const languages = {
    'ko': 'Korean',
    'en': 'English',
    'ja': 'Japanese',
    'zh': 'Chinese',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'hi': 'Hindi',
    'ru': 'Russian',
    'pt': 'Portuguese',
    'it': 'Italian',
    'nl': 'Dutch',
  };

  for (final entry in languages.entries) {
    test('${entry.value}: FAQ and Duo guide share the voice instructions', () {
      final help = DuoOriginalVoiceHelp.forLanguage(entry.value);
      expect(IntroFaqCopy.forLanguageCode(entry.key).items.last, [
        help.question,
        help.answer,
      ]);
      expect(
        GuideUiCopy.forLanguage(entry.value).talkModeBody,
        contains(help.answer),
      );
      expect(help.answer, isNot(contains('[Partner voice]')));
    });
  }

  test('Korean instructions match the person-icon flow and AI fallback', () {
    final answer = DuoOriginalVoiceHelp.forLanguage('Korean').answer;
    expect(answer, contains('사람 아이콘을 누르세요'));
    expect(answer, contains('시작할 때마다 팝업'));
    expect(answer, contains('[AI 목소리] 또는 [실제 상대 목소리]'));
    expect(answer, contains('상대가 내 배울 언어로 말했고'));
    expect(answer, contains('두 사람의 동의로 저장한 원음'));
    expect(answer, contains('같은 언어로 한 통화나 직접 통화'));
    expect(answer, contains('선택창 없이 AI 목소리로 시작'));
  });
}
