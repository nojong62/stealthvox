import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/study_practice_audio.dart';

void main() {
  test('role exchange and popup reuse a shared cached sample', () async {
    Uint8List? cache;
    final audio = Uint8List.fromList([1, 2, 3]);
    int generated = 0;
    Future<Uint8List?> load() => loadStudyPracticeReference(
          current: () => true,
          readCache: () async => cache,
          generate: () async {
            generated++;
            return audio;
          },
          writeCache: (bytes) async {
            cache = bytes;
          },
        );
    expect(await load(), audio);
    expect(await load(), audio);
    expect(generated, 1);
  });

  test('closed popup cannot play or cache a late TTS result', () async {
    bool current = true;
    bool wrote = false;
    final generated = Completer<Uint8List?>();
    final result = loadStudyPracticeReference(
      current: () => current,
      readCache: () async => null,
      generate: () => generated.future,
      writeCache: (_) async {
        wrote = true;
      },
    );
    await Future<void>.delayed(Duration.zero);
    current = false;
    generated.complete(Uint8List.fromList([1]));
    expect(await result, isNull);
    expect(wrote, isFalse);
  });

  test('failed or empty generation does not write a cache entry', () async {
    bool wrote = false;
    expect(
        await loadStudyPracticeReference(
          current: () => true,
          readCache: () async => Uint8List(0),
          generate: () async => null,
          writeCache: (_) async {
            wrote = true;
          },
        ),
        isNull);
    expect(wrote, isFalse);
  });
}
