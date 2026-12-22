import 'dart:math' as math;
import 'dart:typed_data' show ByteData, Endian, Uint8List;
import 'package:flutter/services.dart' show MethodChannel;
import 'pcm_audio_utils.dart';

typedef PracticeLevel = ({double rms, double peak});
typedef PlaybackCopy = ({Uint8List bytes, String note});

/// Ignore pauses using 20 ms frames, gated at -50 dBFS and 20 dB below
/// the loudest frame. Peak is measured across the entire recording.
PracticeLevel practiceLevel(Uint8List pcm, int rate, {int channels = 1}) {
  final data = ByteData.sublistView(pcm);
  final frame = math.max(1, (rate * .02).round()) * channels;
  final energies = <double>[];
  double peak = 0, maxEnergy = 0;
  final length = pcm.length ~/ 2;
  for (int offset = 0; offset < length; offset += frame) {
    final end = math.min(offset + frame, length);
    double sum = 0;
    for (int i = offset; i < end; i++) {
      final v = data.getInt16(2 * i, Endian.little) / 32768.0;
      sum += v * v;
      peak = math.max(peak, v.abs());
    }
    final energy = sum / (end - offset);
    maxEnergy = math.max(maxEnergy, energy);
    energies.add(energy);
  }
  final gate = math.max(.00001, maxEnergy * .01);
  double total = 0;
  int count = 0;
  for (final value in energies) {
    if (value >= gate) {
      total += value;
      count++;
    }
  }
  return (rms: count < 3 ? 0.0 : math.sqrt(total / count), peak: peak);
}

PlaybackCopy matchedTake(Uint8List wav, double target) {
  final pcm = wavToPcm16(wav);
  if (pcm == null || target < .006 || !target.isFinite) {
    return (bytes: wav, note: '원래 음량으로 재생했습니다.');
  }
  final level = practiceLevel(pcm, 24000);
  if (level.rms < .006) {
    return (bytes: wav, note: '녹음이 작아 원래 음량으로 재생했습니다. 가까이서 다시 녹음하세요.');
  }
  final gain =
      math.min(target / level.rms, math.min(3.98107, .94 / level.peak));
  final copy = ByteData.sublistView(pcm);
  for (int i = 0; i < pcm.length; i += 2) {
    copy.setInt16(
        i, (copy.getInt16(i, Endian.little) * gain).round(), Endian.little);
  }
  return (
    bytes: pcm16ToWav(pcm, sampleRate: 24000),
    note: level.peak >= .999 ? '녹음이 찌그러질 수 있습니다. 조금 떨어져 다시 녹음하세요.' : ''
  );
}

Future<PlaybackCopy> preparePracticeCopy(
    Uint8List reference, Uint8List take) async {
  try {
    final pcm = wavToPcm16(reference);
    if (pcm != null) {
      final fmt = ByteData.sublistView(reference);
      if (fmt.getUint16(20, Endian.little) == 1 &&
          fmt.getUint16(34, Endian.little) == 16) {
        return matchedTake(
            take,
            practiceLevel(pcm, fmt.getUint32(24, Endian.little),
                    channels: fmt.getUint16(22, Endian.little).clamp(1, 8))
                .rms);
      }
    } else {
      final decoded = await const MethodChannel('stealthvox/practice_pcm')
          .invokeMapMethod<String, dynamic>('reference', reference);
      if (decoded != null) {
        return matchedTake(
            take,
            practiceLevel(decoded['pcm'], decoded['rate'],
                    channels: decoded['channels'])
                .rms);
      }
    }
  } catch (_) {/* Unsupported reference formats retain original volume. */}
  return matchedTake(take, 0);
}
