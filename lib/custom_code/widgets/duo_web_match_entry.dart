import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '/app_state.dart';
import '../services/other_chat_language.dart';
import '../services/voice_tier.dart';

typedef DuoWebRoom = ({String id, bool isHost});

class DuoWebMatchEntry extends StatefulWidget {
  const DuoWebMatchEntry({
    super.key,
    required this.onOpenRoom,
    this.openOnArrival = false,
  });

  final Future<void> Function(DuoWebRoom room) onOpenRoom;
  final bool openOnArrival;

  @override
  State<DuoWebMatchEntry> createState() => _DuoWebMatchEntryState();
}

class _DuoWebMatchEntryState extends State<DuoWebMatchEntry> {
  late final _auth = FirebaseAuth.instance.authStateChanges();
  String? _opened;
  bool _opening = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: _auth,
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, auth) {
          final user = auth.data;
          if (user == null || user.isAnonymous) return const SizedBox.shrink();
          return _DuoWebSlot(
            key: ValueKey(user.uid),
            uid: user.uid,
            opened: _opened,
            onTap: _showMatch,
            openOnArrival: widget.openOnArrival,
          );
        },
      );

  Future<void> _showMatch(String matchId, String uid) async {
    if (_opening || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _opening = true;
    try {
      final room = await showDialog<DuoWebRoom>(
        context: context,
        builder: (_) => _DuoWebReadyDialog(matchId: matchId, uid: uid),
      );
      if (!mounted || room == null) return;
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;
      setState(() => _opened = matchId);
      await widget.onOpenRoom(room);
    } finally {
      _opening = false;
    }
  }
}

class _DuoWebSlot extends StatefulWidget {
  const _DuoWebSlot({
    super.key,
    required this.uid,
    required this.opened,
    required this.onTap,
    required this.openOnArrival,
  });

  final String uid;
  final String? opened;
  final void Function(String matchId, String uid) onTap;
  final bool openOnArrival;

  @override
  State<_DuoWebSlot> createState() => _DuoWebSlotState();
}

class _DuoWebSlotState extends State<_DuoWebSlot> {
  late final _slot = FirebaseFirestore.instance
      .collection('duo_web_slots')
      .doc(widget.uid)
      .snapshots();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _slot,
        builder: (context, snapshot) {
          final slot = snapshot.data?.data();
          final id = slot?['matchId'];
          if (!_isLive(slot) || id is! String || id == widget.opened) {
            return const SizedBox.shrink();
          }
          return _DuoWebMatchButton(
            key: ValueKey(id),
            matchId: id,
            onPressed: () => widget.onTap(id, widget.uid),
            openOnArrival: widget.openOnArrival,
          );
        },
      );
}

Stream<DocumentSnapshot<Map<String, dynamic>>> _watchMatch(String id) =>
    FirebaseFirestore.instance
        .collection('duo_web_matches')
        .doc(id)
        .snapshots();

bool _isLive(Map<String, dynamic>? data) {
  final expiry = data?['expiresAt'];
  return expiry is Timestamp && expiry.toDate().isAfter(DateTime.now());
}

bool _isKorean(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ko';

class _DuoWebMatchButton extends StatefulWidget {
  const _DuoWebMatchButton({
    super.key,
    required this.matchId,
    required this.onPressed,
    required this.openOnArrival,
  });

  final String matchId;
  final VoidCallback onPressed;
  final bool openOnArrival;

  @override
  State<_DuoWebMatchButton> createState() => _DuoWebMatchButtonState();
}

class _DuoWebMatchButtonState extends State<_DuoWebMatchButton> {
  late final _match = _watchMatch(widget.matchId);
  bool _prompted = false;

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _match,
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          if (!_isLive(data) ||
              !{'accepted', 'room'}.contains(data?['status'])) {
            return const SizedBox.shrink();
          }
          if (widget.openOnArrival && !_prompted) {
            _prompted = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) widget.onPressed();
            });
          }
          return FilledButton.tonalIcon(
            onPressed: widget.onPressed,
            icon: const Icon(Icons.handshake_outlined),
            label: Text(_isKorean(context) ? '웹 듀오콜 매칭' : 'Web Duo match'),
          );
        },
      );
}

class _DuoWebReadyDialog extends StatefulWidget {
  const _DuoWebReadyDialog({required this.matchId, required this.uid});

  final String matchId;
  final String uid;

  @override
  State<_DuoWebReadyDialog> createState() => _DuoWebReadyDialogState();
}

class _DuoWebReadyDialogState extends State<_DuoWebReadyDialog>
    with WidgetsBindingObserver {
  late final _match = _watchMatch(widget.matchId);
  Timer? _heartbeat;
  bool _readying = false;
  bool _error = false;
  bool _entering = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || _heartbeat == null) return;
    _heartbeat?.cancel();
    setState(() => _heartbeat = null);
  }

  @override
  void dispose() {
    _heartbeat?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _ready() async {
    if (_readying ||
        _entering ||
        FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    setState(() {
      _readying = true;
      _error = false;
    });
    try {
      final language = isOtherChatLanguageSelected
          ? kOtherChatLanguage
          : FFAppState().chatLang.trim();
      final result = await FirebaseFunctions.instance
          .httpsCallable('duoWebBoard')
          .call({
        'action': 'ready',
        'matchId': widget.matchId,
        'language': language.isEmpty ? 'English' : language,
        'voiceTier': lobbyVoiceTier.name,
      }).timeout(const Duration(seconds: 15));
      final response = result.data;
      if (response is Map && response['roomCreated'] == true) {
        _heartbeat?.cancel();
        _heartbeat = null;
        return;
      }
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      _heartbeat ??= Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(_ready()),
      );
    } catch (_) {
      _heartbeat?.cancel();
      _heartbeat = null;
      _error = true;
    } finally {
      if (mounted) setState(() => _readying = false);
    }
  }

  Future<void> _enter(DuoWebRoom room) async {
    if (_entering) return;
    _heartbeat?.cancel();
    setState(() {
      _heartbeat = null;
      _entering = true;
      _error = false;
    });
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('duo_sessions')
          .doc(room.id)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
      final data = snapshot.data();
      if (!_webRoomOpen(data, room)) throw StateError('Web Duo room closed');
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(room);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _entering = false;
          _error = true;
        });
      }
    }
  }

  bool _webRoomOpen(Map<String, dynamic>? data, DuoWebRoom room) {
    final expiresAt = data?['webMatchExpiresAt'];
    final seat = room.isHost ? 'hostUid' : 'partnerUid';
    return data?['isDuoEnabled'] == true &&
        data?[seat] == widget.uid &&
        expiresAt is Timestamp &&
        expiresAt.toDate().isAfter(DateTime.now()) &&
        (data?['partnerJoinedAt'] == null ||
            (room.isHost && data?['isPartnerJoined'] == true));
  }

  @override
  Widget build(BuildContext context) {
    final ko = _isKorean(context);
    return StreamBuilder(
      stream: _match,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final active = _isLive(data) && data?['status'] == 'accepted';
        final roomId = data?['roomId'];
        final room =
            _isLive(data) && data?['status'] == 'room' && roomId is String
                ? (id: roomId, isHost: data?['ownerUid'] == widget.uid)
                : null;
        final waiting = _heartbeat != null && room == null;
        final String message;
        if (snapshot.hasError) {
          message = ko ? '초대를 확인할 수 없습니다.' : 'Could not load the match.';
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          message = ko ? '초대를 확인하고 있어요.' : 'Checking the match…';
        } else if (room != null) {
          message = ko ? '두 사람 모두 준비됐어요.' : 'Both people are ready.';
        } else if (active) {
          message = waiting
              ? (ko ? '상대가 준비하기를 기다리고 있어요.' : 'Waiting for your partner.')
              : (ko
                  ? '두 사람 모두 준비하면 통화방이 열려요.'
                  : 'The call room opens when both people are ready.');
        } else {
          message = ko
              ? '취소됐거나 시간이 지난 초대입니다.'
              : 'This match was canceled or has expired.';
        }
        return AlertDialog(
          title: Text(ko ? '웹 듀오콜 매칭' : 'Web Duo match'),
          content: Text([
            if (data?['topic'] is String) data!['topic'] as String,
            message,
            if (_error)
              ko
                  ? '연결할 수 없습니다. 잠시 뒤 다시 시도해 주세요.'
                  : 'Could not connect. Please try again.',
          ].join('\n\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(ko ? '닫기' : 'Close'),
            ),
            if (room != null)
              FilledButton(
                onPressed: _entering ? null : () => _enter(room),
                child: Text(ko ? '통화방 열기' : 'Open call room'),
              )
            else if (active)
              FilledButton(
                onPressed: waiting || _readying ? null : _ready,
                child: Text(ko ? '통화 준비' : 'Ready to call'),
              ),
          ],
        );
      },
    );
  }
}
