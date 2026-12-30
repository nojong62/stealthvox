import '/custom_code/widgets/sv_design.dart';
import 'package:flutter/material.dart';
import '/custom_code/services/talk_ui_localization.dart';

enum HistoryStep { conversations, review, practice }

class HistoryGuidance extends StatelessWidget {
  const HistoryGuidance({super.key, required this.step, required this.copy});

  final HistoryStep step;
  final TalkUiCopy copy;

  @override
  Widget build(BuildContext context) {
    final title = switch (step) {
      HistoryStep.conversations => copy['openConversation'],
      HistoryStep.review => copy['reviewTitle'],
      HistoryStep.practice => 'PRACTICE',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: Sv.title)),
          const SizedBox(height: 10),
          Text(copy[step == HistoryStep.review ? 'reviewHint' : 'practiceHint'],
              style: Sv.body),
        ],
      ),
    );
  }
}
