import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_exit_history.dart';
import 'package:stealth_vox/custom_code/services/duo_invite_deferral.dart';

DeferredDuoInvite invite(String room) =>
    DeferredDuoInvite(inviterId: 'inviter-$room', roomId: room);

void main() {
  group('call exit history', () {
    test('successful history bookkeeping runs once', () async {
      var count = 0;
      final errors = <Object>[];
      final ok = await finalizeDuoHistoryBestEffort(
        write: () async => count++,
        onFailure: errors.add,
      );
      expect(ok, isTrue);
      expect(count, 1);
      expect(errors, isEmpty);
    });

    test('write failure does not throw or prevent exit', () async {
      final error = StateError('offline');
      final errors = <Object>[];
      final ok = await finalizeDuoHistoryBestEffort(
        write: () async => throw error,
        onFailure: errors.add,
      );
      expect(ok, isFalse);
      expect(errors, [error]);
    });

    test('stalled write cannot strand the call screen', () async {
      final pending = Completer<void>();
      final errors = <Object>[];
      final ok = await finalizeDuoHistoryBestEffort(
        write: () => pending.future,
        onFailure: errors.add,
        timeout: Duration.zero,
      );
      expect(ok, isFalse);
      expect(errors.single, isA<TimeoutException>());
      pending.complete();
    });
  });

  group('invite arriving during an old call', () {
    test('without an owner the invite continues normally', () {
      final deferral = DuoInviteDeferral();
      expect(deferral.deferIfBusy(invite('B')), isFalse);
      expect(deferral.hasWaiting, isFalse);
    });

    test('host exit delivers the next invitation only once', () {
      final deferral = DuoInviteDeferral();
      final a = deferral.retain();
      expect(deferral.deferIfBusy(invite('B')), isTrue);
      expect(deferral.hasWaiting, isTrue);
      expect(deferral.release(a)?.params, invite('B').params);
      expect(deferral.release(a), isNull);
      expect(deferral.hasWaiting, isFalse);
    });

    test('a duplicate of the old guest room never replaces the new one', () {
      final deferral = DuoInviteDeferral();
      final a = deferral.retain(roomId: 'A');
      expect(deferral.deferIfBusy(invite('B')), isTrue);
      expect(deferral.deferIfBusy(invite('A')), isTrue);
      expect(deferral.release(a)?.roomId, 'B');
    });

    test('a later distinct invite wins while the call closes', () {
      final deferral = DuoInviteDeferral();
      final a = deferral.retain(roomId: 'A');
      deferral.deferIfBusy(invite('B'));
      deferral.deferIfBusy(invite('C'));
      expect(deferral.release(a)?.roomId, 'C');
    });

    test('disposing an unrelated or older widget does not release early', () {
      final deferral = DuoInviteDeferral();
      final first = deferral.retain(roomId: 'A');
      final second = deferral.retain(roomId: 'A');
      deferral.deferIfBusy(invite('B'));
      expect(deferral.release(Object()), isNull);
      expect(deferral.release(first), isNull);
      expect(deferral.hasWaiting, isTrue);
      expect(deferral.release(second)?.roomId, 'B');
      expect(deferral.hasWaiting, isFalse);
    });
  });
}
