import '/custom_code/services/extra_ui_copy.dart';
import 'package:flutter/material.dart';
import '../actions/billing_ticker.dart';
import '../services/lang_icon_painter.dart';
import '../services/talk_ui_localization.dart';
import 'sv_design.dart';

class SvTalkHeader extends StatelessWidget {
  const SvTalkHeader(
      {super.key,
      required this.title,
      required this.chat,
      required this.learn,
      required this.topic,
      required this.listening,
      required this.responding});
  final String title, chat, learn, topic;
  final bool listening, responding;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    // Conversation settings are selected before entering the room.
    // Keep only the topic as one compact line; speech gets the remaining space.
    final label = topic.isEmpty ? title : topic;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 5),
      child: Tooltip(
        message: label,
        child: Text(label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: Sv.caption.copyWith(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class SvUtterance extends StatelessWidget {
  const SvUtterance(
      {super.key,
      required this.speaker,
      required this.text,
      required this.mine,
      required this.scale,
      this.original = '',
      this.warning = '',
      this.askBack = false});
  final bool mine, askBack;
  final String speaker, text, original, warning;
  final double scale;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: SvMessage(
          mine: mine,
          speaker: speaker,
          warning: warning.isNotEmpty || askBack,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text,
                style: TextStyle(
                    color: warning.isEmpty ? Sv.ink : Sv.muted,
                    fontWeight: mine ? FontWeight.bold : FontWeight.w500,
                    height: 1.45,
                    fontSize: 18 * scale)),
            if (warning.isNotEmpty)
              Text(warning,
                  style: Sv.caption
                      .copyWith(color: Sv.warning, fontSize: 13 * scale)),
            if (original.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(original, style: Sv.caption.copyWith(fontSize: 14 * scale))
            ]
          ])));
}

/// Developer-only trial authoring control, with its action kept intact.
class SvTrialAuthorToggle extends StatelessWidget {
  const SvTrialAuthorToggle(
      {super.key, required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        constraints: const BoxConstraints.tightFor(width: 40, height: 48),
        padding: EdgeInsets.zero,
        tooltip: extraUi('trialAuthor'),
        onPressed: onTap,
        isSelected: active,
        icon: const Icon(Icons.edit_note_rounded, color: Sv.muted, size: 24),
        selectedIcon: const Icon(Icons.edit_note_rounded,
            color: Color(0xFFF59E0B), size: 24),
      );
}

/// The session indicator stays independent of the language and text controls.
class SvTalkBar extends StatelessWidget {
  const SvTalkBar(
      {super.key,
      required this.copy,
      required this.onExit,
      required this.onStudy,
      required this.onScale,
      required this.onOriginal,
      required this.onResume,
      required this.scale,
      required this.original,
      this.author});
  final TalkUiCopy copy;
  final VoidCallback onExit, onStudy, onScale, onOriginal, onResume;
  final double scale;
  final bool original;
  final Widget? author;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: [
            Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: IconButton(
                    constraints:
                        const BoxConstraints.tightFor(width: 40, height: 48),
                    padding: EdgeInsets.zero,
                    onPressed: onExit,
                    tooltip: copy['back'],
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Sv.ink, size: 26))),
            if (author != null) author!,
            IconButton(
                constraints:
                    const BoxConstraints.tightFor(width: 40, height: 48),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.menu_book_rounded,
                    color: Sv.purple, size: 22),
                tooltip: copy['studyRoom'],
                onPressed: onStudy),
            IconButton(
                constraints:
                    const BoxConstraints.tightFor(width: 40, height: 48),
                padding: EdgeInsets.zero,
                icon: Icon(Icons.format_size,
                    color: scale > 1
                        ? Sv.purple
                        : scale < 1
                            ? Sv.faint
                            : Sv.muted,
                    size: 22),
                onPressed: onScale),
            IconButton(
                constraints:
                    const BoxConstraints.tightFor(width: 40, height: 48),
                padding: EdgeInsets.zero,
                icon: CustomPaint(
                    size: const Size.square(26),
                    painter: LangIconPainter(active: original)),
                tooltip: copy[original ? 'hideOriginal' : 'showOriginal'],
                onPressed: onOriginal),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
                decoration:
                    Sv.card(color: Colors.white, radius: Sv.actionRadius),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  BillingSessionDot(onTapWhenPaused: onResume),
                  const SizedBox(width: 6),
                  const BillingTimeLabel(
                      style: TextStyle(
                          color: Sv.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.bold))
                ])),
          ]));
}

class SvTalkLayout extends StatelessWidget {
  const SvTalkLayout(
      {super.key,
      required this.bar,
      required this.header,
      required this.messages,
      required this.controls});
  final Widget bar, header, messages, controls;
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: Sv.canvas,
      child: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: LayoutBuilder(builder: (context, size) {
                    final compact = size.maxHeight < 420;
                    return Column(children: [
                      bar,
                      if (!compact)
                        ConstrainedBox(
                            constraints:
                                BoxConstraints(maxHeight: size.maxHeight * .36),
                            child: SingleChildScrollView(child: header)),
                      Expanded(child: messages),
                      ConstrainedBox(
                          constraints:
                              BoxConstraints(maxHeight: size.maxHeight * .44),
                          child: SingleChildScrollView(child: controls)),
                    ]);
                  })))));
}

class SvTranscript extends StatelessWidget {
  const SvTranscript(
      {super.key,
      required this.controller,
      required this.count,
      required this.itemBuilder});
  final ScrollController controller;
  final int count;
  final IndexedWidgetBuilder itemBuilder;
  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.topCenter,
      child: ListView.builder(
          shrinkWrap: true,
          reverse: true,
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          itemCount: count,
          itemBuilder: (context, index) =>
              itemBuilder(context, count - 1 - index)));
}

class SvCircleIndicator extends StatelessWidget {
  const SvCircleIndicator(
      {super.key,
      required this.pulse,
      required this.listening,
      required this.active});
  final Animation<double> pulse;
  final bool listening, active;
  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        // 🔁 [LATE-CONTINUATION] 복구 창이 열려 있으면 점이 커지고
        //   보라로 살아난다 — "아직 듣고 있다"를 글자 없이 알린다.
        child: AnimatedBuilder(
          animation: pulse,
          builder: (context, _) {
            final double t =
                listening ? Curves.easeInOut.transform(pulse.value) : 0.0;
            final double size = 12 + (18 - 12) * t;
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: listening
                    ? const Color(0xFFB46CFF)
                    : (active ? const Color(0xFFFBBF24) : Colors.transparent),
                border: Border.all(
                  color: listening
                      ? const Color(0xFFB46CFF)
                      : (active ? const Color(0xFFFBBF24) : Sv.line),
                  width: 1.5,
                ),
                boxShadow: listening
                    ? <BoxShadow>[
                        BoxShadow(
                          color: const Color(0x66B46CFF),
                          blurRadius: 6 + 6 * t,
                          spreadRadius: 1 + 2 * t,
                        ),
                      ]
                    : null,
              ),
            );
          },
        ),
      );
}

class SvTalkControls extends StatelessWidget {
  const SvTalkControls(
      {super.key,
      required this.bottom,
      required this.primary,
      required this.indicator,
      required this.studyLabel,
      required this.onStudy,
      this.author});
  final double bottom;
  final Widget primary, indicator;
  final String studyLabel;
  final VoidCallback? onStudy;
  final Widget? author;
  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (author != null) author!,
        Row(children: [
          Expanded(child: primary),
          const SizedBox(width: 8),
          indicator
        ]),
        if (onStudy != null) ...[
          const SizedBox(height: 10),
          SvAction(studyLabel, onPressed: onStudy)
        ]
      ]));
}
