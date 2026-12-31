import 'package:flutter/material.dart';

/// Shared dimensions from the 390 × 844 designs. Heights are minima so
/// translated labels and accessible text can wrap.
abstract final class Sv {
  static const canvas = Color(0xFFF7F7FB);
  static const ink = Color(0xFF202133);
  static const muted = Color(0xFF686B80);
  static const line = Color(0xFFE3E4ED);
  static const hero = Color(0xFF262044);
  static const brand = Color(0xFFC4B4FF);
  static const purple = Color(0xFF6642CE);
  static const lavender = Color(0xFFF0EBFF);
  static const teal = Color(0xFF137D77);
  static const mint = Color(0xFFE3F4EE);
  static const warning = Color(0xFF995709);
  static const error = Color(0xFFB3233B);
  static const faint = Color(0xFF9496A8);
  static const cardRadius = BorderRadius.all(Radius.circular(20));
  static const actionRadius = BorderRadius.all(Radius.circular(16));
  static const gap = SizedBox(height: 14);
  static const title = TextStyle(
      fontFamily: 'Roboto',
      fontSize: 25,
      height: 1.45,
      color: ink,
      fontWeight: FontWeight.w700);
  static const body =
      TextStyle(fontFamily: 'Roboto', fontSize: 15, height: 1.45, color: muted);
  static const caption =
      TextStyle(fontFamily: 'Roboto', fontSize: 13, height: 1.45, color: muted);
  static const label = TextStyle(
      fontFamily: 'Roboto',
      fontSize: 16,
      height: 1.45,
      fontWeight: FontWeight.w700);

  static BoxDecoration card(
          {Color color = Colors.white,
          Color? border,
          BorderRadius radius = cardRadius}) =>
      BoxDecoration(
          color: color,
          borderRadius: radius,
          border: border != null || color == Colors.white
              ? Border.all(color: border ?? line)
              : null);

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(seedColor: purple).copyWith(
        primary: purple,
        secondary: teal,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        surface: Colors.white,
        onSurface: ink,
        onSurfaceVariant: muted,
        primaryContainer: lavender,
        secondaryContainer: mint,
        outline: muted,
        outlineVariant: line,
        error: error);
    const shape = RoundedRectangleBorder(borderRadius: actionRadius);
    const panel = RoundedRectangleBorder(borderRadius: cardRadius);
    const field = OutlineInputBorder(
        borderRadius: actionRadius, borderSide: BorderSide(color: line));
    return ThemeData(
        useMaterial3: false,
        colorScheme: scheme,
        primaryColor: purple,
        scaffoldBackgroundColor: canvas,
        canvasColor: Colors.white,
        dividerColor: line,
        disabledColor: faint,
        splashColor: purple.withValues(alpha: .07),
        appBarTheme: const AppBarTheme(
            backgroundColor: canvas, foregroundColor: ink, elevation: 0),
        dialogTheme: const DialogThemeData(
            backgroundColor: Colors.white,
            shape: panel,
            elevation: 2,
            titleTextStyle: TextStyle(
                color: ink,
                fontSize: 20,
                height: 1.4,
                fontWeight: FontWeight.bold),
            contentTextStyle: body),
        bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: canvas,
            modalBackgroundColor: canvas,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
        cardTheme: const CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: cardRadius, side: BorderSide(color: line))),
        snackBarTheme: const SnackBarThemeData(
            backgroundColor: hero,
            actionTextColor: brand,
            contentTextStyle: TextStyle(color: Colors.white)),
        inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            hintStyle: body,
            labelStyle: caption,
            border: field,
            enabledBorder: field,
            focusedBorder: field.copyWith(
                borderSide: const BorderSide(color: purple, width: 1.5))),
        iconTheme: const IconThemeData(color: muted),
        iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
                minimumSize: const Size.square(48),
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard)),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: purple,
                foregroundColor: Colors.white,
                shape: shape,
                minimumSize: const Size(48, 48),
                textStyle: label)),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
                shape: shape,
                minimumSize: const Size(48, 48))),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: purple,
                shape: shape,
                side: const BorderSide(color: line),
                minimumSize: const Size(48, 48))),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
                foregroundColor: purple,
                shape: shape,
                minimumSize: const Size(48, 48))),
        materialTapTargetSize: MaterialTapTargetSize.padded);
  }
}

/// Use logical layout width and the user's text scale, not device models.
abstract final class SvResponsive {
  static double gutter(BuildContext context, double width) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return width < 340 ? 12 : (width < 380 || large ? 16 : 24);
  }

  static double inset(BuildContext context, double width, double requested) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
    return requested
        .clamp(
            0.0, width < 290 ? 12.0 : (width < 340 || large ? 16.0 : requested))
        .toDouble();
  }

  static bool stacked(BuildContext context, double width, {double at = 280}) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return width < at * scale.clamp(1.0, 1.5);
  }
}

/// Fit short interface labels to their preferred lines with actual font metrics.
/// If the readable minimum cannot fit, allow extra lines rather than clipping.
/// Conversation and practice body text retains the user's normal text scale.
class SvAdaptiveText extends StatelessWidget {
  const SvAdaptiveText(this.text,
      {super.key,
      required this.style,
      this.preferredLines = 1,
      this.minFontSize,
      this.textAlign});
  final String text;
  final TextStyle style;
  final int preferredLines;
  final double? minFontSize;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final inherited = DefaultTextStyle.of(context).style.merge(style);
    final base = inherited.fontSize ?? 14;
    final scaler = MediaQuery.textScalerOf(context);
    final desired = scaler.scale(base);
    final floor = (minFontSize ?? base * .84).clamp(0.0, desired).toDouble();
    return LayoutBuilder(builder: (context, box) {
      if (!box.hasBoundedWidth || box.maxWidth <= 0) {
        return Text(text, style: style, textAlign: textAlign);
      }
      final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: TextScaler.noScaling,
          locale: Localizations.maybeLocaleOf(context),
          maxLines: preferredLines);
      bool fits(double size) {
        painter.text =
            TextSpan(text: text, style: inherited.copyWith(fontSize: size));
        painter.layout(maxWidth: box.maxWidth);
        return !painter.didExceedMaxLines;
      }

      var chosen = desired;
      if (!fits(desired)) {
        var lo = floor;
        var hi = desired;
        if (fits(floor)) {
          for (var i = 0; i < 12; i++) {
            final mid = (lo + hi) / 2;
            if (fits(mid)) {
              lo = mid;
            } else {
              hi = mid;
            }
          }
        }
        chosen = lo;
      }
      painter.dispose();
      return Text(text,
          style: inherited.copyWith(fontSize: chosen),
          textScaler: TextScaler.noScaling,
          textAlign: textAlign,
          softWrap: true);
    });
  }
}

class SvPanel extends StatelessWidget {
  const SvPanel(
      {super.key,
      required this.child,
      this.color = Colors.white,
      this.inset = 18,
      this.minHeight = 0,
      this.border});
  final Widget child;
  final Color color;
  final Color? border;
  final double inset, minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        return Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: minHeight),
            padding: EdgeInsets.all(
                SvResponsive.inset(context, box.maxWidth, inset)),
            decoration: Sv.card(color: color, border: border),
            child: child);
      });
}

class SvAction extends StatelessWidget {
  const SvAction(this.label,
      {super.key,
      required this.onPressed,
      this.secondary = false,
      this.busy = false,
      this.height = 54,
      this.fillColor});
  final String label;
  final VoidCallback? onPressed;
  final bool secondary, busy;
  final double height;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: ElevatedButton(
          onPressed: busy ? null : onPressed,
          style: ElevatedButton.styleFrom(
              minimumSize: Size(48, height),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              backgroundColor: secondary ? Colors.white : (fillColor ?? Sv.purple),
              foregroundColor: secondary ? Sv.purple : Colors.white,
              disabledBackgroundColor: Sv.line,
              disabledForegroundColor: Sv.muted,
              elevation: 0,
              textStyle: Sv.label,
              shape:
                  const RoundedRectangleBorder(borderRadius: Sv.actionRadius),
              side: secondary ? const BorderSide(color: Sv.line) : null),
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(label, textAlign: TextAlign.center)));
}

class SvNav extends StatelessWidget {
  const SvNav(this.stage,
      {super.key, this.onBack, this.trailing, this.backLabel});
  final String stage;
  final VoidCallback? onBack;
  final Widget? trailing;
  final String? backLabel;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Row(children: [
        if (onBack != null) ...[
          Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: IconButton(
                  onPressed: onBack,
                  tooltip: backLabel ??
                      MaterialLocalizations.of(context).backButtonTooltip,
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Sv.ink,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  icon: const Icon(Icons.chevron_left_rounded,
                      color: Sv.ink, size: 26))),
          const SizedBox(width: 8)
        ],
        Expanded(child: Text(stage, style: Sv.caption)),
        if (trailing != null) trailing!,
        const SizedBox(
            width: 44,
            child: Text('SV',
                style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 16,
                    color: Sv.purple,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center)),
        const SizedBox(width: 20),
      ]));
}

/// Keep actions within thumb reach on tall displays and scroll the whole
/// page on shorter ones. Additional material follows below the first viewport.
/// Tap an element at the bottom of a scroll view to return to its beginning.
class SvScrollToTop extends StatelessWidget {
  const SvScrollToTop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final position = Scrollable.maybeOf(context)?.position;
          if (position == null || !position.hasContentDimensions) return;
          if (MediaQuery.disableAnimationsOf(context)) {
            position.jumpTo(position.minScrollExtent);
          } else {
            position.animateTo(
              position.minScrollExtent,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
            );
          }
        },
        child: child,
      );
}

class SvPage extends StatelessWidget {
  const SvPage(
      {super.key, required this.body, required this.actions, this.after});
  final List<Widget> body, actions;
  final Widget? after;
  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LayoutBuilder(builder: (context, size) {
            final top =
                (24 - MediaQuery.viewPaddingOf(context).top).clamp(6.0, 24.0);
            final gutter = SvResponsive.gutter(context, size.maxWidth);
            return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(gutter, top, gutter, 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                          constraints: BoxConstraints(
                              minHeight: (size.maxHeight - top - 24)
                                  .clamp(0, double.infinity)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: body),
                                Padding(
                                    padding: const EdgeInsets.only(top: 20),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: actions))
                              ])),
                      if (after != null) ...[
                        const SizedBox(height: 24),
                        after!
                      ],
                    ]));
          })));
}

class SvMessage extends StatelessWidget {
  const SvMessage(
      {super.key,
      required this.mine,
      required this.speaker,
      required this.child,
      this.review = false,
      this.warning = false});
  final bool mine, review, warning;
  final String speaker;
  final Widget child;
  @override
  Widget build(BuildContext context) => SvPanel(
      minHeight: review && mine ? 108 : 99,
      color: mine && !review ? Sv.lavender : Colors.white,
      border: warning ? Sv.warning : null,
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(speaker,
                textAlign: mine ? TextAlign.left : TextAlign.right,
                style: TextStyle(
                    color: mine ? Sv.purple : Sv.teal,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.45)),
            const SizedBox(height: 7),
            child
          ]));
}
