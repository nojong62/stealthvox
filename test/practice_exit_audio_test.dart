import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final code = File('lib/custom_code/widgets/chat_history_master.dart')
      .readAsStringSync()
      .replaceAll('\r\n', '\n');

  String region(String start, String end) {
    final offset = code.indexOf(start);
    return code.substring(offset, code.indexOf(end, offset + start.length));
  }

  test('practice X cancels playback before exposing study selection', () {
    final button = region(
        'final bool isComplete = currentIndex', 'if (_roleDiagnosticsEnabled)');
    expect(button, contains('onPressed: _backToStudySelect'));
    final exit = region('void _backToStudySelect()', 'void _openSpeechStage');
    final switchAt = exit.indexOf('_phase = ShadowingPhase.studySelect;');
    expect(switchAt, greaterThan(0));
    final beforeSwitch = exit.substring(0, switchAt);
    expect(beforeSwitch, contains('++_practicePlaybackRequest'));
    expect(beforeSwitch, contains('_stopTutorPlayback();'));
    expect(beforeSwitch, contains('audioPlayer.stop()'));

    final stop =
        region('void _cancelPracticeAudio()', 'void _showRoleSelectBubble');
    expect(stop, contains('_practiceFullbackCancellation = null;'));
    expect(stop, contains('cancellation?.complete();'));
    expect(stop, contains('_tutorAudioPlayer?.stop()'));
    expect(stop, contains('_practiceRetryPlayer?.stop()'));
    expect(stop, contains('_cancelPracticeAudio();'));
  });

  test('each fullback source is prepared and checked before sound starts', () {
    final replay = region('Future<void> _startTurnPracticeFullback()',
        'Widget _buildPracticeLineText');
    expect(replay,
        contains('identical(_practiceFullbackCancellation, cancelled)'));
    expect(replay, contains('_phase == ShadowingPhase.turnPractice'));
    expect(replay, isNot(contains('.play(')));
    expect(
      RegExp(r'if \(!current\(\)\) break;\s+await (?:player|userPlayer)\.resume\(\);')
          .allMatches(replay),
      hasLength(3),
    );
    expect(replay,
        contains('Future.any<void>([completer.future, cancelled.future])'));
  });
}
