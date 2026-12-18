import 'package:cloud_functions/cloud_functions.dart';

class AiBoardInvite {
  AiBoardInvite._(this.slot, this.revision, this.locale, this.voice, this.title,
      this.opener, this.topic, this.startKst, this.endKst, this.available,
      this.startsAt, this.endsAt);

  static const languageNames = {
    'ko-KR': 'Korean', 'en-US': 'English', 'ja-JP': 'Japanese',
    'es-ES': 'Spanish', 'fr-FR': 'French', 'pt-BR': 'Portuguese',
  };

  final String slot, locale, voice, title, opener, topic, startKst, endKst;
  final int revision;
  final bool available;
  final DateTime? startsAt, endsAt;
  String get language => languageNames[locale]!;

  /// Server-confirmed inventory, also bounded by the card's current KST window.
  bool canCallAt(DateTime now) {
    if (!available) return false;
    final startTime = startsAt, endTime = endsAt;
    if (startTime != null && endTime != null) {
      return !now.isBefore(startTime) && now.isBefore(endTime);
    }
    int? parseMinute(String value) {
      if (!RegExp(r'^(?:[01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(value)) {
        return null;
      }
      return int.parse(value.substring(0, 2)) * 60 + int.parse(value.substring(3));
    }

    final start = parseMinute(startKst);
    final end = parseMinute(endKst);
    if (start == null || end == null || start == end) return false;
    final kst = now.toUtc().add(const Duration(hours: 9));
    final minute = kst.hour * 60 + kst.minute;
    return start < end
        ? minute >= start && minute < end
        : minute >= start || minute < end;
  }

  static AiBoardInvite? parse(Object? raw) {
    if (raw is! Map) return null;
    final slot = raw['slot'], revision = raw['revision'], locale = raw['locale'],
        voice = raw['voice'], title = raw['title'], opener = raw['opener'],
        topic = raw['topic'], start = raw['startKst'], end = raw['endKst'];
    if (slot is! String || revision is! int || revision < 0 ||
        locale is! String || !languageNames.containsKey(locale) ||
        voice is! String || !voice.startsWith('$locale-Chirp3-HD-') ||
        title is! String || title.trim().isEmpty || opener is! String ||
        opener.trim().isEmpty || topic is! String || start is! String ||
        end is! String) return null;
    final startMs = raw['startsAtMs'], endMs = raw['endsAtMs'];
    final hasWindow = startMs is int && endMs is int &&
        startMs > 0 && endMs > startMs && endMs < 8640000000000000;
    return AiBoardInvite._(slot, revision, locale, voice, title, opener, topic,
        start, end, raw["available"] != false,
        hasWindow ? DateTime.fromMillisecondsSinceEpoch(startMs as int, isUtc: true) : null,
        hasWindow ? DateTime.fromMillisecondsSinceEpoch(endMs as int, isUtc: true) : null);
  }
}

class AiBoardSession {
  AiBoardSession(this.invite, this.sessionId, this.historyId, Duration budget)
    : _budget = budget, _timer = Stopwatch()..start();

  final AiBoardInvite invite;
  final String sessionId, historyId;
  final Duration _budget;
  final Stopwatch _timer;
  Duration get remaining => _budget - _timer.elapsed;
  bool get expired => remaining <= Duration.zero;
  bool _acceptedFirstVoice = false;
  bool _playedReply = false;
  bool get hadVoice => _acceptedFirstVoice;
  bool get playedReply => _playedReply;
  void noteReplyPlayback() {
    if (_acceptedFirstVoice && !expired) _playedReply = true;
  }

  /// Called only from accepted microphone transcript paths, never from TTS.
  /// The transcript stays in the existing chat flow; this only gets a boolean.
  bool acceptFirstVoice({required bool recognized, required bool typed}) {
    if (_acceptedFirstVoice || expired || !recognized || typed) return false;
    _acceptedFirstVoice = true;
    return true;
  }
}

/// In-process route handoff only; no session IDs in route URLs or analytics.
class AiBoardLaunch {
  static AiBoardSession? _pending;
  static void set(AiBoardSession session) => _pending = session;
  static AiBoardSession? take() {
    final result = _pending;
    _pending = null;
    return result;
  }
}

class AiBoardInvites {
  static const protocol = 'duo_ai_direct_reply_v2';
  static HttpsCallable _call(String name) =>
      FirebaseFunctions.instanceFor(region: 'asia-northeast3')
          .httpsCallable(name, options: HttpsCallableOptions(
            timeout: const Duration(seconds: 5)));

  static Future<List<AiBoardInvite>> list() async {
    try {
      final data = (await _call('listAiBoardInvites').call<dynamic>(const {'protocol': protocol})).data;
      if (data is! Map || data['enabled'] != true || data['invites'] is! List) {
        return const [];
      }
      return (data['invites'] as List).map(AiBoardInvite.parse)
          .whereType<AiBoardInvite>().take(10).toList(growable: false);
    } catch (_) {
      // Server flag disabled, unwired or temporarily offline: show human board.
      return const [];
    }
  }

  static Future<AiBoardSession> start(AiBoardInvite card) async {
    final data = (await _call('startAiBoardInvite').call<dynamic>({
      'protocol': protocol, 'slot': card.slot, 'revision': card.revision,
    })).data;
    final invite = AiBoardInvite.parse(data);
    if (data is! Map || invite == null || invite.slot != card.slot ||
        invite.revision != card.revision || data['sessionId'] is! String ||
        data['expiresAtMs'] is! num) {
      throw StateError('AI invite unavailable');
    }
    final maxMs = const Duration(minutes: 30).inMilliseconds;
    final sourceMs = data['remainingMs'];
    final reported = sourceMs is num ? sourceMs.toInt() :
        (data['expiresAtMs'] as num).toInt() - DateTime.now().millisecondsSinceEpoch;
    final budget = reported.clamp(0, maxMs).toInt();
    if (budget <= 0) throw StateError('AI invite expired');
    return AiBoardSession(invite, data['sessionId'] as String, '',
        Duration(milliseconds: budget));
  }

  static Future<bool> finish(AiBoardSession session) async {
    try {
      final result = await _call('completeAiBoardInvite').call<dynamic>({
        'protocol': protocol, 'sessionId': session.sessionId,
        'hadVoice': session.hadVoice, 'playedReply': session.playedReply,
      });
      return result.data is Map && result.data['completed'] == true;
    } catch (_) {
      return false;
    }
  }
}
