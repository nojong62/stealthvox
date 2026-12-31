// 서버 세션 과금 엔진(상태기계).
// 설계: docs/billing_app_integration_design.md §4.2, §5
//
// 하는 일: 서버와의 세션을 열고(시작) 30초마다 신호를 보내고(하트비트)
// 정지·재개·구간정산·종료를 중계하며, 서버가 알려 준 결과를 콜백으로 내보낸다.
// 하지 않는 일: 차감량 계산. 화면에 보일 숫자는 서버 응답을 기준으로 1초 단위로
// 부드럽게 줄여 보여 줄 뿐이고, 하트비트 응답이 올 때마다 서버 값으로 교정한다.
//
// 핵심 규칙(경합 방지)
//  · 앱이 "원하는 상태"(_desired: 실행/정지/종료)를 먼저 적어 둔다. 서버 응답은
//    이 의도를 되돌리지 못한다 — 하트비트 응답이 정지 직후에 도착해도 앱은 정지다.
//  · 서버로 가는 모든 호출은 한 줄로 세운다(_exclusive). 진행 중인 하트비트가 끝나면
//    그 뒤에 정지·재개·종료가 차례로 서버에 반영된다(버려지는 요청이 없다).
//  · 세션 수명(_epoch)이 바뀌면(종료·새 시작) 옛 응답은 무시한다.
//  · 재개는 서버의 성공 응답을 받은 뒤에만 active가 된다.
//
// BillingTicker·FFAppState·화면을 모른다(콜백만 안다) — 그래서 단독으로 시험한다.
import 'dart:async';

import '../services/billing_session_client.dart';

enum BillingEnginePhase { idle, starting, active, paused, offline, ended }

enum EngineStartOutcome {
  /// 세션이 열렸다(또는 살아 있는 세션에 다시 붙었다).
  started,

  /// 잔액이 없다.
  insufficientBalance,

  /// 같은 계정이 다른 기기에서 이용 중이다. [ServerBillingEngine.otherDeviceRetryAfterMs] 참고.
  otherDeviceActive,

  /// 서버가 이 모드를 받지 않는다(예: Duo) — 호출부는 옛 방식을 써야 한다.
  unsupported,

  /// 이용이 제한된 계정이다(서버가 차단).
  blocked,

  /// 로그인(또는 앱 인증)이 필요하다.
  needsLogin,

  /// 접근 권한이 없다(재시도해도 소용없다).
  denied,

  /// 일시적인 네트워크·서버 오류로 열지 못했다(잠시 후 다시 시도하면 된다).
  failed,

  /// 시작 도중 종료·새 시작이 와서 이 시작은 버려졌다.
  cancelled,

  /// Duo: 이 통화에서 내가 낼 몫이 없어 서버가 세션을 만들지 않았다(무료 구간).
  notBillable,

  /// Duo: 서버가 아직 이 방의 입장을 확인하지 못했다(방 문서 반영 전 등).
  /// 종료 사유가 아니다 — 방 문서가 바뀔 때 다시 시도한다.
  roomNotReady,
}

class ServerBillingCallbacks {
  const ServerBillingCallbacks({
    required this.onRemaining,
    required this.onGrace,
    required this.onExhausted,
    required this.onTerminated,
    required this.onOffline,
    this.onAiBlocked,
    this.onShare,
    this.onShareEnded,
    this.log,
  });

  /// Duo: 서버가 정한 내 몫(none | own | both)이 바뀌었다.
  final void Function(String share)? onShare;

  /// Duo: 상대가 나갔거나(partner_left) 호스트가 대신 내기로 해서(covered)
  /// 내 세션이 닫혔다. 방은 계속된다 — 종료 안내가 아니다.
  final void Function(String reason)? onShareEnded;

  /// 화면에 보일 잔여 시간(프리미엄 초).
  final void Function(int premiumSeconds) onRemaining;

  /// 서버가 유예(무료)를 알렸다/끝났다. [until]은 유예 종료 예상 시각(표시용).
  final void Function(bool active, DateTime? until) onGrace;

  /// 잔액 소진으로 서버가 세션을 닫았다(reason: balance | grace_end).
  final void Function(String reason) onExhausted;

  /// 서버가 세션을 닫았고 이어갈 수 없다(reason: superseded | blocked |
  /// other_device | restart_failed | offline_timeout).
  final void Function(String reason) onTerminated;

  /// 서버와 연락이 안 되는 중이다/회복됐다.
  final void Function(bool offline) onOffline;

  /// 새 AI 요청을 막아야 하는가(임대가 끝났는데 서버와 연락이 안 될 때 true).
  final void Function(bool blocked)? onAiBlocked;

  final void Function(String message)? log;
}

enum _Desired { stopped, running, paused }

class ServerBillingEngine {
  ServerBillingEngine({
    required this.client,
    required this.callbacks,
    int Function()? nowMs,
    this.offlineRetry = const Duration(seconds: 5),
    this.offlineGrace = const Duration(minutes: 2),
    this.maxRestartsPerMinute = 3,
  }) : _nowMs = nowMs ?? _defaultClock();

  final BillingSessionClient client;
  final ServerBillingCallbacks callbacks;
  final Duration offlineRetry;

  /// 임대가 끝난 뒤 서버와 연락이 안 되는 채로 이만큼 지나면 세션을 닫는다.
  final Duration offlineGrace;
  final int maxRestartsPerMinute;
  final int Function() _nowMs;

  static int Function() _defaultClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsedMilliseconds;
  }

  BillingEnginePhase _phase = BillingEnginePhase.idle;
  BillingEnginePhase get phase => _phase;
  bool get isRunning =>
      _phase == BillingEnginePhase.active ||
      _phase == BillingEnginePhase.paused ||
      _phase == BillingEnginePhase.offline ||
      _phase == BillingEnginePhase.starting;

  String _mode = '';
  String _tier = 'premium';
  String get mode => _mode;
  String get tier => _tier;

  BillingServerState? _last;
  // Local pause alone is insufficient: a failed pause can leave a server
  // lease charging. Before opening free practice require provider confirmation.
  bool get serverPauseConfirmed =>
      !client.hasSession || _last?.isPaused == true || _last?.isEnded == true;

  // Do not display an unconfirmed pause as free. A lost request or response
  // can still leave an active server reservation until its lease expires.
  bool get serverMayBeCharging {
    final last = _last;
    return _alive && client.hasSession && last != null &&
        !last.isPaused && !last.isEnded && last.rate > 0 &&
        _serverNowEstimate() < last.leaseUntilMs &&
        _phase != BillingEnginePhase.ended;
  }
  String _share = '';
  String get share => _share;
  double _rate = 1.0;
  double get rate => _rate;

  // 마지막 서버 응답 시점의 기준값.
  int _baseDisplay = 0;
  int _baseAtMs = 0;
  int _lastServerAtMs = 0;
  bool _inGrace = false;
  bool get inGrace => _inGrace;

  int? otherDeviceRetryAfterMs;

  _Desired _desired = _Desired.stopped;
  int _epoch = 0; // 세션 수명: 종료·새 시작마다 올라가 옛 응답을 걸러 낸다
  bool _alive = true;
  Future<void> _tail = Future<void>.value();

  Timer? _hbTimer;
  Timer? _retryTimer;
  Timer? _offlineDeadline;
  Timer? _pauseRetryTimer;
  bool _hbQueued = false;
  bool _recoverQueued = false;
  bool _zeroProbed = false;
  int _failures = 0; // 연속 하트비트 실패 횟수
  bool _aiBlocked = false;
  final List<int> _restartTimes = [];

  void _log(String m) => callbacks.log?.call('[BILLING-SERVER] $m');

  /// 서버로 가는 모든 호출을 한 줄로 세운다.
  Future<T> _exclusive<T>(Future<T> Function() job) {
    final done = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        done.complete(await job());
      } catch (e, st) {
        done.completeError(e, st);
      }
    });
    return done.future;
  }

  // ── 시작 ────────────────────────────────────────────────────────────────
  Future<EngineStartOutcome> start({
    required String mode,
    required String tier,
    String? roomId,
    String? historyId,
  }) {
    _cancelTimers();
    _epoch++;
    final epoch = _epoch;
    _desired = _Desired.running;
    _mode = mode;
    _tier = tier;
    _phase = BillingEnginePhase.starting;
    return _exclusive(() => _startJob(epoch, roomId, historyId));
  }

  Future<EngineStartOutcome> _startJob(
    int epoch,
    String? roomId,
    String? historyId,
  ) async {
    if (!_alive || epoch != _epoch) return EngineStartOutcome.cancelled;
    BillingServerState state;
    try {
      state = await client.start(
        mode: _mode,
        tier: _tier,
        roomId: roomId,
        historyId: historyId,
      );
    } on BillingClientException catch (e) {
      _log('start failed $e');
      if (!_alive || epoch != _epoch) return EngineStartOutcome.cancelled;
      _phase = BillingEnginePhase.idle;
      return _outcomeForError(e);
    }
    if (!_alive || epoch != _epoch) {
      // 시작 응답을 기다리는 사이 종료가 왔다. 서버에 열린 세션은 종료 요청이 닫는다.
      return EngineStartOutcome.cancelled;
    }
    if (state.ok && !state.billable) {
      _phase = BillingEnginePhase.idle;
      _noteShare(state.share);
      return EngineStartOutcome.notBillable;
    }
    if (!state.ok) {
      _phase = BillingEnginePhase.idle;
      switch (state.reason) {
        case 'insufficient_balance':
          return EngineStartOutcome.insufficientBalance;
        case 'session_active':
          otherDeviceRetryAfterMs = state.retryAfterMs;
          return EngineStartOutcome.otherDeviceActive;
        case 'unsupported_mode':
          return EngineStartOutcome.unsupported;
        case 'not_joined':
        case 'room_not_found':
        case 'not_participant':
        case 'room_required':
          return EngineStartOutcome.roomNotReady;
        default:
          _log('start refused ${state.reason}');
          return EngineStartOutcome.failed;
      }
    }
    _apply(state);
    _startHeartbeat(state.heartbeatSeconds);
    // 정지된 세션에 다시 붙었거나(응답이 paused) 시작 도중 정지 요청이 왔다면
    // 서버를 원하는 상태에 맞춘다. 재개는 서버가 성공해야 active가 된다.
    await _syncJob(epoch);
    return EngineStartOutcome.started;
  }

  EngineStartOutcome _outcomeForError(BillingClientException e) {
    switch (e.code) {
      case 'unauthenticated':
        return EngineStartOutcome.needsLogin;
      case 'permission-denied':
        return e.message.toLowerCase().contains('restricted')
            ? EngineStartOutcome.blocked
            : EngineStartOutcome.denied;
      case 'failed-precondition':
      case 'invalid-argument':
      case 'not-found':
        return EngineStartOutcome.denied;
      default:
        return EngineStartOutcome.failed;
    }
  }

  // ── 표시 ────────────────────────────────────────────────────────────────
  /// 화면에 보일 잔여 시간(프리미엄 초). 서버 값에서 흐른 시간만큼 부드럽게 줄인다.
  int displayRemaining() {
    if (_phase != BillingEnginePhase.active || _inGrace) return _baseDisplay;
    final elapsedSec = (_nowMs() - _baseAtMs) / 1000.0;
    final value = _baseDisplay - (elapsedSec * _rate).floor();
    return value < 0 ? 0 : value;
  }

  int _serverNowEstimate() {
    final last = _last;
    if (last == null) return 0;
    return last.serverNowMs + (_nowMs() - _lastServerAtMs);
  }

  /// 1초마다 BillingTicker가 부른다. 표시 갱신과 로컬 유예 진입·소진 감지를 한다.
  void tick() {
    if (!_alive) return;
    if (_phase != BillingEnginePhase.active) return;
    final last = _last;
    if (last != null && !_inGrace && last.graceUntilMs != null) {
      final now = _serverNowEstimate();
      if (now > last.leaseUntilMs && now < last.graceUntilMs!) {
        _inGrace = true;
        callbacks.onGrace(
          true,
          DateTime.now().add(Duration(milliseconds: last.graceUntilMs! - now)),
        );
      }
    }
    // 신호가 계속 실패하는 중에 예약 구간이 지났다면 다음 하트비트를 기다리지 않고 알린다.
    if (_failures > 0 && !_inGrace) _checkOffline();
    if (_phase != BillingEnginePhase.active) return;
    final shown = displayRemaining();
    callbacks.onRemaining(shown);
    // 로컬 표시가 0이 됐는데 서버가 아직 알리지 않았다면 바로 확인한다(최대 30초 지연 방지).
    if (shown <= 0 && !_inGrace && !_zeroProbed) {
      _zeroProbed = true;
      _requestHeartbeat();
    }
  }

  // ── 하트비트 ────────────────────────────────────────────────────────────
  void _startHeartbeat(int seconds) {
    _hbTimer?.cancel();
    final period = Duration(seconds: seconds <= 0 ? 30 : seconds);
    _hbTimer = Timer.periodic(period, (_) => _requestHeartbeat());
  }

  void _requestHeartbeat() {
    if (_hbQueued || !_alive) return;
    _hbQueued = true;
    final epoch = _epoch;
    unawaited(_exclusive(() => _heartbeatJob(epoch)).then<void>(
      (_) => _hbQueued = false,
      onError: (Object e) {
        _hbQueued = false;
        _log('heartbeat error $e');
      },
    ));
  }

  Future<void> _heartbeatJob(int epoch) async {
    if (!_alive || epoch != _epoch || _desired != _Desired.running) return;
    if (_phase != BillingEnginePhase.active && _phase != BillingEnginePhase.offline) return;
    try {
      final state = await client.heartbeat();
      if (!_alive || epoch != _epoch) return; // 그 사이 종료·새 시작: 옛 응답은 버린다
      _failures = 0;
      _onReachable();
      _apply(state);
      // A server-confirmed pause can outlive a lost resume request.
      if (_desired == _Desired.running && _phase == BillingEnginePhase.paused) {
        await _syncJob(epoch);
      }
      if (state.needsRefresh) unawaited(refresh()); // Duo: 방이 바뀌었다 — 몫을 다시 맞춘다
    } on BillingClientException catch (e) {
      _log('heartbeat failed $e');
      if (!_alive || epoch != _epoch) return;
      _failures++;
      _checkOffline();
    }
  }

  void _checkOffline() {
    final last = _last;
    final leaseOver = last == null || _serverNowEstimate() > last.leaseUntilMs;
    if (leaseOver && _phase == BillingEnginePhase.active) _goOffline();
  }

  /// 임대가 끝났는데 서버와 연락이 안 된다. 1단계: 새 AI 요청을 막고 복구를 시도한다.
  /// 2단계: [offlineGrace]가 지나도 복구되지 않으면 세션을 닫는다.
  void _goOffline() {
    if (_phase == BillingEnginePhase.offline) return;
    _phase = BillingEnginePhase.offline;
    _hbTimer?.cancel();
    callbacks.onOffline(true);
    _setAiBlocked(true);
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(offlineRetry, (_) => _requestRecover());
    _offlineDeadline?.cancel();
    _offlineDeadline = Timer(offlineGrace, _offlineExpired);
  }

  void _requestRecover() {
    if (_recoverQueued || !_alive) return;
    _recoverQueued = true;
    final epoch = _epoch;
    unawaited(_exclusive(() => _recoverJob(epoch)).then<void>(
      (_) => _recoverQueued = false,
      onError: (Object e) {
        _recoverQueued = false;
        _log('recover error $e');
      },
    ));
  }

  Future<void> _recoverJob(int epoch) async {
    if (!_alive || epoch != _epoch || _phase != BillingEnginePhase.offline) return;
    if (!client.hasSession) {
      unawaited(_restart('offline_recover'));
      return;
    }
    try {
      final state = await client.heartbeat();
      if (!_alive || epoch != _epoch) return;
      _failures = 0;
      _onReachable();
      _apply(state);
      // Reconnection may report that resume never reached the server.
      // _apply(paused) cancels heartbeat; explicitly reconcile the latest
      // intent so billing doesn't remain paused after network recovery.
      if (_desired == _Desired.running && _phase == BillingEnginePhase.paused) {
        await _syncJob(epoch);
      }
    } on BillingClientException catch (e) {
      _log('recover failed $e');
    }
  }

  void _onReachable() {
    if (_phase == BillingEnginePhase.offline) {
      _clearOfflineTimers();
      _phase = _desired == _Desired.paused
          ? BillingEnginePhase.paused
          : BillingEnginePhase.active;
      callbacks.onOffline(false);
      if (_desired == _Desired.running) {
        _startHeartbeat(_last?.heartbeatSeconds ?? 30);
      }
    }
  }

  void _offlineExpired() {
    if (!_alive || _phase != BillingEnginePhase.offline) return;
    _log('offline for ${offlineGrace.inSeconds}s — closing the session');
    _finish();
    callbacks.onTerminated('offline_timeout');
  }

  void _setAiBlocked(bool blocked) {
    if (_aiBlocked == blocked) return;
    _aiBlocked = blocked;
    callbacks.onAiBlocked?.call(blocked);
  }

  // ── 서버 응답 반영 ──────────────────────────────────────────────────────
  void _apply(BillingServerState state) {
    if (!_alive) return;
    if (!state.ok && state.reason != 'paused') {
      _applyRefusal(state);
      return;
    }
    _last = state;
    _lastServerAtMs = _nowMs();
    _rate = state.rate;
    _noteShare(state.share);
    _baseDisplay = state.displayPremium;
    _baseAtMs = _nowMs();
    if (state.isEnded) {
      _handleEnded(state);
      return;
    }
    if (state.isPaused || state.reason == 'paused') {
      _phase = BillingEnginePhase.paused;
      _hbTimer?.cancel();
      _pauseRetryTimer?.cancel();
      _pauseRetryTimer = null;
      _setGrace(false, null);
      callbacks.onRemaining(_baseDisplay);
      return;
    }
    // 서버가 active라고 해도 앱이 정지를 원하면(정지 요청이 아직 서버에 가기 전)
    // 앱은 정지로 남는다. 응답이 사용자의 최신 의도를 되돌리지 못한다.
    _phase = _desired == _Desired.paused
        ? BillingEnginePhase.paused
        : BillingEnginePhase.active;
    _zeroProbed = false;
    final grace = state.isGrace;
    _setGrace(
      grace,
      grace && state.graceRemainingMs != null
          ? DateTime.now().add(Duration(milliseconds: state.graceRemainingMs!))
          : null,
    );
    callbacks.onRemaining(displayRemaining());
  }

  void _setGrace(bool active, DateTime? until) {
    if (_inGrace == active && !active) return;
    _inGrace = active;
    callbacks.onGrace(active, until);
  }

  void _applyRefusal(BillingServerState state) {
    switch (state.reason) {
      case 'insufficient_balance':
        _finish();
        callbacks.onExhausted('balance');
        break;
      case 'blocked':
        _finish();
        callbacks.onTerminated('blocked');
        break;
      case 'no_session':
        if (_desired == _Desired.paused) {
          _phase = BillingEnginePhase.paused;
          _last = null;
          _pauseRetryTimer?.cancel();
          _pauseRetryTimer = null;
        } else {
          unawaited(_restart('no_session'));
        }
        break;
      default:
        _log('refused ${state.reason}');
    }
  }

  void _handleEnded(BillingServerState state) {
    final reason = state.endReason ?? '';
    print('[BILLING-DIAG] engine ended reason=$reason');
    _setGrace(false, null);
    switch (reason) {
      case 'balance':
      case 'grace_end':
        _finish();
        callbacks.onExhausted(reason);
        break;
      case 'superseded':
        _finish();
        callbacks.onTerminated('superseded');
        break;
      case 'blocked':
        _finish();
        callbacks.onTerminated('blocked');
        break;
      case 'normal':
        _finish();
        break;
      case 'partner_left':
      case 'covered':
        // 몫이 사라졌을 뿐 방은 계속된다. 새 세션을 열지 않고 알리기만 한다.
        _finish();
        callbacks.onShareEnded?.call(reason);
        break;
      default:
        // max_duration, lease_expired, pause_timeout, paused_in_grace …
        // A paused user must not get a new reservation until actual resume.
        if (_desired == _Desired.paused) {
          _phase = BillingEnginePhase.paused;
          _last = null;
          _pauseRetryTimer?.cancel();
          _pauseRetryTimer = null;
          callbacks.onRemaining(_baseDisplay);
        } else {
          unawaited(_restart(reason));
        }
    }
  }

  void _noteShare(String share) {
    if (share.isEmpty || share == _share) return;
    _share = share;
    callbacks.onShare?.call(share);
  }

  /// Duo: 방이 바뀌었다(상대 입장·이탈, 대신 내기, 통화 방식 확정) — 서버가 몫·배율을 다시 정한다.
  Future<void> refresh() {
    if (_desired == _Desired.stopped || !_alive) return Future<void>.value();
    final epoch = _epoch;
    return _exclusive(() async {
      if (!_alive || epoch != _epoch || !client.hasSession) return;
      try {
        final state = await client.refresh();
        if (!_alive || epoch != _epoch) return;
        _apply(state);
        if (_desired == _Desired.running && _phase == BillingEnginePhase.paused) {
          await _syncJob(epoch);
        }
      } on BillingClientException catch (e) {
        _log('refresh failed $e'); // 다음 하트비트의 힌트가 다시 알려 준다
      }
    });
  }

  void _finish() {
    _phase = BillingEnginePhase.ended;
    _desired = _Desired.stopped;
    _cancelTimers();
    _setAiBlocked(false);
  }

  Future<void> _restart(String why) async {
    if (!_alive || _desired == _Desired.stopped) return;
    final epochAtStart = _epoch;
    final now = _nowMs();
    _restartTimes.removeWhere((t) => now - t > 60000);
    if (_restartTimes.length >= maxRestartsPerMinute) {
      _log('restart limit reached ($why)');
      _finish();
      callbacks.onTerminated('restart_failed');
      return;
    }
    _restartTimes.add(now);
    _log('silent restart ($why)');
    final wasPaused = _desired == _Desired.paused;
    // 그 사이 사용자가 방을 나갔다면(종료) 되살리지 않는다.
    if (epochAtStart != _epoch) return;
    final outcome = await start(mode: _mode, tier: _tier);
    if (wasPaused && outcome == EngineStartOutcome.started) unawaited(pause());
    switch (outcome) {
      case EngineStartOutcome.started:
      case EngineStartOutcome.cancelled:
      case EngineStartOutcome.notBillable:
      case EngineStartOutcome.roomNotReady:
        break;
      case EngineStartOutcome.insufficientBalance:
        _finish();
        callbacks.onExhausted('balance');
        break;
      case EngineStartOutcome.otherDeviceActive:
        _finish();
        callbacks.onTerminated('other_device');
        break;
      case EngineStartOutcome.blocked:
        _finish();
        callbacks.onTerminated('blocked');
        break;
      case EngineStartOutcome.needsLogin:
      case EngineStartOutcome.denied:
      case EngineStartOutcome.unsupported:
        _finish();
        callbacks.onTerminated('restart_failed');
        break;
      case EngineStartOutcome.failed:
        _phase = BillingEnginePhase.active; // _goOffline이 상태를 정한다
        _goOffline();
        break;
    }
  }

  // ── 정지·재개 ───────────────────────────────────────────────────────────
  /// 앱의 의도를 먼저 정지로 바꾸고(즉시 화면 정지), 서버에는 진행 중인 호출이
  /// 끝난 뒤 차례로 반영한다. 호출이 실패해도 서버가 임대 만료까지만 과금한다.
  Future<void> pause() {
    print('[BILLING-DIAG] engine.pause phase=$_phase inGrace=$_inGrace');
    if (_desired == _Desired.stopped || !_alive) return Future<void>.value();
    _desired = _Desired.paused;
    if (_phase == BillingEnginePhase.active || _phase == BillingEnginePhase.offline) {
      _baseDisplay = displayRemaining();
      _baseAtMs = _nowMs();
      if (_phase == BillingEnginePhase.offline) _clearOfflineTimers(keepBlocked: true);
      _phase = BillingEnginePhase.paused;
    }
    _hbTimer?.cancel();
    final epoch = _epoch;
    return _exclusive(() => _syncJob(epoch));
  }

  /// 재개 의도를 적는다. 서버가 재개에 성공한 응답을 줄 때에만 active가 된다.
  Future<void> resume() {
    if (_desired == _Desired.stopped || !_alive) return Future<void>.value();
    _desired = _Desired.running;
    _pauseRetryTimer?.cancel();
    _pauseRetryTimer = null;
    final epoch = _epoch;
    if (!client.hasSession && _phase == BillingEnginePhase.paused) {
      return _restart('resume_after_pause');
    }
    return _exclusive(() async {
      if (_phase == BillingEnginePhase.offline) {
        await _recoverJob(epoch);
      } else {
        await _syncJob(epoch);
      }
    });
  }

  void _clearOfflineTimers({bool keepBlocked = false}) {
    _retryTimer?.cancel();
    _retryTimer = null;
    _offlineDeadline?.cancel();
    _offlineDeadline = null;
    if (!keepBlocked) _setAiBlocked(false);
  }

  /// 서버 상태를 앱이 원하는 상태에 맞춘다.
  Future<void> _syncJob(int epoch) async {
    if (!_alive || epoch != _epoch || !client.hasSession) return;
    final last = _last;
    if (last == null || last.isEnded) return;
    if (_desired == _Desired.paused && !last.isPaused) {
      try {
        final state = await client.pause();
        if (!_alive || epoch != _epoch) return;
        _apply(state);
      } on BillingClientException catch (e) {
        _log('pause failed $e');
        _schedulePauseRetry(epoch);
      }
    } else if (_desired == _Desired.running &&
        (last.isPaused || _phase == BillingEnginePhase.paused)) {
      // Even a last-known active state can hide a successful pause whose
      // response was lost. Resume is idempotent on the server.
      try {
        final state = await client.resume();
        if (!_alive || epoch != _epoch) return;
        _onReachable();
        _apply(state);
        if (_phase == BillingEnginePhase.active) _startHeartbeat(state.heartbeatSeconds);
      } on BillingClientException catch (e) {
        _log('resume failed $e');
        if (!_alive || epoch != _epoch) return;
        _phase = BillingEnginePhase.active;
        _goOffline();
      }
    }
  }

  void _schedulePauseRetry(int epoch) {
    if (!_alive || epoch != _epoch || _desired != _Desired.paused ||
        serverPauseConfirmed || !serverMayBeCharging) return;
    _pauseRetryTimer?.cancel();
    _pauseRetryTimer = Timer(offlineRetry, () {
      _pauseRetryTimer = null;
      if (!_alive || epoch != _epoch || _desired != _Desired.paused) return;
      unawaited(_exclusive(() => _syncJob(epoch)).catchError((Object error) {
        _log('pause retry error $error');
      }));
    });
  }

  // ── 구간 정산 · 종료 ────────────────────────────────────────────────────
  Future<bool> rollSegment() {
    return _exclusive(() async {
      if (!_alive || !isRunning || !client.hasSession) return true; // 정산할 것이 없다
      try {
        return await client.roll();
      } on BillingClientException catch (e) {
        _log('roll failed $e');
        return false;
      }
    });
  }

  void setIdentifiers({String? roomId, String? historyId}) =>
      client.setContext(roomId: roomId, historyId: historyId);

  void clearIdentifiers() => client.clearContext();

  /// 배율(음성 등급)이 바뀌었다 — 세션의 배율은 시작 때 정해지므로 새 구간으로 연다.
  Future<void> changeTier(String tier) async {
    // Duo의 등급은 서버가 방을 보고 정한다(요청 등급은 시작 때만 쓴다).
    if (tier == _tier || !isRunning || _mode == 'duo') {
      _tier = tier;
      return;
    }
    final wasPaused = _desired == _Desired.paused;
    await end();
    final outcome = await start(mode: _mode, tier: tier);
    if (outcome == EngineStartOutcome.started && wasPaused) await pause();
  }

  /// 종료는 모든 것에 우선한다: 즉시 앱 상태를 비우고, 진행 중인 호출의 응답은
  /// 버리며, 서버에는 호출이 끝난 뒤 종료를 보낸다(응답을 잃어도 임대 만료가 정리).
  Future<void> end() {
    final wasRunning = isRunning;
    final hadSession = wasRunning || client.hasSession;
    _epoch++;
    _desired = _Desired.stopped;
    _cancelTimers();
    _phase = BillingEnginePhase.idle;
    if (_alive) {
      _setGrace(false, null);
      _setAiBlocked(false);
    }
    if (!hadSession) return Future<void>.value();
    return _exclusive(() async {
      if (!client.hasSession) return;
      try {
        await client.end();
      } on BillingClientException catch (e) {
        _log('end failed $e');
      }
    });
  }

  /// 로그아웃·계정 전환: 이 엔진의 응답이 더는 화면에 닿지 않게 끊고 로컬 표를 지운다.
  Future<void> detachAndForget() async {
    _alive = false;
    _epoch++;
    _desired = _Desired.stopped;
    _cancelTimers();
    _phase = BillingEnginePhase.idle;
    await client.forgetLocally();
  }

  void _cancelTimers() {
    _hbTimer?.cancel();
    _hbTimer = null;
    _pauseRetryTimer?.cancel();
    _pauseRetryTimer = null;
    _clearOfflineTimers(keepBlocked: true);
  }

  void dispose() {
    _alive = false;
    _epoch++;
    _cancelTimers();
  }
}
