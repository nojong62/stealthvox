import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/guide_ui_localization.dart';
import 'package:stealth_vox/custom_code/widgets/sv_guide_disclosure.dart';

void main() {
  test('All localized guides retain every original paragraph', () {
    const languages = [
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
    ];
    const expected = {
      'lobbyBody': 5,
      'modeBody': 10,
      'circleBody': 7,
      'scenarioBody': 5,
      'studyBody': 11
    };
    for (final lang in languages) {
      final copy = GuideUiCopy.forLanguage(lang);
      for (final entry in expected.entries) {
        final rows = copy.sections(entry.key);
        expect(rows.length, entry.value, reason: '$lang ${entry.key}');
        expect(
            rows.every((row) => row.title.isNotEmpty && row.detail.isNotEmpty),
            isTrue);
        final details = rows.map((row) => row.detail).join('\n\n');
        for (final block in copy[entry.key].split('\n\n')) {
          expect(details.contains(block), isTrue,
              reason: '$lang ${entry.key}: original paragraph lost');
        }
      }
    }
  });

  testWidgets('Only the heading appears until tapped; second tap collapses',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const rows = [
      GuideSection('첫 번째 질문', '첫 번째 상세 설명입니다.'),
      GuideSection('두 번째 질문', '두 번째 상세 설명입니다.'),
    ];
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: const Scaffold(
          body: SingleChildScrollView(child: SvGuideList(rows)),
        ),
      ),
    ));
    expect(find.text(rows[0].title), findsOneWidget);
    expect(find.text(rows[0].detail), findsNothing);
    await tester.tap(find.text(rows[0].title));
    await tester.pumpAndSettle();
    expect(find.text(rows[0].detail), findsOneWidget);
    expect(find.text(rows[1].detail), findsNothing);
    await tester.tap(find.text(rows[0].detail));
    await tester.pumpAndSettle();
    expect(find.text(rows[0].detail), findsNothing);
    await tester.tap(find.text(rows[0].title));
    await tester.pumpAndSettle();
    expect(find.text(rows[0].detail), findsOneWidget);
    await tester.tap(find.text(rows[0].title));
    await tester.pumpAndSettle();
    expect(find.text(rows[0].detail), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Study guide hides decorative icons and keeps a wide, expandable row',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 24),
            constraints: BoxConstraints(maxWidth: 600),
            contentPadding: EdgeInsets.fromLTRB(14, 12, 14, 16),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: SvGuideList([
                  GuideSection('\u{1F4DD} Edit line',
                      '\u{1F4DD} Edit line\nTap the pencil to edit.'),
                ], hideLeadingIcons: true),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Edit line'), findsOneWidget);
    expect(find.text('\u{1F4DD} Edit line'), findsNothing);
    expect(tester.getSize(find.byType(SvGuideList)).width,
        greaterThanOrEqualTo(260));
    await tester.tap(find.text('Edit line'));
    await tester.pumpAndSettle();
    expect(find.text('Edit line\nTap the pencil to edit.'), findsOneWidget);
    await tester.tap(find.text('Edit line'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
