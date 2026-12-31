import '/custom_code/services/extra_ui_copy.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/duo_board_intro_notice.dart';
import '../services/origin_surface_localization.dart';
import '../services/system_ui_language.dart';
import '../services/talk_ui_localization.dart';
import '../services/taste_trial.dart';
import 'sv_design.dart';

class SvWelcome extends StatelessWidget {
  const SvWelcome(
      {super.key,
      required this.mark,
      required this.links,
      required this.onGuide,
      required this.onStart,
      required this.onLogin,
      this.busy = false,
      this.trial,
      this.after,
      this.badge});
  final Widget mark, links;
  final Widget? after, trial, badge;
  final VoidCallback onStart, onLogin, onGuide;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final language = systemUiLanguageNameForCode(code);
    final copy = IntroWelcomePageCopy.forLanguageCode(code);
    final surface = OriginSurfaceCopy.forLanguage(language);
    final talk = TalkUiCopy.forLanguage(language);
    final ko = language == 'Korean';
    final steps = ko
        ? ['편하게 이야기해요', '나만의 대화를 학습 자료로', copy['storyPractice']!]
        : [copy['storyTalk']!, copy['storyMaterial']!, copy['storyPractice']!];
    return SvPage(body: [
      SvNav('${surface['start']} · 1/5', trailing: badge),
      Sv.gap,
      SvPanel(
          color: Sv.hero,
          inset: 24,
          minHeight: 220,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                  child: Text('StealthVox',
                      style: TextStyle(
                          color: Sv.brand,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          height: 1.45))),
              SizedBox(height: 26, child: FittedBox(child: mark))
            ]),
            const SizedBox(height: 30),
            SvAdaptiveText(
                ko
                    ? '대화는 편한 언어로.\n연습은 배우고 싶은 언어로.'
                    : surface['languagePurpose'],
                preferredLines: ko ? 2 : 4,
                minFontSize: 16,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 25,
                    color: Colors.white,
                    height: 1.5)),
            const SizedBox(height: 24),
          ])),
      const SizedBox(height: 20),
      Text(ko ? '어떻게 시작하나요?' : talk['circleStartChoiceTitle'],
          style:
              Sv.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      SvPanel(
          minHeight: 137,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, step) in steps.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('0${i + 1}   ',
                    style: Sv.label
                        .copyWith(color: Sv.ink, fontWeight: FontWeight.w500)),
                Expanded(
                    child: SvAdaptiveText(step,
                        preferredLines: ko ? 1 : 2,
                        minFontSize: 15,
                        style: Sv.label.copyWith(
                            color: Sv.ink, fontWeight: FontWeight.w500)))
              ])
            ]
          ]))
    ], actions: [
      if (trial != null) ...[trial!, Sv.gap],
      SvAction(
          ko ? '무료로 체험하기' : TasteTrialCopy.forLanguageCode(code)['button']!,
          onPressed: onStart,
          busy: busy),
      Sv.gap,
      SvAction(copy['loginOrJoin']!,
          onPressed: onLogin,
          secondary: true,
          borderSide: const BorderSide(color: Sv.purple, width: 1.2)),
      Center(child: links),
      Center(
          child: TextButton(
              onPressed: onGuide,
              style: TextButton.styleFrom(foregroundColor: Sv.teal),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                    child: Text(copy['duoInvite']!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right_rounded, size: 18)
              ]))),
    ], after: after);
  }
}

class SvLanguageCard extends StatelessWidget {
  const SvLanguageCard(
      {super.key,
      required this.label,
      required this.value,
      required this.options,
      required this.display,
      required this.onChanged,
      this.learning = false,
      this.placeholder = '',
      this.hint = ''});
  final String label, value, placeholder, hint;
  final List<String> options;
  final String Function(String) display;
  final ValueChanged<String?> onChanged;
  final bool learning;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    // Keep stored language identifiers canonical; show only the localized name.
    String name(String lang) => display(lang);

    Widget content(String text) => Padding(
        padding: EdgeInsets.symmetric(vertical: hint.isEmpty ? 14 : 18),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Sv.caption),
              const SizedBox(height: 6),
              SvAdaptiveText(text,
                  preferredLines: 2,
                  minFontSize: 18,
                  style: Sv.title.copyWith(fontSize: 22)),
              if (hint.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(hint,
                    style: Sv.caption
                        .copyWith(color: learning ? Sv.teal : Sv.muted))
              ]
            ]));
    return Container(
        decoration: Sv.card(color: learning ? Sv.mint : Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
                value: options.contains(value) ? value : null,
                isExpanded: true,
                itemHeight: null,
                icon: Icon(Icons.expand_more_rounded,
                    color: learning ? Sv.teal : Sv.muted),
                borderRadius: Sv.cardRadius,
                dropdownColor: Colors.white,
                style: Sv.body.copyWith(color: Sv.ink),
                hint: content(placeholder),
                selectedItemBuilder: (context) =>
                    [for (final l in options) content(name(l))],
                items: [
                  for (final l in options)
                    DropdownMenuItem(
                        value: l,
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(name(l)))))
                ],
                onChanged: onChanged)));
  }
}

class SvLanguages extends StatelessWidget {
  const SvLanguages(
      {super.key,
      required this.chat,
      required this.learn,
      required this.options,
      required this.onChat,
      required this.onLearn,
      required this.onBack,
      required this.onStart,
      required this.showConsent});
  final String chat, learn;
  final List<String> options;
  final ValueChanged<String> onChat, onLearn;
  final VoidCallback onBack, onStart;
  final bool showConsent;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final code = appUiCodeOf(context);
    final language = systemUiLanguageNameForCode(code);
    final surface = OriginSurfaceCopy.forLanguage(language);
    final copy = TasteTrialCopy.forLanguageCode(code);
    final ko = language == 'Korean';
    return SvPage(body: [
      SvNav('${extraUi('setup')} · 2/5', onBack: onBack),
      Sv.gap,
      SvAdaptiveText(ko ? '어떤 언어로\n이야기할까요?' : surface['spokenChoice'],
          preferredLines: 2,
          minFontSize: 22,
          style: Sv.title.copyWith(fontSize: 27)),
      Sv.gap,
      Text(ko ? '대화할 언어와 배울 언어는 달라도 괜찮아요.' : surface['languagePurpose'],
          style: Sv.body),
      Sv.gap,
      SvLanguageCard(
          label: surface['languageLabelOrigin'],
          value: chat,
          options: options,
          display: surface.languageName,
          hint: ko ? '지금 가장 편하게 말할 수 있는 언어' : '',
          onChanged: (v) {
            if (v != null) onChat(v);
          }),
      Sv.gap,
      SvLanguageCard(
          label: surface['languageLabelLearning'],
          value: learn,
          options: options,
          display: surface.languageName,
          learning: true,
          hint: ko ? '대화가 끝나면 이 언어로 말하기 연습' : '',
          onChanged: (v) {
            if (v != null) onLearn(v);
          }),
      Sv.gap,
      if (showConsent)
        SvPanel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(TalkUiCopy.forLanguage(language)['modesTitle'],
              style: Sv.title.copyWith(fontSize: 19)),
          const SizedBox(height: 6),
          const Text('Circle Talk  ·  Scenario Talk  ·  Duo', style: Sv.caption)
        ]))
    ], actions: [
      if (chat == learn) ...[
        Semantics(
            liveRegion: true,
            child: Text(copy['sameLang']!,
                textAlign: TextAlign.center,
                style: Sv.caption.copyWith(color: Sv.error))),
        Sv.gap,
      ],
      SvAction(
          showConsent
              ? copy['start']!
              : MaterialLocalizations.of(context).okButtonLabel,
          onPressed: chat == learn ? null : onStart),
      if (showConsent) ...[
        Sv.gap,
        Text(copy['consent']!, textAlign: TextAlign.center, style: Sv.caption)
      ]
    ]);
  }
}

class SvWavePainter extends CustomPainter {
  const SvWavePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final phase = progress * math.pi * 2;
    const strandCount = 15;
    final gradient = const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF49E2D0),
        Color(0xFF65D7E5),
        Color(0xFF8970F4),
        Color(0xFFB05BEE),
      ],
      stops: [0, 0.38, 0.7, 1],
    ).createShader(rect);

    // 한 겹의 흐린 빛을 먼저 깔아 작은 크기에서도 파형이 또렷하게 보인다.
    final glowPath = _wavePath(size, phase, 0);
    canvas.drawPath(
      glowPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..shader = gradient
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..color = Colors.white.withValues(alpha: 0.22),
    );

    for (var strand = 0; strand < strandCount; strand++) {
      final normalized = strand / (strandCount - 1);
      final offset = (normalized - 0.5) * 18;
      canvas.drawPath(
        _wavePath(size, phase, offset),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strand == strandCount ~/ 2 ? 1.35 : 0.75
          ..strokeCap = StrokeCap.round
          ..shader = gradient
          ..color = Colors.white.withValues(
            alpha: 0.34 + (1 - (normalized - 0.5).abs() * 2) * 0.54,
          ),
      );
    }
  }

  Path _wavePath(Size size, double phase, double strandOffset) {
    final path = Path();
    const samples = 72;
    for (var index = 0; index <= samples; index++) {
      final t = index / samples;
      final x = t * size.width;
      // 가장자리는 잔잔하고 가운데에서 크게 솟는 레퍼런스의 실루엣.
      final envelope = math.pow(math.sin(t * math.pi), 1.35).toDouble();
      final breathing = 0.92 + math.sin(phase + t * math.pi * 2) * 0.08;
      final carrier = math.sin(t * math.pi * 3.7 + phase * 0.34);
      final detail = math.sin(t * math.pi * 7.2 - phase * 0.22) * 0.18;
      final strandShape = strandOffset *
          envelope *
          (0.44 + 0.56 * math.sin(t * math.pi * 2.15 + phase * 0.12));
      final y = size.height / 2 +
          (carrier + detail) * size.height * 0.29 * envelope * breathing +
          strandShape;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant SvWavePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
