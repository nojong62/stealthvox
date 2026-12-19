import 'dart:async';

/// Find the next spoken partner line. Requesting only this line bounds
/// speculative speech synthesis even if the learner leaves early.
int? nextPracticePartnerLine<T>(
  List<T> lines,
  int currentIndex, {
  required bool Function(T) isPartner,
  required bool Function(T) hasText,
}) {
  for (var i = currentIndex + 1; i < lines.length; i++) {
    if (isPartner(lines[i]) && hasText(lines[i])) return i;
  }
  return null;
}

/// Metadata and permissions alone do not prove the media still exists.
Future<bool> hasReadablePracticeOriginal<T>(
  Iterable<T> candidates, {
  required bool Function() isCurrent,
  required Future<bool> Function(T) verifyMedia,
  Duration timeout = const Duration(milliseconds: 2500),
}) async {
  final clock = Stopwatch()..start();
  for (final candidate in candidates) {
    final remaining = timeout - clock.elapsed;
    if (!isCurrent() || remaining <= Duration.zero) return false;
    try {
      final verified = await verifyMedia(candidate).timeout(
        remaining,
        onTimeout: () => false,
      );
      if (verified && isCurrent()) return true;
    } catch (_) {
      // Not found, inaccessible or corrupt: try the next candidate.
    }
  }
  return false;
}
