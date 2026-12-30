import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stealth_vox/app_state.dart';
import 'package:stealth_vox/custom_code/services/duo_invite_localization.dart';
import 'package:stealth_vox/custom_code/services/other_chat_language.dart';
import 'package:stealth_vox/custom_code/services/private_duo_lease.dart';
import 'package:stealth_vox/custom_code/services/system_ui_language.dart';
import 'package:stealth_vox/custom_code/services/taste_trial.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';
import 'package:stealth_vox/custom_code/widgets/pronunciation_practice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final policy = AppUiLanguage.instance;
  test(
      'returning host keeps original language pair and voice despite changed lobby',
      () {
    final pin = InvitedHostSettings.fromRoom({
      'hostLang': 'Korean',
      'hostTargetLang': 'French',
      'voice_tier': 'basic'
    }, currentNative: 'Japanese', currentTarget: 'German');
    expect((pin.chat, pin.native, pin.target, pin.tier),
        ('Korean', 'Korean', 'French', 'basic'));
    final other = InvitedHostSettings.fromRoom(
        {'hostLang': 'Other', 'hostNativeLang': 'Thai'},
        currentNative: 'Japanese', currentTarget: '');
    expect(
        (other.chat, other.native, other.target), ('Other', 'Thai', 'English'));
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues(
        {'ff_chatLang': 'Italian', 'ff_uiConversationConfirmed': true});
    FFAppState.reset();
    await FFAppState().initializePersistedState();
    policy.setConversationActive(true);
  });
  tearDown(() {
    policy.setConversationActive(false);
    FFAppState.reset();
  });
  test(
      'account changes, anonymous linking and guest modal do not reuse another choice',
      () async {
    final app = FFAppState();
    app.bindUiAccount('a');
    expect(policy.selectedConversation, isEmpty);
    app.selectConversationLanguage('French');
    policy.setGuestConversationLanguage('Japanese');
    app.bindUiAccount('b');
    policy.setConversationActive(false);
    policy.setConversationActive(true);
    expect(appUiLanguageCode(), 'ja');
    policy.setGuestConversationLanguage(null);
    expect(policy.selectedConversation, isEmpty);
    app.bindUiAccount('a', anonymous: true);
    expect(policy.selectedConversation, isEmpty);
    app.selectConversationLanguage('German');
    app.bindUiAccount('a');
    expect(appUiLanguageCode(), 'fr');
    FFAppState.reset();
    await FFAppState().initializePersistedState();
    FFAppState().bindUiAccount('a');
    expect(appUiLanguageCode(), 'fr');
    expect(FFAppState().chatLang, 'German');
    policy.setConversationActive(false);
    expect(policy.selectedConversation, isEmpty);
  });
  test('late Other result cannot replace a new selection or session', () async {
    final app = FFAppState();
    app.selectConversationLanguage('Other');
    final delayed = Completer<({String name, String code})?>();
    final old = settleOtherChatLanguage(
        apiKey: '',
        transcript: 'a long enough sentence',
        detector: () => delayed.future);
    app.selectConversationLanguage('Other');
    expect(
        await settleOtherChatLanguage(
            apiKey: '',
            transcript: 'a new long sentence',
            detector: () async => (name: 'Spanish', code: 'es')),
        isTrue);
    delayed.complete((name: 'Japanese', code: 'ja'));
    expect(await old, isFalse);
    expect(app.chatLang, 'Spanish');
    expect(appUiLanguageCode(), 'es');
  });
  test('a stale prompt cannot address a replacement guest or a repeat visit',
      () {
    final a = <String, dynamic>{
      'privatePendingGuestUid': 'first',
      'privatePendingGuestUntil': Timestamp.fromMillisecondsSinceEpoch(1000),
      'privateReservationId': 'one',
    };
    final key = PrivateDuoLease.requestKey(a);
    expect(key, isNotNull);
    expect(
        PrivateDuoLease.requestKey({...a, 'privatePendingGuestUid': 'second'}),
        isNot(key));
    expect(PrivateDuoLease.requestKey({...a, 'privateReservationId': 'two'}),
        isNot(key));
  });

  test('letter request survives locale changes and look-alike readings', () {
    final letter = PracticeTarget('A', () async => null, isLetter: true);
    final other = PracticeTarget('A', () async => null, reading: 'Letter name');
    final payload = letter.assessmentFields;
    for (final locale in kSupportedSystemUiLocales) {
      policy.setConversationLanguage(
          systemUiLanguageNameForCode(locale.languageCode));
      expect(letter.assessmentFields, payload);
      expect(letter.assessmentFields['letter'], true);
      expect(other.assessmentFields['letter'], false);
    }
  });
  test(
      'persisted room is owner-specific, expiry is exclusive, stale cleanup cannot remove replacement',
      () async {
    final now = DateTime.utc(2026);
    final expiry = now.add(const Duration(minutes: 30));
    await PrivateDuoLease.save('h', 'r', expiry);
    expect(await PrivateDuoLease.load('other', now), isNull);
    expect(
        await PrivateDuoLease.load('h', now.add(const Duration(minutes: 29))),
        'r');
    expect(await PrivateDuoLease.load('h', expiry), isNull);
    await PrivateDuoLease.save('h', 'new', expiry);
    await PrivateDuoLease.forget('h', 'r');
    expect(await PrivateDuoLease.load('h', now), 'new');
    final room = {
      'hostUid': 'h',
      'isDuoEnabled': true,
      'privateInviteExpiresAt': Timestamp.fromDate(expiry),
      'privatePendingGuestUid': 'a',
      'privatePendingGuestUntil': Timestamp.fromDate(expiry),
      'privateReservationId': 'second'
    };
    expect(PrivateDuoLease.live(room, 'h', now), true);
    expect(PrivateDuoLease.live(room, 'h', expiry), false);
    expect(PrivateDuoLease.live(room, 'x', now), false);
    expect(PrivateDuoLease.live({...room, 'ended_at': 1}, 'h', now), false);
    expect(PrivateDuoLease.owns(room, 'a', 'first'), false);
    expect(PrivateDuoLease.owns(room, 'a', 'second'), true);
    expect(PrivateDuoLease.owns(room, 'b', 'second'), false);
  });
  test('timeout, cancellation, success and stream error release subscriptions',
      () async {
    for (final result in ['timeout', 'cancel', 'success', 'error']) {
      final stream = StreamController<int>();
      final wait = DuoWait<int>();
      final pending = wait.first(
          stream.stream, (n) => n > 0, const Duration(milliseconds: 15));
      expect(stream.hasListener, true);
      if (result == 'cancel') wait.cancel();
      if (result == 'success') stream.add(1);
      if (result == 'error') stream.addError(StateError('offline'));
      if (result == 'success') {
        expect(await pending, 1);
      } else {
        await expectLater(
            pending,
            throwsA(result == 'timeout'
                ? isA<TimeoutException>()
                : isA<StateError>()));
      }
      expect(stream.hasListener, false);
      await stream.close();
    }
  });
  testWidgets('open board, load error and taste dialog refresh in place',
      (tester) async {
    tester.binding.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    final posts = StreamController<QuerySnapshot<Map<String, dynamic>>>();
    final sheet = DuoBoardSheet(posts: posts.stream);
    policy.setConversationLanguage('French');
    await tester.pumpWidget(ValueListenableBuilder<int>(
        valueListenable: policy.changes,
        builder: (_, v, child) => MaterialApp(
            locale: Locale(appUiLanguageCode()),
            supportedLocales: kSupportedSystemUiLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(body: sheet))));
    await tester.pump();
    expect(posts.hasListener, true);
    posts.addError(StateError('offline'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(DuoInviteCopy.forLocaleCode('fr')['loadFailed']),
        findsOneWidget);
    expect(duoBoardSourceLanguage(''), 'Korean');
    final dialog =
        TasteTrial.askExitChoice(tester.element(find.byType(DuoBoardSheet)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(TasteTrialCopy.forLanguageCode('fr')['exitTitle']!),
        findsOneWidget);
    policy.setGuestConversationLanguage('Japanese');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(TasteTrialCopy.forLanguageCode('ja')['exitTitle']!),
        findsOneWidget);
    await tester.tap(find.text(TasteTrialCopy.forLanguageCode('ja')['quit']!));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Dialog), findsNothing);
    expect(await dialog, TasteExitChoice.quit);
    expect(find.text(DuoInviteCopy.forLocaleCode('ja')['boardTitle']),
        findsOneWidget);
    expect(find.text(DuoInviteCopy.forLocaleCode('ja')['loadFailed']),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    unawaited(posts.close());
  });
}
