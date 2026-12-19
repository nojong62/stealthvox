/// In-memory, one-shot marker for a claimed human board invite.
/// The room ID is local routing state; only the selected language may be recorded.
final class DuoBoardHumanPreference {
  static ({String id, String language})? _pending;
  static String? _lastClaimedRoom;

  static void arm({required String roomId, required String language}) {
    if (roomId.isEmpty || roomId == _lastClaimedRoom) return;
    _pending = (id: roomId, language: language);
  }

  static DuoBoardHumanPreference? claim(String roomId) {
    final pending = _pending;
    if (pending == null || pending.id != roomId) return null;
    _pending = null;
    _lastClaimedRoom = roomId;
    return DuoBoardHumanPreference._(pending.language);
  }

  DuoBoardHumanPreference._(this.language);

  final String language;
  bool _hasSpeech = false;
  bool _hasRemoteSpeech = false;
  bool _complete = false;

  bool markAcceptedLocalSpeech() {
    if (_hasSpeech) return false;
    _hasSpeech = true;
    return true;
  }

  void markSavedRemoteSpeech() => _hasRemoteSpeech = true;

  bool markNormalCompletion(String reason) {
    const normal = {'user_exit', 'system_back', 'host_ended', 'guest_left'};
    if (_complete || !_hasSpeech || !_hasRemoteSpeech || !normal.contains(reason)) {
      return false;
    }
    _complete = true;
    return true;
  }
}
