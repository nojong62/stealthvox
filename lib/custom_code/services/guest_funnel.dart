import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';

enum GuestFunnelSource {
  profileLink('profile_link'),
  inApp('in_app'),
  tasteButton('taste_button');

  const GuestFunnelSource(this.wire);
  final String wire;
}

enum GuestFunnelEvent {
  boardOpen('board_open'),
  startPressed('start_pressed'),
  grantSuccess('grant_success'),
  grantResumed('grant_resumed'),
  grantFailure('grant_failure');

  const GuestFunnelEvent(this.wire);
  final String wire;
}

enum GuestFunnelFailure {
  deviceUsed('device_used'),
  ineligible('ineligible'),
  network('network'),
  server('server'),
  other('other');

  const GuestFunnelFailure(this.wire);
  final String wire;
}

/// Only bounded categories are serialized. Never send IDs or error text.
/// Recording is best-effort and never blocks the invitation or trial flow.
class GuestFunnel {
  GuestFunnel._();

  static Map<String, String> payload(
    GuestFunnelEvent event,
    GuestFunnelSource source, {
    GuestFunnelFailure? failure,
  }) => {
    'event': event.wire,
    'source': source.wire,
    if (event == GuestFunnelEvent.grantFailure)
      'reason': (failure ?? GuestFunnelFailure.other).wire,
  };

  static GuestFunnelFailure classify(Object error) {
    if (error is TimeoutException) return GuestFunnelFailure.network;
    if (error is FirebaseFunctionsException) {
      switch (error.code) {
        case 'deadline-exceeded':
        case 'unavailable':
          return GuestFunnelFailure.network;
        case 'failed-precondition':
        case 'permission-denied':
        case 'unauthenticated':
          return GuestFunnelFailure.ineligible;
        case 'internal':
        case 'data-loss':
        case 'resource-exhausted':
        case 'not-found':
          return GuestFunnelFailure.server;
      }
    }
    return GuestFunnelFailure.other;
  }

  static void record(
    GuestFunnelEvent event,
    GuestFunnelSource source, {
    GuestFunnelFailure? failure,
  }) {
    unawaited(_send(payload(event, source, failure: failure)));
  }

  static Future<void> _send(Map<String, String> data) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'asia-northeast3')
          .httpsCallable(
            'recordGuestFunnelEvent',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 5)),
          )
          .call<void>(data);
    } catch (_) {
      // No fallback logging or retry: this must never affect a trial.
    }
  }
}
