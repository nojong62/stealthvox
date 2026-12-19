import 'dart:typed_data';
import 'pcm_audio_utils.dart';

/// Recover a sustained speech segment from the actual buffered microphone PCM.
/// This keeps the same dBFS rejection threshold, not a bypass for quiet noise.
/// Sliding over the pre-roll avoids losing syllables before the VAD callback.
double? aiDuoStrongestSpeechDbfs(Uint8List pcm, int sampleRate) {
  if (sampleRate <= 0) return null;
  final bytesPerWindow = (sampleRate * 150 ~/ 1000) * 2;
  final step = (sampleRate * 30 ~/ 1000) * 2;
  if (step <= 0 || pcm.lengthInBytes < bytesPerWindow) return null;
  final end = pcm.lengthInBytes - bytesPerWindow;
  var strongest = 0.0;
  for (var i = 0; i <= end; i += step) {
    final rms = pcm16Rms(Uint8List.sublistView(pcm, i, i + bytesPerWindow));
    if (rms > strongest) strongest = rms;
  }
  final last = (end ~/ 2) * 2;
  final tail = pcm16Rms(Uint8List.sublistView(pcm, last, last + bytesPerWindow));
  return pcm16LinearToDbfs(tail > strongest ? tail : strongest);
}
