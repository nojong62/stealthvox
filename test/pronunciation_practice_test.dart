import 'dart:async';
import 'dart:convert';
import 'dart:io';
// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/pronunciation_practice.dart';
import 'package:stealth_vox/custom_code/actions/billing_ticker.dart';
import 'package:stealth_vox/custom_code/services/practice_ui_copy.dart';
import 'package:stealth_vox/custom_code/services/azure_practice_locale.dart';
import 'package:stealth_vox/custom_code/services/english_phoneme_guide.dart';
import 'package:stealth_vox/custom_code/services/guide_ui_localization.dart';

class _PlaybackProbe extends AudioplayersPlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  final events = StreamController<AudioEvent>.broadcast();
  Uint8List? received;
  bool playing = false;
  @override
  Future<void> create(String playerId) async {}
  @override
  Stream<AudioEvent> getEventStream(String playerId) => events.stream;
  @override
  Future<void> setSourceBytes(String playerId, Uint8List bytes) async {
    received = bytes;
    events.add(
        const AudioEvent(eventType: AudioEventType.prepared, isPrepared: true));
  }

  @override
  Future<void> resume(String playerId) async {
    playing = true;
  }

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;
  @override
  Future<int?> getDuration(String playerId) async => 100;

  @override
  Future<void> stop(String playerId) async {}

  @override
  Future<void> release(String playerId) async {}

  @override
  Future<void> dispose(String playerId) async {
    playing = false;
  }
}

void main() {
  test(
      '43 English sound guides have localized instructions and valid local assets',
      () {
    final catalog = (jsonDecode(
                File('assets/pronunciation/catalog.json').readAsStringSync())
            as List)
        .whereType<Map>()
        .toList();
    final byId = {for (final row in catalog) row['id']: row['text']};
    expect(englishPhonemeGuides.length, 43);
    expect(englishPhonemeGuide('th')?.symbol, 'θ');
    expect(englishPhonemeGuide('r')?.symbol, 'ɹ');
    expect(englishPhonemeGuide('g')?.symbol, 'ɡ');
    expect(englishPhonemeGuide('unknown'), isNull);
    for (final g in englishPhonemeGuides.values) {
      expect(g.examples, isNotEmpty);
      for (final code in [
        'en',
        'ko',
        'ja',
        'zh',
        'es',
        'fr',
        'de',
        'hi',
        'ru',
        'pt',
        'it',
        'nl'
      ]) {
        expect(g.instruction(code), isNotEmpty);
        if (code != 'en')
          expect(g.instruction(code), isNot(g.instruction('en')));
      }
      for (final e in g.examples) {
        if (e.assetId == null) {
          expect(g.symbol, 'ɔɪ');
          continue;
        }
        expect(byId[e.assetId], e.text);
        expect(
            File('assets/pronunciation/${e.assetId}.mp3').existsSync(), isTrue);
      }
    }
  });

  testWidgets('tap English sound opens Korean correction and free practice',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final billing = BillingTicker.instance.billingState.value;
    final scores = <String, dynamic>{
      'words': [
        {
          'word': 'Think',
          'phonemes': [
            {'phoneme': 'θ', 'accuracy': 54.0}
          ]
        },
      ]
    };
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: PracticePhonemeBreakdown(scores: scores))));
    await tester.tap(find.text('/θ/'));
    await tester.pumpAndSettle();
    expect(
        find.text(englishPhonemeGuide('θ')!.instruction('ko')), findsOneWidget);
    expect(find.text('Three'), findsOneWidget);
    expect(find.text('Thought'), findsOneWidget);
    await tester.tap(find.text('Three'));
    await tester.pumpAndSettle();
    expect(find.text(practiceUiForLocale('ko', 'record')), findsOneWidget);
    expect(find.text(practiceUiForLocale('ko', 'compare')), findsOneWidget);
    expect(find.text(practiceUiForLocale('ko', 'evaluate')), findsNothing);
    await tester.tap(find.byType(CloseButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(practiceUiForLocale('ko', 'close')).last);
    await tester.pumpAndSettle();
    expect(BillingTicker.instance.billingState.value, billing);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PracticePhonemeBreakdown(scores: scores, locale: 'ko-KR'))));
    await tester.tap(find.text('/θ/'));
    await tester.pumpAndSettle();
    expect(
        find.text(englishPhonemeGuide('θ')!.instruction('ko')), findsNothing);
  });

  test('Azure locale routing matches supported study languages', () {
    for (final pair in {
      'English': 'en-US',
      'Korean': 'ko-KR',
      'Japanese': 'ja-JP',
      'Chinese': 'zh-CN',
      'Spanish': 'es-ES',
      'French': 'fr-FR',
      'German': 'de-DE',
      'Italian': 'it-IT',
      'Portuguese': 'pt-BR',
      'Russian': 'ru-RU',
      'Vietnamese': 'vi-VN',
      'Thai': 'th-TH',
      'Hindi': 'hi-IN',
      'Arabic': 'ar-SA',
      'Dutch': 'nl-NL',
      'es-MX': 'es-MX',
    }.entries) {
      expect(azurePracticeLocale(pair.key), pair.value);
    }
    expect(azurePracticeLocale('Indonesian'), isNull);
    expect(azurePracticeLocale('Unknown'), isNull);
    expect(azurePronunciationLocales.length, 33);
  });

  testWidgets('Azure breakdown shows three real scores and omits missing ones',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    Future<void> show(Map<String, dynamic> scores) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(body: PracticeScoreBreakdown(scores: scores))));
    await show(
        {'accuracy': 94.2, 'fluency': 81, 'completeness': 100, 'prosody': 72});
    expect(find.text('Accuracy 94.2'), findsOneWidget);
    expect(find.text('Fluency 81.0'), findsOneWidget);
    expect(find.text('Completeness 100.0'), findsOneWidget);
    expect(find.text('Prosody 72.0'), findsOneWidget);
    await show({'accuracy': 70, 'fluency': null, 'completeness': 0});
    expect(find.text('Accuracy 70.0'), findsOneWidget);
    expect(find.textContaining('Fluency'), findsNothing);
    expect(find.text('Completeness 0.0'), findsOneWidget);
    expect(find.textContaining('Prosody'), findsNothing);
  });

  testWidgets('phoneme results show real scores and only actual candidates',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    Future<void> show(Map<String, dynamic> scores) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(body: PracticePhonemeBreakdown(scores: scores))));
    await show({
      'prosodyMonotone': true,
      'words': [
        {
          'word': 'world',
          'breakBefore': 'missingBreak',
          'phonemes': [
            {'phoneme': 'w', 'accuracy': 91.2},
            {'phoneme': 'r', 'accuracy': 61.3, 'candidatePhoneme': 'l'},
            {'phoneme': 'd', 'accuracy': null},
          ]
        },
        {
          'word': 'another',
          'phonemes': [
            {'phoneme': '', 'position': 2, 'accuracy': 80},
          ]
        },
      ]
    });
    expect(find.text(practiceUiForLocale('ko', 'phonemeAccuracy')),
        findsOneWidget);
    expect(find.text('/w/'), findsOneWidget);
    expect(find.text('91.2'), findsOneWidget);
    expect(find.text('/r/'), findsOneWidget);
    expect(find.text('61.3'), findsOneWidget);
    expect(find.text('${practiceUiForLocale('ko', 'heardCandidate')} /l/'),
        findsOneWidget);
    expect(find.text('/d/'), findsNothing);
    expect(
        find.text(
            practiceUiForLocale('ko', 'soundPosition').replaceAll('{n}', '2')),
        findsOneWidget);
    expect(find.text(practiceUiForLocale('ko', 'speakingTips')), findsNothing);
    await show({
      'words': [
        {'word': 'world', 'phonemes': []}
      ]
    });
    expect(
        find.text(practiceUiForLocale('ko', 'phonemeAccuracy')), findsNothing);
  });
  testWidgets('practice billing dot mirrors assessment without starting timer',
      (tester) async {
    final initial = BillingTicker.instance.billingState.value;
    Future<void> check(bool assessing, int? expected,
        {bool lightSurface = false}) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PracticeBillingDot(
                  assessing: assessing, lightSurface: lightSurface))));
      final dot = find.descendant(
          of: find.byType(PracticeBillingDot),
          matching: find.byType(CustomPaint));
      if (expected == null) {
        expect(dot, findsNothing);
        final off = tester.widget<Container>(
            find.byKey(const ValueKey('practice-billing-off')));
        final decoration = off.decoration as BoxDecoration;
        expect(decoration.color, Colors.transparent);
        expect(
            (decoration.border as Border).top.color, const Color(0xFF34D399));
      } else {
        final painter =
            tester.widget<CustomPaint>(dot).painter as BillingDotPainter;
        expect(painter.state, expected);
      }
      expect(BillingTicker.instance.billingState.value, initial);
    }

    await check(false, 0);
    await check(true, 2);
    await check(false, 0);
    await check(false, null, lightSurface: true);
    await check(true, 2, lightSurface: true);
    await check(false, null, lightSurface: true);
  });

  testWidgets('study dot follows actual room billing; free dot stays off',
      (tester) async {
    final ticker = BillingTicker.instance;
    final original = ticker.billingState.value;
    addTearDown(() => ticker.billingState.value = original);
    ticker.billingState.value = 2;
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
          body: Column(children: [
        PracticeBillingDot(
            key: ValueKey('study'),
            assessing: false,
            lightSurface: true,
            study: true),
        PracticeBillingDot(
            key: ValueKey('free'), assessing: false, lightSurface: true),
      ])),
    ));
    final study = find.byKey(const ValueKey('study'));
    final free = find.byKey(const ValueKey('free'));
    final studyPaint =
        find.descendant(of: study, matching: find.byType(CustomPaint));
    final freeOff = find.descendant(
        of: free, matching: find.byKey(const ValueKey('practice-billing-off')));
    expect(
        (tester.widget<CustomPaint>(studyPaint).painter as BillingDotPainter)
            .state,
        2);
    expect(freeOff, findsOneWidget);
    ticker.billingState.value = 0;
    await tester.pump();
    expect(studyPaint, findsNothing);
    expect(freeOff, findsOneWidget);
  });

  test('study pronunciation retains billing and pauses only during assessment',
      () {
    final history = File('lib/custom_code/widgets/chat_history_master.dart')
        .readAsStringSync();
    final entry = history
        .split('Future<void> _openVoicePractice(')
        .last
        .split('Widget _buildTopBar()')
        .first;
    expect(entry, contains('_resumeHistoryFromUserAction()'));
    expect(entry, contains('_guardPaidStudy()'));
    expect(entry, isNot(contains('beginFreePractice')));
    final practice = File('lib/custom_code/widgets/pronunciation_practice.dart')
        .readAsStringSync();
    final evaluation = practice
        .split('Future<void> evaluate()')
        .last
        .split('static const _navy')
        .first;
    expect(evaluation, contains('if (widget.study)'));
    expect(evaluation, contains('await ticker.beginFreePractice()'));
    expect(evaluation,
        contains('ticker.endFreePractice(resumePrevious: mounted)'));
    expect(evaluation, contains("'billingVersion': 2"));
    for (final code in [
      'en',
      'ko',
      'ja',
      'zh',
      'es',
      'fr',
      'de',
      'hi',
      'ru',
      'pt',
      'it',
      'nl'
    ]) {
      expect(practiceUiForLocale(code, 'studyBilling'), isNot('studyBilling'));
    }
  });

  test('menu enters practice outside billed modes and study offers selection',
      () {
    String source(String name) =>
        File('lib/custom_code/widgets/$name.dart').readAsStringSync();
    final menu = source('stealth_room_master');
    expect(
        menu,
        contains(RegExp(
            r"Scenario Talk[\s\S]*?_buildMenuCard\(\s*4, 'Pronunciation Practice'")));
    expect(
        menu,
        contains(RegExp(
            r'if \(mode == 4\)\s*\{\s*openPronunciation\(context\);\s*return;')));
    expect(source('intro_master'), isNot(contains('openPronunciation(')));
    expect(source('chat_history_master'),
        contains('onPressed: () => _openVoicePractice(docs[index])'));
    expect(
        source('chat_history_master'),
        contains(
            'Future<void> _openVoicePractice(DocumentSnapshot selectedDoc)'));
    expect(source('pronunciation_practice'),
        isNot(matches(RegExp('https?://|FirebaseStorage'))));
  });
  test('both usage guides include pronunciation assessment policy', () {
    final ko = GuideUiCopy.forLanguage('Korean');
    for (final body in [ko.talkModeBody, ko['studyBody']]) {
      expect(body, contains('녹음된 소리 길이의 2배'));
      expect(body, contains('꼭 평가받고 싶은 대사'));
      expect(body, contains('평가 실패 시 차감하지 않습니다'));
    }
    for (final l in [
      'English',
      'Korean',
      'Japanese',
      'Chinese',
      'Spanish',
      'French',
      'German',
      'Hindi',
      'Russian',
      'Portuguese',
      'Italian',
      'Dutch'
    ]) {
      final g = GuideUiCopy.forLanguage(l);
      expect(g['studyBody'], contains('Pronunciation Practice'));
      expect(g.talkModeBody, contains('Pronunciation Practice'));
    }
  });
  test('all supported device locales have assessment copy', () {
    for (final code in [
      'en',
      'ko',
      'ja',
      'zh',
      'es',
      'fr',
      'de',
      'hi',
      'ru',
      'pt',
      'it',
      'nl'
    ]) {
      expect(practiceUiForLocale(code, 'azure'), contains('Azure'));
      expect(practiceUiForLocale(code, 'notice'), isNot('notice'));
      expect(practiceUiForLocale(code, 'record'), isNot('record'));
      expect(practiceUiForLocale(code, 'fluency'), isNot('fluency'));
      expect(practiceUiForLocale(code, 'completeness'), isNot('completeness'));
      expect(practiceUiForLocale(code, 'prosody'), isNot('prosody'));
      expect(practiceUiForLocale(code, 'phonemeAccuracy'),
          isNot('phonemeAccuracy'));
      expect(practiceUiForLocale(code, 'soundPosition'), contains('{n}'));
      expect(practiceUiForLocale(code, 'languages'), isNot('languages'));
    }
    expect(practiceUiForLocale('en', 'title'), 'Pronunciation practice');
    expect(practiceUiForLocale('ko', 'languages'), '영어 · 한국어');
    expect(practiceUiForLocale('en', 'languages'), 'English · Korean');
    expect(practiceUiForLocale('ja', 'record'), '録音');
  });
  testWidgets('free list opens words and sentences', (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final previous = AudioplayersPlatformInterface.instance;
    final probe = _PlaybackProbe();
    AudioplayersPlatformInterface.instance = probe;
    addTearDown(() async {
      AudioplayersPlatformInterface.instance = previous;
      await probe.events.close();
    });
    Future<void> verifyClip(String id, {String dir = "pronunciation"}) async {
      probe.received = null;
      await tester.tap(find.text('원음 듣기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(probe.received, File('assets/$dir/$id.mp3').readAsBytesSync());
      expect(probe.playing, isTrue);
      probe.events.add(const AudioEvent(eventType: AudioEventType.complete));
      // Allow platform stream cancellation futures from the root zone to drain.
      for (var i = 0; i < 5 && probe.playing; i++) {
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await tester.pumpAndSettle();
      expect(probe.playing, isFalse);
      expect(find.text('원음 듣기'), findsOneWidget);
    }

    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => openPronunciation(context),
                    child: const Text('start'))))));
    await tester.tap(find.text('start'));
    await tester.pumpAndSettle();
    expect(find.text('스펠링'), findsOneWidget);
    expect(find.text('소리 평가'), findsNothing);
    expect(find.textContaining('Gemini'), findsNothing);
    await tester.tap(find.text('A').last);
    await tester.pumpAndSettle();
    expect(find.text('영어 글자 이름 한 개'), findsOneWidget);
    await verifyClip('A');
    expect(find.text('녹음'), findsOneWidget);
    expect(find.text('정지'), findsOneWidget);
    expect(find.text('두 소리 비교'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('단어'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    await verifyClip('word1');
    expect(find.text('녹음'), findsOneWidget);
    expect(find.text('정지'), findsOneWidget);
    expect(find.text('두 소리 비교'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('단문장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tell him I called.'));
    await tester.pumpAndSettle();
    await verifyClip('sentence1');
    expect(find.text('녹음'), findsOneWidget);
    expect(find.text('정지'), findsOneWidget);
    expect(find.text('두 소리 비교'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    expect(find.text('한글'), findsOneWidget);
    await tester.tap(find.text('가').last);
    await tester.pumpAndSettle();
    await verifyClip('letter1', dir: 'pronunciation_ko');
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(practiceUiForLocale('ko', 'words')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가방'));
    await tester.pumpAndSettle();
    await verifyClip('word1', dir: 'pronunciation_ko');
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(practiceUiForLocale('ko', 'sentences')));
    await tester.pumpAndSettle();
    final koreanSentence =
        (await rootBundle.loadString('assets/pronunciation_ko/catalog.json'));
    expect(koreanSentence, contains('sentence1'));
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    await verifyClip('sentence1', dir: 'pronunciation_ko');
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('A').last, findsOneWidget);
    for (final id in ['word1', 'word5', 'word6', 'sentence1', 'A']) {
      final data = await rootBundle.load('assets/pronunciation/$id.mp3');
      expect(data.lengthInBytes, greaterThan(1000));
      expect(data.getUint8(0), anyOf(73, 255));
    }
  });
  testWidgets('separate dark self-study entry is accessible and opens practice',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
        child: Scaffold(body: PronunciationEntryCard(onTap: () => taps++)),
      ),
    ));
    expect(find.text('Pronunciation Practice'), findsOneWidget);
    expect(find.text('영어 · 한국어'), findsOneWidget);
    final card = tester.widget<Material>(
        find.byKey(const ValueKey('pronunciation-entry-card')));
    expect(card.color, const Color(0xFF262044));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Pronunciation Practice'));
    expect(taps, 1);
  });

  testWidgets('compact mobile layout respects large system text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showPractice(
                        context,
                        [
                          PracticeTarget('Tell him I called.', () async => null)
                        ],
                        study: true),
                    child: const Text('open'))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Tell him I called.'), findsOneWidget);
    expect(find.text('원음 듣기'), findsOneWidget);
    expect(find.text('녹음'), findsOneWidget);
    expect(find.text('정지'), findsOneWidget);
    expect(find.text('두 소리 비교'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('single selected study line opens directly', (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showPractice(
                        context,
                        [
                          PracticeTarget(
                              'Only this sentence.', () async => null)
                        ],
                        study: true),
                    child: const Text('open'))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<PracticeTarget>), findsNothing);
    expect(find.text('Only this sentence.'), findsOneWidget);
    expect(find.text('원음 듣기'), findsOneWidget);
  });
  testWidgets('study requires one explicit line', (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final played = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showPractice(
                        context,
                        [
                          for (final s in ['first', 'second'])
                            PracticeTarget(s, () async {
                              played.add(s);
                              return null;
                            })
                        ],
                        study: true),
                    child: const Text('보이스 평가'))))));
    await tester.tap(find.text('보이스 평가'));
    await tester.pumpAndSettle();
    expect(find.text('원음 듣기'), findsNothing);
    await tester.tap(find.byType(DropdownButton<PracticeTarget>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('second').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('원음 듣기'));
    await tester.pumpAndSettle();
    expect(played, ['second']);
  });
}
