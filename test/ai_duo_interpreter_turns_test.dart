import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/ai_duo_interpreter_turns.dart';

void main() {
  test('topic, actual voice transcript and both language directions stay separate',
      () async {
    final translation = <String>[];
    final engine = AiDuoInterpreterTurns(
      userLanguage: 'Korean',
      partnerLanguage: 'English',
      topic: '시장 구경',
      active: () => true,
      translate: ({required text, required sourceLanguage, required targetLanguage}) async {
        translation.add('$sourceLanguage → $targetLanguage: $text');
        return switch (text) {
          'Do you like markets?' => '시장을 좋아하세요?',
          '네, 자주 가요.' => 'Yes, I often go.',
          'What do you like to buy there?' => '거기서 무엇을 사세요?',
          _ => null,
        };
      },
      reply: ({required topic, required partnerLanguage, required message, required context}) async {
        expect(topic, '시장 구경');
        expect(partnerLanguage, 'English');
        expect(message, 'Yes, I often go.');
        expect(context.single.text, 'Do you like markets?');
        return 'What do you like to buy there?';
      },
    );
    expect(await engine.interpretOpener('Do you like markets?'), '시장을 좋아하세요?');
    final turn = (await engine.acceptUserSpeech(' 네, 자주 가요. '))!;
    expect(translation, [
      'English → Korean: Do you like markets?',
      'Korean → English: 네, 자주 가요.',
      'English → Korean: What do you like to buy there?',
    ]);
    expect(turn.userOriginal, '네, 자주 가요.');
    expect(turn.userToPartner, 'Yes, I often go.');
    expect(turn.aiOriginal, 'What do you like to buy there?');
    expect(turn.aiToUser, '거기서 무엇을 사세요?');
    engine.close();
    expect(await engine.acceptUserSpeech('테스트'), isNull);
  });

  test('failed interpretation never leaks an untranslated reply to playback',
      () async {
    final engine = AiDuoInterpreterTurns(
      userLanguage: 'Korean',
      partnerLanguage: 'English',
      topic: 'Books',
      active: () => true,
      translate: ({required text, required sourceLanguage, required targetLanguage}) async =>
        targetLanguage == 'English' ? 'A book.' : null,
      reply: ({required topic, required partnerLanguage, required message, required context}) async =>
        'What kind of book?',
    );
    expect(await engine.acceptUserSpeech('책 한 권이요.'), isNull);
  });

  test('same language skips translation; a timed-out session cannot continue',
      () async {
    var active = true;
    final engine = AiDuoInterpreterTurns(
      userLanguage: 'Korean',
      partnerLanguage: 'Korean',
      topic: '시장',
      active: () => active,
      translate: ({required text, required sourceLanguage, required targetLanguage}) async =>
        fail('same language does not call a translator'),
      reply: ({required topic, required partnerLanguage, required message, required context}) async =>
        '어떤 시장에 가세요?',
    );
    expect((await engine.acceptUserSpeech('시장에 가요.'))!.aiToUser, '어떤 시장에 가세요?');
    active = false;
    expect(await engine.acceptUserSpeech('종료 뒤 입력'), isNull);
  });
}