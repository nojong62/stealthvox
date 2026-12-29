import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/private_duo_invite_open_guard.dart';

void main() {
  test('one reservation cannot open twice while waiting for readiness', () {
    final guard = PrivateDuoInviteOpenGuard();
    expect(guard.begin('room'), isNotNull);
    expect(guard.isOpening('room'), isTrue);
    expect(guard.begin('room'), isNull);
    guard.release('room');
    expect(guard.isOpening('room'), isFalse);
    expect(guard.begin('room'), isNotNull);
  });
  test('stale timeout cannot unlock a new reservation attempt', () {
    final guard = PrivateDuoInviteOpenGuard();
    final old = guard.begin('room')!;
    guard.release('room');
    final next = guard.begin('room')!;
    guard.releaseAttempt('room', old);
    expect(guard.isOpening('room'), isTrue);
    expect(guard.begin('room'), isNull);
    guard.releaseAttempt('room', next);
    expect(guard.isOpening('room'), isFalse);
    expect(guard.begin('other'), isNotNull);
  });
}