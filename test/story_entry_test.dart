import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_board_intro_notice.dart';
import 'package:stealth_vox/custom_code/services/system_ui_language.dart';
import 'package:stealth_vox/custom_code/services/origin_surface_localization.dart';
import 'package:stealth_vox/custom_code/services/talk_ui_localization.dart';

void main() {
  test('Story and language choices follow all 12 system locales', () {
    final variants = <String, Set<String>>{};
    for (final locale in kSupportedSystemUiLocales) {
      final code = locale.languageCode;
      final language = systemUiLanguageNameForCode(code);
      final intro = IntroWelcomePageCopy.forLanguageCode(code);
      final surface = OriginSurfaceCopy.forLanguage(language);
      final talk = TalkUiCopy.forLanguage(language);
      for (final entry in {
        for (final key in [
          'headlineBefore',
          'headlineAccent',
          'storyTalk',
          'storyMaterial',
          'storyPractice'
        ])
          key: intro[key]!,
        for (final key in [
          'languagePurpose',
          'languagePurposeLines',
          'spokenChoice',
          'replyHint'
        ])
          key: surface[key],
        'circleMenuSubtitle': talk['circleMenuSubtitle'],
      }.entries) {
        expect(entry.value.trim(), isNotEmpty);
        expect(entry.value, isNot(entry.key));
        variants.putIfAbsent(entry.key, () => <String>{}).add(entry.value);
      }
      expect(surface['languageLabelOrigin'],
          isNot(surface['languageLabelLearning']));
      expect(surface['languagePurposeLines'], contains('\n'));
      expect(surface['replyHint'], contains('Step 1'));
      expect(surface['replyHint'], contains('Step 2'));
      if (code == 'ko') {
        expect(intro['headlineBefore']! + intro['headlineAccent']!,
            '오늘의 내 이야기,\n내일은 외국어로.');
        expect(surface['languagePurpose'], '대화는 편한 언어로, 연습은 배우고 싶은 언어로.');
        expect(surface['languageLabelOrigin'], '대화할 언어');
        expect(surface['languageLabelLearning'], '배울 언어');
      }
    }
    for (final entry in variants.entries) {
      expect(entry.value, hasLength(12), reason: entry.key);
    }
  });

  test('Existing actions and Circle mode boundaries remain wired', () {
    String widget(String name) =>
        File('lib/custom_code/widgets/$name.dart').readAsStringSync();
    final intro = widget('intro_master');
    for (final action in [
      'onStart: _onTasteTap',
      'onLogin: _openAuthScreen',
      '_buildWelcomeTagline()',
      '_buildIntroFaqSection()'
    ]) {
      expect(intro.substring(intro.indexOf('Widget _buildWelcomeStoryPage')),
          contains(action));
    }
    expect(intro, contains('IntroPronunciationLinks(key: _taglineKey)'));
    expect(intro, contains('busy: _startingTaste'));
    final entry = widget('sv_entry');
    expect(entry, contains('onPressed: onStart'));
    expect(entry, contains('onPressed: onLogin'));
    expect(entry, contains('onPressed: onGuide'));
    final lobby = widget('lobby_master');
    expect(lobby, contains('appState.chatLangRaw'));
    final body = lobby.substring(lobby.indexOf('Widget _buildLobbyBody'));
    expect(body.indexOf('_buildEnterButton()'),
        lessThan(body.indexOf('_buildTimeLeftCard(appState, displayTime)')));
    expect(body, contains("['languagePurposeLines']"));
    expect(lobby, contains('appState.targetLang = val!'));
    expect(lobby, contains('onPressed: _openAiSettingsSheet'));
    expect(lobby, contains('onPressed: () => _handleEnterRoom(context)'));
    final room = widget('stealth_room_master');
    expect(room, contains("await _enterCircleTalk('', userOpens: true)"));
    expect(room, contains('setState(() => _circleSetupOpen = true)'));
    expect(
        room,
        contains(
            'if (origin.isEmpty || target.isEmpty || origin == target) return false;'));
    expect(
        room, contains("copy.freeTalkDesc.replaceAll('{lang}', lang(target))"));
    expect(
        room, contains("copy.standardDesc.replaceAll('{lang}', lang(origin))"));
    expect(room, contains("_surfaceCopy['replyHint']"));
  });
}
