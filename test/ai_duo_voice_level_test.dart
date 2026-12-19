
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../lib/custom_code/services/ai_duo_voice_level.dart';

Uint8List pcm(int durationMs, void Function(ByteData) fill) {
  final data = ByteData(durationMs * 48);
  fill(data);
  return data.buffer.asUint8List();
}

void main() {
  test('a sustained pre-roll voice stays strong despite a long tail of silence', () {
    final input = pcm(2400, (data) {
      for (var i = 0; i < 240 * 24; i++) {
        data.setInt16(i * 2, i.isEven ? -500 : 500, Endian.little);
      }
    });
    expect(aiDuoStrongestSpeechDbfs(input, 24000), greaterThan(-42));
  });

  test('quiet noise and a single transient do not pass the voice level gate', () {
    final input = pcm(2000, (data) {
      for (var i = 0; i < 2000 * 24; i++) {
        data.setInt16(i * 2, i.isEven ? -10 : 10, Endian.little);
      }
      data.setInt16(24 * 300 * 2, 600, Endian.little);
    });
    expect(aiDuoStrongestSpeechDbfs(input, 24000), lessThan(-42));
    expect(aiDuoStrongestSpeechDbfs(Uint8List(20), 24000), isNull);
  });
}
