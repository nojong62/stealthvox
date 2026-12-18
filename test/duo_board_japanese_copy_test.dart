import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_invite_localization.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  testWidgets('Japanese board copy follows the device locale and preserves call actions',
      (tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('ja', 'JP');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final copy = DuoInviteCopy.forLocaleCode(
      tester.view.platformDispatcher.locale.languageCode,
    );
    expect(copy['boardTitle'], 'Duo 招待掲示板');
    expect(copy.boardGuide, '話したい話題を選んでください。');
    expect(copy.boardWriteInvitation, '招待を投稿');
    expect(copy.boardLanguageName('Korean'), '韓国語');

    var calls = 0;
    Future<void> show(bool available) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DuoBoardInviteCard(
            data: const {'topic': '旅行の話', 'topicLanguage': 'Japanese'},
            now: DateTime(2026, 12, 15),
            mine: false,
            available: available,
            onRequest: () => calls++,
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }
    await show(true);
    expect(find.text('会話言語：日本語'), findsOneWidget);
    expect(find.text('Powered by Google Translate'), findsNothing);
    final request = find.text('今すぐ通話をリクエスト');
    expect(request, findsOneWidget);
    await tester.tap(request);
    expect(calls, 1);
    await show(false);
    expect(find.text('リクエストできません'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  test('Korean and English keep board copy while other locales use their copy',
      () {
    final ko = DuoInviteCopy.forLanguage('Korean');
    final en = DuoInviteCopy.forLanguage('English');
    final fr = DuoInviteCopy.forLanguage('French');
    expect(ko.boardWriteInvitation, '초대글 쓰기');
    expect(en.boardWriteInvitation, 'Write an invitation');
    expect(fr.boardGuide, fr['boardSubtitle']);
    expect(fr.boardWriteInvitation, fr['postToBoard']);
  });
}
