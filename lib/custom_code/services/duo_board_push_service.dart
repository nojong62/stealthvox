import 'private_duo_lease.dart';
import 'system_ui_language.dart';
import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '/app_state.dart';
import '/custom_code/actions/billing_ticker.dart';
import 'duo_board_host_presence.dart';
import 'duo_board_service.dart';
import 'duo_invite_localization.dart';
import 'private_duo_invite_open_guard.dart';

typedef DuoBoardRequestOpened = Future<void> Function(DuoBoardHostMatch match);

class DuoBoardPushService {
  DuoBoardPushService._();

  static StreamSubscription<RemoteMessage>? _openedSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<String>? _tokenSubscription;
  static StreamSubscription<User?>? _authSubscription;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _requestSubscription;
  static int _requestWatchGeneration = 0;
  static bool _requestPollInFlight = false;
  static DuoBoardRequestOpened? _onOpened;
  static final Set<String> _handledRequests = <String>{};
  static final _privateOpenGuard = PrivateDuoInviteOpenGuard();
  static String? activePrivateRoomId;
  static String? _activeScreen;
  static void activatePrivateRoom(String roomId,String screen){
    activePrivateRoomId=roomId;
    _activeScreen=screen;
  }
  static void leavePrivateRoom(String screen){
    if(_activeScreen!=screen)return;
    activePrivateRoomId=null;
    _activeScreen=null;
  }
  static BuildContext Function()? _privateContext;
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _privateWatch;
  static Timer? _privateWatchExpiry;
  static String? _privatePendingRoom;
  static String? _privatePendingOwner;
  static DateTime? _privatePendingExpiry;

  static String? get pendingPrivateRoomId {
    if (_privatePendingOwner != FirebaseAuth.instance.currentUser?.uid ||
        _privatePendingExpiry?.isAfter(DateTime.now()) != true) return null;
    return _privatePendingRoom;
  }

  static void clearPrivateInvite(String roomId) {
    _privateOpenGuard.release(roomId);
    if (_privatePendingRoom != roomId) return;
    final owner = _privatePendingOwner;
    if (owner != null) unawaited(PrivateDuoLease.forget(owner, roomId));
    _privatePendingRoom = null;
    _privatePendingOwner = null;
    _privatePendingExpiry = null;
    _privateWatchExpiry?.cancel();
    _privateWatchExpiry = null;
    unawaited(_privateWatch?.cancel());
    _privateWatch = null;
  }

  static void watchPrivateInvite(String roomId, DateTime expiry) {
    unawaited(_privateWatch?.cancel());
    _privateWatchExpiry?.cancel();
    final duration = expiry.difference(DateTime.now());
    if (duration <= Duration.zero) {
      clearPrivateInvite(roomId);
      return;
    }
    _privatePendingRoom = roomId;
    _privatePendingOwner = FirebaseAuth.instance.currentUser?.uid;
    _privatePendingExpiry = expiry;
    final owner = _privatePendingOwner;
    if (owner == null) return;

    _privateWatch = FirebaseFirestore.instance
        .collection('duo_sessions')
        .doc(roomId)
        .snapshots(includeMetadataChanges: true)
        .listen((snap) {
      final data = snap.data();
      if (owner != FirebaseAuth.instance.currentUser?.uid ||
          roomId != _privatePendingRoom ||
          snap.metadata.hasPendingWrites) return;
      if (!snap.metadata.isFromCache && data?['privateInviteWaiting'] != true) {
        _privateOpenGuard.release(roomId);
      }
      if (data == null ||
          data['isDuoEnabled'] != true ||
          data['hostUid'] != owner ||
          data['ended_at'] != null ||
          (data['isPartnerJoined'] == true &&
              (data['privateReservationId'] == null ||
                  data['privateConnected'] != null))) {
        if (!snap.metadata.isFromCache) clearPrivateInvite(roomId);
        return;
      }
      if (data['privateInviteWaiting'] == true &&
          data['privatePendingGuestUid'] is String &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        final context = _privateContext?.call();
        if (context != null && context.mounted) {
          unawaited(_promptPrivate(roomId, context));
        }
      }
    }, onError: (Object error) {
      debugPrint('[PrivateDuo] watcher failed: ${error.runtimeType}');
    });
    _privateWatchExpiry = Timer(duration, () => clearPrivateInvite(roomId));
  }

  static Future<bool> get isAuthorized async {
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// 푸시 받기를 고른 초대자의 알림 토큰을 저장한다. 비회원(익명)도 저장한다 —
  /// 홍보 기간에는 비회원도 초대글을 올리고 앱을 닫은 채 요청을 받는다.
  /// 권한이 거절되면 false.
  static Future<bool> enableForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied ||
        settings.authorizationStatus == AuthorizationStatus.notDetermined) {
      return false;
    }
    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return false;
    await _saveToken(user.uid, token);
    await _tokenSubscription?.cancel();
    var previousToken = token;
    _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      (next) async {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('fcm_tokens')
            .doc(_tokenDocumentId(previousToken))
            .delete();
        await _saveToken(user.uid, next);
        previousToken = next;
      },
    );
    return true;
  }

  static Future<void> _saveToken(String uid, String token) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('fcm_tokens')
        .doc(_tokenDocumentId(token))
        .set({
      'token': token,
      'platform': defaultTargetPlatform.name,
      'chatLanguage': FFAppState().chatLang,
      'systemLanguage':
          WidgetsBinding.instance.platformDispatcher.locale.languageCode,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Keeps notification language in sync when Lobby Chat Lang changes.
  static Future<void> refreshChatLanguageForCurrentMember() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    // 부르는 쪽이 기다리지 않으므로 여기서 잡는다. 안 잡으면 토큰 발급 실패
    // (TOO_MANY_REGISTRATIONS 등)가 비정상 종료로 올라간다.
    try {
      // 권한을 받은 적이 없는 폰은 건드리지 않는다. 토큰만 있고 알림이 안 뜨는
      // 폰으로 요청을 보내면 요청자가 1분을 헛되이 기다린다.
      if (!await isAuthorized) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await _saveToken(user.uid, token);
    } catch (error) {
      debugPrint('[DuoBoard] FCM token refresh skipped: ${error.runtimeType}');
    }
  }

  static String _tokenDocumentId(String token) =>
      base64Url.encode(utf8.encode(token)).replaceAll('=', '');

  static Future<void> removeTokenForCurrentMember() async {
    final user = FirebaseAuth.instance.currentUser;
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    if (user == null) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('fcm_tokens')
            .doc(_tokenDocumentId(token))
            .delete();
      } finally {
        await messaging.deleteToken();
      }
    } catch (error) {
      debugPrint('[DuoBoard] FCM token cleanup skipped: ${error.runtimeType}');
    }
  }

  static Future<void> signOut() async {
    // 서버 과금 세션을 먼저 끝낸다 — 인증을 풀면 종료 요청을 보낼 수 없다. 못 보내도
    // 로그아웃은 막히지 않는다(서버가 임대 만료로 정리한다).
    try {
      await BillingTicker.instance
          .endForSignOut()
          .timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint(
          '[DuoBoard] billing sign-out cleanup skipped: ${error.runtimeType}');
    }
    try {
      await Future.wait<void>([
        DuoBoardHostPresence.instance.prepareForSignOut(),
        removeTokenForCurrentMember(),
      ]).timeout(const Duration(milliseconds: 2500));
    } catch (error) {
      debugPrint('[DuoBoard] sign-out cleanup timed out: ${error.runtimeType}');
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final pending = uid == null
        ? null
        : pendingPrivateRoomId ??
            await PrivateDuoLease.load(uid, DateTime.now());
    if (uid != null && pending != null) {
      final ref =
          FirebaseFirestore.instance.collection('duo_sessions').doc(pending);
      try {
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final data = (await tx.get(ref)).data();
          if (FirebaseAuth.instance.currentUser?.uid==uid && PrivateDuoLease.live(data, uid, DateTime.now()))
            tx.update(ref, {'isDuoEnabled': false});
        }).timeout(const Duration(seconds: 3));
      } catch (_) {}
      await PrivateDuoLease.forget(uid, pending);
    }
    if (pending != null) clearPrivateInvite(pending);
    AppUiLanguage.instance.setGuestConversationLanguage(null);
    AppUiLanguage.instance.setConversationActive(false);
    await FirebaseAuth.instance.signOut();
  }

  static Future<void> initialize({
    required BuildContext Function() context,
    required DuoBoardRequestOpened onOpened,
  }) async {
    _onOpened = onOpened;
    _privateContext = context;
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _handle(message, context()),
    );
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      if (message.data['type'] == 'duo_private_invite') {
        unawaited(_promptPrivate(message.data['roomId']?.toString(), context(),
            expected: message.data['reservationId']?.toString()));
        return;
      }
      final requestId = message.data['requestId']?.toString();
      if (requestId == null || requestId.isEmpty) return;
      unawaited(_prompt(requestId, context()));
    });
    await _authSubscription?.cancel();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid != _privatePendingOwner) {
        _privateWatchExpiry?.cancel();
        unawaited(_privateWatch?.cancel());
        _privatePendingOwner = null;
        _privatePendingRoom = null;
        activePrivateRoomId = null;
      }
      unawaited(_watchRequests(user, context));
    });
    await _watchRequests(FirebaseAuth.instance.currentUser, context);

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await _handle(initial, context());
    }
  }

  static Future<void> _handle(
      RemoteMessage message, BuildContext context) async {
    if (message.data['type'] == 'duo_private_invite') {
      await _promptPrivate(message.data['roomId']?.toString(), context,
          expected: message.data['reservationId']?.toString());
      return;
    }
    if (message.data['type'] != 'duo_board_request') return;
    final requestId = message.data['requestId']?.toString();
    if (requestId == null || requestId.isEmpty) return;
    await _prompt(requestId, context);
  }

  static Future<String?> _pendingReservation(String roomId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final data = (await FirebaseFirestore.instance
            .collection('duo_sessions')
            .doc(roomId)
            .get(const GetOptions(source: Source.server)))
        .data();
    final until = data?['privatePendingGuestUntil'];
    if (uid != FirebaseAuth.instance.currentUser?.uid ||
        !PrivateDuoLease.live(data, uid, DateTime.now()) ||
        data?['privateInviteWaiting'] != true ||
        until is! Timestamp ||
        !until.toDate().isAfter(DateTime.now())) return null;
    return PrivateDuoLease.requestKey(data);
  }

  static Future<void> _openPrivate(
      String? roomId, BuildContext context, String id) async {
    if (roomId == null || roomId.isEmpty || !context.mounted) return;
    final attempt = _privateOpenGuard.begin(roomId);
    if (attempt == null) return;
    var opened = false;
    try {
      if (await _pendingReservation(roomId) != id || !context.mounted) return;
      final onOpened = _onOpened;
      if (onOpened == null) return;
      await onOpened(DuoBoardHostMatch(
        roomId: roomId,
        requestId: '',
        historyPath: '',
        privateInvite: true,
        hostReservation: id,
      ));
      opened = true;
      // Hold until Firestore confirms the host is ready. The fallback permits
      // a retry if a navigation did not complete.
      Timer(const Duration(seconds: 15),
          () => _privateOpenGuard.releaseAttempt(roomId, attempt));
    } catch (error) {
      debugPrint('[PrivateDuo] open failed: ${error.runtimeType}');
    } finally {
      if (!opened) _privateOpenGuard.releaseAttempt(roomId, attempt);
    }
  }

  static Future<void> _promptPrivate(String? roomId, BuildContext context,
      {String? expected}) async {
    if (roomId == null ||
        roomId.isEmpty ||
        !context.mounted ||
        activePrivateRoomId == roomId ||
        _privateOpenGuard.isOpening(roomId)) {
      return;
    }
    String? id;
    try {
      id = await _pendingReservation(roomId);
    } catch (_) {
      return;
    }
    if (id == null ||
        (expected != null && expected.isNotEmpty && !id.endsWith(':$expected')))
      return;
    final key = 'private:$roomId:$id';
    if (!_handledRequests.add(key)) return;
    try {
      if (!context.mounted ||
          activePrivateRoomId == roomId ||
          _privateOpenGuard.isOpening(roomId)) {
        return;
      }
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          appUiCodeOf(ctx);
          final copy = DuoInviteCopy.forSystemLocale();
          return AlertDialog(
            title: Text(copy['requestArrived']),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(copy['busyNow'])),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(copy['acceptDuo'])),
            ],
          );
        },
      );
      if (accepted == true && context.mounted) {
        await _openPrivate(roomId, context, id);
      } else if (accepted == false) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final ref =
            FirebaseFirestore.instance.collection('duo_sessions').doc(roomId);
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final data = (await tx.get(ref)).data();
          if (uid != null &&
              PrivateDuoLease.live(data, uid, DateTime.now()) &&
              PrivateDuoLease.requestKey(data) == id &&
              data?['privateInviteWaiting'] == true &&
              data?['isPartnerJoined'] != true) {
            tx.update(ref, {
              'privatePendingGuestUid': FieldValue.delete(),
              'privatePendingGuestUntil': FieldValue.delete(),
              'privateReservationId': FieldValue.delete(),
            });
          }
        });
      }
    } catch (error) {
      debugPrint('[PrivateDuo] prompt failed: ${error.runtimeType}');
    } finally {
      _handledRequests.remove(key);
    }
  }

  static Future<void> _watchRequests(
      User? user, BuildContext Function() context) async {
    final generation = ++_requestWatchGeneration;
    await _requestSubscription?.cancel();
    _requestSubscription = null;
    // 비회원 초대자도 요청을 받는다(홍보 기간). 알림 토큰은 회원만 쓴다.
    if (user == null) return;
    final query = FirebaseFirestore.instance
        .collection('duo_board_requests')
        .where('ownerUid', isEqualTo: user.uid);
    _requestSubscription = query.snapshots().listen(
      (snapshot) => _dispatchWaitingRequests(snapshot.docs, context),
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('[DuoBoard] request listener failed: ${error.runtimeType}');
        if (generation != _requestWatchGeneration) return;
        Future<void>.delayed(const Duration(seconds: 1), () {
          if (generation == _requestWatchGeneration &&
              FirebaseAuth.instance.currentUser?.uid == user.uid) {
            unawaited(_watchRequests(user, context));
          }
        });
      },
    );

    // Authentication may settle just before the listener is attached. One
    // explicit read closes that startup gap without permanent polling cost.
    unawaited(_pollWaitingRequests(query, context));
  }

  static Future<void> _pollWaitingRequests(
    Query<Map<String, dynamic>> query,
    BuildContext Function() context,
  ) async {
    if (_requestPollInFlight) return;
    _requestPollInFlight = true;
    try {
      final snapshot = await query.get();
      _dispatchWaitingRequests(snapshot.docs, context);
    } catch (error) {
      debugPrint(
          '[DuoBoard] initial request poll failed: ${error.runtimeType}');
    } finally {
      _requestPollInFlight = false;
    }
  }

  static void _dispatchWaitingRequests(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    BuildContext Function() context,
  ) {
    final now = DateTime.now();
    for (final doc in docs) {
      final data = doc.data();
      final expires = data['expiresAt'];
      if (data['status'] == 'waiting' &&
          expires is Timestamp &&
          expires.toDate().isAfter(now)) {
        unawaited(_prompt(doc.id, context(), expiresAt: expires));
      }
    }
  }

  static Future<void> _prompt(
    String requestId,
    BuildContext context, {
    Timestamp? expiresAt,
  }) async {
    if (_handledRequests.contains(requestId) || !context.mounted) return;
    _handledRequests.add(requestId);
    if (DuoBoardService.awaitingOwnRequest) {
      try {
        await DuoBoardService.declineRequest(requestId, reason: 'busy');
        debugPrint(
            '[DuoBoard] incoming request declined while waiting: $requestId');
      } catch (error) {
        debugPrint('[DuoBoard] auto-decline failed: $error');
      } finally {
        _handledRequests.remove(requestId);
      }
      return;
    }
    final copy = DuoInviteCopy.forSystemLocale();
    Timer? timeout;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? requestWatch;
    try {
      if (expiresAt == null) {
        final request = await FirebaseFirestore.instance
            .collection('duo_board_requests')
            .doc(requestId)
            .get()
            .timeout(const Duration(seconds: 5));
        final data = request.data();
        final deadline = data?['expiresAt'];
        if (data?['status'] != 'waiting' || deadline is! Timestamp) return;
        expiresAt = deadline;
      }
      final remaining = expiresAt.toDate().difference(DateTime.now());
      if (!context.mounted || remaining <= Duration.zero) return;

      final navigator = Navigator.of(context, rootNavigator: true);
      final route = DialogRoute<String>(
        context: context,
        barrierDismissible: false,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(copy['requestArrived']),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'busy'),
                child: Text(copy['busyNow']),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, 'accept'),
                child: Text(copy['acceptDuo']),
              ),
            ],
          );
        },
      );
      final result = navigator.push(route);
      timeout = Timer(remaining, () {
        if (route.isActive) navigator.removeRoute(route, 'timeout');
      });
      requestWatch = DuoBoardService.watchRequest(requestId).listen((snapshot) {
        if (!snapshot.metadata.isFromCache &&
            snapshot.data()?['status'] != 'waiting' &&
            route.isActive) {
          navigator.removeRoute(route, 'closed');
        }
      }, onError: (Object error) {
        debugPrint(
            '[DuoBoard] request prompt watch failed: ${error.runtimeType}');
      });
      final choice = await result;
      if (choice == 'accept') {
        if (!context.mounted) return;
        await _open(requestId, context);
      } else if (choice != 'closed') {
        await DuoBoardService.declineRequest(requestId,
            reason: choice == 'busy' ? 'busy' : 'timeout', deadlineAware: true);
      }
    } catch (error) {
      debugPrint('[DuoBoard] request prompt failed: ${error.runtimeType}');
    } finally {
      timeout?.cancel();
      unawaited(requestWatch?.cancel());
      // FCM and Firestore can deliver the same live request. Once it has been
      // handled, allow a later request for the same board post to be shown.
      _handledRequests.remove(requestId);
    }
  }

  static Future<void> _open(String requestId, BuildContext context) async {
    try {
      final match = await DuoBoardService.openRequest(requestId);
      await _onOpened?.call(match);
    } on FirebaseFunctionsException catch (error) {
      debugPrint(
          '[DuoBoard] open request failed: ${error.code} ${error.message}');
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(DuoInviteCopy.forSystemLocale()['requestGone'])),
      );
    } catch (error) {
      debugPrint('[DuoBoard] open request failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(DuoInviteCopy.forSystemLocale()['requestGone'])),
      );
    }
  }
}
