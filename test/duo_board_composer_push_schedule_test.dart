import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/duo_board_sheet.dart';

void main() {
  testWidgets('the invitation composer offers scheduling in the push menu',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('stealthvox/device_time_zone');
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getTimeZoneId');
      return 'Asia/Seoul';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDuoBoardComposer(
              context,
              roomId: 'room',
              historyPath: 'history/example',
              mode: 'interpreter',
              directLanguage: 'en',
            ),
            child: const Text('Open invitation composer'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open invitation composer'));
    await tester.pumpAndSettle();
    final dropdown = find.byType(DropdownButton<int>);
    expect(dropdown, findsOneWidget);
    final previous = tester.widget<DropdownButton<int>>(dropdown).value;

    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schedule date and time').last);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.text('Your time zone: Korea Standard Time'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(tester.widget<DropdownButton<int>>(dropdown).value, previous);

    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schedule date and time').last);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(DatePickerDialog));
    final l10n = MaterialLocalizations.of(context);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await tester.tap(find.byTooltip(l10n.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      l10n.formatCompactDate(tomorrow),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining(
            'Your time zone: Korea Standard Time\nStart accepting requests'),
        findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining(
            'Your time zone: Korea Standard Time\nStop accepting requests'),
        findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsNothing);
    expect(tester.widget<DropdownButton<int>>(dropdown).value, isNot(previous));
    expect(find.textContaining('${tomorrow.month}/${tomorrow.day} '), findsOneWidget);
    expect(find.textContaining(RegExp(r'UTC[+-]\d{2}:\d{2}')), findsOneWidget);
  });

  testWidgets('switching back from a reservation picks regular push hours',
      (tester) async {
    final start = DateTime(2027, 1, 5, 14);
    final range =
        DateTimeRange(start: start, end: start.add(const Duration(hours: 2)));
    int? choice;
    int schedules = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DuoBoardPushHoursPicker(
          value: 2,
          schedule: range,
          onChanged: (hours) => choice = hours,
          onSchedule: () => schedules++,
        ),
      ),
    ));
    final dropdown = find.byType(DropdownButton<int>);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    final items = tester.widget<DropdownButton<int>>(dropdown.first).items!;
    final fourHours =
        (items.firstWhere((item) => item.value == 4).child as Text).data!;
    await tester.tap(find.text(fourHours).last);
    await tester.pumpAndSettle();
    expect(choice, 4);
    expect(schedules, 0);
  });
}
