import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/conversation_history.dart';
import 'package:stealth_vox/custom_code/services/lang_icon_painter.dart';

// 서클톡·시나리오톡이 함께 쓰는 공용 클래스(예전에는 두 방 파일에 복사돼 있었다).
void main() {
  group('ConversationHistory', () {
    test('keeps turns in order and reports plain text', () {
      final h = ConversationHistory(maxTokens: 2000);
      h.add('user', 'hello');
      h.add('assistant', 'hi there');
      expect(h.length, 2);
      expect(h.toMessages().first['role'], 'user');
      expect(h.toPlainText(), '[USER]: hello\n[ASSISTANT]: hi there');
      h.clear();
      expect(h.length, 0);
    });

    test('drops the oldest turns when over the token budget but keeps two', () {
      final h = ConversationHistory(maxTokens: 40);
      for (var i = 0; i < 20; i++) {
        h.add(i.isEven ? 'user' : 'assistant', 'turn $i ' + 'x' * 30);
      }
      expect(h.length, lessThan(20));
      expect(h.length, greaterThanOrEqualTo(2));
      // 가장 최근 턴은 남는다.
      expect(h.toMessages().last['content'], startsWith('turn 19'));
    });

    test('Korean text counts as more tokens than English of the same length', () {
      final ko = ConversationHistory(maxTokens: 100);
      final en = ConversationHistory(maxTokens: 100);
      for (var i = 0; i < 6; i++) {
        ko.add('user', '가' * 30);
        en.add('user', 'a' * 30);
      }
      expect(ko.length, lessThan(en.length));
    });

    test('an empty turn does not divide by zero', () {
      final h = ConversationHistory();
      h.add('user', '');
      expect(h.length, 1);
    });
  });

  group('LangIconPainter', () {
    for (final active in [true, false]) {
      test('paints without error (active=$active)', () {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        const size = ui.Size(40, 40);
        LangIconPainter(active: active).paint(canvas, size);
        expect(recorder.endRecording(), isNotNull);
      });
    }

    test('repaints only when active changes', () {
      expect(const LangIconPainter(active: true)
          .shouldRepaint(const LangIconPainter(active: false)), isTrue);
      expect(const LangIconPainter(active: true)
          .shouldRepaint(const LangIconPainter(active: true)), isFalse);
    });
  });
}
