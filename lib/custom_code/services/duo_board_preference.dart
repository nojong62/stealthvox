import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';

class DuoBoardPreference {
  DuoBoardPreference._();

  static const languages = <String, String>{
    'korean': 'ko', 'english': 'en', 'japanese': 'ja', 'spanish': 'es',
    'french': 'fr', 'portuguese': 'pt', 'german': 'de', 'italian': 'it',
    'hindi': 'hi', 'chinese': 'zh', 'vietnamese': 'vi', 'indonesian': 'id',
    'thai': 'th', 'russian': 'ru', 'arabic': 'ar', 'turkish': 'tr', 'dutch': 'nl',
  };
  static const _stages = {'board_view', 'invite_open', 'first_speech', 'session_complete'};
  static const _topics = {'unspecified','travel','food','daily','culture','interests','reflection'};

  static String languageCode(String raw) {
    final value = raw.trim().toLowerCase();
    if (value.isEmpty || value == 'unknown') return 'unknown';
    final prefix = value.split(RegExp('[-_]')).first;
    return languages[value] ??
        (languages.containsValue(prefix) ? prefix : 'other');
  }

  static Map<String, String>? payload({
    required String event, required String kind, String language = 'unknown',
    String topic = 'unspecified',
  }) {
    if (!_stages.contains(event)) return null;
    if (event == 'board_view') {
      return const {'event': 'board_view', 'kind': 'unknown',
        'language': 'unknown', 'topic': 'unspecified'};
    }
    if (kind != 'human' && kind != 'ai') return null;
    return {'event': event, 'kind': kind, 'language': languageCode(language),
      'topic': kind == 'ai' && _topics.contains(topic) ? topic : 'unspecified'};
  }

  static void record({
    required String event, required String kind, String language = 'unknown',
    String topic = 'unspecified',
  }) {
    final data = payload(event: event, kind: kind, language: language, topic: topic);
    if (data != null) unawaited(_send(data));
  }

  static Future<void> _send(Map<String, String> data) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'asia-northeast3')
          .httpsCallable('recordDuoBoardPreferenceEvent',
              options: HttpsCallableOptions(timeout: const Duration(seconds: 5)))
          .call<dynamic>(data);
    } catch (_) {
      // Aggregate-only measurement is optional and never blocks a conversation.
    }
  }
}
