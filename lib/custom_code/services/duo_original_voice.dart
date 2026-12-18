import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'duo_playback_level.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'pcm_audio_utils.dart';

const kDuoOriginalVoiceId = 'duo_original_voice_id';
const kDuoOriginalVoiceNoticeVersion = 'local-language-practice-v2';
const _storageChannel = MethodChannel('stealthvox/duo_voice_storage');
const _maxPcmBytes = kStealthVoxSttSampleRate * 2 * 40;
const _maxQueuedClips = 12;
final _validId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
final _savedClipName = RegExp(r'^([A-Za-z0-9_-]{1,128})\.([0-9]{13})\.pcm\.gz$');

typedef SavedDuoOriginalVoice = ({
  Set<String> clipIds,
  DateTime? playbackUntil,
});

bool get duoOriginalVoiceSupported =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS);

String duoOriginalVoiceConsentNotice(String noticeLocale) => noticeLocale ==
        'ko'
    ? '두 회원이 모두 동의하면 각자의 실제 목소리가 상대의 공부방에 저장됩니다. 서버의 원음은 최대 30일 동안 내려받을 수 있고, 휴대폰에 받은 원음은 통화일부터 최대 6개월 동안 이 앱에서 연습에 쓸 수 있습니다. 공부방을 삭제하면 원음도 지워집니다.\n\n'
        '동의하면 상대의 목소리를 내 휴대폰에 저장해 개인 어학 연습에만 사용하며, 다른 사람에게 보내거나 외부에 게시·공유하지 않기로 약속합니다.'
    : 'If both members agree, each person’s real voice can be saved in the other person’s Study Room. Recordings can be downloaded for up to 30 days and played in this app for up to six months from the call date. Deleting the Study Room also deletes its saved recordings.\n\n'
        'By agreeing, you agree to save your partner’s voice on your phone for personal language practice only and never send it to others, post it, or share it outside the app.';

DocumentReference<Map<String, dynamic>> duoOriginalVoiceGrant(String roomId) =>
    FirebaseFirestore.instance.collection('duo_original_voice').doc(roomId);

class DuoOriginalVoiceUpload {
  DuoOriginalVoiceUpload(this.roomId);

  final String roomId;
  final _captured = <String, Uint8List>{};
  final _pending = <String, Uint8List>{};
  StreamSubscription? _subscription;
  bool _approved = false;
  bool _uploading = false;
  bool _closed = false;
  bool _discarded = false;

  Future<void> allow(String historyId, {required String noticeLocale}) async {
    await FirebaseFunctions.instance
        .httpsCallable(
      'allowDuoOriginalVoice',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 5)),
    )
        .call(
      {
        'roomId': roomId,
        'historyId': historyId,
        'acceptedNoticeVersion': kDuoOriginalVoiceNoticeVersion,
        'noticeLocale': noticeLocale,
      },
    );
    if (_closed) return;
    _subscription = duoOriginalVoiceGrant(roomId).snapshots().listen((snap) {
      if (_closed) return;
      final grant = snap.data();
      if (grant?['revokedAt'] != null) {
        close(discard: true);
        return;
      }
      _approved = _hasBothVoiceConsents(grant);
      if (_approved) unawaited(_drain());
    }, onError: (Object error) {
      close(discard: true);
      debugPrint('[DUO-ORIGINAL-VOICE] grant ${error.runtimeType}');
    });
  }

  void capture(String itemId, Uint8List pcm) {
    if (_closed || pcm.isEmpty || pcm.length > _maxPcmBytes) return;
    if (_captured.length >= _maxQueuedClips) {
      _captured.remove(_captured.keys.first);
    }
    _captured[itemId] = pcm;
  }

  String? publish(String itemId, String clipId) {
    final pcm = _captured.remove(itemId);
    if (_closed ||
        pcm == null ||
        !_validId.hasMatch(clipId) ||
        _pending.length >= _maxQueuedClips) {
      return null;
    }
    _pending[clipId] = pcm;
    if (_approved) unawaited(_drain());
    return clipId;
  }

  Future<void> _drain() async {
    if (_uploading) return;
    _uploading = true;
    try {
      while (_approved && !_discarded && _pending.isNotEmpty) {
        final clipId = _pending.keys.first;
        final pcm = _pending.remove(clipId)!;
        try {
          final audio = await compute(_compressedClip, pcm);
          if (_discarded) break;
          await FirebaseFunctions.instance
              .httpsCallable(
            'uploadDuoOriginalVoice',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 10)),
          )
              .call({'roomId': roomId, 'clipId': clipId, 'audio': audio});
        } catch (error) {
          debugPrint('[DUO-ORIGINAL-VOICE] upload ${error.runtimeType}');
        }
      }
    } finally {
      _uploading = false;
    }
  }

  void close({bool discard = false}) {
    _closed = true;
    _discarded = _discarded || discard;
    _captured.clear();
    if (_discarded || !_approved) _pending.clear();
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}

String _compressedClip(Uint8List pcm) => base64Encode(gzip.encode(pcm));

bool _hasBothVoiceConsents(Map<String, dynamic>? grant) {
  return ['host', 'partner'].every((side) {
    final consent = grant?['${side}Consent'];
    final history = grant?['${side}HistoryId'];
    return history is String &&
        history.isNotEmpty &&
        consent is Map &&
        consent['noticeVersion'] == kDuoOriginalVoiceNoticeVersion &&
        consent['acceptedAt'] is Timestamp;
  });
}

String? duoOriginalVoiceSpeaker(
  Map<String, dynamic>? grant, {
  required String uid,
  required String historyId,
}) {
  if (grant == null ||
      grant['revokedAt'] != null ||
      !_hasBothVoiceConsents(grant) ||
      duoOriginalVoicePlaybackUntil(grant)?.isAfter(DateTime.now()) != true) {
    return null;
  }
  if (grant['hostUid'] == uid &&
      grant['hostHistoryId'] == historyId &&
      grant['hostHistoryDeletedAt'] == null) {
    return 'partner';
  }
  if (grant['partnerUid'] == uid &&
      grant['partnerHistoryId'] == historyId &&
      grant['partnerHistoryDeletedAt'] == null) {
    return 'host';
  }
  return null;
}

DateTime? duoOriginalVoicePlaybackUntil(Map<String, dynamic>? grant) {
  final deadline = grant?['localPlaybackUntil'];
  return deadline is Timestamp ? deadline.toDate() : null;
}

bool duoOriginalVoiceDownloadAvailable(Map<String, dynamic>? grant) {
  final expiresAt = grant?['expiresAt'];
  return grant?['revokedAt'] == null &&
      expiresAt is Timestamp &&
      expiresAt.toDate().isAfter(DateTime.now()) &&
      duoOriginalVoicePlaybackUntil(grant)?.isAfter(DateTime.now()) == true;
}

Future<Uint8List?> readDuoOriginalVoice(
  String roomId,
  String speaker,
  String clipId,
) async {
  if (!_validId.hasMatch(roomId) ||
      !_validId.hasMatch(clipId) ||
      (speaker != 'host' && speaker != 'partner')) return null;
  return FirebaseStorage.instance
      .ref('duo_original_voice/$roomId/$speaker/$clipId.pcm.gz')
      .getData(2097152)
      .timeout(const Duration(seconds: 4));
}

Future<bool> isDuoOriginalVoiceDecodable(Uint8List packed) async {
  try {
    return (await compute(_decodeClip, packed)).isNotEmpty;
  } catch (_) {
    return false;
  }
}

Future<File> prepareDuoOriginalVoiceFile(
    String historyId, Uint8List packed) async {
  final wav = await compute(_decodeClipForPlayback, packed);
  final directory = await _voicePlaybackDirectory(historyId);
  await directory.create(recursive: true);
  final temporary = await directory.createTemp();
  try {
    return await File('${temporary.path}/voice.wav').writeAsBytes(wav);
  } catch (_) {
    if (await temporary.exists()) await temporary.delete(recursive: true);
    rethrow;
  }
}

Future<Directory> _voicePlaybackDirectory(String historyId) async {
  if (!_validId.hasMatch(historyId)) throw const FormatException('Invalid room');
  final cache = await getTemporaryDirectory();
  return Directory('${cache.path}/duo_voice_playback/$historyId');
}

Future<void> releaseDuoOriginalVoiceFile(File? file) async {
  if (file == null) return;
  try {
    if (await file.parent.exists()) await file.parent.delete(recursive: true);
  } on FileSystemException {
    // The local cache may already have been cleared.
  }
}

Future<Directory> _voiceOwnerStorage(String uid) async {
  if (uid.isEmpty) throw const FormatException('Invalid voice archive owner');
  final root = await _storageChannel.invokeMethod<String>('privateDirectory');
  if (root == null || root.isEmpty) {
    throw const FileSystemException('Private voice storage unavailable');
  }
  final owner = base64Url.encode(utf8.encode(uid));
  return Directory('$root/duo_original_voice/$owner');
}

Future<Directory> _voiceStorage(String uid, String historyId) async {
  if (!_validId.hasMatch(historyId)) throw const FormatException('Invalid room');
  final owner = await _voiceOwnerStorage(uid);
  return Directory('${owner.path}/$historyId');
}

Future<SavedDuoOriginalVoice> _scanVoiceArchive(
  Directory directory,
  DateTime now,
) async {
  final ids = <String>{};
  DateTime? playbackUntil;
  if (await directory.exists()) {
    await for (final file in directory.list(followLinks: false)) {
      if (file is! File) continue;
      final match = _savedClipName.firstMatch(file.uri.pathSegments.last);
      if (match == null) continue;
      final deadline = DateTime.fromMillisecondsSinceEpoch(
        int.parse(match.group(2)!),
      );
      if (!deadline.isAfter(now)) {
        try {
          await file.delete();
        } on FileSystemException {
          // Another expiry or study-room deletion may already have removed it.
        }
        continue;
      }
      if (playbackUntil == null || deadline.isBefore(playbackUntil)) {
        playbackUntil = deadline;
        ids.clear();
      }
      if (playbackUntil?.isAtSameMomentAs(deadline) == true) {
        ids.add(match.group(1)!);
      }
    }
  }
  return (clipIds: ids, playbackUntil: playbackUntil);
}

Future<SavedDuoOriginalVoice> savedDuoOriginalVoiceClips(
  String uid,
  String historyId, {
  DateTime? now,
}) async {
  try {
    final directory = await _voiceStorage(uid, historyId);
    return await _scanVoiceArchive(directory, now ?? DateTime.now());
  } catch (error) {
    debugPrint('[DUO-ORIGINAL-VOICE] list ${error.runtimeType}');
    return (clipIds: <String>{}, playbackUntil: null);
  }
}

Future<void> purgeExpiredDuoOriginalVoice(String uid) async {
  if (!duoOriginalVoiceSupported) return;
  try {
    final owner = await _voiceOwnerStorage(uid);
    if (!await owner.exists()) return;
    final now = DateTime.now();
    await for (final room in owner.list(followLinks: false)) {
      if (room is Directory) await _scanVoiceArchive(room, now);
    }
  } catch (error) {
    debugPrint('[DUO-ORIGINAL-VOICE] purge ${error.runtimeType}');
  }
}

Future<Uint8List?> readSavedDuoOriginalVoice(
  String uid,
  String historyId,
  String clipId, {
  required DateTime playbackUntil,
  DateTime? now,
}) async {
  if (!_validId.hasMatch(clipId) ||
      !playbackUntil.isAfter(now ?? DateTime.now())) return null;
  try {
    final directory = await _voiceStorage(uid, historyId);
    return await _savedVoiceFile(directory, clipId, playbackUntil).readAsBytes();
  } on FileSystemException {
    return null;
  }
}

Future<void> saveDuoOriginalVoice(
  String uid,
  String historyId,
  String clipId,
  Uint8List packed, {
  required DateTime playbackUntil,
}) async {
  if (!_validId.hasMatch(clipId) || !playbackUntil.isAfter(DateTime.now())) {
    throw const FormatException('Original voice playback has expired');
  }
  final directory = await _voiceStorage(uid, historyId);
  await directory.create(recursive: true);
  final temporary = await directory.createTemp();
  try {
    final file = File('${temporary.path}/clip.pcm.gz');
    await file.writeAsBytes(packed);
    await file.rename(_savedVoiceFile(directory, clipId, playbackUntil).path);
  } finally {
    if (await temporary.exists()) await temporary.delete(recursive: true);
  }
}

File _savedVoiceFile(Directory directory, String clipId, DateTime deadline) =>
    File('${directory.path}/$clipId.${deadline.millisecondsSinceEpoch}.pcm.gz');

Future<void> clearSavedDuoOriginalVoice(String uid, String historyId) async {
  if (!duoOriginalVoiceSupported || !_validId.hasMatch(historyId)) return;
  try {
    final directory = await _voiceStorage(uid, historyId);
    if (await directory.exists()) await directory.delete(recursive: true);
    final playback = await _voicePlaybackDirectory(historyId);
    if (await playback.exists()) await playback.delete(recursive: true);
  } catch (error) {
    debugPrint('[DUO-ORIGINAL-VOICE] clear ${error.runtimeType}');
  }
}

String? duoOriginalVoiceCaption(
  Map<String, dynamic> message,
  String targetLanguage, {
  required bool edited,
}) {
  final clipId = message[kDuoOriginalVoiceId];
  final origin = (message['partner_origin_text'] ?? '').toString().trim();
  final language = (message['partner_origin_lang'] ?? '').toString().trim();
  if (message['duo_mode'] != 'interpreter' ||
      message['role'] != 'SYSTEM' ||
      edited ||
      clipId is! String ||
      !_validId.hasMatch(clipId) ||
      origin.isEmpty ||
      language.isEmpty ||
      language.toLowerCase() != targetLanguage.trim().toLowerCase()) {
    return null;
  }
  return origin;
}

Uint8List _decodeClipForPlayback(Uint8List packed) {
  final pcm = _unpackDuoVoice(packed);
  return pcm16ToWav(
    levelSavedDuoVoice(pcm, sampleRate: kStealthVoxSttSampleRate),
    sampleRate: kStealthVoxSttSampleRate,
  );
}

Uint8List _decodeClip(Uint8List packed) =>
    pcm16ToWav(_unpackDuoVoice(packed), sampleRate: kStealthVoxSttSampleRate);

Uint8List _unpackDuoVoice(Uint8List packed) {
  final destination = _BoundedPcmSink();
  final decoder = gzip.decoder.startChunkedConversion(destination);
  decoder.add(packed);
  decoder.close();
  final pcm = destination.bytes.takeBytes();
  if (pcm.isEmpty || pcm.length.isOdd)
    throw const FormatException('Invalid PCM');
  return pcm;
}

class _BoundedPcmSink implements Sink<List<int>> {
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    if (bytes.length + data.length > _maxPcmBytes) {
      throw const FormatException('Original voice clip is too large');
    }
    bytes.add(data);
  }

  @override
  void close() {}
}
