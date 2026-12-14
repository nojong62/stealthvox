import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/practice_partner_voice_dialog.dart';

Future<void> showPractice(
  WidgetTester tester, {
  required bool available,
  required List<bool?> choices,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            choices.add(await choosePracticePartnerVoice(
              context,
              available: available,
            ));
          },
          child: const Text('Person'),
        ),
      ),
    ),
  ));
}

Future<void> tapPerson(WidgetTester tester) async {
  await tester.tap(find.text('Person'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('without a playable original, starts in AI without a dialog',
      (tester) async {
    final choices = <bool?>[];
    await showPractice(tester, available: false, choices: choices);
    await tapPerson(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(choices, [false]);
  });

  testWidgets('the same person button asks on each start, in either order',
      (tester) async {
    final choices = <bool?>[];
    await showPractice(tester, available: true, choices: choices);
    await tapPerson(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(choices, isEmpty);
    await tester.tap(find.text('Original voice'));
    await tester.pumpAndSettle();
    expect(choices, [true]);
    await tapPerson(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('AI voice'));
    await tester.pumpAndSettle();
    expect(choices, [true, false]);
    await tapPerson(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('dismissal cancels that start and the person can ask again',
      (tester) async {
    final choices = <bool?>[];
    await showPractice(tester, available: true, choices: choices);
    await tapPerson(tester);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(choices, [null]);
    await tapPerson(tester);
    expect(find.text('Original voice'), findsOneWidget);
  });
}
