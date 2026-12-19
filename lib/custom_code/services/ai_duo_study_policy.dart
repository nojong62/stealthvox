enum AiDuoStudyRetention { account, trial }

/// Only the account that made the call may save it. If a trial user links
/// the same account, the study material belongs to that member permanently.
AiDuoStudyRetention? aiDuoStudyRetention({
  required String? callOwner,
  required String? currentOwner,
  required bool isAnonymous,
  required bool beganAsTrial,
}) {
  if (callOwner == null || callOwner.isEmpty || callOwner != currentOwner) {
    return null;
  }
  if (!isAnonymous) return AiDuoStudyRetention.account;
  return beganAsTrial ? AiDuoStudyRetention.trial : null;
}
