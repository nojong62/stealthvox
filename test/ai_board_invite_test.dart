import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/ai_board_invite.dart';
import 'package:stealth_vox/custom_code/services/duo_board_preference.dart';

void main() {
  final card = <String, Object>{
    'slot': 'ja-01', 'revision': 0, 'locale': 'ja-JP',
    'voice': 'ja-JP-Chirp3-HD-Iapetus', 'title': '旅行',
    'opener': 'どこに行きたいですか？', 'topic': 'travel',
    'startKst': '08:30', 'endKst': '15:00',
  };
  test('AI card parser validates a locale-pinned voice and revision', () {
    expect(AiBoardInvite.parse(card)?.language, 'Japanese');
    expect(AiBoardInvite.parse({...card, 'voice': 'en-US-Chirp3-HD-Iapetus'}), isNull);
    expect(AiBoardInvite.parse({...card, 'revision': -1}), isNull);
  });
  test('one-time entry is consumed without a URL or a second launch', () {
    final s = AiBoardSession(AiBoardInvite.parse(card)!, 'sid', 'his',
      const Duration(minutes: 30));
    AiBoardLaunch.set(s);
    expect(AiBoardLaunch.take(), same(s));
    expect(AiBoardLaunch.take(), isNull);
    expect(s.expired, isFalse);
    expect(s.remaining, lessThanOrEqualTo(const Duration(minutes: 30)));
  });
  test('only the first accepted microphone utterance counts', () {
    final s = AiBoardSession(AiBoardInvite.parse(card)!, 'sid', 'his',
        const Duration(minutes: 30));
    expect(s.acceptFirstVoice(recognized: false, typed: false), isFalse);
    expect(s.acceptFirstVoice(recognized: true, typed: true), isFalse);
    expect(s.acceptFirstVoice(recognized: true, typed: false), isTrue);
    expect(s.acceptFirstVoice(recognized: true, typed: false), isFalse);
  });
  test('expiry at zero prevents an expired handoff from opening', () {
    final s = AiBoardSession(AiBoardInvite.parse(card)!, 'sid', 'his', Duration.zero);
    expect(s.expired, isTrue);
  });
  test('analytics emits only fixed categories, not user-supplied content', () {
    expect(DuoBoardPreference.payload(event: 'invite_open', kind: 'human',
      language: 'Portuguese', topic: 'private message'),
      {'event': 'invite_open', 'kind': 'human', 'language': 'pt', 'topic': 'unspecified'});
    expect(DuoBoardPreference.payload(event: 'first_speech', kind: 'ai',
      language: 'pt-BR', topic: 'food'),
      {'event': 'first_speech', 'kind': 'ai', 'language': 'pt', 'topic': 'food'});
    expect(DuoBoardPreference.payload(event: 'board_view', kind: 'other',
      language: 'private message', topic: 'private message'),
      {'event': 'board_view', 'kind': 'unknown', 'language': 'unknown', 'topic': 'unspecified'});
    expect(DuoBoardPreference.payload(event: 'secret', kind: 'ai'), isNull);
  });
}
