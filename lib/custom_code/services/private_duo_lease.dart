import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only pre-upgrade rooms need a fallback for the missing target.
class InvitedHostSettings {
  final String chat, native, target;
  final String? tier;
  const InvitedHostSettings(this.chat, this.native, this.target, this.tier);

  factory InvitedHostSettings.fromRoom(Map<String, dynamic> room,
      {required String currentNative, required String currentTarget}) {
    String value(String key, String fallback) {
      final v = room[key];
      return v is String && v.isNotEmpty ? v : fallback;
    }

    final chat = value('hostLang', currentNative);
    return InvitedHostSettings(
        chat,
        value('hostNativeLang', chat == 'Other' ? currentNative : chat),
        value('hostTargetLang',
            currentTarget.isEmpty ? 'English' : currentTarget),
        room['voice_tier'] as String?);
  }
}

class PrivateDuoLease {
  static String key(String uid) => 'privateDuo.v2.$uid';

  static Future<void> save(String uid, String room, DateTime expiry) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        key(uid), [room, expiry.millisecondsSinceEpoch.toString()]);
  }

  static Future<void> forget(String uid, String room) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getStringList(key(uid))?.firstOrNull == room)
      await prefs.remove(key(uid));
  }

  static Future<String?> load(String uid, DateTime now) async {
    final pair =
        (await SharedPreferences.getInstance()).getStringList(key(uid));
    if (pair == null ||
        pair.length != 2 ||
        (int.tryParse(pair.last) ?? 0) <= now.millisecondsSinceEpoch)
      return null;
    return pair.first;
  }

  static bool live(Map<String, dynamic>? data, String uid, DateTime now) {
    final expiry = data?['privateInviteExpiresAt'];
    return data != null &&
        uid.isNotEmpty &&
        data['hostUid'] == uid &&
        data['isDuoEnabled'] == true &&
        data['ended_at'] == null &&
        data['isPartnerJoined'] != true &&
        expiry is Timestamp &&
        expiry.toDate().isAfter(now);
  }

  static String? reservation(Map<String, dynamic>? data) {
    final uid = data?['privatePendingGuestUid'];
    final until = data?['privatePendingGuestUntil'];
    if (uid is! String || until is! Timestamp) return null;
    return data?['privateReservationId'] as String? ??
        '$uid-${until.millisecondsSinceEpoch}';
  }

  // Match both the caller and this specific attempt, even after navigation.
  static String? requestKey(Map<String, dynamic>? data) {
    final id = reservation(data);
    return id == null ? null : '${data?['privatePendingGuestUid']}:$id';
  }

  static bool owns(Map<String, dynamic> data, String uid, String id) =>
      data['privatePendingGuestUid'] == uid &&
      reservation(data) == id &&
      (data['isPartnerJoined'] != true || data['partnerUid'] == uid);
}

/// Own the subscription even if a disconnected client sees no more events.
class DuoWait<T> {
  StreamSubscription<T>? _sub;
  final _done = Completer<T>();
  Future<T> first(
      Stream<T> stream, bool Function(T) accept, Duration limit) async {
    try {
      _sub = stream.where(accept).listen((value) {
        if (!_done.isCompleted) _done.complete(value);
      }, onError: (Object e) {
        if (!_done.isCompleted) _done.completeError(e);
      }, onDone: cancel);
      return await _done.future.timeout(limit);
    } finally {
      await _sub?.cancel();
    }
  }

  void cancel() {
    if (!_done.isCompleted) _done.completeError(StateError('Room wait ended'));
    unawaited(_sub?.cancel());
  }
}
