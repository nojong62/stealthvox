import 'dart:ui' show Locale, PlatformDispatcher;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show WidgetsBinding, BuildContext, Localizations;

const Map<String, String> _kSystemUiLanguageNames = <String, String>{
  'en': 'English',
  'ko': 'Korean',
  'ja': 'Japanese',
  'zh': 'Chinese',
  'es': 'Spanish',
  'fr': 'French',
  'de': 'German',
  'hi': 'Hindi',
  'ru': 'Russian',
  'pt': 'Portuguese',
  'it': 'Italian',
  'nl': 'Dutch',
};

const List<Locale> kSupportedSystemUiLocales = <Locale>[
  Locale('en'),
  Locale('ko'),
  Locale('ja'),
  Locale('zh'),
  Locale('es'),
  Locale('fr'),
  Locale('de'),
  Locale('hi'),
  Locale('ru'),
  Locale('pt'),
  Locale('it'),
  Locale('nl'),
];

String systemUiLanguageNameForCode(String languageCode) =>
    _kSystemUiLanguageNames[languageCode.trim().toLowerCase()] ?? 'English';

String systemUiLanguageCode() {
  try {
    return WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  } catch (_) {
    // Pure Dart callers need not initialize a widget binding.
    return PlatformDispatcher.instance.locale.languageCode;
  }
}

String systemUiLanguageName() =>
    systemUiLanguageNameForCode(systemUiLanguageCode());

/// Effective UI locale, separate from the device locale and learning language.
/// Only active on a post-intro route; the stored conversation choice survives
/// logout, but must never affect the pre-login screens.
String resolveAppUiLanguageCode({
  required String deviceCode,
  required bool conversationActive,
  required String conversationLanguage,
}) {
  if (!conversationActive || conversationLanguage.trim().isEmpty) {
    final code = deviceCode.trim().toLowerCase();
    return _kSystemUiLanguageNames.containsKey(code) ? code : 'en';
  }
  final name = conversationLanguage.trim().toLowerCase();
  for (final entry in _kSystemUiLanguageNames.entries) {
    if (entry.value.toLowerCase() == name) return entry.key;
  }
  return 'en';
}

class AppUiLanguage {
  AppUiLanguage._();
  static final AppUiLanguage instance = AppUiLanguage._();
  final ValueNotifier<int> changes = ValueNotifier<int>(0);
  bool _routeActive = false;
  String _conversation = '';
  // Intro-owned guest dialogs are independent of GoRouter's current route.
  // Auth refreshes cannot clear an explicitly selected guest dialog language.
  String? _guestConversation;
  String? get guestConversation => _guestConversation;

  String get selectedConversation =>
      _guestConversation ?? (_routeActive ? _conversation : '');

  void setGuestConversationLanguage(String? language) {
    if (_guestConversation == language) return;
    _guestConversation = language;
    changes.value++;
  }

  String get code => resolveAppUiLanguageCode(
      deviceCode: systemUiLanguageCode(),
      conversationActive: selectedConversation.isNotEmpty,
      conversationLanguage: selectedConversation);

  void setConversationActive(bool active) {
    if (_routeActive == active) return;
    _routeActive = active;
    changes.value++;
  }

  void setConversationLanguage(String language) {
    if (_conversation == language) return;
    _conversation = language;
    changes.value++;
  }
}

String appUiLanguageCode() => AppUiLanguage.instance.code;
String appUiLanguageName() => systemUiLanguageNameForCode(appUiLanguageCode());

/// Called by widgets at build time: subscribe to locale changes so retained
/// routes and open overlays rebuild instead of keeping stale copy.
String appUiCodeOf(BuildContext context) {
  Localizations.maybeLocaleOf(context);
  return appUiLanguageCode();
}
