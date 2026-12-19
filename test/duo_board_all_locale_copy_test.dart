import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/duo_invite_localization.dart';
import '../lib/custom_code/services/system_ui_language.dart';

void main() {
  test('Duo board status, action and scheduling text in all twelve UI locales',
      () {
    final en = DuoInviteCopy.forLocaleCode('en');
    const keys = [
      'boardAvailableNow',
      'boardConnecting',
      'boardUnavailableNow',
      'boardRequestNow',
      'boardWaitingToOpen',
      'boardRequestsUnavailable',
      'boardSchedule',
      'boardHiddenAfterNoResponse',
      'boardTimeZone',
      'boardStartRequests',
      'boardStopRequests',
      'boardScheduleInvalid',
      'boardTryAnother',
      'boardWaitExpired',
      'boardLanguageNotSet',
    ];
    for (final locale in kSupportedSystemUiLocales) {
      final code = locale.languageCode;
      final copy = DuoInviteCopy.forLocaleCode(code);
      for (final key in keys) {
        expect(copy[key], isNot(key), reason: '$code: $key');
        if (code != 'en') {
          expect(copy[key], isNot(en[key]), reason: '$code: $key');
        }
      }
      expect(copy.boardConversationLanguage('TEST'), contains('TEST'));
      expect(copy.boardUntil('17:00', 'UTC+09:00'), contains('17:00'));
      expect(copy.boardUntil('17:00', 'UTC+09:00'), contains('UTC+09:00'));
      expect(copy.boardGuide, isNotEmpty);
      expect(copy.boardWriteInvitation, isNotEmpty);
    }
    final spanish = DuoInviteCopy.forLocaleCode('es');
    expect(
        spanish.boardLanguageName('English').toLowerCase(), contains('ingl'));
    expect(DuoInviteCopy.forLocaleCode('vi')['boardRequestNow'],
        en['boardRequestNow']);
  });
}
