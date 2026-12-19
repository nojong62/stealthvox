import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_guest_access.dart';

void main() {
  test('device history is not proof that the allowance was exhausted', () {
    expect(
        classifyDuoGuestAccess(
            reason: 'device_used', confirmed: false, totalSeconds: 0),
        DuoGuestAccess.loginRequired);
  });
  test('a confirmed zero shared balance is exhausted', () {
    expect(classifyDuoGuestAccess(confirmed: true, totalSeconds: 0),
        DuoGuestAccess.exhausted);
  });
  test('a positive study balance does not authorize a call', () {
    expect(
        classifyDuoGuestAccess(
            confirmed: true, totalSeconds: 1800, talkSeconds: 0),
        DuoGuestAccess.exhausted);
  });
  test('remaining call time still works', () {
    expect(
        classifyDuoGuestAccess(
            confirmed: true, totalSeconds: 1, talkSeconds: 1),
        DuoGuestAccess.allowed);
  });
  test('failed or busy trials are not reported as exhausted', () {
    expect(classifyDuoGuestAccess(confirmed: false, totalSeconds: 0),
        DuoGuestAccess.unavailable);
    expect(
        classifyDuoGuestAccess(
            reason: 'trial_session_active', confirmed: false, totalSeconds: 0),
        DuoGuestAccess.unavailable);
  });
}
