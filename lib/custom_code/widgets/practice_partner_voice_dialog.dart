import 'package:flutter/material.dart';

/// A choice belongs to one start only. Dismissing returns null so the
/// practice keeps waiting for the next role tap.
Future<bool?> choosePracticePartnerVoice(
  BuildContext context, {
  required bool available,
  DateTime? playableUntil,
}) {
  if (!available) return Future<bool?>.value(false);
  final ko = Localizations.localeOf(context).languageCode == 'ko';
  final date = playableUntil == null
      ? null
      : MaterialLocalizations.of(context).formatCompactDate(
          playableUntil.toLocal(),
        );
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(ko ? '어떤 목소리로 연습할까요?' : 'Choose a partner voice'),
      content: date == null
          ? null
          : Text(
              ko ? '원음 이용 기한: $date' : 'Original voice available until $date'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(ko ? 'AI 목소리' : 'AI voice'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(ko ? '실제 상대 목소리' : 'Original voice'),
        ),
      ],
    ),
  );
}
