import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '/custom_code/services/duo_invite_localization.dart';
import '/custom_code/services/duo_buddy_localization.dart';
import '/custom_code/services/duo_board_push_service.dart';
import '/custom_code/services/duo_board_service.dart';
import '/custom_code/services/duo_board_host_presence.dart';
import '/custom_code/services/duo_board_topic_translation.dart';
import '/custom_code/services/origin_language_session.dart'
    show koreanLanguageDisplayName;

class DuoBoardComposeDraft {
  const DuoBoardComposeDraft({
    required this.roomId,
    required this.historyPath,
    required this.mode,
    required this.directLanguage,
  });

  final String roomId;
  final String historyPath;
  final String mode;
  final String directLanguage;
}

Future<DuoBoardClaim?> showDuoBoardSheet(
  BuildContext context, {
  DuoBoardComposeDraft? composeDraft,
  bool showInactivePosts = false,
  Future<bool> Function()? beforeGuestAction,
  Future<bool> Function()? beforeGuestWrite,
}) async {
  await DuoBoardService.ensureParticipantIdentity();
  if (!context.mounted) return null;
  return showModalBottomSheet<DuoBoardClaim>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF14171D),
    builder: (_) => DuoBoardSheet(
      composeDraft: composeDraft,
      showInactivePosts: showInactivePosts,
      beforeGuestAction: beforeGuestAction,
      beforeGuestWrite: beforeGuestWrite,
    ),
  );
}

/// 방금 올린 글에 고른 푸시 받기 시간(0=끄기). 올린 뒤 안내 문구가 읽는다.
int duoBoardLastPostedPushHours = 0;
DateTimeRange? duoBoardLastPostedPushSchedule;

Future<bool> showDuoBoardComposer(
  BuildContext context, {
  required String roomId,
  required String historyPath,
  required String mode,
  required String directLanguage,
  Future<String?> Function()? beforePublish,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF171A21),
    builder: (_) => _DuoBoardComposer(
      roomId: roomId,
      historyPath: historyPath,
      directLanguage: directLanguage,
      beforePublish: beforePublish,
    ),
  );
  return saved == true;
}

/// 서버가 `details.reason`으로 알려 준 거절 이유를 화면 언어로 바꾼다.
/// 모르는 이유면 null — 부르는 쪽이 원래 문구를 쓴다.
String? duoBoardErrorText(
    DuoInviteCopy copy, FirebaseFunctionsException error) {
  final details = error.details;
  final reason = details is Map ? details['reason']?.toString() : null;
  switch (reason) {
    case 'topic_rejected':
      return copy['topicRejected'];
    case 'one_post_per_guest':
      return copy['onePostOnly'];
    case 'daily_guest_limit':
      return copy['dailyGuestLimit'];
    case 'guest_daily_limit_personal':
      return copy['guestDailyLimitPersonal'];
    case 'host_daily_limit':
      return copy['hostDailyLimit'];
    case 'promo_closed':
      return copy['promoClosed'];
    case 'suspended':
      return copy['boardSuspended'];
    case 'requester_no_time':
      return WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
              'ko'
          ? '남은 이용 시간이 없어요.'
          : 'You have no time remaining.';
    case 'host_no_time':
      return WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
              'ko'
          ? '초대자의 남은 이용 시간이 없어요.'
          : 'The host has no time remaining.';
  }
  return null;
}

/// 푸시 받기를 골랐으면 알림 권한과 토큰을 먼저 챙긴다. 권한이 없으면 0으로
/// 낮추고 안내한다 — 알림이 안 뜨는 폰으로 요청을 보내면 요청자가 헛되이 기다린다.
Future<int> duoBoardEnsurePushHours(BuildContext context, int hours) async {
  if (hours <= 0) return 0;
  var enabled = false;
  try {
    enabled = await DuoBoardPushService.enableForCurrentUser()
        .timeout(const Duration(seconds: 20));
  } catch (error) {
    debugPrint('[DuoBoard] push enable failed: $error');
  }
  if (enabled) return hours;
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(DuoBuddyCopy.forSystemLocale()['pushDenied'])));
  }
  return 0;
}

bool _pushCopyIsKorean(BuildContext context) =>
    View.of(context).platformDispatcher.locale.languageCode == 'ko';

const _deviceTimeZoneChannel = MethodChannel('stealthvox/device_time_zone');

Future<String?> _deviceTimeZoneId() async {
  try {
    return await _deviceTimeZoneChannel.invokeMethod<String>('getTimeZoneId');
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

String _timeZoneName(String? id, bool korean) {
  if (id == 'Asia/Seoul' || id == 'ROK') {
    return korean ? '한국 표준시' : 'Korea Standard Time';
  }
  final city = id?.split('/').last.replaceAll('_', ' ');
  if (city != null && city.isNotEmpty) return city;
  return DateTime.now().timeZoneName;
}

String _utcOffset(DateTime time) {
  final minutes = time.timeZoneOffset.inMinutes;
  final sign = minutes < 0 ? '-' : '+';
  final hoursText = (minutes.abs() ~/ 60).toString().padLeft(2, '0');
  final minutesText = (minutes.abs() % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hoursText:$minutesText';
}

Future<DateTimeRange?> _pickPushSchedule(BuildContext context) async {
  final id = await _deviceTimeZoneId();
  if (!context.mounted) return null;
  final korean = _pushCopyIsKorean(context);
  final zoneName = _timeZoneName(id, korean);
  final zoneHeader = korean ? '내 시간대: $zoneName' : 'Your time zone: $zoneName';
  var now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    helpText: zoneHeader,
    initialDate: now,
    firstDate: now,
    lastDate: now.add(const Duration(days: 30)),
  );
  if (date == null || !context.mounted) return null;
  final start = await showTimePicker(
    context: context,
    helpText: korean
        ? '$zoneHeader\n참여를 받기 시작하는 시각'
        : '$zoneHeader\nStart accepting requests',
    initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
  );
  if (start == null || !context.mounted) return null;
  final end = await showTimePicker(
    context: context,
    helpText: korean
        ? '$zoneHeader\n참여를 마감하는 시각'
        : '$zoneHeader\nStop accepting requests',
    initialTime: TimeOfDay(hour: (start.hour + 2) % 24, minute: start.minute),
  );
  if (end == null || !context.mounted) return null;
  final startsAt =
      DateTime(date.year, date.month, date.day, start.hour, start.minute);
  var endsAt = DateTime(date.year, date.month, date.day, end.hour, end.minute);
  if (endsAt.isBefore(startsAt)) {
    final nextDay = DateTime(date.year, date.month, date.day + 1);
    endsAt = DateTime(
        nextDay.year, nextDay.month, nextDay.day, end.hour, end.minute);
  }
  now = DateTime.now();
  if (!startsAt.isAfter(now) ||
      !endsAt.isAfter(startsAt) ||
      endsAt.difference(startsAt) > const Duration(hours: 24) ||
      startsAt.difference(now) > const Duration(days: 30)) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(_pushCopyIsKorean(context)
          ? '30일 이내의 미래 시작 시각과 종료 시각을 골라 주세요.'
          : 'Choose a future start within 30 days and a later end time.'),
    ));
    return null;
  }
  return DateTimeRange(start: startsAt, end: endsAt);
}

String duoBoardPushSlotText(BuildContext context, DateTimeRange range) {
  final l10n = MaterialLocalizations.of(context);
  final start = range.start.toLocal();
  final end = range.end.toLocal();
  final startOffset = _utcOffset(start);
  final endOffset = _utcOffset(end);
  String fmt(DateTime time) => '${l10n.formatShortDate(time)} '
      '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
  if (startOffset == endOffset) {
    return '${fmt(start)} ~ ${fmt(end)} ($startOffset)';
  }
  return '${fmt(start)} ($startOffset) ~ ${fmt(end)} ($endOffset)';
}

DateTimeRange? _postPushSchedule(Map<String, dynamic> data) {
  final start = data['pushStartsAt'];
  final end = data['pushUntil'];
  if (start is! Timestamp || end is! Timestamp || end.compareTo(start) <= 0)
    return null;
  return DateTimeRange(start: start.toDate(), end: end.toDate());
}

bool _boardPostAvailable(Map<String, dynamic> data, DateTime now) {
  if (data['noResponseHiddenAt'] != null ||
      data['active'] != true ||
      data['state'] == 'reserved' ||
      data['ownerPaused'] == true) return false;
  final slot = _postPushSchedule(data);
  return slot == null
      ? data['discoverable'] == true
      : !now.isBefore(slot.start) && now.isBefore(slot.end);
}

/// 푸시 받기 시간 풀다운(끄기·1·2·4·8시간).
class DuoBoardPushHoursPicker extends StatelessWidget {
  const DuoBoardPushHoursPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.schedule,
    this.onSchedule,
    this.enabled = true,
  });

  static const _scheduleChoice = -1;
  final int value;
  final ValueChanged<int> onChanged;
  final DateTimeRange? schedule;
  final VoidCallback? onSchedule;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final copy = DuoBuddyCopy.forSystemLocale();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          const Icon(Icons.notifications_active_outlined,
              color: Color(0xFF52D4C3), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(copy['pushFor'],
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
          DropdownButton<int>(
            value: schedule == null ? value : _scheduleChoice,
            dropdownColor: const Color(0xFF232833),
            style: const TextStyle(color: Colors.white, fontSize: 14),
            underline: const SizedBox.shrink(),
            items: [
              for (final hours in DuoBoardService.pushHourChoices)
                DropdownMenuItem(value: hours, child: Text(copy.hours(hours))),
              if (onSchedule != null)
                DropdownMenuItem(
                  value: _scheduleChoice,
                  child: Text(_pushCopyIsKorean(context)
                      ? '날짜·시간 예약'
                      : 'Schedule date and time'),
                ),
            ],
            onChanged: !enabled
                ? null
                : (next) {
                    if (next == _scheduleChoice) {
                      onSchedule?.call();
                    } else if (next != null) {
                      onChanged(next);
                    }
                  },
          ),
        ]),
        Text(copy['pushHint'],
            style: const TextStyle(
                color: Colors.white54, fontSize: 11, height: 1.35)),
      ],
    );
  }
}

bool duoBoardPostIsVisible(
  Map<String, dynamic> data, {
  required bool mine,
  required DateTime now,
  required bool showInactivePosts,
}) {
  final slot = _postPushSchedule(data);
  if (slot != null && !now.isBefore(slot.end)) return false;
  if (mine) return true;
  if (data['active'] != true ||
      data['noResponseHiddenAt'] != null ||
      data['state'] == 'reserved') return false;
  if (slot != null) return data['ownerPaused'] != true;
  return _boardPostAvailable(data, now) || showInactivePosts;
}

int duoBoardComparePostsByAvailability(
  Map<String, dynamic> a,
  Map<String, dynamic> b,
  String aId,
  String bId,
  DateTime now,
) {
  (int, int) rank(Map<String, dynamic> data) {
    final slot = _postPushSchedule(data);
    if (_boardPostAvailable(data, now)) {
      final pushEnd = data['pushUntil'];
      final end = slot?.end ?? (pushEnd is Timestamp ? pushEnd.toDate() : null);
      if (end != null && now.isBefore(end)) {
        return (0, end.millisecondsSinceEpoch);
      }
      // Open-ended, currently available posts follow ones that are ending soon.
      return (1, 0);
    }
    if (slot != null &&
        now.isBefore(slot.start) &&
        data['active'] == true &&
        data['ownerPaused'] != true &&
        data['state'] != 'reserved' &&
        data['noResponseHiddenAt'] == null) {
      return (2, slot.start.millisecondsSinceEpoch);
    }
    return (3, 0);
  }

  final (aGroup, aTime) = rank(a);
  final (bGroup, bTime) = rank(b);
  final byGroup = aGroup.compareTo(bGroup);
  if (byGroup != 0) return byGroup;
  final byWindow = aTime.compareTo(bTime);
  if (byWindow != 0) return byWindow;

  // Posting time only breaks ties within the same availability priority.

  int createdMillis(Map<String, dynamic> data) {
    final value = data['createdAt'];
    if (value is Timestamp) return value.millisecondsSinceEpoch;
    if (value is DateTime) return value.millisecondsSinceEpoch;
    return 0;
  }

  final byCreated = createdMillis(b).compareTo(createdMillis(a));
  return byCreated != 0 ? byCreated : aId.compareTo(bId);
}

class _DuoBoardComposer extends StatefulWidget {
  const _DuoBoardComposer({
    required this.roomId,
    required this.historyPath,
    required this.directLanguage,
    this.beforePublish,
  });

  final String roomId;
  final String historyPath;
  final String directLanguage;
  final Future<String?> Function()? beforePublish;

  @override
  State<_DuoBoardComposer> createState() => _DuoBoardComposerState();
}

class _DuoBoardComposerState extends State<_DuoBoardComposer> {
  final DuoInviteCopy copy = DuoInviteCopy.forSystemLocale();
  final TextEditingController topic = TextEditingController();
  int pushHours = DuoBoardService.defaultPushHours;
  DateTimeRange? pushSchedule;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    topic.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final value = topic.text.trim();
    if (value.length < 2) {
      setState(() => error = copy['topicMinimum']);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final failure = await widget.beforePublish?.call();
      if (!mounted) return;
      if (failure != null) {
        setState(() {
          saving = false;
          error = failure;
        });
        return;
      }
      final schedule = pushSchedule;
      final hours = await duoBoardEnsurePushHours(
          context, schedule == null ? pushHours : 1);
      if (!mounted) return;
      if (schedule != null && hours == 0) {
        setState(() => saving = false);
        return;
      }
      // Presence is best-effort. A slow/unavailable Realtime
      // Database must not prevent the Firestore post itself
      // from being created.
      try {
        await DuoBoardHostPresence.instance
            .ensureOnline()
            .timeout(const Duration(seconds: 5));
      } on TimeoutException {
        debugPrint('[DuoBoard] host presence timed out before publish');
      } catch (presenceError) {
        debugPrint(
            '[DuoBoard] host presence unavailable before publish: $presenceError');
      }
      final originLanguage = widget.directLanguage.trim().isEmpty
          ? duoBoardViewerLanguage()
          : widget.directLanguage.trim();
      final postId = await DuoBoardService.publishPost(
          roomId: widget.roomId,
          historyPath: widget.historyPath,
          topic: value,
          // Orig. is the language the host will speak in
          // the Duo call, not the phone's UI language.
          topicLanguage: originLanguage,
          mode: 'interpreter',
          directLanguage: '',
          availability: 'request',
          pushHours: schedule == null ? hours : 0,
          pushSchedule: schedule);
      debugPrint('[DuoBoard] post published: $postId pushHours=$hours');
      duoBoardLastPostedPushHours = schedule == null ? hours : 0;
      duoBoardLastPostedPushSchedule = schedule;
      if (mounted) Navigator.pop(context, true);
    } on FirebaseFunctionsException catch (publishError) {
      debugPrint('[DuoBoard] post publish failed: '
          '${publishError.code} ${publishError.details}');
      unawaited(DuoBoardHostPresence.instance.postEnded());
      if (!mounted) return;
      setState(() {
        saving = false;
        error = duoBoardErrorText(copy, publishError) ?? copy['postFailed'];
      });
    } catch (publishError) {
      debugPrint('[DuoBoard] post publish failed: $publishError');
      unawaited(DuoBoardHostPresence.instance.postEnded());
      if (!mounted) return;
      setState(() {
        saving = false;
        error = copy['postFailed'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 푸시 시간 줄이 들어오며 키보드가 올라오면 "게시하기"가 내비게이션 바
    // 밑에 깔렸다(11-01 실기기). 아래 시스템 영역을 비키고, 모자라면 스크롤한다.
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            22, 22, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(copy['composerTitle'],
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          TextField(
            controller: topic,
            autofocus: true,
            maxLength: 80,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: copy['topic'],
              hintText: copy['topicHint'],
              errorText: error,
              filled: true,
              fillColor: const Color(0xFF232833),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          DuoBoardPushHoursPicker(
            value: pushHours,
            schedule: pushSchedule,
            enabled: !saving,
            onChanged: (hours) => setState(() {
              pushHours = hours;
              pushSchedule = null;
            }),
            onSchedule: () async {
              final selected = await _pickPushSchedule(context);
              if (mounted && selected != null) {
                setState(() => pushSchedule = selected);
              }
            },
          ),
          if (pushSchedule != null)
            Text(
              duoBoardPushSlotText(context, pushSchedule!),
              style: const TextStyle(color: Colors.white70),
            ),
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saving ? null : _publish,
                child: Text(saving ? copy['posting'] : copy['post']),
              )),
        ]),
      ),
    );
  }
}

class DuoBoardSheet extends StatefulWidget {
  const DuoBoardSheet({
    super.key,
    this.composeDraft,
    this.showInactivePosts = false,
    this.beforeGuestAction,
    this.beforeGuestWrite,
  });

  final DuoBoardComposeDraft? composeDraft;
  final bool showInactivePosts;
  final Future<bool> Function()? beforeGuestAction;
  final Future<bool> Function()? beforeGuestWrite;
  @override
  State<DuoBoardSheet> createState() => _DuoBoardSheetState();
}

class _DuoBoardSheetState extends State<DuoBoardSheet> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _postsStream;
  String? _claiming;
  String? _error;
  final Map<String, bool> _pendingVisibility = {};
  Timer? _pushBoundaryTimer;
  DateTime? _nextPushBoundary;
  DuoInviteCopy get _copy => DuoInviteCopy.forSystemLocale();

  @override
  void initState() {
    super.initState();
    _postsStream = DuoBoardService.watchPosts();
    // Purely local: no polling of Firestore. Rebuild only at a window boundary.
    _pushBoundaryTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final boundary = _nextPushBoundary;
      if (mounted && boundary != null && !DateTime.now().isBefore(boundary)) {
        setState(() => _nextPushBoundary = null);
      }
    });
  }

  @override
  void dispose() {
    _pushBoundaryTimer?.cancel();
    super.dispose();
  }

  bool _showIntroWriteButton(bool hasOwnActivePost) =>
      widget.beforeGuestWrite != null &&
      widget.composeDraft == null &&
      FirebaseAuth.instance.currentUser != null &&
      !hasOwnActivePost;

  bool _checkingGuestLanguages = false;

  Future<bool> _checkGuestLanguages(Future<bool> Function()? check) async {
    if (check == null) {
      return true;
    }
    if (_checkingGuestLanguages) return false;
    _checkingGuestLanguages = true;
    try {
      return await check();
    } finally {
      _checkingGuestLanguages = false;
    }
  }

  Future<void> _startGuestHost() async {
    if (!await _checkGuestLanguages(widget.beforeGuestWrite) || !mounted) {
      return;
    }
    Navigator.pop(context, const DuoBoardClaim.startGuestHost());
  }

  void _retryPosts() {
    if (!mounted) return;
    setState(() {
      _postsStream = DuoBoardService.watchPosts();
      _error = null;
    });
  }

  Future<void> _writePost() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _error = _copy['loginOnly']);
      return;
    }
    final draft = widget.composeDraft;
    if (draft == null || draft.mode != 'interpreter') {
      setState(() => _error = _copy['writeFromRoom']);
      return;
    }
    final posted = await showDuoBoardComposer(
      context,
      roomId: draft.roomId,
      historyPath: draft.historyPath,
      mode: draft.mode,
      directLanguage: draft.directLanguage,
    );
    if (posted && mounted) {
      setState(() => _error = null);
    }
  }

  Future<void> _selectPost(String postId, String availability) async {
    if (_claiming != null ||
        !await _checkGuestLanguages(widget.beforeGuestAction) ||
        !mounted ||
        _claiming != null) return;
    setState(() {
      _claiming = postId;
      _error = null;
    });
    DatabaseReference? presence;
    final attemptId = DuoBoardService.createRequestAttemptId();
    DuoBoardService.awaitingOwnRequest = true;
    try {
      presence = await DuoBoardService.startWaitingPresence(attemptId);
      final ticket = await DuoBoardService.requestPost(postId, attemptId);
      if (!mounted) return;
      final claim = await showDialog<DuoBoardClaim>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DuoWaitingDialog(
          requestId: ticket.requestId,
          attemptId: attemptId,
          presence: presence!,
          viaPush: ticket.viaPush,
          expiresAtMillis: ticket.expiresAtMillis,
        ),
      );
      if (claim != null && mounted) {
        Navigator.pop(context, claim);
        return;
      }
      if (mounted) setState(() => _claiming = null);
    } on FirebaseFunctionsException catch (error) {
      debugPrint('[DuoBoard] request failed: ${error.code} ${error.message}');
      await presence?.remove();
      if (mounted) {
        setState(() {
          _claiming = null;
          // 서버 문구(한국어 고정)는 쓰지 않는다. 폰 언어 문구만 보인다.
          _error = duoBoardErrorText(_copy, error) ?? _copy['requestFailed'];
        });
      }
    } catch (error) {
      debugPrint('[DuoBoard] request failed: $error');
      await presence?.remove();
      if (mounted) {
        setState(() {
          _claiming = null;
          _error = availability == 'now'
              ? _copy['claimFailed']
              : _copy['requestFailed'];
        });
      }
    } finally {
      DuoBoardService.awaitingOwnRequest = false;
    }
  }

  Future<void> _withdrawPost(String postId) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
                title: Text(_copy['deleteTitle']),
                content: Text(_copy['deleteBody']),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(d, false),
                      child: Text(_copy['cancel'])),
                  FilledButton(
                      onPressed: () => Navigator.pop(d, true),
                      child: Text(_copy['deleteConfirm']))
                ]));
    if (ok != true || !mounted) return;
    setState(() => _claiming = postId);
    try {
      await DuoBoardService.withdrawPost(postId);
      await DuoBoardHostPresence.instance.postEnded();
    } on FirebaseFunctionsException catch (error) {
      // 서버 문구는 한국어 고정이라 쓰지 않는다. 화면 언어 문구를 쓴다.
      debugPrint('[DuoBoard] withdraw failed: ${error.code} ${error.message}');
      if (mounted) setState(() => _error = _copy['deleteFailed']);
    } catch (_) {
      if (mounted) setState(() => _error = _copy['deleteFailed']);
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  Future<void> _editPushSchedule(String postId) async {
    final schedule = await _pickPushSchedule(context);
    if (schedule == null || !mounted) return;
    if (await duoBoardEnsurePushHours(context, 1) == 0 || !mounted) return;
    setState(() {
      _claiming = postId;
      _error = null;
    });
    try {
      await DuoBoardService.setPushWindow(postId, 0, schedule: schedule);
    } on FirebaseFunctionsException catch (error) {
      if (mounted)
        setState(() => _error = error.message ?? _copy['visibilityFailed']);
    } catch (_) {
      if (mounted) setState(() => _error = _copy['visibilityFailed']);
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  /// 꺼진 내 글을 켤 때 푸시 받기 시간을 다시 고른다. null이면 취소.
  Future<int?> _askPushHours() {
    var hours = DuoBoardService.defaultPushHours;
    return showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF171A21),
          content: DuoBoardPushHoursPicker(
            value: hours,
            onChanged: (next) => setDialogState(() => hours = next),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_copy['cancel']),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, hours),
              child: Text(_copy['activatePost']),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _togglePostVisibility(
      String postId, bool currentlyVisible) async {
    int pushHours = 0;
    if (!currentlyVisible) {
      final picked = await _askPushHours();
      if (picked == null || !mounted) return;
      pushHours = await duoBoardEnsurePushHours(context, picked);
      if (!mounted) return;
    }
    DuoBoardHostPresence.instance.postVisibilityChanged();
    final nextVisible = !currentlyVisible;
    setState(() {
      _claiming = postId;
      _error = null;
      _pendingVisibility[postId] = nextVisible;
    });
    try {
      if (!currentlyVisible) {
        try {
          await DuoBoardHostPresence.instance
              .ensureOnline()
              .timeout(const Duration(seconds: 3));
        } catch (error) {
          debugPrint('[DuoBoard] presence refresh before activation: $error');
        }
      }
      if (pushHours > 0) {
        // 시간을 켜면 서버가 글도 함께 활성으로 켠다.
        await DuoBoardService.setPushWindow(postId, pushHours);
      } else {
        await DuoBoardService.setPostVisibility(
          postId,
          enabled: nextVisible,
          cancelSchedule: true,
        );
      }
      Future<void>.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          setState(() => _pendingVisibility.remove(postId));
        }
      });
    } on FirebaseFunctionsException catch (error) {
      if (mounted) {
        debugPrint(
            '[DuoBoard] visibility update failed: ${error.code} ${error.message}');
        setState(() {
          _pendingVisibility.remove(postId);
          _error = _copy['visibilityFailed'];
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pendingVisibility.remove(postId);
          _error = _copy['visibilityFailed'];
        });
      }
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(children: [
          const SizedBox(height: 12),
          Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99))),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: Row(children: [
                const Icon(Icons.forum_outlined, color: Color(0xFF52D4C3)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_copy['boardTitle'],
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ),
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                      _pushCopyIsKorean(context)
                          ? '이야기해 보고 싶은 주제를 골라 보세요.'
                          : 'Pick a topic you would like to talk about.',
                      style: const TextStyle(color: Colors.white54)))),
          if (_error != null)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(_error!,
                    style: const TextStyle(color: Color(0xFFFCA5A5)))),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _postsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_copy['loadFailed'],
                            style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _retryPosts,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(_copy['retry']),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allDocs = snapshot.data!.docs;
                final now = DateTime.now();
                DateTime? nextBoundary;
                for (final doc in allDocs) {
                  final data = doc.data();
                  final slot = _postPushSchedule(data);
                  final pushEnd = data['pushUntil'];
                  final boundaries = slot != null
                      ? [slot.start, slot.end]
                      : [if (pushEnd is Timestamp) pushEnd.toDate()];
                  for (final boundary in boundaries) {
                    if (now.isBefore(boundary) &&
                        (nextBoundary == null ||
                            boundary.isBefore(nextBoundary))) {
                      nextBoundary = boundary;
                    }
                  }
                }
                _nextPushBoundary = nextBoundary;
                final uid = FirebaseAuth.instance.currentUser?.uid;
                final docs = allDocs.where((doc) {
                  final data = doc.data();
                  return duoBoardPostIsVisible(
                    data,
                    mine: data['ownerUid'] == uid,
                    now: now,
                    showInactivePosts: widget.showInactivePosts,
                  );
                }).toList();
                docs.sort((a, b) => duoBoardComparePostsByAvailability(
                    a.data(), b.data(), a.id, b.id, now));
                final hasOwnActivePost = allDocs.any((doc) {
                  final data = doc.data();
                  final slot = _postPushSchedule(data);
                  return data['ownerUid'] == uid &&
                      (slot == null || now.isBefore(slot.end));
                });
                final showIntroWrite = _showIntroWriteButton(hasOwnActivePost);
                final canWriteFromRoom =
                    widget.composeDraft?.mode == 'interpreter' &&
                        !hasOwnActivePost;

                return Column(
                  children: [
                    if (showIntroWrite || canWriteFromRoom)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _claiming != null
                                ? null
                                : (showIntroWrite
                                    ? _startGuestHost
                                    : _writePost),
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: Text(_pushCopyIsKorean(context)
                                ? '초대글 쓰기'
                                : 'Write an invitation'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF2D8F83),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: docs.isEmpty
                          ? Center(
                              child: Text(_copy['empty'],
                                  style:
                                      const TextStyle(color: Colors.white54)),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: docs.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final doc = docs[index];
                                final data = doc.data();
                                final mine = data['ownerUid'] == uid;
                                final pendingVisibility =
                                    _pendingVisibility[doc.id];
                                // Show availability confirmed by the server;
                                // login recovery may still be in progress.
                                final available = pendingVisibility ??
                                    _boardPostAvailable(data, now);
                                final slot = _postPushSchedule(data);
                                final noResponseHidden =
                                    data['noResponseHiddenAt'] != null;
                                final scheduleIsPending = slot != null &&
                                    now.isBefore(slot.end) &&
                                    !noResponseHidden &&
                                    data['ownerPaused'] != true;
                                final reserved = data['state'] == 'reserved';
                                final canManage = mine && _claiming == null;
                                return DuoBoardInviteCard(
                                  key: ValueKey(doc.id),
                                  data: data,
                                  now: now,
                                  mine: mine,
                                  available: available,
                                  busy: !mine && _claiming == doc.id,
                                  onRequest:
                                      !mine && available && _claiming == null
                                          ? () => _selectPost(doc.id, 'request')
                                          : null,
                                  onToggle: canManage && !reserved
                                      ? () => _togglePostVisibility(doc.id,
                                          available || scheduleIsPending)
                                      : null,
                                  onSchedule: canManage && !reserved
                                      ? () => _editPushSchedule(doc.id)
                                      : null,
                                  onDelete: canManage
                                      ? () => _withdrawPost(doc.id)
                                      : null,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ]),
      );
}

class DuoBoardInviteCard extends StatelessWidget {
  const DuoBoardInviteCard({
    super.key,
    required this.data,
    required this.now,
    required this.mine,
    required this.available,
    this.busy = false,
    this.onRequest,
    this.onToggle,
    this.onSchedule,
    this.onDelete,
  });

  final Map<String, dynamic> data;
  final DateTime now;
  final bool mine;
  final bool available;
  final bool busy;
  final VoidCallback? onRequest;
  final VoidCallback? onToggle;
  final VoidCallback? onSchedule;
  final VoidCallback? onDelete;

  String _moment(BuildContext context, DateTime value, bool korean) {
    final l10n = MaterialLocalizations.of(context);
    final date = value.toLocal();
    final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(date));
    if (DateUtils.isSameDay(date, now)) return time;
    if (DateUtils.isSameDay(date, DateTime(now.year, now.month, now.day + 1))) {
      return korean ? '내일 $time' : 'Tomorrow $time';
    }
    return '${l10n.formatShortDate(date)} $time';
  }

  @override
  Widget build(BuildContext context) {
    final korean = _pushCopyIsKorean(context);
    final copy = DuoInviteCopy.forSystemLocale();
    final source = data['topicLanguage']?.toString().trim() ?? '';
    final language = source.isEmpty
        ? (korean ? '미설정' : 'Not set')
        : (korean ? koreanLanguageDisplayName(source) : source);
    final slot = _postPushSchedule(data);
    final noResponse = data['noResponseHiddenAt'] != null;
    final reserved = data['state'] == 'reserved';
    final scheduled = slot != null &&
        now.isBefore(slot.end) &&
        data['ownerPaused'] != true &&
        !noResponse &&
        !reserved;
    final upcoming = scheduled && now.isBefore(slot.start);
    final pushEnd = data['pushUntil'];
    final endsAt =
        slot?.end ?? (pushEnd is Timestamp ? pushEnd.toDate() : null);
    String timeText;
    if (available && endsAt != null && now.isBefore(endsAt)) {
      final time = _moment(context, endsAt, korean);
      final offset = _utcOffset(endsAt.toLocal());
      timeText =
          korean ? '지금부터 ${time}까지 · $offset' : 'Now until $time · $offset';
    } else if (available) {
      timeText = korean ? '지금 통화 가능' : 'Available now';
    } else if (slot != null && !noResponse) {
      timeText = duoBoardPushSlotText(context, slot);
    } else {
      timeText = reserved
          ? (korean ? '연결 중' : 'Connecting')
          : (korean ? '지금은 통화할 수 없어요' : 'Unavailable now');
    }
    final requestText = available
        ? (korean ? '지금 대화 요청' : 'Request a call now')
        : upcoming
            ? (korean ? '예약 대기' : 'Waiting to open')
            : (korean ? '요청할 수 없음' : 'Requests unavailable');
    return Card(
      color: const Color(0xFF202530),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TranslatedBoardTopic(
              text: data['topic']?.toString() ?? '',
              sourceLanguage: source,
              color: Colors.white,
            ),
            if (duoBoardNeedsTranslation(
              sourceLanguage: source,
              targetLanguage: duoBoardViewerLanguage(),
            ))
              const Text('Powered by Google Translate',
                  style: TextStyle(color: Colors.white38, fontSize: 8)),
            const SizedBox(height: 8),
            Text(
                korean
                    ? '대화 언어: $language'
                    : 'Conversation language: $language',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            if (mine) ...[
              const SizedBox(height: 4),
              Text(timeText,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
            if (mine && noResponse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  korean
                      ? '정해진 시간 안에 응답이 없어 초대글을 게시판에서 내렸어요.'
                      : 'Your invitation was hidden after no response.',
                  style:
                      const TextStyle(color: Color(0xFFFBBF24), fontSize: 11),
                ),
              ),
            const SizedBox(height: 8),
            if (mine)
              Wrap(children: [
                IconButton(
                  tooltip: available || scheduled
                      ? copy['deactivatePost']
                      : copy['activatePost'],
                  onPressed: onToggle,
                  icon: Icon(
                      available || scheduled
                          ? Icons.toggle_on
                          : Icons.toggle_off,
                      color:
                          available ? const Color(0xFF22C55E) : Colors.white54),
                ),
                IconButton(
                  tooltip: korean ? '날짜·시간 예약' : 'Schedule date and time',
                  onPressed: onSchedule,
                  icon: const Icon(Icons.event_outlined),
                ),
                IconButton(
                  tooltip: copy['deletePost'],
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: const Color(0xFFFCA5A5),
                ),
              ])
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: available && !busy ? onRequest : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16734D),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF303640),
                    disabledForegroundColor: const Color(0xFFC4C8D0),
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(requestText, textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TranslatedBoardTopic extends StatelessWidget {
  const _TranslatedBoardTopic({
    required this.text,
    required this.sourceLanguage,
    required this.color,
  });

  final String text;
  final String sourceLanguage;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final targetLanguage = duoBoardViewerLanguage();
    return FutureBuilder<String>(
      initialData: text,
      future: DuoBoardTopicTranslation.translate(
        text: text,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
      ),
      builder: (_, snapshot) => Text(
        snapshot.data ?? text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 14,
          height: 1.3,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DuoWaitingDialog extends StatefulWidget {
  const _DuoWaitingDialog({
    required this.requestId,
    required this.attemptId,
    required this.presence,
    this.viaPush = false,
    this.expiresAtMillis = 0,
  });

  final String requestId;
  final String attemptId;
  final DatabaseReference presence;

  /// 초대자 앱이 꺼져 있어 알림으로 불렀다. 서버가 더 오래 기다린다.
  final bool viaPush;
  final int expiresAtMillis;

  @override
  State<_DuoWaitingDialog> createState() => _DuoWaitingDialogState();
}

class _DuoWaitingDialogState extends State<_DuoWaitingDialog> {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  Timer? _timer;
  bool _resolved = false;
  bool _deadlineReached = false;

  void _closeWithNotice(String message) {
    if (!mounted || _resolved) return;
    _resolved = true;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.pop(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  String _unansweredCopy() => _pushCopyIsKorean(context)
      ? '초대자가 응답하지 않아 요청이 종료됐어요. 다른 초대에 참여해 보세요.'
      : 'The host did not respond. You can try another invitation.';

  Future<void> _finalizeDeadline() async {
    if (!mounted || _resolved) return;
    _deadlineReached = true;
    Map<String, dynamic>? result;
    try {
      result = await DuoBoardService.expireRequest(widget.requestId);
    } catch (_) {
      // If the phone is offline, the server sweep can still finalize the request.
    }
    if (!mounted || _resolved) return;
    final status = result?['status'];
    if (status == 'matched' &&
        result?['roomId'] is String &&
        result?['ownerUid'] is String) {
      _resolved = true;
      Navigator.pop(
          context,
          DuoBoardClaim(
            roomId: result!['roomId'] as String,
            ownerUid: result['ownerUid'] as String,
          ));
      return;
    }
    if (status == 'busy') {
      _closeWithNotice(DuoInviteCopy.forSystemLocale()['hostBusy']);
    } else if (status == 'timeout') {
      _closeWithNotice(_unansweredCopy());
    } else {
      _closeWithNotice(_pushCopyIsKorean(context)
          ? '응답 확인 시간이 끝났어요. 다른 초대에 참여해 보세요.'
          : 'The wait is over. You can try another invitation.');
    }
  }

  @override
  void initState() {
    super.initState();
    _subscription =
        DuoBoardService.watchRequest(widget.requestId).listen((snap) {
      final data = snap.data();
      if (!mounted || _resolved) return;
      if (data?['attemptId']?.toString() != widget.attemptId) return;
      final status = data?['status']?.toString();
      if (status == 'matched') {
        _resolved = true;
        Navigator.pop(
          context,
          DuoBoardClaim(
            roomId: data?['roomId']?.toString() ?? '',
            ownerUid: data?['ownerUid']?.toString() ?? '',
          ),
        );
      } else if (status == 'busy' ||
          status == 'timeout' ||
          status == 'expired' ||
          status == 'cancelled') {
        final copy = DuoInviteCopy.forSystemLocale();
        _closeWithNotice(status == 'busy'
            ? copy['hostBusy']
            : status == 'timeout'
                ? _unansweredCopy()
                : copy['hostNoResponse']);
      }
    });
    // 서버 만료 시각에 5초를 더 준다(시계 차이). 값이 없는 옛 서버면 35초.
    final untilExpiry =
        widget.expiresAtMillis - DateTime.now().millisecondsSinceEpoch;
    final wait = widget.expiresAtMillis > 0
        ? (untilExpiry < -5000
            ? Duration.zero
            : Duration(milliseconds: untilExpiry + 5000))
        : const Duration(seconds: 35);
    _timer = Timer(wait, () => unawaited(_finalizeDeadline()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    unawaited(widget.presence.onDisconnect().cancel());
    unawaited(widget.presence.remove());
    if (!_resolved && !_deadlineReached) {
      unawaited(
          DuoBoardService.cancelRequest(widget.requestId, widget.attemptId));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = DuoInviteCopy.forSystemLocale();
    return AlertDialog(
      title: Text(copy['requestSent']),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          Text(widget.viaPush
              ? DuoBuddyCopy.forSystemLocale()['pushSent']
              : copy['waitingShort']),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(copy['cancelWaiting']),
        ),
      ],
    );
  }
}
