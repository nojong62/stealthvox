import '/custom_code/widgets/sv_design.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '/custom_code/services/origin_surface_localization.dart';

class StudyTimerOverlay extends StatefulWidget {
  const StudyTimerOverlay({
    super.key,
    this.durationSeconds = 300,
    required this.onTimeUp,
    this.endMessageKey = 'trialEnded',
  });

  final int durationSeconds;

  /// 끝났을 때 띄울 문구 키(`OriginSurfaceCopy`). 기본은 Duo 게스트 5분.
  final String endMessageKey;
  final VoidCallback onTimeUp;

  @override
  State<StudyTimerOverlay> createState() => _StudyTimerOverlayState();
}

class _StudyTimerOverlayState extends State<StudyTimerOverlay> {
  late int _remaining;
  Timer? _timer;
  bool _showEndMessage = false;
  bool _didComplete = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.durationSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _timer?.cancel();
        return;
      }
      setState(() {
        _remaining--;
        if (_remaining <= 0) {
          _remaining = 0;
          _timer?.cancel();
          _showEndMessage = true;
        }
      });
      if (_remaining <= 0 && !_didComplete) {
        _didComplete = true;
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) widget.onTimeUp();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    if (_showEndMessage) return _buildEndMessage();
    return Positioned(
      // 히스토리 상단 액션(연습/번역/역할) 아래의 빈 영역에 배치한다.
      top: MediaQuery.of(context).padding.top + kToolbarHeight + 12,
      right: 16,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: _remaining <= 10
                ? const Color(0xFFFF4444).withValues(alpha: 0.85)
                : Sv.hero.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '${(_remaining ~/ 60).toString().padLeft(2, '0')}:${(_remaining % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEndMessage() {
    final copy = OriginSurfaceCopy.forSystemLocale();
    return Container(
      color: Sv.hero,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_added, size: 48, color: Sv.brand),
              SizedBox(height: 16),
              Text(
                copy[widget.endMessageKey],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 8),
              Text(
                copy['openingLogin'],
                style: TextStyle(color: Color(0xFFB0B0B0), fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
