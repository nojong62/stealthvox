import '/custom_code/widgets/sv_guide_disclosure.dart';
import '/custom_code/widgets/sv_design.dart';
import 'package:flutter/material.dart';
import '/custom_code/services/guide_ui_localization.dart';

const Color kScenarioGuideAccent = Sv.teal;

Future<void> showScenarioTalkGuide(BuildContext context) {
  final copy = GuideUiCopy.forSystemLocale();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 600),
      contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      shape: const RoundedRectangleBorder(
          borderRadius: Sv.cardRadius, side: BorderSide(color: Sv.line)),
      title: Row(children: [
        const Icon(Icons.menu_book_rounded, color: kScenarioGuideAccent),
        const SizedBox(width: 10),
        Expanded(
            child: Text(copy['scenarioTitle'],
                style: Sv.title.copyWith(fontSize: 21))),
      ]),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: SvGuideList(copy.sections('scenarioBody')),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(copy['confirm'],
              style: const TextStyle(color: kScenarioGuideAccent)),
        ),
      ],
    ),
  );
}
