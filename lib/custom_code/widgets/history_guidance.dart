import 'package:flutter/material.dart';
import '/custom_code/services/talk_ui_localization.dart';

enum HistoryStep { conversations, review, practice }

class HistoryGuidance extends StatelessWidget {
  const HistoryGuidance({super.key, required this.step, required this.copy});

  final HistoryStep step;
  final TalkUiCopy copy;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = switch (step) {
      HistoryStep.conversations => (
          Icons.forum_outlined,
          copy['openConversation']
        ),
      HistoryStep.review => (Icons.edit_outlined, copy['reviewTitle']),
      HistoryStep.practice => (Icons.record_voice_over, 'PRACTICE'),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 20, color: Colors.amber),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
          const SizedBox(height: 5),
          Text(copy[step == HistoryStep.review ? 'reviewHint' : 'practiceHint'],
              style: const TextStyle(
                  color: Colors.white70, fontSize: 14, height: 1.45)),
        ],
      ),
    );
  }
}
