import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stealth_vox/custom_code/services/duo_original_voice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'only unedited partner lines in the study language can use original voice',
      () {
    final message = <String, dynamic>{
      'duo_mode': 'interpreter',
      'role': 'SYSTEM',
      kDuoOriginalVoiceId: 'GUEST-3-123',
      'partner_origin_text': 'What have you been up to lately?',
      'partner_origin_lang': 'English',
    };
    expect(duoOriginalVoiceCaption(message, 'English', edited: false),
        'What have you been up to lately?');
    expect(duoOriginalVoiceCaption(message, 'English', edited: true), isNull);
    expect(duoOriginalVoiceCaption(message, 'Korean', edited: false), isNull);
    expect(
      duoOriginalVoiceCaption(
        {...message, 'duo_mode': 'direct'},
        'English',
        edited: false,
      ),
      isNull,
    );
    expect(
      duoOriginalVoiceCaption(
        {...message, 'role': 'HOST'},
        'English',
        edited: false,
      ),
      isNull,
    );
  });

  test('each member can hear only the other person from their own study room',
      () {
    final consent = {
      'noticeVersion': kDuoOriginalVoiceNoticeVersion,
      'acceptedAt': Timestamp.now(),
    };
    final grant = <String, dynamic>{
      'hostUid': 'host',
      'partnerUid': 'partner',
      'hostHistoryId': 'host-room',
      'partnerHistoryId': 'partner-room',
      'hostConsent': consent,
      'partnerConsent': consent,
      'expiresAt':
          Timestamp.fromDate(DateTime.now().add(const Duration(days: 1))),
      'localPlaybackUntil':
          Timestamp.fromDate(DateTime.now().add(const Duration(days: 180))),
    };
    expect(duoOriginalVoiceSpeaker(grant, uid: 'host', historyId: 'host-room'),
        'partner');
    expect(
        duoOriginalVoiceSpeaker(grant,
            uid: 'partner', historyId: 'partner-room'),
        'host');
    expect(
        duoOriginalVoiceSpeaker(grant, uid: 'host', historyId: 'partner-room'),
        isNull);
    expect(
      duoOriginalVoiceSpeaker(
          {...grant, 'hostHistoryDeletedAt': Timestamp.now()},
          uid: 'host', historyId: 'host-room'),
      isNull,
    );
    expect(
      duoOriginalVoiceSpeaker({...grant, 'revokedAt': Timestamp.now()},
          uid: 'partner', historyId: 'partner-room'),
      isNull,
    );
    expect(
      duoOriginalVoiceSpeaker({...grant, 'partnerConsent': null},
          uid: 'partner', historyId: 'partner-room'),
      isNull,
    );
    final expired = {...grant, 'expiresAt': Timestamp(0, 0)};
    expect(duoOriginalVoiceDownloadAvailable(expired), isFalse);
    expect(
      duoOriginalVoiceSpeaker(expired,
          uid: 'partner', historyId: 'partner-room'),
      'host',
    );
    expect(
      duoOriginalVoiceSpeaker(
        {...grant, 'localPlaybackUntil': Timestamp(0, 0)},
        uid: 'partner',
        historyId: 'partner-room',
      ),
      isNull,
    );
  });

  test('saved recordings survive reopening and are scoped to the account',
      () async {
    final root = await Directory.systemTemp.createTemp('duo-voice-test-');
    const channel = MethodChannel('stealthvox/duo_voice_storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await root.delete(recursive: true);
    });
    final bytes = Uint8List.fromList([31, 139, 3, 4]);
    final deadline = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
    );
    await saveDuoOriginalVoice('owner', 'room', 'clip', bytes, playbackUntil: deadline);
    final archive = await savedDuoOriginalVoiceClips('owner', 'room');
    expect(archive.clipIds, {'clip'});
    expect(archive.playbackUntil, deadline);
    expect(
      await readSavedDuoOriginalVoice('owner', 'room', 'clip', playbackUntil: deadline),
      bytes,
    );
    expect(
      await readSavedDuoOriginalVoice('other', 'room', 'clip', playbackUntil: deadline),
      isNull,
    );
    expect(
      await readSavedDuoOriginalVoice(
        'owner', 'room', 'clip', playbackUntil: deadline, now: deadline,
      ),
      isNull,
    );
    final expired = await savedDuoOriginalVoiceClips('owner', 'room', now: deadline);
    expect(expired.clipIds, isEmpty);
    expect(
      await readSavedDuoOriginalVoice('owner', 'room', 'clip', playbackUntil: deadline),
      isNull,
      reason: 'The expiry scan also deletes the local recording.',
    );
  });
}
