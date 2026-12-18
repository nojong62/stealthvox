import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/guest_funnel.dart';
import 'package:stealth_vox/custom_code/services/duo_board_service.dart';

void main() {
  test('board and start payloads contain only fixed event and source', () {
    expect(
      GuestFunnel.payload(
        GuestFunnelEvent.boardOpen,
        GuestFunnelSource.profileLink,
      ),
      {'event': 'board_open', 'source': 'profile_link'},
    );
    expect(
      GuestFunnel.payload(
        GuestFunnelEvent.startPressed,
        GuestFunnelSource.tasteButton,
      ),
      {'event': 'start_pressed', 'source': 'taste_button'},
    );
  });

  test(
    'grant and resume stay distinct; unrelated reason is not serialized',
    () {
      expect(
        GuestFunnel.payload(
          GuestFunnelEvent.grantSuccess,
          GuestFunnelSource.inApp,
          failure: GuestFunnelFailure.server,
        ),
        {'event': 'grant_success', 'source': 'in_app'},
      );
      expect(
        GuestFunnel.payload(
          GuestFunnelEvent.grantResumed,
          GuestFunnelSource.profileLink,
        ),
        {'event': 'grant_resumed', 'source': 'profile_link'},
      );
    },
  );

  test('failure records only a category, never server message', () {
    final failure = GuestFunnel.classify(
      FirebaseFunctionsException(
        code: 'internal',
        message: 'private backend details',
      ),
    );
    expect(
      GuestFunnel.payload(
        GuestFunnelEvent.grantFailure,
        GuestFunnelSource.profileLink,
        failure: failure,
      ),
      {'event': 'grant_failure', 'source': 'profile_link', 'reason': 'server'},
    );
    expect(
      GuestFunnel.classify(TimeoutException('private')),
      GuestFunnelFailure.network,
    );
    expect(
      GuestFunnel.classify(StateError('private')),
      GuestFunnelFailure.other,
    );
  });

  test(
    'host source survives the handoff once and cannot leak to next entry',
    () {
      DuoGuestHostLaunch.request(funnelSource: GuestFunnelSource.profileLink);
      expect(DuoGuestHostLaunch.consumeWithSource(), (
        DuoBoardWriteOrigin.intro,
        GuestFunnelSource.profileLink,
      ));
      expect(DuoGuestHostLaunch.consumeWithSource(), isNull);
      DuoGuestHostLaunch.request(origin: DuoBoardWriteOrigin.lobby);
      expect(DuoGuestHostLaunch.consumeWithSource(), (
        DuoBoardWriteOrigin.lobby,
        GuestFunnelSource.inApp,
      ));
    },
  );
}
