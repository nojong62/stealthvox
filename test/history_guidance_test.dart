import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/system_ui_language.dart';
import 'package:stealth_vox/custom_code/services/origin_surface_localization.dart';
import 'package:stealth_vox/custom_code/services/talk_ui_localization.dart';
import 'package:stealth_vox/custom_code/widgets/history_guidance.dart';

void main() {
  final ko = TalkUiCopy.forLanguage('Korean');
  final en = TalkUiCopy.forLanguage('English');

  test('Review describes a future decision and warns before locking lines', () {
    expect(ko['reviewHint'], contains('연필'));
    expect(ko['finalizeEdits'], '내 말하기 자료로 확정하기');
    expect(ko['finalizeBody'], contains('수정할 수 없습니다'));
    expect(en['finalizeBody'], contains('can’t edit'));
    expect(en['practiceHint'], 'Practice the conversation by switching roles');
    expect(ko['practiceHint'], '역할을 바꿔 가며 대화 연습');
    for (final locale in kSupportedSystemUiLocales) {
      final language = systemUiLanguageNameForCode(locale.languageCode);
      expect(TalkUiCopy.forLanguage(language)['practiceHint'],
          OriginSurfaceCopy.forLanguage(language)['rolePractice'],
          reason: language);
    }
    for (final key in [
      'reviewTitle',
      'reviewHint',
      'finalizeEdits',
      'openConversation',
      'practiceHint'
    ]) {
      final values = {
        for (final locale in kSupportedSystemUiLocales)
          TalkUiCopy.forLanguage(
              systemUiLanguageNameForCode(locale.languageCode))[key]
      };
      expect(values, hasLength(12), reason: key);
      expect(values, isNot(contains(key)));
      expect(TalkUiCopy.forLanguage('unknown')[key], en[key]);
    }
  });

  testWidgets('Compact guidance wraps and shows only the current step',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final locale in kSupportedSystemUiLocales) {
      final copy = TalkUiCopy.forLanguage(
          systemUiLanguageNameForCode(locale.languageCode));
      for (final step in HistoryStep.values) {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            HistoryGuidance(step: step, copy: copy),
          ]),
        ))));
        expect(tester.takeException(), isNull, reason: '$locale $step');
        final review = step == HistoryStep.review;
        expect(find.text(copy['reviewHint']),
            review ? findsOneWidget : findsNothing);
        expect(find.text(copy['practiceHint']),
            review ? findsNothing : findsOneWidget);
        expect(find.text(copy['finalized']), findsNothing);
      }
    }
  });

  test('The study picker uses the role exchange description only', () {
    final source = File('lib/custom_code/widgets/chat_history_master.dart')
        .readAsStringSync();
    final card = RegExp(
            r'title: "PRACTICE",[\s\S]*?onTap: busy \? null : _openPracticeStudy,')
        .firstMatch(source);
    expect(card, isNotNull);
    expect(card!.group(0), contains("subtitle: _surfaceCopy['rolePractice'],"));
    expect(card.group(0), isNot(contains('practiceHint')));
  });

  test('Both entry points wait for confirmation before finalization', () {
    final source = File('lib/custom_code/widgets/chat_history_master.dart')
        .readAsStringSync();
    expect(source, contains('draft && hasLines && !_isFinalizing'));
    expect(
        source,
        contains(
            'historyIsUserFinalized(_cachedRoomData) && _paidStudyAllowed'));
    for (final name in [
      '_confirmFinalizeHistory',
      '_confirmFinalizeForPractice'
    ]) {
      final start = source.indexOf(' $name() async {');
      expect(start, greaterThan(0));
      final body = source.substring(start, source.indexOf('\n  }', start));
      expect(
          body,
          matches(RegExp(
              r'await _askFinalize\([\s\S]*if \(!ok\) return[^;]*;\s*await _finalizeHistory\(\);')));
    }
  });
}
