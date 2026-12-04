// 🧪 [STT-INJECT] 마이크 없이 유저 발화를 넣는 개발 전용 통로.
//
// PC 스피커 소리는 폰 마이크의 서버 VAD에 말로 잡히지 않았다(2026-10-13,
// speech_started 0건). 대화 파이프라인을 시험하려면 마이크가 아니라 "전사가
// 끝난 한 줄"이 필요하다. 이 통로는 그 한 줄을 파일로 받는다.
//
// 넣는 법 (디버그 빌드, PC에서):
//   adb push line.txt /data/local/tmp/stt_inject.txt
//   adb shell run-as com.aienglishpractice.stealthvox \
//       cp /data/local/tmp/stt_inject.txt app_flutter/stt_inject.txt
//
// 파일은 읽자마자 지운다. 릴리스에는 없다 — 판정은 이 파일의
// [kDebugSttInjectAvailable] 한 곳이다.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';

import 'shorts_scenario_service.dart';

const bool kDebugSttInjectAvailable = kDebugMode;

/// [onText]를 0.5초마다 파일 한 줄로 부른다. 릴리스면 아무것도 안 하고 null.
Timer? startDebugSttInject(void Function(String text) onText) {
  if (!kDebugSttInjectAvailable) return null;
  var busy = false;
  return Timer.periodic(const Duration(milliseconds: 500), (_) async {
    if (busy) return;
    busy = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/stt_inject.txt');
      if (!await file.exists()) return;
      final text = (await file.readAsString()).trim();
      await file.delete();
      if (text.isNotEmpty) onText(text);
    } catch (error) {
      debugPrint('🧪 [STT-INJECT] read failed: $error');
    } finally {
      busy = false;
    }
  });
}

/// 🧪 [AUDIO-INJECT] 공부방 Practice(역할 교환)용. 마이크 대신 녹음 파일 하나를 쓴다.
///
/// 넣는 법 (디버그 빌드):
///   adb push line.m4a /data/local/tmp/practice_inject.m4a
///   adb shell run-as com.aienglishpractice.stealthvox \
///       cp /data/local/tmp/practice_inject.m4a app_flutter/practice_inject.m4a
///
/// 있으면 임시 폴더로 옮겨 그 경로를 돌려준다(한 번 쓰면 사라진다). 릴리스는 늘 null.
Future<String?> takeDebugAudioInject() async {
  if (!kDebugSttInjectAvailable) return null;
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/practice_inject.m4a');
    if (!await file.exists()) return null;
    final tmp = await getTemporaryDirectory();
    final out = '${tmp.path}/inject_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await file.copy(out);
    await file.delete();
    return out;
  } catch (error) {
    debugPrint('🧪 [AUDIO-INJECT] read failed: $error');
    return null;
  }
}

/// 🧪 [ROOM-INJECT] 대화방 없이 공부방에 방 하나를 바로 만든다(쇼츠 제작용).
///
/// 넣는 법 (디버그 빌드, StealthRoom 화면에서):
///   adb push room.json /data/local/tmp/study_room_inject.json
///   adb shell run-as com.aienglishpractice.stealthvox ///       cp /data/local/tmp/study_room_inject.json app_flutter/study_room_inject.json
/// room.json = {"title","userRole","partnerRole","lines":[{"speaker":"user"|"partner","text","meaning"}]}
/// text=배울 문장(공부방 위), meaning=뜻(아래). 읽자마자 지운다. 릴리스에는 없다.
Timer? startDebugStudyRoomInject({
  required String Function() originLanguage,
  required String Function() targetLanguage,
}) {
  if (!kDebugSttInjectAvailable) return null;
  var busy = false;
  return Timer.periodic(const Duration(seconds: 1), (_) async {
    if (busy) return;
    busy = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/study_room_inject.json');
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      await file.delete();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final dialogue = parseShortsDialogue(jsonDecode(raw));
      await ShortsScenarioService.writeStudyRoom(
        dialogue,
        uid: uid,
        originLanguage: originLanguage(),
        targetLanguage: targetLanguage(),
        source: 'debug_inject',
      );
      debugPrint('🧪 [ROOM-INJECT] study room created lines=${dialogue.lines.length}');
    } catch (error) {
      debugPrint('🧪 [ROOM-INJECT] failed: $error');
    } finally {
      busy = false;
    }
  });
}
