import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/sv_design.dart';
import 'package:stealth_vox/custom_code/widgets/sv_entry.dart';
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
        expect(intro['storyPractice'], '내 입에 붙도록 연습해요');
        expect(surface['languageLabelOrigin'], '대화할 언어');
        expect(surface['languageLabelLearning'], '배울 언어');
      }
    }
    for (final entry in variants.entries) {
      expect(entry.value, hasLength(12), reason: entry.key);
    }
  });

  testWidgets('Welcome shows the localized practice step and soft trial color',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    var loginTapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SvWelcome(
          mark: const SizedBox.shrink(),
          links: const SizedBox.shrink(),
          onGuide: () {},
          onStart: () {},
          onLogin: () => loginTapped = true,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('내 입에 붙도록 연습해요'), findsOneWidget);
    expect(find.text('듣고 내 목소리로 말해요'), findsNothing);
    final login = find.widgetWithText(ElevatedButton, '로그인 또는 가입');
    expect(login, findsOneWidget);
    final button = tester.widget<ElevatedButton>(login);
    expect(button.style?.side?.resolve({}),
        const BorderSide(color: Sv.line));
    final trial = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, '무료로 체험하기'));
    expect(trial.style?.backgroundColor?.resolve({}), const Color(0xFF7957C6));
    await tester.ensureVisible(login);
    await tester.tap(login);
    expect(loginTapped, isTrue);
  });

  testWidgets('Tapping supported flags returns to the top of the intro scroll',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          controller: controller,
          child: const Column(children: [
            SizedBox(height: 1400),
            SvScrollToTop(child: Text('🇰🇷 🇺🇸')),
          ]),
        ),
      ),
    ));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    await tester.tap(find.text('🇰🇷 🇺🇸'));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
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
