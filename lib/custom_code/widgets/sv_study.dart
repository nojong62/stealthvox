import '/custom_code/services/extra_ui_copy.dart';
import 'package:flutter/material.dart';
import '../services/talk_ui_localization.dart';
import 'sv_design.dart';

class SvReviewFooter extends StatelessWidget {
  const SvReviewFooter(
      {super.key,
      required this.copy,
      required this.draft,
      required this.notice,
      required this.busy,
      required this.onConfirm});
  final TalkUiCopy copy;
  final String notice;
  final bool draft, busy;
  final VoidCallback? onConfirm;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (draft) ...[
          Sv.gap,
          SvPanel(
              color: Sv.lavender,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(copy['finalizeTitle'],
                        style: Sv.label.copyWith(color: Sv.ink, fontSize: 15)),
                    const SizedBox(height: 7),
                    Text(notice, style: Sv.caption)
                  ])),
          Sv.gap
        ],
        SvAction(copy[draft ? 'finalizeEdits' : 'finalized'],
            onPressed: onConfirm, busy: busy),
      ]);
}

class SvSegments extends StatelessWidget {
  const SvSegments(
      {super.key,
      required this.labels,
      required this.selected,
      required this.onSelected});
  final List<String> labels;
  final int selected;
  final ValueChanged<int>? onSelected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final stack = SvResponsive.stacked(context, box.maxWidth, at: 240);
        Widget option(int index) => Semantics(
            selected: index == selected,
            child: Material(
                color: index == selected ? Sv.purple : Colors.white,
                borderRadius: Sv.actionRadius,
                child: InkWell(
                    borderRadius: Sv.actionRadius,
                    onTap: onSelected == null ? null : () => onSelected!(index),
                    child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: Text(labels[index],
                            textAlign: TextAlign.center,
                            style: Sv.label.copyWith(
                                color: index == selected
                                    ? Colors.white
                                    : Sv.muted))))));
        return Container(
            padding: const EdgeInsets.all(4),
            decoration: Sv.card(radius: Sv.actionRadius),
            child: stack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        for (var i = 0; i < labels.length; i++) ...[
                          if (i > 0) const SizedBox(height: 4),
                          option(i)
                        ]
                      ])
                : Row(children: [
                    for (var i = 0; i < labels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(child: option(i))
                    ]
                  ]));
      });
}

class SvPracticeTarget extends StatelessWidget {
  const SvPracticeTarget(
      {super.key,
      required this.language,
      required this.text,
      required this.scale});
  final String language, text;
  final double scale;
  @override
  Widget build(BuildContext context) => SvPanel(
      inset: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${extraUi('myStory')}  ·  $language',
            style: Sv.caption.copyWith(color: Sv.purple)),
        const SizedBox(height: 9),
        Text(text, style: Sv.title.copyWith(fontSize: 23 * scale))
      ]));
}

class SvPracticeSetup extends StatelessWidget {
  const SvPracticeSetup(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.language,
      required this.target,
      required this.scale,
      required this.modePicker,
      required this.settings,
      required this.startLabel,
      required this.onStart,
      this.error});
  final String title, subtitle, language, target, startLabel;
  final double scale;
  final Widget modePicker, settings;
  final String? error;
  final VoidCallback? onStart;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Keep every first-use control above the potentially long story.
        modePicker,
        Sv.gap,
        settings,
        Sv.gap,
        SvAction(startLabel, onPressed: onStart, height: 52),
        if (error != null) ...[
          Sv.gap,
          Text(error!,
              textAlign: TextAlign.center,
              style: Sv.caption.copyWith(color: Sv.error))
        ],
        Sv.gap,
        SvAdaptiveText(title,
            preferredLines: 2, minFontSize: 20, style: Sv.title),
        const SizedBox(height: 10),
        Text(subtitle, style: Sv.body),
        Sv.gap,
        if (target.isNotEmpty) ...[
          SvPracticeTarget(language: language, text: target, scale: scale),
          Sv.gap
        ],
      ]);
}

class SvPracticeSetting<T> extends StatelessWidget {
  const SvPracticeSetting(
      {super.key,
      required this.label,
      required this.value,
      required this.items,
      required this.onChanged});
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      decoration: Sv.card(radius: Sv.actionRadius),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: Sv.caption),
            const SizedBox(height: 4),
            DropdownButtonHideUnderline(
                child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              isDense: true,
              itemHeight: null,
              borderRadius: Sv.actionRadius,
              dropdownColor: Colors.white,
              iconEnabledColor: Sv.purple,
              iconDisabledColor: Sv.muted,
              style: Sv.label.copyWith(color: Sv.ink, fontSize: 15),
              selectedItemBuilder: (context) => [
                for (final e in items.entries)
                  Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                          fit: BoxFit.scaleDown, child: Text(e.value)))
              ],
              items: [
                for (final e in items.entries)
                  DropdownMenuItem<T>(
                      value: e.key,
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(e.value))))
              ],
              onChanged: onChanged == null
                  ? null
                  : (v) {
                      if (v != null && v != value) onChanged!(v);
                    },
            ))
          ]));
}

/// The study list uses the same four mode icons as its room filters.
IconData svStudyRoomIcon(String title) {
  final mode = title.toLowerCase();
  if (mode.contains('shorts')) return Icons.smart_display_outlined;
  if (mode.contains('duo')) return Icons.people;
  if (mode.contains('scenario') || mode.contains('roleplay'))
    return Icons.smart_toy;
  if (mode.contains('circle') ||
      mode.contains('anyone') ||
      mode.contains('free talk')) return Icons.forum;
  return Icons.chat_bubble_outline;
}

/// One light border groups the entire utterance with its own tools.
/// Speaker and language remain available to accessibility, not as visual rows.
class SvStudyLine extends StatelessWidget {
  const SvStudyLine(
      {super.key,
      required this.mine,
      required this.speakerLabel,
      required this.content,
      required this.controls});
  final bool mine;
  final String speakerLabel;
  final Widget content;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) => SvPanel(
      inset: 12,
      color: mine ? const Color(0xFFF3EFFF) : Colors.white,
      border: (mine ? Sv.purple : Sv.teal).withValues(alpha: .20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(label: speakerLabel, container: true, child: content),
        if (controls.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(
              alignment: mine ? WrapAlignment.start : WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              runSpacing: 0,
              children: controls),
        ],
      ]));
}

class SvReviewBar extends StatelessWidget {
  const SvReviewBar(
      {super.key,
      required this.draft,
      required this.title,
      required this.onBack,
      required this.actions});
  final bool draft;
  final String title;
  final VoidCallback onBack;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(children: [
        Material(
            color: Colors.white,
            shape: const RoundedRectangleBorder(
                borderRadius: Sv.actionRadius,
                side: BorderSide(color: Sv.line)),
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack,
              icon: const Icon(Icons.chevron_left_rounded,
                  color: Sv.ink, size: 26),
            )),
        const SizedBox(width: 4),
        Tooltip(
          message: title.isEmpty ? (draft ? extraUi('review') : extraUi('practice')) : title,
          child: SizedBox(
            width: 36,
            height: 48,
            child: Icon(svStudyRoomIcon(title), size: 25, color: Sv.purple),
          ),
        ),
        Expanded(
            child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        )),
      ]));
}
