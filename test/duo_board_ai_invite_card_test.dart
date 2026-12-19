import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';
import 'package:stealth_vox/custom_code/services/ai_board_invite.dart';
import 'package:stealth_vox/custom_code/services/duo_invite_localization.dart';

void main() {
  testWidgets('AI topic and language follow the regular invite typography',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DuoBoardAiInviteCard(
          title: '한국 시장에서 뭐부터 먹어볼까요?',
          conversationLanguage: '대화 언어: 한국어',
          canCall: true,
          availabilityText: 'AI 대화 · 지금 통화 가능',
          onTap: () => taps++,
        ),
      ),
    ));
    final title = find.text('한국 시장에서 뭐부터 먹어볼까요?');
    final language = find.text('대화 언어: 한국어');
    final status = find.text('AI 대화 · 지금 통화 가능');
    expect(find.textContaining('KST'), findsNothing);
    expect(find.byType(Text), findsNWidgets(3));
    expect(tester.widget<Text>(title).style!.fontWeight, FontWeight.w700);
    expect(tester.widget<Text>(title).style!.fontSize, 14);
    expect(tester.widget<Text>(language).style!.fontSize, 13);
    expect(tester.getTopLeft(language).dy,
        greaterThan(tester.getBottomLeft(title).dy));
    expect(tester.getTopLeft(status).dy,
        greaterThan(tester.getBottomLeft(language).dy));
    expect(find.byKey(const ValueKey('duo-board-available-light')), findsOneWidget);
    await tester.tap(title);
    expect(taps, 1);
  });
  test('Korean screen localizes labels, not the invite language', () {
    final copy = DuoInviteCopy.forLocaleCode('ko');
    final codes = [...List.filled(5, 'ko-KR'), 'en-US', 'ja-JP',
        'es-ES', 'fr-FR', 'pt-BR'];
    final labels = codes.map((code) => copy.boardConversationLanguage(
        copy.boardLanguageName(AiBoardInvite.languageNames[code]!))).toList();
    expect(labels.where((label) => label == '\ub300\ud654 \uc5b8\uc5b4: \ud55c\uad6d\uc5b4').length, 5);
    expect(labels.skip(5), [
      '\ub300\ud654 \uc5b8\uc5b4: \uc601\uc5b4', '\ub300\ud654 \uc5b8\uc5b4: \uc77c\ubcf8\uc5b4',
      '\ub300\ud654 \uc5b8\uc5b4: \uc2a4\ud398\uc778\uc5b4', '\ub300\ud654 \uc5b8\uc5b4: \ud504\ub791\uc2a4\uc5b4',
      '\ub300\ud654 \uc5b8\uc5b4: \ud3ec\ub974\ud22c\uac08\uc5b4',
    ]);
  });

  test('invite language is a matching hint while AI replies in the participant language', () {
    final cardSource = File('lib/custom_code/widgets/duo_board_sheet.dart')
        .readAsStringSync().split('Widget _aiInviteCard(')[1].split('DuoInviteCopy get')[0];
    expect(cardSource, contains('boardLanguageName(card.language)'));
    expect(cardSource, isNot(contains('chatLang')));
    expect(cardSource, isNot(contains('display.description')));
    final callSource = File('lib/custom_code/widgets/routine_mode_duo.dart').readAsStringSync();
    expect(callSource, contains('waiting_for_human_first_turn'));
    expect(callSource, isNot(contains('_playAiDuoOpener')));
    expect(callSource, contains('partnerLanguage: _myListenLang()'));
    expect(callSource, isNot(contains('partnerLanguage: session.invite.language')));
    expect(callSource, contains('language: replyLanguage'));
    expect(callSource, contains('usePresetVoice ? ai.invite.voice'));
    expect(callSource, isNot(contains('ai.invite.language == replyLanguage')));
    final adapter = File('lib/custom_code/services/tts_adapter.dart').readAsStringSync();
    expect(adapter, contains("'aiInviteEngine': 'chirp'"));
  });
  test('AI invite tap skips start confirmation but retains billing and admission', () {
    final board = File('lib/custom_code/widgets/duo_board_sheet.dart').readAsStringSync();
    final entry = board.split('Future<void> _openAiInvite(')[1].split('Widget _aiInviteCard(')[0];
    expect(entry, isNot(contains('showDialog')));
    expect(entry, contains('card.canCallAt(DateTime.now())'));
    expect(entry, contains('guardBillingEntry(context)'));
    expect(entry, contains('await AiBoardInvites.start(card)'));
    expect(entry, contains('DuoBoardClaim.startAi(session)'));
  });
  testWidgets('Unavailability removes the green light and disables the tap',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DuoBoardAiInviteCard(
          title: 'Unavailable invite',
          conversationLanguage: 'Conversation language: Korean',
          canCall: false,
          availabilityText: 'Not available now',
          onTap: () => taps++,
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('duo-board-available-light')), findsNothing);
    expect(find.text('Not available now'), findsOneWidget);
    await tester.tap(find.text('Unavailable invite'));
    expect(taps, 0);
  });
  test('server limit and overnight KST window both control availability', () {
    final data = {
      'slot': 'ko-01', 'revision': 1, 'locale': 'ko-KR', 'voice': 'ko-KR-Chirp3-HD-Aoede',
      'title': 'A topic', 'opener': 'A question', 'topic': 'daily',
      'startKst': '21:00', 'endKst': '04:00',
    };
    final card = AiBoardInvite.parse(data)!;
    expect(card.canCallAt(DateTime.utc(2026, 12, 18, 11, 59)), isFalse);
    expect(card.canCallAt(DateTime.utc(2026, 12, 18, 12)), isTrue);
    expect(card.canCallAt(DateTime.utc(2026, 12, 18, 18, 59)), isTrue);
    expect(card.canCallAt(DateTime.utc(2026, 12, 18, 19)), isFalse);
    expect(AiBoardInvite.parse({...data, 'available': false})!
      .canCallAt(DateTime.utc(2026, 12, 18, 12)), isFalse);
  });
  test('active cards come first, then soonest end and upcoming start', () {
    final now = DateTime.utc(2026, 12, 18, 12);
    AiBoardInvite card(int startsIn, int endsIn, {bool available = true}) =>
        AiBoardInvite.parse({
          'slot':'ko-01','revision':1,'locale':'ko-KR','voice':'ko-KR-Chirp3-HD-Aoede',
          'title':'Topic','opener':'Question','topic':'daily',
          'startKst':'21:00','endKst':'04:00','available':available,
          'startsAtMs':now.add(Duration(minutes: startsIn)).millisecondsSinceEpoch,
          'endsAtMs':now.add(Duration(minutes: endsIn)).millisecondsSinceEpoch,
        })!;
    final later = card(120, 180, available: false);
    final near = card(5, 180, available: false);
    final endsSoon = card(-30, 5);
    final endsLater = card(-60, 40);
    final expired = card(-120, -60);
    final sorted = [later, expired, endsLater, near, endsSoon]..sort((a,b) =>
        duoBoardCompareAvailability(duoBoardAiAvailabilityRank(a,now),
            duoBoardAiAvailabilityRank(b,now)));
    expect(sorted,[endsSoon,endsLater,near,later,expired]);
    expect(near.canCallAt(now),isFalse);
    expect(expired.canCallAt(now),isFalse);
    expect(endsSoon.canCallAt(now),isTrue);
    expect(endsSoon.canCallAt(endsSoon.endsAt!),isFalse);
    expect(duoBoardCompareAvailability(duoBoardAiAvailabilityRank(endsSoon,now),(1,0)),isNegative);
    expect(duoBoardCompareAvailability((1,0),duoBoardAiAvailabilityRank(near,now)),isNegative);
  });
}
