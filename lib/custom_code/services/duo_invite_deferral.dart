class DeferredDuoInvite {
  const DeferredDuoInvite({
    required this.inviterId,
    required this.roomId,
  });

  final String inviterId;
  final String roomId;

  Map<String, dynamic> get params => {
        'deep_link_value': 'duo_chat',
        'deep_link_sub1': inviterId,
        'deep_link_sub2': roomId,
      };
}

/// Holds the newest distinct invite while a Duo screen owns the call.
/// Waiting until the last owner releases avoids reopening during old cleanup.
class DuoInviteDeferral {
  final _owners = <Object, String?>{};
  DeferredDuoInvite? _waiting;

  bool get hasWaiting => _waiting != null;

  Object retain({String? roomId}) {
    final token = Object();
    _owners[token] = roomId;
    return token;
  }

  bool deferIfBusy(DeferredDuoInvite invite) {
    if (_owners.isEmpty) return false;
    if (!_owners.containsValue(invite.roomId)) _waiting = invite;
    return true;
  }

  DeferredDuoInvite? release(Object token) {
    if (!_owners.containsKey(token)) return null;
    _owners.remove(token);
    if (_owners.isNotEmpty) return null;
    final next = _waiting;
    _waiting = null;
    return next;
  }
}
