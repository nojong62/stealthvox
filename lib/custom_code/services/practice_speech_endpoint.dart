import 'dart:math' as math;

enum PracticeEndpoint { waiting, quiet, noSpeech, safetyLimit }

/// Monotonic, local endpoint detection. Uses levels only, never the audio or text.
class PracticeSpeechEndpoint {
  static const quietMs = 1500;
  static const _onsetDb = -40.0;
  static const _maxGapMs = 750;
  final _samples = <({int ms, double db})>[];
  double _peak = -120;
  double _secondPeak = -120;
  int? _firstVoiceMs;
  final _noiseSamples = <double>[];
  int? _weakVoiceCandidateMs;
  double _endSilenceDb = _onsetDb;

  // Local level only; avoid extra work on ordinary or loud recordings.
  bool get shouldBoostForRecognition => hasSpoken && _peak <= -30;

  void _detectOnset(int elapsedMs, double db) {
    if (db > _onsetDb) {
      _firstVoiceMs = elapsedMs;
      return;
    }
    if (_noiseSamples.length >= 3) {
      final ordered = [..._noiseSamples]..sort();
      final floor = ordered[ordered.length ~/ 2];
      if (db >= math.max(-53.0, floor + 8)) {
        final first = _weakVoiceCandidateMs;
        _weakVoiceCandidateMs = elapsedMs;
        if (first != null && elapsedMs - first <= 400) {
          _firstVoiceMs = first;
          _endSilenceDb = math.min(_onsetDb, math.max(-58.0, floor + 4));
        }
        // Do not fold a candidate speech peak into the noise estimate.
        return;
      }
    }
    _weakVoiceCandidateMs = null;
    _noiseSamples.add(db);
    if (_noiseSamples.length > 8) _noiseSamples.removeAt(0);
  }

  bool get hasSpoken => _firstVoiceMs != null;

  PracticeEndpoint add(int elapsedMs, double db) {
    if (db == double.negativeInfinity) db = -120;
    if (!db.isFinite) {
      _samples.clear();
      _weakVoiceCandidateMs = null;
    }
    if (db.isFinite) {
      if (!hasSpoken) _detectOnset(elapsedMs, db);
      if (hasSpoken) {
        if (db >= _peak) {
          _secondPeak = _peak;
          _peak = db;
        } else if (db > _secondPeak) {
          _secondPeak = db;
        }
        if (_samples.isNotEmpty && elapsedMs - _samples.last.ms > _maxGapMs) {
          _samples.clear();
        }
        _samples.add((ms: elapsedMs, db: db));
        final cutoff = elapsedMs - quietMs;
        while (_samples.length > 1 && _samples[1].ms <= cutoff) {
          _samples.removeAt(0);
        }
        if (_samples.length >= 3 &&
            _samples.first.ms <= cutoff &&
            elapsedMs - _firstVoiceMs! >= quietMs &&
            _isQuiet()) {
          return PracticeEndpoint.quiet;
        }
      }
    }
    if (hasSpoken && elapsedMs >= 30000) return PracticeEndpoint.safetyLimit;
    if (!hasSpoken && elapsedMs >= 10000) return PracticeEndpoint.noSpeech;
    return PracticeEndpoint.waiting;
  }

  bool _isQuiet() {
    // Always honor ordinary silence. For a steady higher floor, require a
    // clear drop from at least two earlier peaks and a nearly flat baseline.
    if (_mostlyBelow(_endSilenceDb)) return true;
    final sorted = _samples.map((s) => s.db).toList()..sort();
    final low = sorted[(sorted.length - 1) ~/ 5];
    final high = sorted[(sorted.length - 1) * 4 ~/ 5];
    return high <= -28 &&
        high - low <= 4 &&
        _secondPeak >= high + 8 &&
        _mostlyBelow(math.min(-25.0, high + 3));
  }

  bool _mostlyBelow(double ceiling) {
    // One isolated excursion (e.g. a click) is tolerated, never a pair of
    // loud samples or a currently loud sample at the end of the window.
    if (_samples.last.db > ceiling) return false;
    final loud = _samples.where((s) => s.db > ceiling).toList();
    if (loud.isEmpty) return true;
    if (loud.length != 1) return false;
    final at = _samples.indexOf(loud.single);
    final before = at == 0 ? loud.single.ms : _samples[at - 1].ms;
    return _samples[at + 1].ms - before <= 240;
  }
}
