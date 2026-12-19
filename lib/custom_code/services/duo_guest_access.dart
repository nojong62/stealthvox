/// Classifies only server-confirmed results, never a cached zero.
enum DuoGuestAccess { allowed, exhausted, loginRequired, unavailable }

DuoGuestAccess classifyDuoGuestAccess({
  String? reason,
  required bool confirmed,
  required int? totalSeconds,
  int? talkSeconds,
}) {
  if (reason == 'device_used') return DuoGuestAccess.loginRequired;
  final callSeconds = talkSeconds ?? totalSeconds;
  if (reason != null || !confirmed || callSeconds == null) {
    return DuoGuestAccess.unavailable;
  }
  return callSeconds <= 0 ? DuoGuestAccess.exhausted : DuoGuestAccess.allowed;
}
