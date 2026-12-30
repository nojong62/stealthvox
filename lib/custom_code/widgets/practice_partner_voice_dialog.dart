import 'package:flutter/material.dart';
import '/custom_code/services/extra_ui_copy.dart';

/// A choice belongs to one start only. Dismissing returns null.
Future<bool?> choosePracticePartnerVoice(
  BuildContext context, {
  required bool available,
  DateTime? playableUntil,
}) {
  if (!available) return Future<bool?>.value(false);
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final locale = Localizations.localeOf(dialogContext).languageCode;
      final date = playableUntil == null ? null :
          MaterialLocalizations.of(dialogContext).formatCompactDate(playableUntil.toLocal());
      String t(String key, [Map<String, String> values = const {}]) =>
          extraUiForCode(locale, key, values);
      return AlertDialog(
        title: Text(t('voiceChoice')),
        content: date == null ? null : Text(t('voiceUntil', {'date': date})),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t('aiVoice'))),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t('originalVoice'))),
        ],
      );
    },
  );
}
