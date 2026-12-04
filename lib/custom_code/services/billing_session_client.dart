// 서버 세션(과금) Callable 클라이언트.
// 설계: docs/billing_app_integration_design.md §4.1, 서버: firebase/functions/billing_session*.js
//
// 이 파일은 "서버와 말하는 법"만 안다. 언제 부를지(상태기계)는
// server_billing_engine.dart가 정한다. 화면·FFAppState·BillingTicker를 모른다.
//
// 지키는 규칙
//  · 하트비트·정지·재개·구간정산은 세션당 하나의 단조 증가 `seq`를 쓴다.
//    종료는 번호를 보내지 않는다(서버가 순서와 무관하게 처리).
//  · 같은 요청의 재시도는 **같은 seq**로 보낸다(서버가 재전송을 무해하게 처리).
//  · 모든 호출은 한 줄로 세운다. 하트비트와 정지가 겹쳐 번호가 뒤바뀌지 않게.
//  · 재연결 표는 SharedPreferences에 세션 id와 함께 둔다. 표는 짧은 수명의 값이며
//    자기 계정에서만 쓸 수 있고 재연결마다 서버가 새로 발급한다.
import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// 서버 응답(성공·거절 모두).
class BillingServerState {
  const BillingServerState({
    required this.ok,
    this.reason,
    this.sessionId = '',
    this.status = '',
    this.rate = 1.0,
    this.leaseUntilMs = 0,
    this.graceUntilMs,
    this.remainingTime = 0,
    this.reservedPremium = 0,
    this.serverNowMs = 0,
    this.lastSeq = 0,
    this.endReason,
    this.resumeToken,
    this.duplicate = false,
    this.reconnected = false,
    this.segmentSecondsUsed,
    this.retryAfterMs,
    this.heartbeatSeconds = 30,
    this.billable = true,
    this.share = '',
    this.needsRefresh = false,
  });

  /// Duo: false면 이 통화에서 내가 낼 몫이 없다(서버가 세션을 만들지 않았다).
  final bool billable;

  /// Duo: 서버가 정한 내 몫(none | own | both). Duo가 아니면 빈 문자열.
  final String share;

  /// Duo 하트비트: 방이 바뀌어 몫·배율을 다시 맞춰야 한다는 서버의 힌트.
  final bool needsRefresh;

  final bool ok;
  final String? reason;
  final String sessionId;

  /// active | grace | paused | ended | expired
  final String status;
  final double rate;
  final int leaseUntilMs;
  final int? graceUntilMs;

  /// 예약을 뺀 잔액(프리미엄 초). 화면에 보일 잔여 시간은 [displayPremium].
  final int remainingTime;
  final int reservedPremium;
  final int serverNowMs;
  final int lastSeq;
  final String? endReason;
  final String? resumeToken;
  final bool duplicate;
  final bool reconnected;
  final int? segmentSecondsUsed;
  final int? retryAfterMs;
  final int heartbeatSeconds;

  /// 화면에 보일 잔여 시간 = 잔액 + 아직 쓰지 않은 예약(내 시간이다).
  int get displayPremium => remainingTime + reservedPremium;

  bool get isEnded => status == 'ended' || status == 'expired';
  bool get isPaused => status == 'paused';
  bool get isGrace => status == 'grace';

  /// 서버가 잔여 임대를 알려 준다(기기 시계에 의존하지 않는다).
  int get leaseRemainingMs => leaseUntilMs - serverNowMs;
  int? get graceRemainingMs =>
      graceUntilMs == null ? null : graceUntilMs! - serverNowMs;

  static int _int(Object? v, [int fallback = 0]) =>
      v is num && v.isFinite ? v.toInt() : fallback;

  factory BillingServerState.fromMap(Map<String, dynamic> m) {
    return BillingServerState(
      ok: m['ok'] == true,
      reason: m['reason'] as String?,
      sessionId: (m['sessionId'] as String?) ?? '',
      status: (m['status'] as String?) ?? '',
      rate: m['rate'] is num ? (m['rate'] as num).toDouble() : 1.0,
      leaseUntilMs: _int(m['leaseUntilMs']),
      graceUntilMs: m['graceUntilMs'] is num ? _int(m['graceUntilMs']) : null,
      remainingTime: _int(m['remainingTime']),
      reservedPremium: _int(m['reservedPremium']),
      serverNowMs: _int(m['serverNowMs']),
      lastSeq: _int(m['lastSeq']),
      endReason: m['endReason'] as String?,
      resumeToken: m['resumeToken'] as String?,
      duplicate: m['duplicate'] == true,
      reconnected: m['reconnected'] == true,
      segmentSecondsUsed:
          m['segmentSecondsUsed'] is num ? _int(m['segmentSecondsUsed']) : null,
      retryAfterMs:
          m['retryAfterMs'] is num ? _int(m['retryAfterMs']) : null,
      heartbeatSeconds: _int(m['heartbeatSeconds'], 30),
      billable: m['billable'] != false,
      share: (m['share'] as String?) ?? '',
      needsRefresh: m['needsRefresh'] == true,
    );
  }
}

/// 네트워크·서버 일시 오류(재시도 대상)와 영구 오류를 구분해 던진다.
class BillingClientException implements Exception {
  BillingClientException(this.code, this.message, {required this.transient});

  final String code;
  final String message;
  final bool transient;

  @override
  String toString() => 'BillingClientException($code, transient=$transient): $message';
}

/// 서버 호출 통로. 시험에서는 가짜로 바꾼다.
abstract class BillingTransport {
  /// [timeout]은 이 호출 하나의 제한 시간이다(시작은 짧게, 신호는 조금 길게).
  Future<Map<String, dynamic>> call(
    String function,
    Map<String, dynamic> data, {
    Duration? timeout,
  });
}

class FirebaseBillingTransport implements BillingTransport {
  FirebaseBillingTransport({FirebaseFunctions? functions})
      : _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'asia-northeast3');

  final FirebaseFunctions _functions;

  static const _transientCodes = {
    'unavailable',
    'deadline-exceeded',
    'internal',
    'unknown',
    'aborted',
    'resource-exhausted',
    'cancelled',
  };

  @override
  Future<Map<String, dynamic>> call(
    String function,
    Map<String, dynamic> data, {
    Duration? timeout,
  }) async {
    try {
      final result = await _functions
          .httpsCallable(function,
              options: HttpsCallableOptions(
                  timeout: timeout ?? const Duration(seconds: 8)))
          .call<dynamic>(data);
      final raw = result.data;
      if (raw is! Map) {
        throw BillingClientException('bad-response', 'not a map', transient: false);
      }
      return Map<String, dynamic>.from(raw);
    } on FirebaseFunctionsException catch (e) {
      throw BillingClientException(
        e.code,
        e.message ?? '',
        transient: _transientCodes.contains(e.code),
      );
    } on TimeoutException {
      throw BillingClientException('deadline-exceeded', 'timeout', transient: true);
    } on BillingClientException {
      rethrow;
    } catch (e) {
      // 소켓 오류 등은 일시 오류로 본다(같은 seq로 다시 보내도 안전하다).
      throw BillingClientException('network', '$e', transient: true);
    }
  }
}

/// 재연결 표 저장소.
class ResumeTicket {
  const ResumeTicket(this.sessionId, this.token);
  final String sessionId;
  final String token;
}

abstract class BillingTicketStore {
  Future<ResumeTicket?> load(String uid);
  Future<void> save(String uid, ResumeTicket ticket);
  Future<void> clear(String uid);
}

class PrefsBillingTicketStore implements BillingTicketStore {
  static String _key(String uid) => 'billing_resume_$uid';

  @override
  Future<ResumeTicket?> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null) return null;
    final i = raw.indexOf(':');
    if (i <= 0 || i == raw.length - 1) return null;
    return ResumeTicket(raw.substring(0, i), raw.substring(i + 1));
  }

  @override
  Future<void> save(String uid, ResumeTicket ticket) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), '${ticket.sessionId}:${ticket.token}');
  }

  @override
  Future<void> clear(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
  }
}

class BillingSessionClient {
  BillingSessionClient({
    required this.transport,
    required this.store,
    required this.uid,
    this.appVersion = '',
    this.deviceId = '',
    this.retryDelays = const [
      Duration(milliseconds: 400),
      Duration(seconds: 1),
      Duration(milliseconds: 2500),
    ],
    this.startRetryDelays = const [
      Duration(milliseconds: 300),
      Duration(milliseconds: 800),
    ],
    this.startTimeout = const Duration(seconds: 6),
    this.signalTimeout = const Duration(seconds: 8),
    this.delay = _realDelay,
  });

  final BillingTransport transport;
  final BillingTicketStore store;

  /// 이 클라이언트가 속한 로그인 계정. 계정이 바뀌면 새 클라이언트를 만든다.
  final String uid;
  final String appVersion;
  final String deviceId;
  final List<Duration> retryDelays;

  /// 시작은 사용자가 화면 앞에서 기다린다: 시도 3번 × 6초 + 대기 ≈ 19초 이내에 끝낸다.
  /// 영구 오류(권한·로그인·잔액)는 재시도하지 않는다.
  final List<Duration> startRetryDelays;
  final Duration startTimeout;
  final Duration signalTimeout;
  final Future<void> Function(Duration) delay;

  static Future<void> _realDelay(Duration d) => Future<void>.delayed(d);
  static const _uuid = Uuid();

  String sessionId = '';
  int _seq = 0;
  String _roomId = '';
  String _historyId = '';
  String? _sentRoomId;
  String? _sentHistoryId;

  Future<void> _chain = Future<void>.value();

  bool get hasSession => sessionId.isNotEmpty;

  /// 방·기록 id를 알려 준다. 다음 신호에 실려 가고, 같은 값은 다시 보내지 않는다.
  void setContext({String? roomId, String? historyId}) {
    if (roomId != null) _roomId = roomId;
    if (historyId != null) _historyId = historyId;
  }

  void clearContext() {
    _roomId = '';
    _historyId = '';
  }

  /// 모든 호출을 한 줄로 세운다.
  Future<T> _serial<T>(Future<T> Function() job) {
    final done = Completer<T>();
    _chain = _chain.then((_) async {
      try {
        done.complete(await job());
      } catch (e, st) {
        done.completeError(e, st);
      }
    });
    return done.future;
  }

  Future<Map<String, dynamic>> _callWithRetry(
    String function,
    Map<String, dynamic> data, {
    required List<Duration> delays,
    required Duration timeout,
  }) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await transport.call(function, data, timeout: timeout);
      } on BillingClientException catch (e) {
        if (!e.transient || attempt >= delays.length) rethrow;
        await delay(delays[attempt]);
      }
    }
  }

  Map<String, dynamic> _contextPayload() {
    final out = <String, dynamic>{};
    if (_roomId != _sentRoomId) out['roomId'] = _roomId;
    if (_historyId != _sentHistoryId) out['historyId'] = _historyId;
    return out;
  }

  void _markContextSent(Map<String, dynamic> payload) {
    if (payload.containsKey('roomId')) _sentRoomId = payload['roomId'] as String;
    if (payload.containsKey('historyId')) {
      _sentHistoryId = payload['historyId'] as String;
    }
  }

  // ── 시작 ─────────────────────────────────────────────────────────────
  /// 새 세션을 열거나, 저장된 재연결 표가 맞으면 살아 있는 세션에 다시 붙는다.
  Future<BillingServerState> start({
    required String mode,
    required String tier,
    String? roomId,
    String? historyId,
  }) {
    return _serial(() async {
      if (roomId != null) _roomId = roomId;
      if (historyId != null) _historyId = historyId;
      // 이 요청에 **실제로 담아 보내는** 값. 요청이 나가 있는 동안(콜드 스타트로 몇 초
      // 걸린다) 방 id가 바뀌면 그 값은 아직 서버가 모른다 — 응답 뒤에 "보냈다"고
      // 표시하는 기준은 현재 값이 아니라 이 값이어야 한다.
      final sentRoomId = _roomId;
      final sentHistoryId = _historyId;
      final ticket = await store.load(uid);
      final data = <String, dynamic>{
        'mode': mode,
        'tier': tier,
        'requestId': 'start_${_uuid.v4().replaceAll('-', '')}',
        if (_roomId.isNotEmpty) 'roomId': _roomId,
        if (_historyId.isNotEmpty) 'historyId': _historyId,
        if (deviceId.isNotEmpty) 'deviceId': deviceId,
        if (appVersion.isNotEmpty) 'appVersion': appVersion,
        if (ticket != null) 'resumeSessionId': ticket.sessionId,
        if (ticket != null) 'resumeToken': ticket.token,
      };
      final state = BillingServerState.fromMap(
        await _callWithRetry('startBillingSession', data,
            delays: startRetryDelays, timeout: startTimeout),
      );
      if (state.ok && state.sessionId.isNotEmpty) {
        sessionId = state.sessionId;
        // 재연결이면 서버가 이미 처리한 번호가 있다 — 이어서 매겨야 무시되지 않는다.
        _seq = state.lastSeq;
        _sentRoomId = sentRoomId;
        _sentHistoryId = sentHistoryId;
        final token = state.resumeToken;
        if (token != null && token.isNotEmpty) {
          await store.save(uid, ResumeTicket(state.sessionId, token));
        }
      }
      return state;
    });
  }

  // ── 신호 ─────────────────────────────────────────────────────────────
  Future<BillingServerState> _signal(String function, {bool ordered = true}) {
    return _serial(() async {
      if (!hasSession) {
        return const BillingServerState(ok: false, reason: 'no_session');
      }
      final context = _contextPayload();
      final data = <String, dynamic>{
        'sessionId': sessionId,
        if (ordered) 'seq': ++_seq,
        ...context,
      };
      final state = BillingServerState.fromMap(await _callWithRetry(function, data,
          delays: retryDelays, timeout: signalTimeout));
      _markContextSent(context);
      if (state.isEnded || state.reason == 'no_session') await _forgetSession();
      return state;
    });
  }

  Future<void> _forgetSession() async {
    sessionId = '';
    await store.clear(uid);
  }

  Future<BillingServerState> heartbeat() => _signal('billingHeartbeat');
  Future<BillingServerState> pause() => _signal('pauseBillingSession');
  Future<BillingServerState> resume() => _signal('resumeBillingSession');

  /// Duo: 방이 바뀐 뒤 서버가 내 몫·배율을 다시 정하게 한다.
  Future<BillingServerState> refresh() => _signal('refreshBillingSession');

  /// 10분 구간 정산. 성공(또는 이미 처리됨)이면 true.
  Future<bool> roll() async {
    final state = await _signal('rollBillingSegment');
    return state.ok;
  }

  /// 종료는 번호가 필요 없고, 응답을 잃어도 서버 임대 만료가 정리한다.
  Future<BillingServerState> end() async {
    final state = await _signal('endBillingSession', ordered: false);
    if (hasSession) await _forgetSession();
    return state;
  }

  /// 계정을 바꾸거나 로그아웃할 때: 로컬 표만 지운다(서버 세션은 임대 만료로 정리).
  Future<void> forgetLocally() async {
    sessionId = '';
    await store.clear(uid);
  }
}
