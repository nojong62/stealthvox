import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/practice_volume.dart';
import 'package:stealth_vox/custom_code/services/pcm_audio_utils.dart';

Uint8List voice(double value, {bool spike = false}) {
  final pcm = Uint8List(48000);
  final view = ByteData.sublistView(pcm);
  for (var i = 4800; i < 9600; i++) {
    view.setInt16(
        i * 2, (value * 32768).round() * (i.isEven ? 1 : -1), Endian.little);
  }
  if (spike) view.setInt16(12000, 32767, Endian.little);
  return pcm16ToWav(pcm, sampleRate: 24000);
}

PracticeLevel level(Uint8List wav) => practiceLevel(wavToPcm16(wav)!, 24000);
void main() {
  test('active frames ignore pauses, quiet gain limited to 12 dB', () async {
    final source = voice(.02);
    final original = Uint8List.fromList(source);
    final copy = await preparePracticeCopy(voice(.2), source);
    expect(level(copy.bytes).rms, closeTo(.07962, .0002));
    expect(copy.bytes.length, source.length);
    expect(source, orderedEquals(original));
  });
  test('loud take attenuates and sharp peak does not clip', () {
    expect(level(matchedTake(voice(.45), .10).bytes).rms, closeTo(.10, .0001));
    final spike = matchedTake(voice(.04, spike: true), .3);
    expect(level(spike.bytes).peak, lessThanOrEqualTo(.9401));
    expect(spike.note, isNotEmpty);
  });
  test('silent or very low signals retain original bytes', () {
    for (final n in [0.0, .004]) {
      final source = voice(n);
      final result = matchedTake(source, .2);
      expect(result.bytes, same(source));
      expect(result.note, isNotEmpty);
    }
  });
}
