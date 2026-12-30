import 'package:stealth_vox/custom_code/services/extra_ui_copy.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/components/social_login_modal.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';
import 'package:stealth_vox/custom_code/services/duo_board_intro_notice.dart';
import 'package:stealth_vox/custom_code/services/listening_practice.dart';
import 'package:stealth_vox/custom_code/services/origin_surface_localization.dart';
import 'package:stealth_vox/custom_code/services/system_ui_language.dart';
import 'package:stealth_vox/custom_code/services/talk_ui_localization.dart';
import 'package:stealth_vox/custom_code/services/taste_trial.dart';
import 'package:stealth_vox/custom_code/widgets/circle_talk_guide.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';
import 'package:stealth_vox/custom_code/widgets/pronunciation_practice.dart';
import 'package:stealth_vox/custom_code/services/practice_ui_copy.dart';
import 'package:stealth_vox/custom_code/widgets/recording_import_dialog.dart';
import 'package:stealth_vox/custom_code/widgets/scenario_talk_guide.dart';
import 'package:stealth_vox/custom_code/widgets/history_guidance.dart';
import 'package:stealth_vox/custom_code/widgets/intro_pronunciation_links.dart';
import 'package:stealth_vox/custom_code/widgets/sv_design.dart';
import 'package:stealth_vox/custom_code/widgets/sv_entry.dart';
import 'package:stealth_vox/custom_code/widgets/sv_study.dart';
import 'package:stealth_vox/custom_code/widgets/sv_talk.dart';
import 'package:stealth_vox/custom_code/widgets/terms_agreement_sheet.dart';

const output = String.fromEnvironment('SV_RENDER_DIR');
const font = String.fromEnvironment('SV_TEST_FONT');
const frame = ValueKey('frame');

Future<void> show(WidgetTester tester, Widget child) async {
  final base = Sv.theme();
  await tester.pumpWidget(MaterialApp(
      theme: font.isEmpty
          ? base
          : base.copyWith(
              textTheme: base.textTheme.apply(fontFamily: 'Review')),
      home: RepaintBoundary(key: frame, child: Scaffold(body: child))));
  await tester.pump(const Duration(milliseconds: 350));
  expect(tester.takeException(), isNull);
}

Future<void> capture(WidgetTester tester, String name) async {
  if (output.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(frame));
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(output).create(recursive: true);
    await File('$output/${tester.view.physicalSize.width.toInt()}-$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 350));
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (font.isNotEmpty) {
      for (final family in ['Review', 'Roboto']) {
        final loader = FontLoader(family)
          ..addFont(File(font)
              .readAsBytes()
              .then((data) => ByteData.sublistView(data)));
        await loader.load();
      }
      const icons = String.fromEnvironment('SV_ICONS');
      if (icons.isNotEmpty) {
        final loader = FontLoader('MaterialIcons')
          ..addFont(File(icons)
              .readAsBytes()
              .then((data) => ByteData.sublistView(data)));
        await loader.load();
      }
    }
  });
  for (final (size, textScale) in [
    (const Size(390, 844), 1.0),
    (const Size(360, 740), 1.0),
    (const Size(320, 640), 1.5),
    (const Size(360, 740), 1.5),
    (const Size(600, 960), 1.3),
  ]) {
    testWidgets(
        'entry, language dropdowns, links and login at $size / $textScale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localeTestValue = const Locale('ko');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      var started = 0, loggedIn = 0, guide = 0;
      final welcome = SvWelcome(
          mark: const SizedBox(
              width: 30,
              height: 34,
              child: CustomPaint(painter: SvWavePainter(progress: 0))),
          links: const IntroPronunciationLinks(),
          onGuide: () => guide++,
          onStart: () => started++,
          onLogin: () => loggedIn++);
      await show(tester, welcome);
      final hero = find.text('대화는 편한 언어로.\n연습은 배우고 싶은 언어로.');
      expect(find.textContaining('오늘의 내 이야기'), findsNothing);
      expect(find.textContaining('스와이프하여 계속'), findsNothing);
      expect(find.text('Duo 초대'), findsOneWidget);
      final how = tester.widget<Text>(find.text('어떻게 시작하나요?'));
      expect(how.style!.fontSize, 12);
      expect(hero, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(hero);
      final measure = TextPainter(
          text: paragraph.text,
          textDirection: TextDirection.ltr,
          textScaler: paragraph.textScaler,
          maxLines: 2)
        ..layout(maxWidth: paragraph.size.width);
      expect(measure.didExceedMaxLines, isFalse,
          reason: 'Korean headline should remain two whole lines');
      measure.dispose();
      await capture(tester, 'welcome-$textScale');
      await press(tester, find.byType(SvAction).first);
      await press(tester, find.byType(SvAction).last);
      await press(tester,
          find.text(IntroWelcomePageCopy.forLanguageCode('ko')['duoInvite']!));
      expect([started, loggedIn, guide], [1, 1, 1]);
      var chat = 'Korean', learn = 'English', back = false;
      await show(
          tester,
          StatefulBuilder(
              builder: (context, update) => SvLanguages(
                  chat: chat,
                  learn: learn,
                  options: const ['Korean', 'English', 'Japanese', 'French'],
                  onChat: (v) => update(() => chat = v),
                  onLearn: (v) => update(() => learn = v),
                  onBack: () => back = true,
                  onStart: () => started++,
                  showConsent: true)));
      expect(find.text('한국어'), findsOneWidget);
      expect(find.text('영어'), findsOneWidget);
      expect(find.textContaining('Korean'), findsNothing);
      expect(find.textContaining('English'), findsNothing);
      await capture(tester, 'languages');
      await press(tester, find.byType(DropdownButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('영어').last);
      await tester.pumpAndSettle();
      expect(find.text(TasteTrialCopy.forLanguageCode('ko')['sameLang']!),
          findsOneWidget);
      expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull);
      expect(find.text(TasteTrialCopy.forLanguageCode('ko')['consent']!),
          findsOneWidget);
      for (final (i, v) in ['일본어', '프랑스어'].indexed) {
        await press(tester, find.byType(DropdownButton<String>).at(i));
        await tester.pumpAndSettle();
        await tester.tap(find.text(v).last);
        await tester.pumpAndSettle();
      }
      expect([chat, learn], ['Japanese', 'French']);
      await press(tester, find.byType(SvAction));
      await press(tester, find.byIcon(Icons.chevron_left_rounded));
      expect(back, isTrue);
      expect(started, 2);
      await show(tester, const SocialLoginModal());
      await capture(tester, 'social-login');
      await press(tester,
          find.text(OriginSurfaceCopy.forSystemLocale()['continueEmail']));
      expect(find.byType(TextField), findsWidgets);
      await capture(tester, 'email');
      await press(tester,
          find.text(OriginSurfaceCopy.forSystemLocale()['logIn']).first);
      await press(
          tester, find.text(OriginSurfaceCopy.forSystemLocale()['back']));
      expect(find.byType(TextField), findsNothing);
      await show(
          tester,
          const Align(
              alignment: Alignment.bottomCenter, child: TermsAgreementSheet()));
      await capture(tester, 'terms');
      expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull);
      await press(
          tester, find.text(OriginSurfaceCopy.forSystemLocale()['agreeAll']));
      expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNotNull);
    });
    testWidgets(
        'Duo requests, recording, pronunciation and guides at $size / $textScale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localeTestValue = const Locale('ko');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      final tapped = <String>[];
      await show(
          tester,
          ListView(padding: const EdgeInsets.all(24), children: [
            DuoBoardAiInviteCard(
                title: '오늘 점심은 뭐 먹었어요?',
                conversationLanguage: '대화 언어 · 한국어',
                canCall: true,
                availabilityText: 'AI 대화 · 지금 통화 가능',
                onTap: () => tapped.add('ai')),
            Sv.gap,
            DuoBoardInviteCard(
                data: const {
                  'topic': '친구와 주말 여행을 계획해요',
                  'topicLanguage': 'Korean'
                },
                now: DateTime(2026, 12, 30, 12),
                mine: false,
                available: true,
                onRequest: () => tapped.add('request')),
            Sv.gap,
            DuoBoardInviteCard(
                data: const {
                  'topic': '내일 아침 산책할까요?',
                  'topicLanguage': 'Korean'
                },
                now: DateTime(2026, 12, 30, 12),
                mine: true,
                available: false,
                onDelete: () => tapped.add('mine'))
          ]));
      await capture(tester, 'duo-cards');
      await press(tester, find.byType(DuoBoardAiInviteCard));
      await press(tester, find.byType(FilledButton));
      await press(tester, find.byIcon(Icons.delete_outline_rounded));
      expect(tapped, ['ai', 'request', 'mine']);
      await show(
          tester,
          Builder(
              builder: (context) =>
                  ListView(padding: const EdgeInsets.all(24), children: [
                    RecordingImportEntry(
                        copy: TalkUiCopy.forLanguage('Korean'),
                        onTap: () => tapped.add('import')),
                    PronunciationEntryCard(
                        onTap: () => tapped.add('pronunciation')),
                    const SvPanel(
                        color: Sv.hero,
                        child: PracticeScoreBreakdown(scores: {
                          'accuracy': 94,
                          'fluency': 81.4,
                          'completeness': 92,
                          'prosody': 84
                        })),
                    Sv.gap,
                    SvAction('Circle Talk',
                        onPressed: () => showCircleTalkGuide(context)),
                    Sv.gap,
                    SvAction('Scenario Talk',
                        onPressed: () => showScenarioTalkGuide(context))
                  ])));
      await capture(tester, 'practice-components');
      await press(tester, find.byType(RecordingImportEntry));
      final pronCard = find.byKey(const ValueKey('pronunciation-entry-card'));
      expect(tester.widget<Material>(pronCard).color, Sv.hero);
      expect(
          find.descendant(
              of: pronCard,
              matching:
                  find.text(practiceUi(tester.element(pronCard), 'free'))),
          findsNothing);
      expect(
          find.descendant(
              of: pronCard, matching: find.text('Pronunciation Practice')),
          findsOneWidget);
      await press(tester, find.byType(PronunciationEntryCard));
      expect(tapped.skip(3), ['import', 'pronunciation']);
      await press(tester, find.text('Circle Talk'));
      await tester.pumpAndSettle();
      await press(tester, find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      await press(tester, find.text('Scenario Talk'));
      await tester.pumpAndSettle();
      await press(
          tester,
          find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(TextButton)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
    testWidgets('chat and study controls at $size / $textScale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localeTestValue = const Locale('ko');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      final copy = TalkUiCopy.forLanguage('Korean');
      ListeningStep? step;
      var confirmed = false;
      final tapped = <String>[];
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await show(
          tester,
          SvTalkLayout(
              bar: SvTalkBar(
                  copy: copy,
                  onExit: () => tapped.add('exit'),
                  onStudy: () => tapped.add('study'),
                  onScale: () => tapped.add('scale'),
                  onOriginal: () => tapped.add('original'),
                  onResume: () => tapped.add('resume'),
                  scale: 1,
                  original: false,
                  author: SvTrialAuthorToggle(
                      active: false, onTap: () => tapped.add('author'))),
              header: SvTalkHeader(
                  title: copy['circleTalk'],
                  chat: 'Korean',
                  learn: 'English',
                  topic: '오늘 있었던 일',
                  listening: true,
                  responding: false),
              messages: SvTranscript(
                  controller: scroll,
                  count: 2,
                  itemBuilder: (context, i) => [
                        SvUtterance(
                            speaker: copy['me'],
                            text: '오늘은 아빠랑 산책했어.',
                            mine: true,
                            scale: 1),
                        const SvUtterance(
                            speaker: 'AI',
                            text: '오랜만에 같이 걸은 거야?',
                            mine: false,
                            scale: 1)
                      ][i]),
              controls: SvTalkControls(
                  bottom: 24,
                  primary: ListeningStepSwitch(
                      step: ListeningStep.step1,
                      enabled: true,
                      replyLanguage: 'English',
                      onChanged: (v) => step = v),
                  indicator: const SvCircleIndicator(
                      pulse: AlwaysStoppedAnimation(0),
                      listening: false,
                      active: true),
                  studyLabel: copy['studyRoom'],
                  onStudy: () => tapped.add('practice'))));
      expect(tester.getTopLeft(find.text('오늘은 아빠랑 산책했어.')).dy,
          lessThan(tester.getTopLeft(find.text('오랜만에 같이 걸은 거야?')).dy));
      expect(find.text('체험 제작'), findsNothing);
      expect(find.text('듣고 있어요'), findsNothing);
      expect(find.textContaining('대화할 언어'), findsNothing);
      final header = tester.getSize(find.byType(SvTalkHeader));
      expect(header.height, lessThan(48));
      await capture(tester, 'talk-components');
      await press(tester, find.byTooltip(extraUi('trialAuthor')));
      await press(tester, find.text('Step 1'));
      expect(step, ListeningStep.step2);
      await press(tester, find.byIcon(Icons.chevron_left_rounded));
      await press(tester, find.byIcon(Icons.menu_book_rounded));
      await press(tester, find.byIcon(Icons.format_size));
      await press(tester, find.byTooltip(copy['showOriginal']));
      await press(tester, find.byType(SvAction));
      expect(
          tapped, ['author', 'exit', 'study', 'scale', 'original', 'practice']);
      await show(
          tester,
          Column(children: [
            SvReviewBar(
                draft: true,
                title: '오늘의 내 이야기',
                onBack: () => tapped.add('reviewBack'),
                actions: [
                  IconButton(
                      onPressed: () => tapped.add('reviewScale'),
                      icon: const Icon(Icons.format_size)),
                  IconButton(
                      onPressed: () => tapped.add('reviewVoice'),
                      icon: const Icon(Icons.record_voice_over))
                ]),
            Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 32),
                    children: [
                  HistoryGuidance(step: HistoryStep.review, copy: copy),
                  SvMessage(
                      mine: true,
                      review: true,
                      speaker: "${copy['me']}  ·  한국어",
                      child: Text('오늘은 아빠랑 산책했어.',
                          style: Sv.title.copyWith(fontSize: 19))),
                  Sv.gap,
                  SvMessage(
                      mine: false,
                      review: true,
                      speaker: "${copy['partner']}  ·  한국어",
                      child: const Text('오랜만에 같이 걸은 거야?',
                          style: TextStyle(color: Sv.ink, fontSize: 18))),
                  SvReviewFooter(
                      copy: copy,
                      draft: true,
                      notice: copy['cannotEditAfter'],
                      busy: false,
                      onConfirm: () => confirmed = true)
                ]))
          ]));
      await capture(tester, 'review-components');
      await press(tester, find.byIcon(Icons.format_size));
      await press(tester, find.byIcon(Icons.record_voice_over));
      await press(tester, find.byIcon(Icons.chevron_left_rounded));
      expect(tapped.skip(6), ['reviewScale', 'reviewVoice', 'reviewBack']);
      await press(tester, find.byType(SvAction));
      expect(confirmed, isTrue);
      var selected = 0;
      var voice = 'a';
      var starts = 0;
      await show(
          tester,
          StatefulBuilder(
              builder: (context, update) =>
                  ListView(padding: const EdgeInsets.all(24), children: [
                    SvNav('PRACTICE · 5/5', onBack: () {}),
                    Sv.gap,
                    SvPracticeSetup(
                        subtitle: OriginSurfaceCopy.forLanguage(
                            'Korean')['speechPractice'],
                        title: '오늘의 내 이야기',
                        language: 'English',
                        target: 'I went for a walk with my dad today.',
                        scale: 1,
                        modePicker: SvSegments(
                            labels: const ['Snap Echoing', 'Shadowing'],
                            selected: selected,
                            onSelected: (v) => update(() => selected = v)),
                        settings: Row(children: [
                          Expanded(
                              child: SvPracticeSetting<String>(
                                  label: '목소리',
                                  value: voice,
                                  items: const {'a': '여성', 'b': '남성'},
                                  onChanged: (v) => update(() => voice = v))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: SvPracticeSetting<int>(
                                  label: '반복',
                                  value: 2,
                                  items: const {1: '1', 2: '2'},
                                  onChanged: (_) {}))
                        ]),
                        startLabel: '시작',
                        onStart: () => starts++),
                  ])));
      await capture(tester, 'study-components');
      await press(tester, find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('남성').last);
      await tester.pumpAndSettle();
      expect(voice, 'b');
      await press(tester, find.text('Shadowing'));
      expect(selected, 1);
      await press(tester, find.text('시작'));
      expect(starts, 1);
    });
  }
  test('billing stopped circle is hollow; active remains solid green',
      () async {
    Future<int> centerAlpha(int state) async {
      final recorder = ui.PictureRecorder();
      BillingDotPainter(state).paint(Canvas(recorder), const Size(20, 20));
      final picture = recorder.endRecording();
      final img = await picture.toImage(20, 20);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final alpha = bytes.getUint8((10 * 20 + 10) * 4 + 3);
      img.dispose();
      picture.dispose();
      return alpha;
    }

    expect(await centerAlpha(0), 0);
    expect(await centerAlpha(1), 255);
    expect(await centerAlpha(2), 255);
  });

  testWidgets('compact study header and speaker-aligned actions at 150%',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final icons = <String, IconData>{
      'Circle Talk': Icons.forum,
      'Scenario Talk': Icons.smart_toy,
      'Duo': Icons.people,
      'Shorts': Icons.smart_display_outlined,
    };
    int clicks = 0;
    List<Widget> buttons(String prefix) => [
          for (final (i, icon) in [
            Icons.lightbulb_outline,
            Icons.school_rounded,
            Icons.swap_horiz,
            Icons.graphic_eq
          ].indexed)
            IconButton(
                key: ValueKey('$prefix$i'),
                icon: Icon(icon),
                onPressed: () => clicks++),
        ];
    for (final entry in icons.entries) {
      await show(
          tester,
          Column(children: [
            SvReviewBar(
                draft: false,
                title: entry.key,
                onBack: () => clicks++,
                actions: [
                  const SizedBox(width: 26, height: 16),
                  IconButton(
                      onPressed: () => clicks++,
                      icon: const Icon(Icons.format_size)),
                  IconButton(
                      onPressed: () => clicks++,
                      icon: const Icon(Icons.translate)),
                  IconButton(
                      onPressed: () => clicks++,
                      icon: const Icon(Icons.record_voice_over)),
                ]),
            Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
              SvStudyLine(
                  mine: true,
                  speakerLabel: 'Me / English',
                  content:
                      const Text('I like cake, but I do not eat it often.'),
                  controls: buttons('mine')),
              const SizedBox(height: 8),
              SvStudyLine(
                  mine: false,
                  speakerLabel: 'Partner / English',
                  content: const Text('What is your favorite cake?'),
                  controls: buttons('other')),
            ]))
          ]));
      expect(find.byIcon(entry.value), findsOneWidget);
      expect(find.text('PRACTICE · 5/5'), findsNothing);
      expect(find.text(entry.key), findsNothing);
      expect(find.text('Me / English'), findsNothing);
      expect(find.text('Partner / English'), findsNothing);
      expect(tester.getSize(find.byType(SvReviewBar)).height,
          lessThanOrEqualTo(64));
      final mine = tester.getTopLeft(find.byKey(const ValueKey('mine0'))).dx;
      final other = tester.getTopLeft(find.byKey(const ValueKey('other0'))).dx;
      expect(mine, lessThan(other),
          reason: 'Mine starts left, partner ends right');
      for (final prefix in ['mine', 'other']) {
        for (var i = 0; i < 4; i++) {
          await press(tester, find.byKey(ValueKey('$prefix$i')));
        }
      }
    }
    expect(clicks, 32);
  });

  testWidgets('all system languages remain scrollable on narrow phones',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    for (final locale in kSupportedSystemUiLocales) {
      tester.platformDispatcher.localeTestValue = locale;
      await show(
          tester,
          SvWelcome(
              mark: const SizedBox.shrink(),
              links: const IntroPronunciationLinks(),
              onGuide: () {},
              onStart: () {},
              onLogin: () {}));
      expect(
          find.text(IntroWelcomePageCopy.forLanguageCode(
              locale.languageCode)['loginOrJoin']!),
          findsOneWidget);
      await tester.ensureVisible(find.byType(SvAction).last);
      await show(
          tester,
          SvLanguages(
              chat: 'Korean',
              learn: 'English',
              options: const ['Korean', 'English', 'Portuguese', 'Indonesian'],
              onChat: (_) {},
              onLearn: (_) {},
              onBack: () {},
              onStart: () {},
              showConsent: true));
      await tester.ensureVisible(find.byType(SvAction));
      expect(tester.takeException(), isNull, reason: locale.languageCode);
    }
  });
}
