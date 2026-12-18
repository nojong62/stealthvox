import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/ai_duo_study_policy.dart';

void main() {
  test('member has persistent study retention without any trial', () {
    expect(aiDuoStudyRetention(callOwner: 'a', currentOwner: 'a',
        isAnonymous: false, beganAsTrial: false), AiDuoStudyRetention.account);
  });
  test('non-member has trial retention only, never account retention', () {
    expect(aiDuoStudyRetention(callOwner: 'a', currentOwner: 'a',
        isAnonymous: true, beganAsTrial: true), AiDuoStudyRetention.trial);
    expect(aiDuoStudyRetention(callOwner: 'a', currentOwner: 'a',
        isAnonymous: true, beganAsTrial: false), isNull);
  });
  test('same account after signup keeps its own material as a member', () {
    expect(aiDuoStudyRetention(callOwner: 'a', currentOwner: 'a',
        isAnonymous: false, beganAsTrial: true), AiDuoStudyRetention.account);
  });
  test('no saving across account changes or logout', () {
    for (final current in ['b', null]) {
      expect(aiDuoStudyRetention(callOwner: 'a', currentOwner: current,
          isAnonymous: false, beganAsTrial: true), isNull);
    }
  });
}
