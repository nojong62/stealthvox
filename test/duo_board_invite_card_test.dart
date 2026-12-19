import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  test('an overnight reservation includes the date of both endpoints', () {
    final slot = DateTimeRange(
      start: DateTime(2027, 1, 2, 23, 5),
      end: DateTime(2027, 1, 3, 0, 20),
    );
    expect(duoBoardPushSlotText(slot), startsWith('1/2 23:05~1/3 00:20'));
  });

  final now = DateTime(2027, 1, 2, 10);
  const topic = 'The friend who is always five minutes away';
  Future<void> showCard(
    WidgetTester tester, {
    required bool mine,
    required bool available,
    bool future = false,
    DateTime? clock,
    VoidCallback? request,
    VoidCallback? delete,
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
              now: clock ?? now,
              mine: mine,
              available: available,
              onRequest: request,
              onDelete: mine ? delete ?? () {} : null,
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

  testWidgets('owner can delete from the right of the availability row',
      (tester) async {
    var deletes = 0;
    await showCard(
      tester,
      mine: true,
      available: true,
      delete: () => deletes++,
    );
    final status = tester.getCenter(find.text('Available now'));
    final delete = find.byIcon(Icons.delete_outline_rounded);
    final icon = tester.getCenter(delete);
    expect(icon.dx, greaterThan(status.dx));
    expect(icon.dy, closeTo(status.dy, 1));
    await tester.tap(delete);
    expect(deletes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reservation is callable from its start until its end',
      (tester) async {
    for (final (clock, enabled) in [
      (DateTime(2027, 1, 3, 9, 59), false),
      (DateTime(2027, 1, 3, 10), true),
      (DateTime(2027, 1, 3, 11), false),
    ]) {
      await showCard(tester, mine: false, available: true, future: true,
          clock: clock, request: () {});
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed != null,
          enabled);
    }
  });

  testWidgets('future invitation hides its schedule from visitors',
      (tester) async {
    await showCard(tester, mine: false, available: true, future: true);
    expect(find.text('Waiting to open'), findsOneWidget);
    expect(find.byIcon(Icons.toggle_on), findsNothing);
    expect(find.byIcon(Icons.toggle_off), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(find.textContaining('Tomorrow'), findsNothing);
    expect(find.textContaining('UTC'), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  testWidgets('owner only sees delete, even if a future reservation has stale availability',
      (tester) async {
    await showCard(tester, mine: true, available: true, future: true);
    expect(find.text('Request a call now'), findsNothing);
    expect(find.textContaining('Waiting to open'), findsOneWidget);
    expect(find.byKey(const ValueKey('duo-board-available-light')), findsNothing);
    expect(find.textContaining('1/3 10:00~11:00'), findsOneWidget);
    expect(find.byIcon(Icons.toggle_on), findsNothing);
    expect(find.byIcon(Icons.toggle_off), findsNothing);
    expect(find.byIcon(Icons.event_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
  });
}
