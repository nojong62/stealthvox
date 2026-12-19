// ====================================================================
// 🍬 [TASTE] 맛보기 — 가입 전에 1시간 써 보기 (2026-12-10 실장님)
// --------------------------------------------------------------------
//   · 인트로 '맛보기' → 언어 고르기 팝업 → 익명 계정에 1시간(서버
//     `taste_trial.js`, 가입 보너스와 같은 1시간·폰당 한 번).
//   · 대화방·Duo·공부방을 합쳐 그 시간으로 쓴다. Duo에서도 자기 몫을 낸다.
//   · 대화방을 나갈 때 [공부방에서 연습] / [그만하기].
//       그만하기  → 안내 없이 대화를 지운다.
//       공부방    → 연습은 회원과 같다. 공부방을 나갈 때 안내 팝업:
//                   로그인(새로 가입)하면 그 대화가 남고, 나가면 지운다.
//   · 판정은 "지금 익명 + 맛보기를 시작한 그 uid"다. 가입하면 익명이 풀려
//     저절로 맛보기가 끝난다(uid는 그대로라 대화와 남은 시간이 이어진다).
//   · 문구는 전부 폰 시스템 언어다(아직 앱 언어를 고르기 전이다).
// ====================================================================

import 'dart:async';
import 'guest_funnel.dart';
import 'dart:ui' show PlatformDispatcher;

import 'package:android_id/android_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '/app_state.dart';
import '/components/social_login_modal.dart';

/// 서버 `startTasteTrial`의 답.
class TasteStartResult {
  const TasteStartResult({
    required this.remainingSeconds,
    this.granted = false,
    this.resumed = false,
    this.deviceUsed = false,
    this.talkSeconds,
    this.reason,
  });

  final int remainingSeconds;
  final bool granted;
  final bool resumed;

  /// 이 폰은 맛보기나 가입 보너스를 이미 받았다.
  final bool deviceUsed;
  final int? talkSeconds;
  final String? reason;
}

/// 대화방을 나갈 때 고른 것.
enum TasteExitChoice { studyRoom, later, quit }

class TasteTrial {
  TasteTrial._();

  static const duoEndedAtField = 'taste_duo_ended_at';
  static const duoOpenedAtField = 'taste_duo_opened_at';
  static const duoStudyWindow = Duration(hours: 72);

  static bool canOpenDuoStudy(Object? endedAt, DateTime now) =>
      endedAt is Timestamp && now.isBefore(endedAt.toDate().add(duoStudyWindow));

  static bool isDeferredDuo(Object? endedAt, DateTime now) =>
      canOpenDuoStudy(endedAt, now);


  /// 지금 맛보기 중인가.
  static bool get active {
    final user = FirebaseAuth.instance.currentUser;
    final uid = FFAppState().tasteTrialUid;
    return user != null && user.isAnonymous && uid.isNotEmpty && user.uid == uid;
  }

  static String _quotaKey(String uid, String field) =>
      'taste_trial_split_${uid}_$field';

  static String? get _splitUid {
    try {
      if (!active) return null;
      final uid = FirebaseAuth.instance.currentUser!.uid;
      return FFAppState().prefs.getBool(_quotaKey(uid, 'enabled')) == true
          ? uid
          : null;
    } catch (_) {
      return null;
    }
  }

  static bool get splitActive => _splitUid != null;

  static String? bucketForMode(String mode) => switch (mode) {
        'duo' || 'circle_talk' || 'scenario_talk' => 'talk',
        'history' || 'history_keepers' || 'history_list' => 'study',
        _ => null,
      };

  // Cache for local presentation only. The server authorizes all sessions.
  static int? updateQuotaPresentation(String mode, int seconds) {
    final uid = _splitUid;
    final bucket = bucketForMode(mode);
    if (uid == null || bucket == null) return null;
    final remaining = seconds.clamp(0, 1800);
    final prefs = FFAppState().prefs;
    unawaited(prefs.setInt(_quotaKey(uid, bucket), remaining));
    final other = bucket == 'study' ? 'talk' : 'study';
    return remaining + (prefs.getInt(_quotaKey(uid, other)) ?? 0);
  }

  static String? quotaNotice(String reason) {
    if (reason != 'trial_talk_used' && reason != 'trial_study_used') return null;
    final korean = PlatformDispatcher.instance.locale.languageCode == 'ko';
    if (FFAppState().remainingTime <= 0) {
      return TasteTrialCopy.forSystemLocale()['noTime'];
    }
    if (reason == 'trial_talk_used') {
      return korean ? '무료 통화 30분을 모두 썼어요. 남은 공부방 시간은 계속 쓸 수 있어요.'
          : 'Your 30 minutes of free calls are used up. You can still use your Study Room time.';
    }
    return korean ? '무료 공부방 30분을 모두 썼어요. 남은 통화 시간은 계속 쓸 수 있어요.'
        : 'Your 30 minutes in the Study Room are used up. You can still use your call time.';
  }

  /// 익명으로 들어가 서버에서 1시간을 받는다(이미 받았으면 남은 시간).
  /// 기기 ID를 못 읽거나 서버가 거절하면 예외를 던진다.
  static Future<TasteStartResult> start({
    required GuestFunnelSource funnelSource,
  }) async {
    GuestFunnel.record(GuestFunnelEvent.startPressed, funnelSource);
    try {
      final out = await _startImpl();
      if (out.remainingSeconds > 0 && (out.granted || out.resumed)) {
        GuestFunnel.record(
          out.granted ? GuestFunnelEvent.grantSuccess : GuestFunnelEvent.grantResumed,
          funnelSource,
        );
      } else {
        GuestFunnel.record(
          GuestFunnelEvent.grantFailure,
          funnelSource,
          failure: out.deviceUsed
              ? GuestFunnelFailure.deviceUsed
              : GuestFunnelFailure.ineligible,
        );
      }
      return out;
    } catch (error) {
      GuestFunnel.record(GuestFunnelEvent.grantFailure, funnelSource,
          failure: GuestFunnel.classify(error));
      rethrow;
    }
  }

  static Future<TasteStartResult> _startImpl() async {
    final deviceId = await const AndroidId().getId();
    if (deviceId == null || deviceId.isEmpty) {
      throw StateError('no_device_id');
    }
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    final user = auth.currentUser!;
    if (!user.isAnonymous) throw StateError('already_member');
    final result = await FirebaseFunctions.instanceFor(
      region: 'asia-northeast3',
    ).httpsCallable('startTasteTrial').call(<String, dynamic>{
      'deviceId': deviceId,
      'trialQuotaVersion': 1,
      'trialSplitNewOnlyVersion': 1,
    });
    final data = Map<String, dynamic>.from(result.data as Map);
    final split = data['trialQuota'];
    final out = TasteStartResult(
      reason: data['reason'] as String?,
      talkSeconds: split is Map && split['version'] == 1
          ? (split['talk'] as num?)?.toInt() : null,
      remainingSeconds: (data['remainingTime'] as num?)?.toInt() ?? 0,
      granted: data['granted'] == true,
      resumed: data['resumed'] == true,
      deviceUsed: data['reason'] == 'device_used',
    );
    if (out.granted || out.resumed) FFAppState().tasteTrialUid = user.uid;
    if (split is Map && split['version'] == 1) {
      final prefs = FFAppState().prefs;
      for (final bucket in ['talk', 'study']) {
        await prefs.setInt(_quotaKey(user.uid, bucket),
            ((split[bucket] as num?)?.toInt() ?? 0).clamp(0, 1800));
      }
      await prefs.setBool(_quotaKey(user.uid, 'enabled'), true);
    }
    debugPrint('[TASTE] start granted=${out.granted} resumed=${out.resumed} '
        'deviceUsed=${out.deviceUsed} remaining=${out.remainingSeconds}');
    return out;
  }

  /// 방 하나를 대사까지 지운다. 대사를 먼저, 방은 마지막에
  /// (`chat_history_list_master._deleteHistoryRoomDeep`와 같은 순서).
  static Future<void> deleteRoom(DocumentReference roomRef) async {
    try {
      const int chunk = 300;
      final messages = roomRef.collection('messages');
      while (true) {
        final snap = await messages.limit(chunk).get();
        if (snap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final d in snap.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
        if (snap.docs.length < chunk) break;
      }
      await roomRef.delete();
      debugPrint('[TASTE] room deleted ${roomRef.id}');
    } catch (e) {
      debugPrint('[TASTE] room delete failed ${e.runtimeType}');
    }
  }

  /// 맛보기 계정에 남은 지난 방을 모두 지운다. 맛보기를 다시 시작할 때 부른다 —
  /// 앱이 강제로 꺼지거나 시간이 다 돼 나간 방은 묻지 못한 채 남아 있다.
  /// 로그인 전 맛보기 자료는 남기지 않는다(2026-12-10 실장님).
  static Future<void> clearLeftoverRooms(String uid) async {
    try {
      final rooms = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('chat_history')
          .get();
      for (final room in rooms.docs) {
        if (isDeferredDuo(room.data()[duoEndedAtField], DateTime.now())) continue;
        await deleteRoom(room.reference);
      }
    } catch (e) {
      debugPrint('[TASTE] leftover clear failed ${e.runtimeType}');
    }
  }

  /// 짧은 안내 한 줄(화면 아래).
  static void showNotice(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  /// "맛보기 대화는 저장되지 않아 삭제됐어요" 안내.
  static void showDiscardedNotice(BuildContext context) =>
      showNotice(context, TasteTrialCopy.forSystemLocale()['discarded']!);

  /// 대화방을 나갈 때 묻는다. 바깥을 누르면 null(방에 그대로 남는다).
  static Future<TasteExitChoice?> askExitChoice(BuildContext context, {bool allowLater = false}) async {
    final copy = TasteTrialCopy.forSystemLocale();
    return showDialog<TasteExitChoice>(
      context: context,
      builder: (ctx) => _TasteDialog(
        title: copy['exitTitle']!,
        primaryLabel: copy['toStudy']!,
        onPrimary: () => Navigator.pop(ctx, TasteExitChoice.studyRoom),
        secondaryLabel: allowLater
            ? (PlatformDispatcher.instance.locale.languageCode == 'ko'
                ? '\ub098\uc911\uc5d0 \uc5f0\uc2b5\ud558\uae30 (72\uc2dc\uac04 \ub0b4)'
                : 'Practice later (within 72 hours)')
            : copy['quit']!,
        onSecondary: () => Navigator.pop(
            ctx, allowLater ? TasteExitChoice.later : TasteExitChoice.quit),
      ),
    );
  }

  /// 공부방을 나갈 때의 안내. 로그인해 이 방이 남으면 true.
  ///
  /// 바깥을 누르거나 로그인을 취소하면 안내를 다시 보여 준다 — 그냥 닫히면
  /// 사람이 고르지 않았는데 대화가 지워진다.
  static Future<bool> askKeepOnStudyLeave(BuildContext context) async {
    final copy = TasteTrialCopy.forSystemLocale();
    final uidBefore = FirebaseAuth.instance.currentUser?.uid;
    while (context.mounted) {
      final wantsLogin = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _TasteDialog(
          title: copy['leaveTitle']!,
          body: copy['leaveBody']!,
          primaryLabel: copy['login']!,
          onPrimary: () => Navigator.pop(ctx, true),
          secondaryLabel: copy['leave']!,
          onSecondary: () => Navigator.pop(ctx, false),
        ),
      );
      if (wantsLogin != true || !context.mounted) return false;
      final signedIn = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const SocialLoginModal(),
      );
      if (signedIn != true) continue;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.isAnonymous) continue;
      FFAppState().hasLinkedAccount = true;
      unawaited(markSignupDone());
      // 새로 가입하면 익명 계정이 그대로 회원이 되어 uid가 같다 = 대화가 남는다.
      // 기존 회원으로 로그인하면 uid가 바뀌어 맛보기 대화는 옮기지 않는다
      // (로그인 전 맛보기 자료는 증발, 2026-12-10 실장님) — 그렇다고 알린다.
      if (user.uid == uidBefore) return true;
      if (context.mounted) showNotice(context, copy['existingLogin']!);
      return false;
    }
    return false;
  }

  /// 회원이 쓰는 이 폰을 서버에 기록한다(그 폰에서는 맛보기가 안 열린다).
  /// 로비가 부른다. 계정·폰마다 한 번만 보내고, 실패하면 다음에 다시 보낸다.
  static Future<void> recordMemberDevice() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) return;
    final prefs = FFAppState().prefs;
    const key = 'taste_member_device_uid';
    if (prefs.getString(key) == user.uid) return;
    try {
      final deviceId = await const AndroidId().getId();
      if (deviceId == null || deviceId.isEmpty) return;
      final result = await FirebaseFunctions.instanceFor(
        region: 'asia-northeast3',
      ).httpsCallable('recordMemberDevice').call(<String, dynamic>{
        'deviceId': deviceId,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      // 보너스 판정 전(막 가입한 직후)이면 다음 로비 진입 때 다시 보낸다.
      if (data['reason'] != 'bonus_not_settled') {
        await prefs.setString(key, user.uid);
      }
    } catch (e) {
      debugPrint('[TASTE] member device record failed ${e.runtimeType}');
    }
  }

  /// 가입을 마쳤다고 서버에 알린다(`grantSignupBonus`). 이 폰은 이미 1시간을
  /// 받았으므로 0초이고, 앱이 재방문 회원을 가리는 표시만 남는다.
  static Future<void> markSignupDone() async {
    try {
      final deviceId = await const AndroidId().getId();
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('grantSignupBonus')
          .call<Map<String, dynamic>>({
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
      });
    } catch (e) {
      debugPrint('[TASTE] signup mark failed ${e.runtimeType}');
    }
  }
}

/// 맛보기 팝업의 생김새. 인트로와 같은 어두운 바탕 + 청록 강조.
class _TasteDialog extends StatelessWidget {
  const _TasteDialog({
    required this.title,
    this.body,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final String title;
  final String? body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  static const _teal = Color(0xFF52D4C3);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1A1C23),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFF1F2F5),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: 12),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFB7BAC3),
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 20),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: ElevatedButton(
                onPressed: onPrimary,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  // 인트로 버튼과 같은 옅은 청록 + 가는 테두리(2026-12-10 실장님).
                  backgroundColor: _teal.withValues(alpha: 0.08),
                  foregroundColor: const Color(0xFFE6E7EA),
                  shadowColor: Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(color: _teal.withValues(alpha: 0.32)),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: Text(
                  primaryLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFB7BAC3),
                ),
                child: Text(
                  secondaryLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 맛보기 문구. 폰 시스템 언어로 고르고, 없으면 영어.
class TasteTrialCopy {
  TasteTrialCopy._();

  static Map<String, String> forSystemLocale() {
    final code = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    return _copies[code] ?? _copies['en']!;
  }

  static const Map<String, Map<String, String>> _copies = {
    'en': {
      'button': 'Try it free',
      'pickTitle': 'Which languages?',
      'chatLang': 'Conversation language',
      'learnLang': 'Language to learn',
      'start': 'Start',
      'consent':
          'By starting, you agree to the Terms and confirm you are 14 or older.',
      'sameLang': 'Please choose two different languages.',
      'deviceUsed':
          'This phone has already received its free hour. Please log in.',
      'noTime': 'Your free hour is used up. Log in to keep going.',
      'failed': "Couldn't start. Please try again.",
      'exitTitle': 'Leave the conversation?',
      'toStudy': 'Practice in the Study Room',
      'quit': 'Stop here',
      'leaveTitle': 'This is a free trial',
      'leaveBody':
          'This content will be deleted. Sign up and use the app to keep your material.',
      'login': 'Log in',
      'leave': 'Leave',
      'existingLogin': 'You logged in to an existing account, so the trial conversation was not kept.',
      'discarded': 'The trial conversation was not saved and has been deleted.',
    },
    'ko': {
      'button': '맛보기',
      'pickTitle': '어떤 언어로 해 볼까요?',
      'chatLang': '대화 언어',
      'learnLang': '배울 언어',
      'start': '시작하기',
      'consent': '시작하면 이용약관에 동의하며, 만 14세 이상임을 확인합니다.',
      'sameLang': '서로 다른 두 언어를 골라 주세요.',
      'deviceUsed': '이 폰은 이미 무료 시간을 받았어요. 로그인해 주세요.',
      'noTime': '맛보기 시간을 모두 썼어요. 로그인하면 계속할 수 있어요.',
      'failed': '맛보기를 시작하지 못했어요. 다시 시도해 주세요.',
      'exitTitle': '대화를 마칠까요?',
      'toStudy': '공부방에서 연습',
      'quit': '그만하기',
      'leaveTitle': '맛보기 안내',
      'leaveBody':
          '지금 내용은 삭제됩니다. 새로 가입하고 이용하시면 자료가 남습니다.',
      'login': '로그인',
      'leave': '나가기',
      'existingLogin': '기존 계정으로 로그인해서 맛보기 대화는 남지 않았어요.',
      'discarded': '맛보기 대화는 저장되지 않아 삭제됐어요.',
    },
    'ja': {
      'button': 'お試し',
      'pickTitle': 'どの言語で試しますか？',
      'chatLang': '会話の言語',
      'learnLang': '学ぶ言語',
      'start': 'はじめる',
      'consent': 'はじめると利用規約に同意し、14歳以上であることを確認したことになります。',
      'sameLang': '異なる2つの言語を選んでください。',
      'deviceUsed': 'この端末はすでに無料時間を受け取っています。ログインしてください。',
      'noTime': 'お試し時間を使い切りました。ログインすると続けられます。',
      'failed': 'お試しを開始できませんでした。もう一度お試しください。',
      'exitTitle': '会話を終えますか？',
      'toStudy': '学習ルームで練習',
      'quit': 'やめる',
      'leaveTitle': 'お試し中です',
      'leaveBody':
          '今の内容は削除されます。新規登録してご利用いただくと、データが残ります。',
      'login': 'ログイン',
      'leave': '終了する',
      'existingLogin': '既存のアカウントでログインしたため、お試しの会話は残りませんでした。',
      'discarded': 'お試しの会話は保存されず、削除されました。',
    },
    'zh': {
      'button': '免费试用',
      'pickTitle': '用哪种语言试试？',
      'chatLang': '对话语言',
      'learnLang': '要学的语言',
      'start': '开始',
      'consent': '开始即表示同意使用条款，并确认您已满14岁。',
      'sameLang': '请选择两种不同的语言。',
      'deviceUsed': '这部手机已领取过免费时间，请登录。',
      'noTime': '试用时间已用完。登录后可以继续。',
      'failed': '无法开始试用，请重试。',
      'exitTitle': '结束对话吗？',
      'toStudy': '去学习室练习',
      'quit': '到此为止',
      'leaveTitle': '试用提示',
      'leaveBody':
          '当前内容将被删除。注册新账号后使用，资料会保留。',
      'login': '登录',
      'leave': '离开',
      'existingLogin': '您登录了已有账号，试用对话未保留。',
      'discarded': '试用对话未保存，已被删除。',
    },
    'es': {
      'button': 'Pruébalo gratis',
      'pickTitle': '¿Con qué idiomas?',
      'chatLang': 'Idioma de conversación',
      'learnLang': 'Idioma que aprendes',
      'start': 'Empezar',
      'consent':
          'Al empezar, aceptas los Términos y confirmas que tienes 14 años o más.',
      'sameLang': 'Elige dos idiomas distintos.',
      'deviceUsed':
          'Este teléfono ya recibió su hora gratis. Inicia sesión, por favor.',
      'noTime': 'Has usado tu hora gratis. Inicia sesión para continuar.',
      'failed': 'No se pudo empezar. Inténtalo de nuevo.',
      'exitTitle': '¿Salir de la conversación?',
      'toStudy': 'Practicar en la sala de estudio',
      'quit': 'Terminar',
      'leaveTitle': 'Es una prueba gratuita',
      'leaveBody':
          'Este contenido se borrará. Regístrate y usa la app para conservar tu material.',
      'login': 'Iniciar sesión',
      'leave': 'Salir',
      'existingLogin': 'Iniciaste sesión con una cuenta existente, así que la conversación de prueba no se conservó.',
      'discarded': 'La conversación de prueba no se guardó y se ha borrado.',
    },
    'fr': {
      'button': 'Essayer gratuitement',
      'pickTitle': 'Quelles langues ?',
      'chatLang': 'Langue de conversation',
      'learnLang': 'Langue à apprendre',
      'start': 'Commencer',
      'consent':
          'En commençant, vous acceptez les Conditions et confirmez avoir 14 ans ou plus.',
      'sameLang': 'Choisissez deux langues différentes.',
      'deviceUsed':
          'Ce téléphone a déjà reçu son heure gratuite. Veuillez vous connecter.',
      'noTime':
          'Votre heure gratuite est épuisée. Connectez-vous pour continuer.',
      'failed': 'Impossible de commencer. Veuillez réessayer.',
      'exitTitle': 'Quitter la conversation ?',
      'toStudy': 'S’entraîner dans la salle d’étude',
      'quit': 'Arrêter',
      'leaveTitle': 'Essai gratuit',
      'leaveBody':
          'Ce contenu sera supprimé. Inscrivez-vous et utilisez l’application pour conserver vos données.',
      'login': 'Se connecter',
      'leave': 'Quitter',
      'existingLogin': 'Vous vous êtes connecté à un compte existant : la conversation d’essai n’a pas été conservée.',
      'discarded': 'La conversation d’essai n’a pas été enregistrée et a été supprimée.',
    },
    'de': {
      'button': 'Kostenlos testen',
      'pickTitle': 'Welche Sprachen?',
      'chatLang': 'Gesprächssprache',
      'learnLang': 'Lernsprache',
      'start': 'Starten',
      'consent':
          'Mit dem Start stimmst du den Nutzungsbedingungen zu und bestätigst, mindestens 14 Jahre alt zu sein.',
      'sameLang': 'Bitte wähle zwei verschiedene Sprachen.',
      'deviceUsed':
          'Dieses Handy hat seine Gratisstunde bereits erhalten. Bitte melde dich an.',
      'noTime':
          'Deine Gratisstunde ist aufgebraucht. Melde dich an, um weiterzumachen.',
      'failed': 'Start fehlgeschlagen. Bitte versuche es erneut.',
      'exitTitle': 'Gespräch beenden?',
      'toStudy': 'Im Lernraum üben',
      'quit': 'Aufhören',
      'leaveTitle': 'Kostenloser Test',
      'leaveBody':
          'Dieser Inhalt wird gelöscht. Registriere dich und nutze die App, damit dein Material erhalten bleibt.',
      'login': 'Anmelden',
      'leave': 'Verlassen',
      'existingLogin': 'Du hast dich mit einem bestehenden Konto angemeldet, daher wurde das Testgespräch nicht behalten.',
      'discarded': 'Das Testgespräch wurde nicht gespeichert und gelöscht.',
    },
    'hi': {
      'button': 'मुफ़्त आज़माएँ',
      'pickTitle': 'कौन-सी भाषाएँ?',
      'chatLang': 'बातचीत की भाषा',
      'learnLang': 'सीखने की भाषा',
      'start': 'शुरू करें',
      'consent':
          'शुरू करने पर आप शर्तों से सहमत होते हैं और पुष्टि करते हैं कि आपकी उम्र 14 वर्ष या उससे अधिक है।',
      'sameLang': 'कृपया दो अलग-अलग भाषाएँ चुनें।',
      'deviceUsed': 'इस फ़ोन को मुफ़्त घंटा पहले ही मिल चुका है। कृपया लॉग इन करें।',
      'noTime': 'आपका मुफ़्त घंटा खत्म हो गया। जारी रखने के लिए लॉग इन करें।',
      'failed': 'शुरू नहीं हो सका। कृपया फिर से कोशिश करें।',
      'exitTitle': 'बातचीत छोड़ें?',
      'toStudy': 'स्टडी रूम में अभ्यास करें',
      'quit': 'यहीं रोकें',
      'leaveTitle': 'यह मुफ़्त ट्रायल है',
      'leaveBody':
          'यह सामग्री हटा दी जाएगी। नया खाता बनाकर इस्तेमाल करने पर आपकी सामग्री बनी रहेगी।',
      'login': 'लॉग इन',
      'leave': 'बाहर जाएँ',
      'existingLogin': 'आपने मौजूदा खाते से लॉग इन किया, इसलिए ट्रायल की बातचीत नहीं रखी गई।',
      'discarded': 'ट्रायल की बातचीत सहेजी नहीं गई और हटा दी गई।',
    },
    'ru': {
      'button': 'Попробовать бесплатно',
      'pickTitle': 'Какие языки?',
      'chatLang': 'Язык разговора',
      'learnLang': 'Изучаемый язык',
      'start': 'Начать',
      'consent':
          'Начиная, вы соглашаетесь с Условиями и подтверждаете, что вам 14 лет или больше.',
      'sameLang': 'Выберите два разных языка.',
      'deviceUsed':
          'Этот телефон уже получил бесплатный час. Пожалуйста, войдите.',
      'noTime': 'Бесплатный час закончился. Войдите, чтобы продолжить.',
      'failed': 'Не удалось начать. Попробуйте ещё раз.',
      'exitTitle': 'Завершить разговор?',
      'toStudy': 'Практиковаться в учебной комнате',
      'quit': 'Закончить',
      'leaveTitle': 'Это пробный режим',
      'leaveBody':
          'Это содержимое будет удалено. Зарегистрируйтесь и пользуйтесь приложением, чтобы материалы сохранялись.',
      'login': 'Войти',
      'leave': 'Выйти',
      'existingLogin': 'Вы вошли в существующий аккаунт, поэтому пробный разговор не сохранился.',
      'discarded': 'Пробный разговор не сохранён и удалён.',
    },
    'pt': {
      'button': 'Experimente grátis',
      'pickTitle': 'Quais idiomas?',
      'chatLang': 'Idioma da conversa',
      'learnLang': 'Idioma para aprender',
      'start': 'Começar',
      'consent':
          'Ao começar, você aceita os Termos e confirma ter 14 anos ou mais.',
      'sameLang': 'Escolha dois idiomas diferentes.',
      'deviceUsed':
          'Este telefone já recebeu sua hora grátis. Faça login, por favor.',
      'noTime': 'Sua hora grátis acabou. Faça login para continuar.',
      'failed': 'Não foi possível começar. Tente novamente.',
      'exitTitle': 'Sair da conversa?',
      'toStudy': 'Praticar na sala de estudo',
      'quit': 'Parar',
      'leaveTitle': 'Este é um teste grátis',
      'leaveBody':
          'Este conteúdo será apagado. Cadastre-se e use o app para manter o seu material.',
      'login': 'Entrar',
      'leave': 'Sair',
      'existingLogin': 'Você entrou em uma conta existente, então a conversa de teste não foi mantida.',
      'discarded': 'A conversa de teste não foi salva e foi apagada.',
    },
    'it': {
      'button': 'Prova gratis',
      'pickTitle': 'Quali lingue?',
      'chatLang': 'Lingua della conversazione',
      'learnLang': 'Lingua da imparare',
      'start': 'Inizia',
      'consent':
          'Iniziando accetti i Termini e confermi di avere almeno 14 anni.',
      'sameLang': 'Scegli due lingue diverse.',
      'deviceUsed':
          'Questo telefono ha già ricevuto la sua ora gratuita. Accedi, per favore.',
      'noTime': 'La tua ora gratuita è finita. Accedi per continuare.',
      'failed': 'Impossibile iniziare. Riprova.',
      'exitTitle': 'Uscire dalla conversazione?',
      'toStudy': 'Esercitati nella sala studio',
      'quit': 'Basta così',
      'leaveTitle': 'Questa è una prova gratuita',
      'leaveBody':
          'Questo contenuto verrà eliminato. Registrati e usa l’app per conservare il tuo materiale.',
      'login': 'Accedi',
      'leave': 'Esci',
      'existingLogin': 'Hai effettuato l’accesso a un account esistente, quindi la conversazione di prova non è stata conservata.',
      'discarded': 'La conversazione di prova non è stata salvata ed è stata eliminata.',
    },
    'nl': {
      'button': 'Gratis proberen',
      'pickTitle': 'Welke talen?',
      'chatLang': 'Gesprekstaal',
      'learnLang': 'Taal om te leren',
      'start': 'Beginnen',
      'consent':
          'Door te beginnen ga je akkoord met de Voorwaarden en bevestig je dat je 14 jaar of ouder bent.',
      'sameLang': 'Kies twee verschillende talen.',
      'deviceUsed':
          'Deze telefoon heeft zijn gratis uur al gekregen. Log in, alsjeblieft.',
      'noTime': 'Je gratis uur is op. Log in om door te gaan.',
      'failed': 'Starten is mislukt. Probeer het opnieuw.',
      'exitTitle': 'Gesprek verlaten?',
      'toStudy': 'Oefenen in de studieruimte',
      'quit': 'Stoppen',
      'leaveTitle': 'Dit is een gratis proef',
      'leaveBody':
          'Deze inhoud wordt verwijderd. Meld je aan en gebruik de app om je materiaal te bewaren.',
      'login': 'Inloggen',
      'leave': 'Verlaten',
      'existingLogin': 'Je bent ingelogd met een bestaand account, dus het proefgesprek is niet bewaard.',
      'discarded': 'Het proefgesprek is niet opgeslagen en is verwijderd.',
    },
  };
}
