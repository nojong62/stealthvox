import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  final now = DateTime(2027, 1, 2, 10);
  const topic = 'The friend who is always five minutes away';
  Future<void> showCard(
    WidgetTester tester, {
    required bool mine,
    required bool available,
    bool future = false,
    VoidCallback? request,
  }) async {
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data:
            MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
        child: child!,
      ),
      home: Scaffold(
          body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
            width: 320,
            child: DuoBoardInviteCard(
              data: {
                'topic': topic,
                'topicLanguage': 'English',
                if (future) ...{
                  'pushStartsAt': Timestamp.fromDate(DateTime(2027, 1, 3, 10)),
                  'pushUntil': Timestamp.fromDate(DateTime(2027, 1, 3, 11)),
                },
              },
              now: now,
              mine: mine,
              available: available,
              onRequest: request,
              onDelete: mine ? () {} : null,
            )),
      )),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('visitor requests a conversation using the button only',
      (tester) async {
    var calls = 0;
    await showCard(tester,
        mine: false, available: true, request: () => calls++);
    expect(find.text('Conversation language: English'), findsOneWidget);
    expect(find.text('Available now'), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    await tester.tap(find.text(topic), warnIfMissed: false);
    expect(calls, 0);
    await tester.tap(find.text('Request a call now'));
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('future invitation hides its schedule from visitors',
      (tester) async {
    await showCard(tester, mine: false, available: false, future: true);
    expect(find.text('Waiting to open'), findsOneWidget);
    expect(find.textContaining('Tomorrow'), findsNothing);
    expect(find.textContaining('UTC'), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  testWidgets('owner sees management controls instead of a request button',
      (tester) async {
    await showCard(tester, mine: true, available: false, future: true);
    expect(find.text('Request a call now'), findsNothing);
    expect(find.text('Waiting to open'), findsNothing);
    expect(find.textContaining('UTC'), findsOneWidget);
    expect(find.byIcon(Icons.toggle_on), findsOneWidget);
    expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
  });
}
