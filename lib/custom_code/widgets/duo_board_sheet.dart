import 'dart:async';
import '/custom_code/services/ai_board_display_copy.dart';

import '/app_state.dart';
import '/custom_code/actions/billing_ticker.dart';
import '/custom_code/services/ai_board_invite.dart';
import '/custom_code/services/ai_duo_member_balance.dart';
import '/custom_code/services/duo_board_preference.dart';
import '/custom_code/services/taste_trial.dart';
import '/custom_code/services/duo_guest_access.dart';
import '/custom_code/services/guest_funnel.dart';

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
import '/custom_code/services/system_ui_language.dart';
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
  GuestFunnelSource? funnelSource,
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
      funnelSource: funnelSource,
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
  final copy = DuoInviteCopy.forSystemLocale();
  final zoneName = _timeZoneName(id, _pushCopyIsKorean(context));
  final zoneHeader = copy['boardTimeZone'].replaceAll('{zone}', zoneName);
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
    helpText: '$zoneHeader\n${copy['boardStartRequests']}',
    initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
  );
  if (start == null || !context.mounted) return null;
  final end = await showTimePicker(
    context: context,
    helpText: '$zoneHeader\n${copy['boardStopRequests']}',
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
      content: Text(copy['boardScheduleInvalid']),
    ));
    return null;
  }
  return DateTimeRange(start: startsAt, end: endsAt);
}

String duoBoardPushSlotText(DateTimeRange range) {
  final start = range.start.toLocal();
  final end = range.end.toLocal();
  final startOffset = _utcOffset(start);
  final endOffset = _utcOffset(end);
  String clock(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  String dateTime(DateTime time) => '${time.month}/${time.day} ${clock(time)}';
  if (startOffset != endOffset) {
    return '${dateTime(start)} ($startOffset)~${dateTime(end)} ($endOffset)';
  }
  final endText = DateUtils.isSameDay(start, end) ? clock(end) : dateTime(end);
  return '${dateTime(start)}~$endText ($startOffset)';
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
                DropdownMenuItem(
                  value: hours,
                  child: Text(hours == 0
                      ? (_pushCopyIsKorean(context) ? '앱을 켜 둔 동안' : 'While app is open')
                      : copy.hours(hours)),
                ),
              if (onSchedule != null)
                DropdownMenuItem(
                  value: _scheduleChoice,
                  child: Text(DuoInviteCopy.forSystemLocale()['boardSchedule']),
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

(int, int) _humanBoardRank(Map<String, dynamic> data, DateTime now, {bool? available}) {
  final slot = _postPushSchedule(data);
  if (available ?? _boardPostAvailable(data, now)) {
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

(int, int) duoBoardAiAvailabilityRank(AiBoardInvite card, DateTime now) {
  if (card.canCallAt(now)) {
    final endTime = card.endsAt;
    return endTime != null ? (0, endTime.millisecondsSinceEpoch) : (1, 0);
  }
  final startTime = card.startsAt;
  if (startTime != null && now.isBefore(startTime)) {
    return (2, startTime.millisecondsSinceEpoch);
  }
  return (3, 0);
}

int duoBoardCompareAvailability((int, int) a, (int, int) b) {
  final byGroup = a.$1.compareTo(b.$1);
  return byGroup != 0 ? byGroup : a.$2.compareTo(b.$2);
}

int duoBoardComparePostsByAvailability(
  Map<String, dynamic> a,
  Map<String, dynamic> b,
  String aId,
  String bId,
  DateTime now,
) {
  final byAvailability = duoBoardCompareAvailability(
      _humanBoardRank(a, now), _humanBoardRank(b, now));
  if (byAvailability != 0) return byAvailability;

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
  int pushHours = 0;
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
                setState(() {
                  pushSchedule = selected;
                  pushHours = 0;
                });
              }
            },
          ),
          if (pushSchedule != null)
            Text(
              duoBoardPushSlotText(pushSchedule!),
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
    this.funnelSource,
  });

  final DuoBoardComposeDraft? composeDraft;
  final bool showInactivePosts;
  final Future<bool> Function()? beforeGuestAction;
  final Future<bool> Function()? beforeGuestWrite;
  final GuestFunnelSource? funnelSource;
  @override
  State<DuoBoardSheet> createState() => _DuoBoardSheetState();
}

class _DuoBoardSheetState extends State<DuoBoardSheet> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _postsStream;
  String? _claiming;
  String? _error;
  Timer? _pushBoundaryTimer;
  DateTime? _nextPushBoundary;
  List<AiBoardInvite> _aiInvites = const [];
  Timer? _aiRefresh;
  bool _refreshingAi = false;
  bool get _ko => View.of(context).platformDispatcher.locale.languageCode == 'ko';

  Future<void> _refreshAiInvites() async {
    if (_refreshingAi) return;
    _refreshingAi = true;
    try {
      final cards = await AiBoardInvites.list();
      if (mounted) setState(() => _aiInvites = cards);
    } finally {
      _refreshingAi = false;
    }
  }

  Future<void> _showGuestAccess(DuoGuestAccess access) async {
    if (!mounted) return;
    final copy = TasteTrialCopy.forSystemLocale();
    if (access == DuoGuestAccess.unavailable) {
      setState(() => _error = copy['failed']);
      return;
    }
    final exhausted = access == DuoGuestAccess.exhausted;
    final login = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(exhausted
            ? (_ko ? '무료 통화 시간을 모두 사용했어요' : 'Free call time used up')
            : (_ko ? '기존 계정으로 로그인해 주세요' : 'Log in to your existing account')),
        content: Text(exhausted
            ? (_ko ? '듀오콜을 계속 이용하려면 로그인해 주세요.'
                   : 'Log in to continue using Duo Call.')
            : (_ko ? '이 기기에서는 새 무료 체험을 시작할 수 없어요.'
                   : 'This device is not eligible for a new free trial.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(MaterialLocalizations.of(dialogContext).closeButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(copy['login']!),
          ),
        ],
      ),
    );
    if (login == true && mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, const DuoBoardClaim.toLogin());
    }
  }

  Future<bool> _canJoinAsGuest(User? user) async {
    if (user == null) {
      await _showGuestAccess(DuoGuestAccess.loginRequired);
      return false;
    }
    if (!user.isAnonymous) return true;
    DuoGuestAccess access;
    int? verifiedSeconds;
    if (TasteTrial.active) {
      final account = await FirebaseFirestore.instance.collection('users')
          .doc(user.uid).get(const GetOptions(source: Source.server));
      final data = account.data();
      final quota = data?['tasteTrialQuota'];
      verifiedSeconds = (data?['remainingTime'] as num?)?.toInt();
      final reservation = data?['activeBillingSessionId'];
      access = classifyDuoGuestAccess(
        confirmed: data != null && (reservation == null || reservation == ''),
        totalSeconds: verifiedSeconds,
        talkSeconds: quota is Map && quota['version'] == 1
            ? (quota['talk'] as num?)?.toInt() : null,
      );
    } else {
      final trial = await TasteTrial.start(
        funnelSource: widget.funnelSource ?? GuestFunnelSource.inApp,
      );
      access = classifyDuoGuestAccess(
        reason: trial.deviceUsed ? 'device_used' : trial.reason,
        confirmed: trial.granted || trial.resumed,
        totalSeconds: trial.remainingSeconds,
        talkSeconds: trial.talkSeconds,
      );
      verifiedSeconds = trial.remainingSeconds;
    }
    if (!mounted) return false;
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      await _showGuestAccess(DuoGuestAccess.loginRequired);
      return false;
    }
    if (access == DuoGuestAccess.allowed) {
      if (verifiedSeconds != null) {
        FFAppState().remainingTime = verifiedSeconds;
        FFAppState().remainingTimeLoaded = true;
        BillingTicker.instance.remainingSecondsNotifier.value = verifiedSeconds;
      }
      return true;
    }
    await _showGuestAccess(access);
    return false;
  }

  Future<void> _openAiInvite(AiBoardInvite card) async {
    if (!mounted || _claiming != null || !card.canCallAt(DateTime.now())) return;
    setState(() { _claiming = 'ai'; _error = null; });
    DuoBoardPreference.record(event: 'invite_open', kind: 'ai',
      language: card.locale, topic: card.topic);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (!await _canJoinAsGuest(user) || !mounted) return;
      if (user?.isAnonymous == true) {
        BillingTicker.instance.start();
        BillingTicker.instance.pause();
      }
      if (user?.isAnonymous == false) {
        final ownerUid = user!.uid;
        final balance = await loadAiDuoMemberBalance(
          ownerUid: ownerUid,
          currentUid: () => FirebaseAuth.instance.currentUser?.uid,
          fetchFromServer: () async {
            final account = await FirebaseFirestore.instance
                .collection('users').doc(ownerUid)
                .get(const GetOptions(source: Source.server));
            return account.data()?['remainingTime'];
          },
        );
        if (!mounted) return;
        if (balance == null) {
          setState(() => _error = _ko
              ? '남은 시간을 확인하지 못했어요. 다시 시도해 주세요.'
              : 'Could not check your remaining time. Please try again.');
          return;
        }
        FFAppState().remainingTime = balance;
        FFAppState().remainingTimeLoaded = true;
        BillingTicker.instance.remainingSecondsNotifier.value = balance;
        if (balance == 0) {
          showBillingBlockedNotice(context);
          return;
        }
      }
      if (user == null || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      if (!mounted || !guardBillingEntry(context)) return;
      final session = await AiBoardInvites.start(card);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        unawaited(AiBoardInvites.finish(session));
        if (mounted) await _showGuestAccess(DuoGuestAccess.loginRequired);
        return;
      }
      Navigator.pop(context, DuoBoardClaim.startAi(session));
    } catch (_) {
      if (mounted) {
        setState(() => _error = _ko ? '이 초대는 지금 시작할 수 없어요.' :
            'This invitation is unavailable right now.');
        unawaited(_refreshAiInvites());
      }
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  Widget _aiInviteCard(AiBoardInvite card) {
    final canCall = card.canCallAt(DateTime.now());
    final display = localizeAiBoardInvite(
      uiLanguage: View.of(context).platformDispatcher.locale.languageCode,
      slot: card.slot, revision: card.revision, callLocale: card.locale,
      title: card.title, opener: card.opener, available: card.available,
      decorateTitle: false,
    );
    return DuoBoardAiInviteCard(
      key: ValueKey('ai-${card.slot}'),
      title: display.title,
      conversationLanguage: _copy.boardConversationLanguage(
        _copy.boardLanguageName(card.language),
      ),
      canCall: canCall,
      availabilityText: "${_ko ? 'AI 대화' : 'AI conversation'} · "
          "${_copy[canCall ? 'boardAvailableNow' : card.startsAt?.isAfter(DateTime.now()) == true ? 'boardWaitingToOpen' : 'boardUnavailableNow']}",
      onTap: canCall && _claiming == null ? () => _openAiInvite(card) : null,
    );
  }

  DuoInviteCopy get _copy {
    final locale = View.maybeOf(context)?.platformDispatcher.locale;
    return locale == null
        ? DuoInviteCopy.forSystemLocale()
        : DuoInviteCopy.forLocaleCode(locale.languageCode);
  }

  @override
  void initState() {
    super.initState();
    _postsStream = DuoBoardService.watchPosts();
    final source = widget.funnelSource;
    if (source != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        DuoBoardPreference.record(event: 'board_view', kind: 'unknown');
        if (FirebaseAuth.instance.currentUser?.isAnonymous == true) {
          GuestFunnel.record(GuestFunnelEvent.boardOpen, source);
        }
        unawaited(_refreshAiInvites());
        _aiRefresh = Timer.periodic(const Duration(minutes: 1),
            (_) => unawaited(_refreshAiInvites()));
      });
    }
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
    _aiRefresh?.cancel();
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

  Future<void> _selectPost(String postId, String availability, String language) async {
    if (!mounted || _claiming != null || _checkingGuestLanguages) return;
    setState(() {
      _claiming = postId;
      _error = null;
    });
    DatabaseReference? presence;
    var waiting = false;
    try {
      if (widget.funnelSource != null) {
        DuoBoardPreference.record(event: 'invite_open', kind: 'human', language: language);
      }
      if (!await _checkGuestLanguages(widget.beforeGuestAction) || !mounted) return;
      if (widget.funnelSource != null &&
          !await _canJoinAsGuest(FirebaseAuth.instance.currentUser)) return;
      if (!mounted) return;
      final attemptId = DuoBoardService.createRequestAttemptId();
      DuoBoardService.awaitingOwnRequest = true;
      waiting = true;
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
        Navigator.pop(context, DuoBoardClaim(
          roomId: claim.roomId, ownerUid: claim.ownerUid,
          humanInviteLanguage: widget.funnelSource == null ? null : language,
        ));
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
      if (waiting) DuoBoardService.awaitingOwnRequest = false;
      if (mounted && _claiming != null) setState(() => _claiming = null);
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


  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .88,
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
                      _copy.boardGuide,
                      style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.35)))),
          if (_aiInvites.isNotEmpty)
            Padding(
               padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
               child: Text(_ko
                   ? '게시판이 활성화될 때까지 AI의 초대글이 섞여 있을 수 있습니다.'
                   : 'Some invitations are from AI while this board grows.',
                   style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.35)),
             ),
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
                final entries = <({int order, (int, int) rank,
                    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
                    AiBoardInvite? ai})>[];
                for (final doc in docs) {
                  entries.add((order: entries.length,
                    rank: _humanBoardRank(doc.data(), now), doc: doc, ai: null));
                }
                for (final ai in _aiInvites) {
                  if (ai.endsAt?.isAfter(now) == false) continue;
                  entries.add((order: entries.length,
                    rank: duoBoardAiAvailabilityRank(ai, now), doc: null, ai: ai));
                }
                entries.sort((a, b) {
                  final byAvailability = duoBoardCompareAvailability(a.rank, b.rank);
                  return byAvailability != 0 ? byAvailability : a.order.compareTo(b.order);
                });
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
                            label: Text(_copy.boardWriteInvitation),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF2D8F83),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: entries.isEmpty
                           ? Center(
                              child: Text(_copy['empty'],
                                  style:
                                      const TextStyle(color: Colors.white54)),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: entries.length,
                               separatorBuilder: (_, __) =>
                                   const SizedBox(height: 10),
                               itemBuilder: (_, index) {
                                 final entry = entries[index];
                                 final ai = entry.ai;
                                 if (ai != null) return _aiInviteCard(ai);
                                 final doc = entry.doc!;
                                final data = doc.data();
                                final mine = data['ownerUid'] == uid;
                                final available = _boardPostAvailable(data, now);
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
                                          ? () => _selectPost(doc.id, 'request',
                                               data['topicLanguage']?.toString() ?? '')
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

/// Uses the same card padding and title/language sizes as a regular invite.
class DuoBoardAiInviteCard extends StatelessWidget {
  const DuoBoardAiInviteCard({
    super.key,
    required this.title,
    required this.conversationLanguage,
    required this.canCall,
    required this.availabilityText,
    this.onTap,
  });

  final String title;
  final String conversationLanguage;
  final bool canCall;
  final String availabilityText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFF202530),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canCall ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        conversationLanguage,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _BoardCallAvailability(text: availabilityText, canCall: canCall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (canCall) const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
          ),
        ),
      );
}

class _BoardCallAvailability extends StatelessWidget {
  const _BoardCallAvailability({required this.text, required this.canCall});
  final String text;
  final bool canCall;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (canCall) ...[
            const Icon(
              Icons.circle,
              key: ValueKey('duo-board-available-light'),
              size: 8,
              color: Color(0xFF22C55E),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(text,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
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
    this.onDelete,
  });

  final Map<String, dynamic> data;
  final DateTime now;
  final bool mine;
  final bool available;
  final bool busy;
  final VoidCallback? onRequest;
  final VoidCallback? onDelete;

  String _moment(BuildContext context, DateTime value, DuoInviteCopy copy) {
    final l10n = MaterialLocalizations.of(context);
    final date = value.toLocal();
    final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(date));
    if (DateUtils.isSameDay(date, now)) return time;
    if (DateUtils.isSameDay(date, DateTime(now.year, now.month, now.day + 1))) {
      return copy['boardTomorrow'].replaceAll('{time}', time);
    }
    return '${l10n.formatShortDate(date)} $time';
  }

  @override
  Widget build(BuildContext context) {
    final locale = View.of(context).platformDispatcher.locale.languageCode;
    final korean = locale == 'ko';
    final targetLanguage = systemUiLanguageNameForCode(locale);
    final copy = DuoInviteCopy.forLanguage(targetLanguage);
    final source = data['topicLanguage']?.toString().trim() ?? '';
    final language = source.isEmpty
        ? copy['boardLanguageNotSet']
        : (korean
            ? koreanLanguageDisplayName(source)
            : copy.boardLanguageName(source));
    final slot = _postPushSchedule(data);
    final noResponse = data['noResponseHiddenAt'] != null;
    final reserved = data['state'] == 'reserved';
    final scheduled = slot != null &&
        now.isBefore(slot.end) &&
        data['ownerPaused'] != true &&
        !noResponse &&
        !reserved;
    final upcoming = scheduled && now.isBefore(slot.start);
    final canCallNow = available && !reserved &&
        (slot == null || (scheduled && !upcoming));
    final pushEnd = data['pushUntil'];
    final endsAt =
        slot?.end ?? (pushEnd is Timestamp ? pushEnd.toDate() : null);
    String timeText;
    if (canCallNow && slot != null) {
      timeText = duoBoardPushSlotText(slot);
    } else if (canCallNow && endsAt != null && now.isBefore(endsAt)) {
      final time = _moment(context, endsAt, copy);
      final offset = _utcOffset(endsAt.toLocal());
      timeText = copy.boardUntil(time, offset);
    } else if (canCallNow) {
      timeText = copy['boardAvailableNow'];
    } else if (slot != null && !noResponse) {
      final times = duoBoardPushSlotText(slot);
      final paused = data['ownerPaused'] == true;
      final label = paused
          ? (korean ? '예약 꺼짐' : 'Reservation off')
          : copy['boardWaitingToOpen'];
      timeText = upcoming || paused ? '$label · $times' : times;
    } else {
      timeText = reserved
          ? copy['boardConnecting'] : copy['boardUnavailableNow'];
    }
    final requestText = canCallNow
        ? copy['boardRequestNow']
        : upcoming
            ? copy['boardWaitingToOpen']
            : copy['boardRequestsUnavailable'];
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
              targetLanguage: targetLanguage,
              color: Colors.white,
            ),
            if (duoBoardNeedsTranslation(
              sourceLanguage: source,
              targetLanguage: targetLanguage,
            ))
              const Text('Powered by Google Translate',
                  style: TextStyle(color: Colors.white38, fontSize: 8)),
            const SizedBox(height: 8),
            Text(
                copy.boardConversationLanguage(language),
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            if (mine) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: _BoardCallAvailability(
                      text: timeText,
                      canCall: canCallNow,
                    ),
                  ),
                  IconButton(
                    tooltip: copy['deletePost'],
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: const Color(0xFFFCA5A5),
                  ),
                ],
              ),
            ],
            if (mine && noResponse)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  copy['boardHiddenAfterNoResponse'],
                  style:
                      const TextStyle(color: Color(0xFFFBBF24), fontSize: 11),
                ),
              ),
            if (!mine) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canCallNow && !busy ? onRequest : null,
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
    required this.targetLanguage,
    required this.color,
  });

  final String text;
  final String sourceLanguage;
  final String targetLanguage;
  final Color color;

  @override
  Widget build(BuildContext context) {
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

  String _unansweredCopy() => DuoInviteCopy.forSystemLocale()['boardTryAnother'];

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
      _closeWithNotice(DuoInviteCopy.forSystemLocale()['boardWaitExpired']);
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
