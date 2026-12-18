import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/practice_speech_endpoint.dart';

void main() {
  int? firstQuiet(PracticeSpeechEndpoint vad, Iterable<(int, double)> samples) {
    for (final (ms, db) in samples) {
      if (vad.add(ms, db) == PracticeEndpoint.quiet) return ms;
    }
    return null;
  }

  test('ends normal and quiet speech after a full 1.5s pause', () {
    for (final level in [-22.0, -39.0]) {
      final vad = PracticeSpeechEndpoint();
      vad.add(100, level);
      vad.add(200, level);
      expect(
          firstQuiet(vad, [for (var t = 300; t <= 2300; t += 100) (t, -60.0)]),
          1700);
    }
  });
  test('steady background above old threshold no longer holds until 30s', () {
    final vad = PracticeSpeechEndpoint();
    vad.add(100, -21);
    vad.add(200, -19);
    expect(
        firstQuiet(vad, [
          for (var t = 300; t <= 2400; t += 100)
            (t, t % 200 == 0 ? -34.0 : -35.0)
        ]),
        1700);
  });
  test('low background music with an isolated peak does not hold the turn', () {
    final vad = PracticeSpeechEndpoint();
    vad.add(100, -21);
    vad.add(200, -19);
    final floor = [-35.0, -37.0, -34.0, -36.0, -35.0];
    final samples = [
      for (var t = 300; t <= 2400; t += 100)
        (t, t == 950 + 50 ? -29.0 : floor[(t ~/ 100) % floor.length]),
    ];
    final end = firstQuiet(vad, samples);
    expect(end, inInclusiveRange(1700, 2000));
  });

  test(
      'a steady level with no evidence of a speech-to-noise drop is not silence',
      () {
    final vad = PracticeSpeechEndpoint();
    expect(firstQuiet(vad, [for (var t = 0; t <= 4000; t += 100) (t, -34.0)]),
        isNull);
  });
  test('slow polls use wall time, not 15 samples', () {
    final vad = PracticeSpeechEndpoint();
    vad.add(0, -20);
    expect(firstQuiet(vad, [for (var t = 300; t <= 2400; t += 300) (t, -60.0)]),
        1800);
  });
  test('one short click does not restart a quiet window', () {
    final vad = PracticeSpeechEndpoint();
    vad.add(0, -20);
    expect(
        firstQuiet(vad, [
          for (var t = 100; t <= 1800; t += 100) (t, t == 1100 ? -23.0 : -62.0)
        ]),
        1600);
  });
  test('short pause and resumed quiet speech do not stop early', () {
    final vad = PracticeSpeechEndpoint();
    vad.add(0, -37);
    final samples = [
      for (var t = 100; t <= 2300; t += 100) (t, t >= 1000 ? -39.0 : -60.0)
    ];
    expect(firstQuiet(vad, samples), isNull);
  });
  test('ongoing voice over a steady floor does not stop prematurely', () {
    final vad = PracticeSpeechEndpoint();
    expect(
        firstQuiet(vad, [
          for (var t = 0; t <= 5000; t += 100)
            (t, t % 400 < 200 ? -22.0 : -34.0)
        ]),
        isNull);
  });

  test('quiet speech under the old -40 level is detected above background', () {
    final vad = PracticeSpeechEndpoint();
    for (final t in [0, 100, 200, 300]) {
      expect(vad.add(t, -63), PracticeEndpoint.waiting);
    }
    vad.add(400, -50);
    expect(vad.hasSpoken, isFalse);
    vad.add(500, -46);
    expect(vad.hasSpoken, isTrue);
    vad.add(600, -48);
    expect(vad.shouldBoostForRecognition, isTrue);
    expect(firstQuiet(vad, [for (var t = 700; t <= 2400; t += 100) (t, -63.0)]),
        2100);
  });

  test('low constant noise and a single small spike do not launch STT', () {
    final vad = PracticeSpeechEndpoint();
    for (var t = 0; t < 10000; t += 100) {
      vad.add(t, t == 500 ? -47 : -58);
    }
    expect(vad.hasSpoken, isFalse);
    expect(vad.add(10000, -58), PracticeEndpoint.noSpeech);
  });

  test('ordinary strong utterance keeps original audio for STT', () {
    final vad = PracticeSpeechEndpoint()..add(0, -22);
    expect(vad.shouldBoostForRecognition, isFalse);
  });

  test('no speech, measurement gap and safety limit stay distinct', () {
    final quiet = PracticeSpeechEndpoint();
    expect(quiet.add(10000, -61), PracticeEndpoint.noSpeech);
    final vad = PracticeSpeechEndpoint();
    vad.add(0, -19);
    vad.add(100, -60);
    expect(vad.add(1800, -60), PracticeEndpoint.waiting);
    expect(vad.add(30000, -31), PracticeEndpoint.safetyLimit);
  });
}
