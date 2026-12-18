
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/ai_duo_barge_in.dart';

Uint8List frame(int amp) {
  final d = ByteData(3840);
  for (var i = 0; i < 1920; i++) {
    d.setInt16(i * 2, i.isEven ? -amp : amp, Endian.little);
  }
  return d.buffer.asUint8List();
}

void main() {
  test('speaker bleed alone never activates the mic handoff', () {
    final d = AiDuoBargeIn()..start()..noteFarEnd(frame(5800));
    for (var i = 0; i < 20; i++) {
      expect(d.observeMic(frame(250)), isNull);
    }
  });

  test('sustained human speech over calibrated echo interrupts and preserves onset', () {
    final d = AiDuoBargeIn()..start()..noteFarEnd(frame(5800));
    for (var i = 0; i < 4; i++) {
      expect(d.observeMic(frame(250)), isNull);
    }
    expect(d.observeMic(frame(2100)), isNull);
    expect(d.observeMic(frame(2100)), isNull);
    final start = d.observeMic(frame(2100));
    expect(start, isNotNull);
    expect(start!.length, 3 * 3840);
  });

  test('a single transient and a following quiet frame do not trigger', () {
    final d = AiDuoBargeIn()..start()..noteFarEnd(frame(5800));
    for (var i = 0; i < 4; i++) {
      d.observeMic(frame(250));
    }
    expect(d.observeMic(frame(5000)), isNull);
    expect(d.observeMic(frame(25)), isNull);
    expect(d.observeMic(frame(2000)), isNull);
  });
}
