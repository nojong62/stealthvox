/// A fast entry point must never turn a missing or stale balance into a call.
Future<int?> loadAiDuoMemberBalance({
  required String ownerUid,
  required Future<Object?> Function() fetchFromServer,
  required String? Function() currentUid,
  Duration timeout = const Duration(seconds: 5),
}) async {
  try {
    final value = await fetchFromServer().timeout(timeout);
    if (ownerUid.isEmpty || currentUid() != ownerUid || value is! num ||
        !value.isFinite || value < 0) return null;
    return value.toInt();
  } catch (_) {
    return null;
  }
}
