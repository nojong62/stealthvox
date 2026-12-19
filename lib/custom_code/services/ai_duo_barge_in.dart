import 'dart:math' as math;
import 'dart:typed_data';
import 'pcm_audio_utils.dart';

/// Short-lived, in-memory detector for the AEC-treated mic during AI playback.
class AiDuoBargeIn {
  double _farPeak = -65;
  double _echoGain = -32;
  double _echoPeak = -60;
  int _playbackMs = 0;
  int _candidateMs = 0;
  final BytesBuilder _candidate = BytesBuilder();

  void start() {
    _farPeak = -65;
    _echoGain = -32;
    _echoPeak = -60;
    _playbackMs = 0;
    _candidateMs = 0;
    _candidate.clear();
  }

  void noteFarEnd(Uint8List pcm) {
    final level = pcm16LinearToDbfs(pcm16Rms(pcm));
    _farPeak = math.max(_farPeak, level);
  }

  /// Returns the start of the user's speech only after a sustained signal
  /// clearly above calibrated echo. No frame is written to persistent storage.
  Uint8List? observeMic(Uint8List pcm, {int sampleRate = kStealthVoxSttSampleRate}) {
    final ms = pcm16DurationMs(pcm.length, sampleRate: sampleRate);
    if (ms == 0 || ms > 120) return null;
    _playbackMs += ms;
    final level = pcm16LinearToDbfs(pcm16Rms(pcm));
    if (_playbackMs <= 320) {
      _echoPeak = math.max(_echoPeak, level);
      if (_farPeak > -42) {
        _echoGain = math.max(_echoGain, (level - _farPeak).clamp(-55, -3).toDouble());
      }
      return null;
    }
    final threshold = math.max(-35.0, math.max(_echoPeak + 8, _farPeak + _echoGain + 8));
    if (level < threshold) {
      _candidateMs = 0;
      _candidate.clear();
      return null;
    }
    _candidate.add(pcm);
    _candidateMs += ms;
    if (_candidateMs < 200) return null;
    _candidateMs = 0;
    return _candidate.takeBytes();
  }
}
