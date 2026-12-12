import 'dart:async';

/// End-of-call history bookkeeping must not hold the call screen open.
/// A timed out Firestore write is not cancelled and may still sync later.
Future<bool> finalizeDuoHistoryBestEffort({
  required Future<void> Function() write,
  required void Function(Object error) onFailure,
  Duration timeout = const Duration(seconds: 4),
}) async {
  try {
    await write().timeout(timeout);
    return true;
  } catch (error) {
    onFailure(error);
    return false;
  }
}
