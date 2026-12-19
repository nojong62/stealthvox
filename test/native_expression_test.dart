import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/native_expression.dart';

String _wrap(Object content) => jsonEncode({
      'choices': [
        {
          'message': {
            'content': content is String ? content : jsonEncode(content)
          }
        }
      ]
    });

void main() {
  test('reads expression, meaning and usage', () {
    final e = parseNativeExpressionResponse(_wrap({
      'expression': 'call it a day',
      'meaning': '그만 끝내다',
      'usage': '일을 마무리할 때 써요.',
    }));
    expect(e, isNotNull);
    expect(e!.expression, 'call it a day');
    expect(e.meaning, '그만 끝내다');
    expect(e.usage, '일을 마무리할 때 써요.');
  });

  test(
      'prompt expects one next reply, uses only the selected line and languages',
      () {
    final messages = buildNativeExpressionMessages(
      line: ' My train is late again. ',
      targetLang: 'English',
      explainLang: 'Korean',
      avoid: ['old', 'one', 'two', 'three'],
    );
    final system = messages.first['content']!;
    expect(system, contains('reply or follow-up question in English'));
    expect(system, contains('immediately after'));
    expect(system, contains('one short sentence in Korean'));
    final data = jsonDecode(messages.last['content']!) as Map<String, dynamic>;
    expect(data, {
      'previous_line': 'My train is late again.',
      'avoid': ['one', 'two', 'three'],
    });
  });

  test('a reply without the requested explanation is rejected', () {
    expect(
        parseNativeExpressionResponse(_wrap({
          'expression': 'Is it running on its own schedule?',
          'meaning': '기차는 자기 시간표대로 다니나 봐요?',
        })),
        isNull);
  });

  test('empty expression is null', () {
    expect(parseNativeExpressionResponse(_wrap({'expression': ' '})), isNull);
  });

  test('broken body is null', () {
    expect(parseNativeExpressionResponse('not json'), isNull);
    expect(parseNativeExpressionResponse(_wrap('not json')), isNull);
  });
}
