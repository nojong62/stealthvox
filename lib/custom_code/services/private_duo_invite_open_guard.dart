// Coalesces foreground FCM and Firestore room-open requests. An old timeout
// must never release a newer attempt for the same private invitation.
class PrivateDuoInviteOpenGuard {
  final Map<String, Object> _attempts = <String, Object>{};
  bool isOpening(String roomId) => _attempts.containsKey(roomId);

  Object? begin(String roomId) {
    if (isOpening(roomId)) return null;
    final attempt = Object();
    _attempts[roomId] = attempt;
    return attempt;
  }

  void release(String roomId) => _attempts.remove(roomId);

  void releaseAttempt(String roomId, Object attempt) {
    if (identical(_attempts[roomId], attempt)) release(roomId);
  }
}
