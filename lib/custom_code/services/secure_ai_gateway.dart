import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Server-owned AI credentials.
///
/// The device receives only short-lived, App-Check-attested session tokens.
/// Provider API keys never enter Remote Config, app state, or the APK.
class SecureAiGateway {
  SecureAiGateway._();

  static const String region = 'asia-northeast3';
  static final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: region);

  /// 서버 과금 세션과 연락이 안 되는 동안 true — 새 AI 토큰·연결을 내주지 않는다
  /// (BillingTicker가 켜고 끈다). 이미 받은 토큰과 열린 연결은 막지 못한다.
  static bool billingBlock = false;

  static void _assertNotBillingBlocked() {
    if (billingBlock) {
      throw StateError('ai_blocked_by_billing');
    }
  }

  static String? _gatewayToken;
  static String _gatewayScope = '';
  static DateTime _gatewayIssuedAt = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _gatewayExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  static String? _deepgramToken;
  static String _deepgramScope = '';
  static DateTime _deepgramIssuedAt = DateTime.fromMillisecondsSinceEpoch(0);
  static DateTime _deepgramExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Screens keep the token they receive for the whole conversation and never
  /// refresh it, so a cached token is handed out only while at least half of
  /// its lifetime is left. A fixed "5 minutes left" margin let a room open with
  /// a token that expired a few minutes into the call.
  static bool _hasHalfLifeLeft(
      DateTime now, DateTime issuedAt, DateTime expiresAt) {
    final lifetime = expiresAt.difference(issuedAt);
    if (lifetime <= Duration.zero) return false;
    return expiresAt.difference(now) > lifetime ~/ 2;
  }

  static String openAiUrl(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final projectId = Firebase.app().options.projectId;
    return 'https://$region-$projectId.cloudfunctions.net/openAiProxy$normalized';
  }

  static Uri openAiUri(String path) => Uri.parse(openAiUrl(path));

  static Map<String, dynamic> _accessData(String? duoRoomId) {
    final roomId = duoRoomId?.trim() ?? '';
    return roomId.isEmpty ? <String, dynamic>{} : {'roomId': roomId};
  }

  static String _cacheScope(String? duoRoomId) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return '$uid|${duoRoomId?.trim() ?? ''}';
  }

  static Future<String> gatewayToken({
    bool forceRefresh = false,
    String? duoRoomId,
  }) async {
    _assertNotBillingBlocked();
    final now = DateTime.now();
    final scope = _cacheScope(duoRoomId);
    if (!forceRefresh &&
        _gatewayToken != null &&
        _gatewayScope == scope &&
        _hasHalfLifeLeft(now, _gatewayIssuedAt, _gatewayExpiresAt)) {
      return _gatewayToken!;
    }
    final result = await _functions
        .httpsCallable('mintAiGatewaySession')
        .call(_accessData(duoRoomId));
    final data = Map<String, dynamic>.from(result.data as Map);
    final token = data['token']?.toString() ?? '';
    final expiresAt = (data['expiresAt'] as num?)?.toInt() ?? 0;
    if (token.isEmpty || expiresAt <= 0) {
      throw StateError('AI gateway returned an invalid session token.');
    }
    _gatewayToken = token;
    _gatewayScope = scope;
    _gatewayIssuedAt = now;
    _gatewayExpiresAt =
        DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000, isUtc: true);
    return token;
  }

  static Future<String> deepgramToken({
    bool forceRefresh = false,
    String? duoRoomId,
  }) async {
    _assertNotBillingBlocked();
    final now = DateTime.now();
    final scope = _cacheScope(duoRoomId);
    if (!forceRefresh &&
        _deepgramToken != null &&
        _deepgramScope == scope &&
        _hasHalfLifeLeft(now, _deepgramIssuedAt, _deepgramExpiresAt)) {
      return _deepgramToken!;
    }
    final result = await _functions
        .httpsCallable('mintDeepgramToken')
        .call(_accessData(duoRoomId));
    final data = Map<String, dynamic>.from(result.data as Map);
    final token = data['token']?.toString() ?? '';
    final expiresIn = (data['expiresIn'] as num?)?.toInt() ?? 0;
    if (token.isEmpty || expiresIn <= 0) {
      throw StateError('Deepgram token broker returned an invalid token.');
    }
    _deepgramToken = token;
    _deepgramScope = scope;
    _deepgramIssuedAt = now;
    _deepgramExpiresAt = now.add(Duration(seconds: expiresIn));
    return token;
  }

  static Future<String> openAiRealtimeToken({String? duoRoomId}) async {
    _assertNotBillingBlocked();
    final result = await _functions
        .httpsCallable('mintOpenAiRealtimeToken')
        .call(_accessData(duoRoomId));
    final data = Map<String, dynamic>.from(result.data as Map);
    final token = data['token']?.toString() ?? '';
    if (token.isEmpty) {
      throw StateError('OpenAI realtime broker returned an invalid token.');
    }
    return token;
  }

  static void clearCachedTokens() {
    _gatewayToken = null;
    _gatewayScope = '';
    _gatewayExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);
    _deepgramToken = null;
    _deepgramScope = '';
    _deepgramExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  }
}

/// 공부방처럼 몇 시간씩 열어 두는 화면의 게이트웨이 토큰을 살려 둔다.
///
/// 토큰은 최대 2시간이고, 화면은 들어올 때 받은 토큰 하나를 계속 쓴다.
/// 공부방을 아침에 열어 둔 채 3시간 뒤 역할 교환을 하자 전사·음성이 전부
/// 401로 조용히 실패했다(2026-11-30). 5분마다, 그리고 앱이 다시 앞으로
/// 올 때 [SecureAiGateway.gatewayToken]을 부른다 — 수명이 절반 넘게 남았으면
/// 받아 둔 토큰을 그대로 돌려주므로 서버 호출은 1시간에 한 번 정도다.
class GatewayTokenKeeper {
  GatewayTokenKeeper(this.onToken);

  /// 새 토큰을 받을 때마다(같은 토큰이어도) 부른다.
  final void Function(String token) onToken;

  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  void start() {
    _timer ??= Timer.periodic(const Duration(minutes: 5), (_) => refresh());
    _lifecycle ??= AppLifecycleListener(onResume: refresh);
  }

  Future<void> refresh() async {
    try {
      onToken(await SecureAiGateway.gatewayToken());
    } catch (e) {
      debugPrint('[GATEWAY-KEEPER] refresh failed: $e');
    }
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
