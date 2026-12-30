import '/custom_code/widgets/sv_guide_disclosure.dart';
import '/custom_code/widgets/sv_design.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import '/custom_code/services/guide_ui_localization.dart';

Future<void> showCircleTalkGuide(BuildContext context) {
  final copy = GuideUiCopy.forSystemLocale();
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
        shape: const RoundedRectangleBorder(
            borderRadius: Sv.cardRadius, side: BorderSide(color: Sv.line)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.groups_rounded, color: Sv.purple, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(copy['circleTitle'],
                          style: Sv.title.copyWith(
                              color: Sv.ink,
                              fontSize: 21,
                              fontWeight: FontWeight.bold))),
                  IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close_rounded, color: Sv.muted),
                      tooltip: copy['close']),
                ]),
                const SizedBox(height: 16),
                Flexible(
                    child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: SvGuideList(copy.sections('circleBody')),
                )),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
