import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/widgets/sv_design.dart';
import 'package:stealth_vox/custom_code/widgets/sv_study.dart';

void main() {
  for (final size in [const Size(320, 640), const Size(360, 740)]) {
    testWidgets('P3 controls precede a long story at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final story =
          List.filled(30, 'I have been practicing my own story with a friend.')
              .join('\n');
      var mode = 0;
      var voice = 'female';
      var repeat = 1;
      var speed = 0.87;
      var starts = 0;

      await tester.pumpWidget(MaterialApp(
        theme: Sv.theme(),
        home: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: SvNav('PRACTICE · 5/5', onBack: () {}),
                ),
                Expanded(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: SingleChildScrollView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      child: StatefulBuilder(
                        builder: (context, update) => SvPracticeSetup(
                          title: 'Long story title',
                          subtitle: 'Practice a story from a conversation',
                          language: 'English',
                          target: story,
                          scale: 1,
                          modePicker: SvSegments(
                            labels: const ['Snap Echoing', 'Shadowing'],
                            selected: mode,
                            onSelected: (value) => update(() => mode = value),
                          ),
                          settings: Column(children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SvPracticeSetting<String>(
                                    label: 'Voice',
                                    value: voice,
                                    items: const {
                                      'female': 'Female',
                                      'male': 'Male',
                                    },
                                    onChanged: (value) =>
                                        update(() => voice = value),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: mode == 0
                                      ? SvPracticeSetting<int>(
                                          label: 'Repeat',
                                          value: repeat,
                                          items: const {1: '×1', 2: '×2'},
                                          onChanged: (value) =>
                                              update(() => repeat = value),
                                        )
                                      : SvPracticeSetting<double>(
                                          label: 'Speed',
                                          value: speed,
                                          items: <double, String>{
                                            0.87: '0.87x',
                                            0.97: '0.97x',
                                          },
                                          onChanged: (value) =>
                                              update(() => speed = value),
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text('Settings are saved on the first Start.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5)),
                          ]),
                          startLabel: 'Start',
                          onStart: () => starts++,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      void expectControls(Finder second) {
        final voiceControl = find.byType(SvPracticeSetting<String>);
        final start = find.byType(SvAction);
        final body = find.byType(SvPracticeTarget);
        for (final control in [voiceControl, second, start]) {
          expect(tester.getRect(control).bottom, lessThan(size.height));
          expect(tester.getRect(control).top, greaterThanOrEqualTo(0));
        }
        expect(tester.getBottomLeft(start).dy,
            lessThan(tester.getTopLeft(body).dy));
        expect(scroll.offset, 0);
        expect(tester.takeException(), isNull);
      }

      expectControls(find.byType(SvPracticeSetting<int>));
      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Male').last);
      await tester.pumpAndSettle();
      expect(voice, 'male');
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('×2').last);
      await tester.pumpAndSettle();
      expect(repeat, 2);
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(starts, 1);
      await tester.tap(find.text('Shadowing'));
      await tester.pumpAndSettle();
      expectControls(find.byType(SvPracticeSetting<double>));
      await tester.tap(find.byType(DropdownButton<double>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('0.97x').last);
      await tester.pumpAndSettle();
      expect(speed, 0.97);
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(starts, 2);
      expect(scroll.offset, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
