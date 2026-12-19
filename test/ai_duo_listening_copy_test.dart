import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/ai_duo_listening_copy.dart';

void main() {
  test('pauses do not discard the beginning of a caller thought', () {
    expect(joinAiDuoSpeech('처음에는 망설였는데', '그래도 해 보니 좋았어요.'),
        '처음에는 망설였는데 그래도 해 보니 좋았어요.');
  });
  test('the listening buffer is bounded and keeps the newest words', () {
    expect(joinAiDuoSpeech('old old old', 'new detail', maxCharacters: 10),
        'new detail');
    expect(joinAiDuoSpeech(null, '  계속할게요.  '), '계속할게요.');
  });
  test('French invitation persona speaks in the caller language, not French', () {
    final prompt = buildAiDuoSystemPrompt(
      slot: 'fr-01', replyLanguage: 'Korean', topic: 'travel',
    );
    expect(prompt, contains('Camille from Lyon, France'));
    expect(prompt, contains('selected language: Korean'));
    expect(prompt, contains('discuss that topic from the fictional host'));
    expect(prompt, contains('not about your model or provider'));
    expect(prompt, contains('say you are an AI playing the character'));
  });
  test('Osaka host answers as the character without explaining the role', () {
    final prompt = buildAiDuoSystemPrompt(
      slot: 'ja-01', replyLanguage: 'Korean', topic: 'travel',
    );
    expect(prompt, contains('Ren from Osaka, Japan'));
    expect(prompt, contains('일본 오사카에서 왔어요.'));
    expect(prompt, contains('any other role-play qualifier'));
    expect(prompt, isNot(contains('role-play qualifier if needed')));
    expect(prompt, contains('say you are an AI playing the character'));
  });
  test('all ten cards have a stable fictional hometown and country', () {
    const countries = {
      'ko-01':'South Korea', 'ko-02':'South Korea', 'ko-03':'South Korea',
      'ko-04':'South Korea', 'ko-05':'South Korea', 'en-01':'United States',
      'ja-01':'Japan', 'es-01':'Spain', 'fr-01':'France', 'pt-01':'Brazil',
    };
    for (final entry in countries.entries) {
      final prompt = buildAiDuoSystemPrompt(
        slot: entry.key, replyLanguage: 'Korean', topic: 'chat',
      );
      expect(prompt, contains(entry.value));
    }
  });
  test('the reply starts from the caller and does not invent a personal story', () {
    expect(kAiDuoListenerPrompt, contains('Answer what the caller actually just said'));
    expect(kAiDuoListenerPrompt, contains('Never tell a story about yourself'));
    expect(kAiDuoListenerPrompt, contains('do not guess'));
    expect(kAiDuoListenerPrompt, contains('The caller leads'));
    expect(kAiDuoListenerPrompt, contains('let them take the next turn'));
  });
}
