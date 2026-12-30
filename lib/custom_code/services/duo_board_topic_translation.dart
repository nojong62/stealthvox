import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import 'system_ui_language.dart';

const Map<String, TranslateLanguage> _translateLanguages = {
  'English': TranslateLanguage.english,
  'Korean': TranslateLanguage.korean,
  'Japanese': TranslateLanguage.japanese,
  'Chinese': TranslateLanguage.chinese,
  'Spanish': TranslateLanguage.spanish,
  'French': TranslateLanguage.french,
  'German': TranslateLanguage.german,
  'Hindi': TranslateLanguage.hindi,
  'Russian': TranslateLanguage.russian,
  'Portuguese': TranslateLanguage.portuguese,
  'Italian': TranslateLanguage.italian,
  'Dutch': TranslateLanguage.dutch,
  'Vietnamese': TranslateLanguage.vietnamese,
  'Indonesian': TranslateLanguage.indonesian,
};

/// Display topics in the effective UI language, without modifying original
/// topic text, source language, partner speech, or History.
String duoBoardViewerLanguage() => appUiLanguageName();

/// Only show translation attribution when this card can genuinely be translated.
/// Older board posts did not persist their source language and remain original.
bool duoBoardNeedsTranslation({
  required String sourceLanguage,
  required String targetLanguage,
}) =>
    sourceLanguage != targetLanguage &&
    _translateLanguages.containsKey(sourceLanguage) &&
    _translateLanguages.containsKey(targetLanguage);

class DuoBoardTopicTranslation {
  DuoBoardTopicTranslation._();

  static final _manager = OnDeviceTranslatorModelManager();
  static final Map<String, Future<String>> _cache = {};
  static final Map<String, Future<bool>> _modelDownloads = {};

  static Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) {
    final clean = text.trim();
    if (clean.isEmpty || sourceLanguage == targetLanguage || kIsWeb) {
      return Future.value(clean);
    }
    final source = _translateLanguages[sourceLanguage];
    final target = _translateLanguages[targetLanguage];
    if (source == null || target == null) return Future.value(clean);
    final key = '$sourceLanguage|$targetLanguage|$clean';
    return _cache.putIfAbsent(key, () async {
      try {
        return await _translate(clean, source, target);
      } catch (_) {
        _cache.remove(key);
        return clean;
      }
    });
  }

  static Future<bool> _ensureModel(TranslateLanguage language) {
    return _modelDownloads.putIfAbsent(language.bcpCode, () async {
      try {
        if (await _manager.isModelDownloaded(language.bcpCode)) return true;
        // Models are roughly 30 MB, so never consume mobile data silently.
        final downloaded = await _manager.downloadModel(language.bcpCode, isWifiRequired: true);
        if (!downloaded) _modelDownloads.remove(language.bcpCode);
        return downloaded;
      } catch (_) {
        _modelDownloads.remove(language.bcpCode);
        rethrow;
      }
    });
  }

  static Future<String> _translate(
      String text, TranslateLanguage source, TranslateLanguage target) async {
    final ready = await Future.wait([
      _ensureModel(source),
      _ensureModel(target),
    ]);
    if (ready.any((value) => !value)) throw StateError('Translation model unavailable');
    final translator = OnDeviceTranslator(
      sourceLanguage: source,
      targetLanguage: target,
    );
    try {
      final translated = (await translator.translateText(text)).trim();
      if (translated.isEmpty) throw StateError('Empty translation');
      return translated;
    } finally {
      await translator.close();
    }
  }
}
