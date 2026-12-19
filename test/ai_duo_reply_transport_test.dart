import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/ai_duo_reply_transport.dart';

void main() {
  Stream<List<int>> bytes(String s) => Stream.value(utf8.encode(s));
  test('Circle-style SSE joins only reply text fragments', () async {
    final reply = await readAiDuoReplyStream(bytes(
      'data: {"choices":[],"usage":{}}\n'
      'data: {"choices":[{"delta":{"content":"Got "}}]}\n'
      'data: invalid\n'
      'data: {"choices":[{"delta":{"content":"it."},"finish_reason":"stop"}]}\n'
      'data: [DONE]\n',
    ), isCurrent: () => true, budget: const Duration(seconds: 1));
    expect(reply, 'Got it.');
  });
  test('a newer caller turn prevents playing an old reply', () async {
    expect(await readAiDuoReplyStream(bytes('data: [DONE]'),
      isCurrent: () => false, budget: const Duration(seconds: 1)), isNull);
  });
  test('silent reply stream is time bounded', () async {
    final controller = StreamController<List<int>>();
    await expectLater(readAiDuoReplyStream(controller.stream,
        isCurrent: () => true, budget: const Duration(milliseconds: 12)),
        throwsA(isA<TimeoutException>()));
    await controller.close();
  });
}
