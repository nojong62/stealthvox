import 'dart:math' as math;
import 'dart:typed_data';

const _peakCeiling = 23170; // -3 dBFS.
const _maxGain = 2.0; // +6 dB.
const _targetRms = 4600.0;
const _noiseRms = 180.0;

({int peak, double rms}) _measure(ByteData samples, int from, int to) {
  var peak = 0;
  var energy = 0.0;
  for (var i = from; i < to; i += 2) {
    final value = samples.getInt16(i, Endian.little);
    peak = math.max(peak, value.abs());
    energy += value * value;
  }
  return (peak: peak, rms: math.sqrt(energy / ((to - from) ~/ 2)));
}

/// Original clips are decoded to a throwaway playback copy; saved PCM stays
/// byte-for-byte intact. Ignore silent windows when estimating loudness.
Uint8List levelSavedDuoVoice(Uint8List input, {required int sampleRate}) {
  if (input.isEmpty || input.length.isOdd || sampleRate <= 0) return input;
  final read = ByteData.sublistView(input);
  final bytesPerWindow = math.max(2, (sampleRate ~/ 50) * 2);
  var speechEnergy = 0.0;
  var speechSamples = 0;
  var peak = 0;
  for (var from = 0; from < input.length; from += bytesPerWindow) {
    final to = math.min(input.length, from + bytesPerWindow);
    final level = _measure(read, from, to);
    peak = math.max(peak, level.peak);
    if (level.rms >= _noiseRms) {
      final n = (to - from) ~/ 2;
      speechSamples += n;
      speechEnergy += level.rms * level.rms * n;
    }
  }
  if (peak == 0 || speechSamples < sampleRate ~/ 10) return input;
  final rms = math.sqrt(speechEnergy / speechSamples);
  final gain =
      math.min(_maxGain, math.min(_targetRms / rms, _peakCeiling / peak));
  if (gain < 1.12) return input;
  final output = Uint8List(input.length);
  final write = ByteData.sublistView(output);
  for (var i = 0; i < input.length; i += 2) {
    write.setInt16(
        i, (read.getInt16(i, Endian.little) * gain).round(), Endian.little);
  }
  return output;
}

/// Limited, gradual boost of decoded interpretation playback only.
/// This needs no look-ahead buffering, and leaves source/recorded audio alone.
class DuoLiveVoiceLeveler {
  DuoLiveVoiceLeveler({required this.sampleRate});

  final int sampleRate;
  double _gain = 1.0;

  Uint8List apply(Uint8List input) {
    if (input.isEmpty || input.length.isOdd || sampleRate <= 0) return input;
    final output = Uint8List(input.length);
    final read = ByteData.sublistView(input);
    final write = ByteData.sublistView(output);
    final blockBytes = math.max(2, (sampleRate ~/ 50) * 2);
    for (var from = 0; from < input.length; from += blockBytes) {
      final to = math.min(input.length, from + blockBytes);
      final level = _measure(read, from, to);
      final limit =
          level.peak == 0 ? _maxGain : math.max(1.0, _peakCeiling / level.peak);
      final target = level.rms < _noiseRms
          ? 1.0
          : math.max(
              1.0, math.min(_maxGain, math.min(_targetRms / level.rms, limit)));
      // Ramp up across about 200 ms; release and remove excessive gain sooner.
      final tau = target > _gain ? 0.20 : 0.06;
      final step = 1 - math.exp(-1 / (sampleRate * tau));
      if (_gain > limit) _gain = limit;
      for (var i = from; i < to; i += 2) {
        _gain += (target - _gain) * step;
        final value = (read.getInt16(i, Endian.little) * _gain).round();
        write.setInt16(i, value.clamp(-32768, 32767).toInt(), Endian.little);
      }
    }
    return output;
  }
}
