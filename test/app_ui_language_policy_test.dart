import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stealth_vox/app_state.dart';
import 'package:stealth_vox/custom_code/services/practice_ui_copy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/system_ui_language.dart';
import 'package:stealth_vox/custom_code/services/extra_ui_copy.dart';
import 'package:stealth_vox/custom_code/services/origin_surface_localization.dart';
import 'package:stealth_vox/custom_code/services/guide_ui_localization.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('before language selection use device locale even with saved choice',
      () {
    expect(
        resolveAppUiLanguageCode(
            deviceCode: 'ko',
            conversationActive: false,
            conversationLanguage: 'French'),
        'ko');
    expect(
        resolveAppUiLanguageCode(
            deviceCode: 'ja',
            conversationActive: true,
            conversationLanguage: ''),
        'ja');
    expect(
        resolveAppUiLanguageCode(
            deviceCode: 'th',
            conversationActive: false,
            conversationLanguage: 'Korean'),
        'en');
  });
  test('use selected conversational language, never learning language', () {
    for (final locale in kSupportedSystemUiLocales) {
      expect(
          resolveAppUiLanguageCode(
              deviceCode: 'ko',
              conversationActive: true,
              conversationLanguage:
                  systemUiLanguageNameForCode(locale.languageCode)),
          locale.languageCode);
    }
    expect(
        resolveAppUiLanguageCode(
            deviceCode: 'ko',
            conversationActive: true,
            conversationLanguage: 'Vietnamese'),
        'en');
  });
  test('effective locale updates and resets for entry', () {
    final policy = AppUiLanguage.instance;
    policy.setConversationActive(false);
    policy.setConversationLanguage('Japanese');
    addTearDown(() {
      policy.setConversationActive(false);
      policy.setConversationLanguage('');
    });
    final original = appUiLanguageCode();
    policy.setConversationActive(true);
    expect(appUiLanguageCode(), 'ja');
    expect(OriginSurfaceCopy.forSystemLocale()['studyRoom'],
        OriginSurfaceCopy.forLanguage('Japanese')['studyRoom']);
    expect(GuideUiCopy.forSystemLocale()['studyTitle'],
        GuideUiCopy.forLanguage('Japanese')['studyTitle']);
    policy.setConversationLanguage('Korean');
    expect(appUiLanguageCode(), 'ko');
    expect(extraUi('trialAuthor'), '체험 제작');
    policy.setConversationActive(false);
    expect(appUiLanguageCode(), original);
  });
  test('account template placeholders are substituted in all 12 locales', () {
    for (final locale in kSupportedSystemUiLocales) {
      final code = locale.languageCode;
      final text = extraUiForCode(code, 'accountSummary',
          {'minutes': '3', 'count': '5', 'date': '2026/12/31'});
      expect(text, contains('3'));
      expect(text, contains('5'));
      expect(text, contains('2026/12/31'));
      expect(text, isNot(contains('{')));
    }
  });
  test('all extra UI keys have all 12 translations', () {
    final keys = extraUiKeys('en');
    expect(keys.length, greaterThan(60));
    for (final locale in kSupportedSystemUiLocales) {
      expect(extraUiKeys(locale.languageCode), keys);
      for (final key in keys) {
        expect(extraUiForCode(locale.languageCode, key), isNotEmpty);
      }
    }
  });

  testWidgets(
      'automatic defaults do not override phone, deliberate choices persist',
      (tester) async {
    final policy = AppUiLanguage.instance;
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    SharedPreferences.setMockInitialValues({});
    FFAppState.reset();
    final app = FFAppState();
    await app.initializePersistedState();
    addTearDown(() {
      policy.setGuestConversationLanguage(null);
      policy.setConversationActive(false);
      FFAppState.reset();
      tester.binding.platformDispatcher.clearLocaleTestValue();
    });
    policy.setConversationActive(true);
    app.chatLang = 'Korean'; // lobby auto-seed
    app.targetLang = 'French';
    expect(app.uiConversationConfirmed, false);
    tester.binding.platformDispatcher.localeTestValue = const Locale('ja');
    expect(appUiLanguageCode(), 'ja');
    app.selectConversationLanguage('German');
    expect(appUiLanguageCode(), 'de');
    expect(app.targetLang, 'French');
    FFAppState.reset();
    final restored = FFAppState();
    await restored.initializePersistedState();
    expect(restored.uiConversationConfirmed, true);
    expect(appUiLanguageCode(), 'de');
    expect(restored.chatLang, 'German');
    expect(restored.targetLang, 'French');
    policy.setConversationActive(false);
    expect(appUiLanguageCode(), 'ja');
    policy.setConversationActive(true);
    expect(appUiLanguageCode(), 'de');
  });

  testWidgets('guest scope survives intro/auth notification and resets on exit',
      (tester) async {
    final policy = AppUiLanguage.instance;
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(() {
      policy.setGuestConversationLanguage(null);
      policy.setConversationLanguage('');
      policy.setConversationActive(false);
      tester.binding.platformDispatcher.clearLocaleTestValue();
    });
    policy.setConversationLanguage('');
    policy.setConversationActive(false);
    expect(appUiLanguageCode(), 'ko');
    policy.setGuestConversationLanguage('French');
    expect(appUiLanguageCode(), 'fr');
    policy.setConversationActive(false); // auth/router update while modal open
    expect(appUiLanguageCode(), 'fr');
    expect(entryUi('confirm'), '확인'); // login surfaces stay device-local
    policy.setGuestConversationLanguage(null);
    expect(appUiLanguageCode(), 'ko');
  });

  testWidgets('Other resets stale UI detection and keeps speech preferences',
      (tester) async {
    final policy = AppUiLanguage.instance;
    SharedPreferences.setMockInitialValues({
      'ff_chatLang': 'Other',
      'ff_otherChatLang': 'Japanese',
      'ff_uiConversationConfirmed': true,
      'ff_uiConversation.guest': 'Other',
      'ff_targetLang': 'French',
    });
    FFAppState.reset();
    final app = FFAppState();
    await app.initializePersistedState();
    addTearDown(() {
      policy.setConversationActive(false);
      policy.setGuestConversationLanguage(null);
      FFAppState.reset();
    });
    policy.setConversationActive(true);
    expect(app.chatLang, 'Japanese'); // speech state unchanged
    expect(appUiLanguageCode(), 'en'); // stale detection cannot select UI
    app.otherChatLang = 'Korean';
    expect(appUiLanguageCode(), 'ko');
    expect(app.targetLang, 'French');
    app.selectConversationLanguage('Other');
    expect(appUiLanguageCode(), 'en');
    app.otherChatLang = 'Vietnamese';
    expect(appUiLanguageCode(), 'en');
  });

  testWidgets('open localized screen and dialog update with active language',
      (tester) async {
    final policy = AppUiLanguage.instance;
    policy.setConversationActive(true);
    policy.setConversationLanguage('Korean');
    addTearDown(() {
      policy.setConversationActive(false);
      policy.setConversationLanguage('');
      policy.setGuestConversationLanguage(null);
    });
    await tester.pumpWidget(ValueListenableBuilder<int>(
      valueListenable: policy.changes,
      builder: (_, __, ___) => MaterialApp(
        locale: Locale(appUiLanguageCode()),
        supportedLocales: kSupportedSystemUiLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(builder: (context) {
          appUiCodeOf(context);
          return Scaffold(
              body: Column(children: [
            Text(practiceUi(context, 'title')),
            TextButton(
                onPressed: () => showDialog<void>(
                    context: context,
                    builder: (ctx) {
                      appUiCodeOf(ctx);
                      return AlertDialog(title: Text(extraUi('voiceChoice')));
                    }),
                child: const Text('Open')),
          ]));
        }),
      ),
    ));
    expect(find.text(practiceUiForLocale('ko', 'title')), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text(extraUiForCode('ko', 'voiceChoice')), findsOneWidget);
    policy.setConversationLanguage('Japanese');
    await tester.pumpAndSettle();
    expect(find.text(extraUiForCode('ja', 'voiceChoice')), findsOneWidget);
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pumpAndSettle();
    expect(find.text(practiceUiForLocale('ja', 'title')), findsOneWidget);
  });
}
