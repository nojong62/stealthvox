import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/duo_playback_level.dart';

Uint8List tone(int amplitude, {int n = 4800}) {
  final b = Uint8List(n * 2);
  final w = ByteData.sublistView(b);
  for (var i = 0; i < n; i++) {
    w.setInt16(i * 2, i.isEven ? amplitude : -amplitude, Endian.little);
  }
  return b;
}

int sample(Uint8List b, int index) =>
    ByteData.sublistView(b).getInt16(index * 2, Endian.little).abs();

void main() {
  test('stored quiet original is boosted without mutating the input', () {
    final raw = tone(1200);
    final out = levelSavedDuoVoice(raw, sampleRate: 24000);
    expect(out, hasLength(raw.length));
    expect(sample(raw, 0), 1200);
    expect(sample(out, 0), 2400);
  });
  test('silence and an already loud original are left alone', () {
    for (final raw in [tone(0), tone(18000)]) {
      expect(
          identical(levelSavedDuoVoice(raw, sampleRate: 24000), raw), isTrue);
    }
  });
  test('an original peak caps gain without clipping', () {
    final raw = tone(1200);
    ByteData.sublistView(raw).setInt16(0, 15000, Endian.little);
    final out = levelSavedDuoVoice(raw, sampleRate: 24000);
    expect(sample(out, 0), inInclusiveRange(15001, 23170));
    expect(sample(raw, 0), 15000);
  });
  test(
      'live gain ramps, stays continuous between chunks and protects strong peaks',
      () {
    final leveler = DuoLiveVoiceLeveler(sampleRate: 24000);
    final raw = tone(1000);
    final first = leveler.apply(raw);
    final next = leveler.apply(raw);
    expect(sample(first, 0), 1000);
    expect(sample(first, 4799), greaterThan(1500));
    expect(sample(next, 0), closeTo(sample(first, 4799), 1));
    expect(sample(raw, 4799), 1000);
    final loud = leveler.apply(tone(24000, n: 480));
    expect(sample(loud, 0), 24000);
    expect(sample(loud, 479), 24000);
  });
  test('PCM layout preserved and very quiet noise is not amplified from reset',
      () {
    final leveler = DuoLiveVoiceLeveler(sampleRate: 24000);
    final noise = tone(50);
    expect(leveler.apply(noise), orderedEquals(noise));
    expect(
        leveler.apply(Uint8List.fromList([2, 1, 0])), orderedEquals([2, 1, 0]));
  });
}
