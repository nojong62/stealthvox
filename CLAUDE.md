# StealthVox (Flutter)

@guide.md
@docs/features.md

기능에 대한 질문·쇼츠 기획은 추측하지 말고 `docs/features.md`와 해당 코드를 먼저 확인하고 답한다.

## 작업 패턴
- 작업 전 전체 기능 검토 및 보고: 어떤 업무든 착수하기 전에 관련 서비스/API 및 기존 코드의 주요 기능과 세부 활용 가능성, 지원 범위(언어·환경), 한계, 기본·추가 비용, 운영 및 구현 대안, 추천 적용 범위를 공식 문서와 실제 프로젝트 기준으로 먼저 검토해 한 번에 사용자에게 보고한다. 확인되지 않은 사항은 명시하며, 작업 중 운영 결정에 영향을 줄 새로운 기능·비용·제약이 발견되면 즉시 알려 적용 여부를 정한다. 뒤늦게 기능을 하나씩 발견해 중복 작업이나 재빌드가 발생하지 않도록 한다.
- 호칭: 사용자는 "실장님". 한국어로 간결하게 답한다.
- 커밋 메시지: `feat:` / `fix:` / `refactor:` / `copy:` / `chore:` 접두사 + "왜 바꿨는지" 한 줄.
- 커밋·merge·push는 요청받았을 때만. 커밋은 이번 작업 관련 파일만 (`git add -A` 금지; `tmp/`, 로그, mp4, json 결과물 제외).
- 검증: 수정 후 `flutter analyze` (error만). 기존 warning 무시.
- 버전: 릴리스 빌드마다 `pubspec.yaml` `1.0.N+N`을 +1, 커밋 메시지 `chore: bump version to N`.
- 확인이 끝났으면 더 파지 않는다. 불확실한 것은 삭제하지 말고 보고.

## 작업 파일 위치
- 최종 쇼츠 영상만 `C:\sv\V\`에 둔다(예전 `stealth_vox\final`은 2026-12-01에 V로 합침).
- 과정 파일(녹화·목소리·스크린샷·로그·스크립트·중간 영상)은 작업하는 동안 `C:\sv\work\<이름>\`에 두고,
  작업이 끝나면 `C:\sv\archive\<이름>_<날짜>.zip`으로 압축한 뒤 원본 폴더는 지운다.
- F:·G:에는 옮기지 않는다(고장 난 USB 디스크라 느리고 위험하다).

## 음성(TTS) 원칙
- 앱 대화방: Chirp 3 HD(기본 등급은 WaveNet). Gemini 2.5 Flash TTS는 공부방 역할교환(앱이 `engine: 'gemini'`를 보낼 때)만.
  서버 `secure_ai_gateway.js` 기본값이 이렇다(2026-11-28 배포). Gemini는 첫 소리까지 ~3초라 대화방에 쓰지 않는다.
- 쇼츠 제작: 한국어 내레이션 Chirp 3 HD, AI 대사 Gemini Leda.
- 음성 id는 OpenAI 이름이 아니라 `female`/`male` (Duo 상대 음성은 female).

## 슬래시 명령 (`.claude/commands/`)
`/check` 검증 · `/bump` 버전 · `/release` AAB 빌드 · `/commit` 관련 파일만 커밋 · `/deploy-fn` Firebase 배포 · `/log` 진행 요약

## 기억 규칙
- 세션 종료 전 `/log`로 진행·보류 이슈를 정리한다. 코드/git으로 알 수 없는 결정·보류 사유·선호만 메모리에 저장한다.

## Android release startup gate (2026-12-30)
- From a new checkout or after dependency changes, run `flutter pub get` (offline when the locked dependencies are cached) before building. Never use `--no-pub` if `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java` is absent.
- Verify the generated registrant contains `FlutterFirebaseCorePlugin` and the expected Android plugin set; compare with `.flutter-plugins-dependencies`. Stop the release if missing. Do not commit generated registrants or signing secrets.
- Run the signed release APK on an existing compatible test phone, confirm the first usable UI and Firebase initialization without channel errors. Verify AAB package, version code and signature before internal testing. Do not roll out or update Remote Config until a real-device launch passes.
- Preserve user data: verify matching signing certificates before updates; never uninstall or clear data as a workaround. Use Play internal testing for Play-signed installations.
## Android build artifact cleanup
- After a verified APK/AAB build and installation/upload, immediately clean confirmed intermediate build outputs and duplicated artifacts; retain only the latest deliverable, released rollback artifacts, source, signing files and shared SDK/dependency caches. Never clean during an active build. Verify exact paths and report reclaimed space.

## 화면 언어 정책 (2026-12-31, 다음 빌드)
- 로그인 전과 대화언어 선택 전: 휴대폰 시스템 언어.
- 설정된 대화언어가 있으면 회원·비회원 모두 메뉴, 버튼, 설명, FAQ, 팝업을 대화언어로 표시하고 변경 즉시 반영. 로그아웃하여 인트로로 돌아오면 시스템 언어로 복원.
- 지원 UI 언어 12개 밖이면 영어로 표시. 배울 언어·대화 내용·음성·전사·학습 자료의 실제 언어는 UI 언어 변경으로 바꾸지 않는다.
- 신규 UI 문구는 공통 번역 키를 사용하고 12개 언어를 함께 작성한다. 고정된 한/영 UI 문구 및 기존 두 언어 조건문을 검토한다.
- 커밋·푸시·병합 및 APK/AAB는 검증 후 별도 사용자 승인까지 보류.
- 기존 버전에는 자동 기본값과 사용자의 명시적 선택을 구별하는 저장값이 없어 기존 설정의 실제 대화·학습 값은 보존하고 다음 언어 선택 또는 입장 버튼 확인 때부터 화면 언어를 적용한다.
- 원음 저장 동의 서버는 기존 ko/en의 동의 원문 기록만 허용한다. 기타 지원 언어에서는 해당 언어의 설명과 서버에 기록되는 동의 원문을 함께 표시하며 기존 계약을 변경하지 않는다.
