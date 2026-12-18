import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../lib/custom_code/services/practice_turn_preparation.dart';

void main() {
  test('prefetch chooses just the next nonempty partner line', () {
    final rows = ['user', 'blank', 'user', 'partner', 'partner'];
    expect(
        nextPracticePartnerLine(rows, 0,
            isPartner: (s) => s != 'user', hasText: (s) => s != 'blank'),
        3);
    expect(
        nextPracticePartnerLine(rows, 4,
            isPartner: (s) => s == 'partner', hasText: (_) => true),
        isNull);
  });
  test('missing media followed by playable media allows the popup', () async {
    final attempted = <int>[];
    expect(
        await hasReadablePracticeOriginal([1, 2, 3],
            isCurrent: () => true,
            verifyMedia: (i) async {
              attempted.add(i);
              if (i == 1) throw StateError('missing');
              return i == 2;
            }),
        isTrue);
    expect(attempted, [1, 2]);
  });
  test('no playable clip means direct AI with no popup', () async {
    expect(
        await hasReadablePracticeOriginal([1, 2],
            isCurrent: () => true, verifyMedia: (_) async => false),
        isFalse);
    expect(
        await hasReadablePracticeOriginal(<int>[],
            isCurrent: () => true,
            verifyMedia: (_) async => throw StateError('must not call')),
        isFalse);
  });
  test('revocation or navigation during a read suppresses the popup', () async {
    var current = true;
    expect(
        await hasReadablePracticeOriginal([1],
            isCurrent: () => current,
            verifyMedia: (_) async {
              current = false;
              return true;
            }),
        isFalse);
  });
  test('slow media is bounded and never yields a positive after timeout',
      () async {
    final pending = Completer<bool>();
    expect(
        await hasReadablePracticeOriginal([1],
            isCurrent: () => true,
            verifyMedia: (_) => pending.future,
            timeout: const Duration(milliseconds: 10)),
        isFalse);
    pending.complete(true);
  });
}
