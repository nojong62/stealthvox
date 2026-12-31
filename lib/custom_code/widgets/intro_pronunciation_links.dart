import '/custom_code/widgets/sv_design.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// A gentle hover keeps the entire clickable card level and readable.
class IntroPronunciationFloat extends StatelessWidget {
  const IntroPronunciationFloat(
      {super.key, required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -math.sin(animation.value * math.pi * 2) * 3),
        child: child,
      ),
    );
  }
}

/// The free browser exercises are independent of app login and usage billing.
class IntroPronunciationLinks extends StatefulWidget {
  const IntroPronunciationLinks({
    super.key,
    this.languageCode,
    this.openLink,
  });

  final String? languageCode;
  final Future<bool> Function(Uri)? openLink;

  static const englishUrl = 'https://sv-speak.web.app/';
  static const koreanUrl = 'https://sv-korean.web.app/';

  static const _labels = <String, (String, String, String)>{
    'en': (
      'Free English pronunciation practice',
      'Free Korean pronunciation practice',
      'Unable to open the practice website.',
    ),
    'ko': ('무료 영어 발음 연습', '무료 한글 발음 연습', '발음 연습 사이트를 열 수 없습니다.'),
    'ja': ('無料英語発音練習', '無料韓国語発音練習', '練習サイトを開けません。'),
    'zh': ('免费英语发音练习', '免费韩语发音练习', '无法打开练习网站。'),
    'es': (
      'Práctica gratuita de pronunciación en inglés',
      'Práctica gratuita de pronunciación en coreano',
      'No se pudo abrir el sitio de práctica.',
    ),
    'fr': (
      'Entraînement gratuit à la prononciation anglaise',
      'Entraînement gratuit à la prononciation coréenne',
      'Impossible d’ouvrir le site.',
    ),
    'de': (
      'Kostenloses Englisch-Aussprachetraining',
      'Kostenloses Koreanisch-Aussprachetraining',
      'Die Übungsseite konnte nicht geöffnet werden.',
    ),
    'hi': (
      'मुफ़्त अंग्रेज़ी उच्चारण अभ्यास',
      'मुफ़्त कोरियाई उच्चारण अभ्यास',
      'अभ्यास वेबसाइट नहीं खुल सकी।',
    ),
    'ru': (
      'Бесплатная практика английского произношения',
      'Бесплатная практика корейского произношения',
      'Не удалось открыть сайт.',
    ),
    'pt': (
      'Prática gratuita de pronúncia em inglês',
      'Prática gratuita de pronúncia em coreano',
      'Não foi possível abrir o site.',
    ),
    'it': (
      'Esercizi gratuiti di pronuncia inglese',
      'Esercizi gratuiti di pronuncia coreana',
      'Impossibile aprire il sito.',
    ),
    'nl': (
      'Gratis Engelse uitspraakoefeningen',
      'Gratis Koreaanse uitspraakoefeningen',
      'De oefenwebsite kon niet worden geopend.',
    ),
  };

  @override
  State<IntroPronunciationLinks> createState() =>
      _IntroPronunciationLinksState();
}

class _IntroPronunciationLinksState extends State<IntroPronunciationLinks> {
  Timer? _timer;
  bool _korean = false;
  bool _pressed = false;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_pressed || _hovered) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => _korean = !_korean);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final labels = IntroPronunciationLinks._labels[code] ??
        IntroPronunciationLinks._labels['en']!;
    final label = _korean ? labels.$2 : labels.$1;
    final url = _korean
        ? IntroPronunciationLinks.koreanUrl
        : IntroPronunciationLinks.englishUrl;
    return Listener(
      onPointerDown: (_) {
        _pressed = true;
        _startTimer();
      },
      onPointerUp: (_) {
        _pressed = false;
        _startTimer();
      },
      onPointerCancel: (_) {
        _pressed = false;
        _startTimer();
      },
      child: TextButton(
        onHover: (hovered) {
          _hovered = hovered;
          _startTimer();
        },
        onPressed: () async {
          var opened = false;
          try {
            final uri = Uri.parse(url);
            opened = await (widget.openLink?.call(uri) ??
                launchUrl(uri, mode: LaunchMode.externalApplication));
          } catch (_) {
            // Browser failure must not prevent entry into the app.
          }
          if (!opened && context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(labels.$3)),
            );
          }
        },
        style: TextButton.styleFrom(
          foregroundColor: Sv.teal,
          backgroundColor: Sv.mint,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          minimumSize: const Size(0, 42),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
          ),
          side: BorderSide(color: Sv.teal.withValues(alpha: .24)),
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          elevation: const WidgetStatePropertyAll(2.5),
          shadowColor: WidgetStatePropertyAll(Sv.teal.withValues(alpha: .27)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
