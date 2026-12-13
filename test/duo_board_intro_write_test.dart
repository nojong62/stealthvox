import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  testWidgets('write first, then check balance without losing the draft',
      (tester) async {
    var checks = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDuoBoardComposer(
              context,
              roomId: 'test-room',
              historyPath: 'history/test-room',
              mode: 'interpreter',
              directLanguage: 'Korean',
              beforePublish: () async {
                checks++;
                return 'No free time remains.';
              },
            ),
            child: const Text('Write'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Write'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    expect(checks, 0);

    await tester.enterText(field, 'Practice everyday English');
    final submit = find.byType(ElevatedButton);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(checks, 1);
    expect(find.text('No free time remains.'), findsOneWidget);
    expect(find.text('Practice everyday English'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(submit).onPressed, isNotNull);
  });
}
