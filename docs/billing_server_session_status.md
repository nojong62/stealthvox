# 서버 세션 과금 — 진행 상태와 남은 시험 (2026-12-03 기준)

다음 작업 때 이 문서부터 읽는다. 설계 문서는 서버 브랜치 `docs/billing_server_session_design.md`, `docs/billing_app_integration_design.md`에 있다(아래 "코드 위치" 참고).

## 1. 지금 상태 한눈에
| 항목 | 상태 |
|---|---|
| 서버 함수 9개 | **운영 배포됨**(2026-12-03, 서울): `startBillingSession` `billingHeartbeat` `pauseBillingSession` `resumeBillingSession` `rollBillingSegment` `endBillingSession` `sweepBillingSessions`(5분 주기) + Duo용 `refreshBillingSession` `approveDuoCover` |
| Firestore 규칙 | **운영 배포됨**: 사용자 문서의 `activeBillingSessionId`·`lastGraceAtMs`를 앱이 못 쓰고, `billing_sessions`는 서버 전용. Duo 방 문서의 과금 칸(`talkHostRoom` `billPartner` `promoGuestRoom` `callLimitSeconds` `hostCoversPartnerServer` `hostCoversPartnerAtMs`)도 앱이 못 씀 |
| 앱 | 브랜치 `feat/billing-app-client`(HEAD `6687eec1`, 원격에 푸시됨, 어느 브랜치에도 병합 안 됨). S25·M33에 이 빌드(1.0.271, 진단 로그 포함)가 설치됨. Duo 서버 과금 이전(`86dd1652`)·진단 로그(`cddeeb59`)·로비 잔여 시간 읽기 실패 수정(`94d1fa09`)·읽기 실패 안내와 다시 시도 버튼(`080ecbe9`)·버디/홍보 3분 삭제(`6687eec1`) 포함. **S25·M33에 설치된 빌드는 이 삭제 전(`080ecbe9`+진단 로그) 빌드** |
| Remote Config | `billing_server_session`(기본 **false**), 조건 `billing_test_s25`의 값도 현재 **false**(2026-12-03 시험 후 껐음). 다시 켜려면 그 조건값을 true로 |
| 시험 조건 대상 | 설치 ID `cObEFrwWStyqaheN5N4rTz`(S25), `eYR_i1RVTsqmPNbbrMdLGv`(M33, 12-03 재설치로 새로 생김) **그리고** 앱 버전 `1.0.271`. 값이 false라 지금은 전부 꺼짐 |
| 서버 쪽 시험 계정 제한 | **없음**(로그인+App Check만 확인) |
| 옛 차감(`deductRemainingTime`) | 그대로 열려 있음. 폐기는 신규 앱 배포 30일 후(설계서 §10) |

## 2. 코드 위치 (작업 공간은 지우지 말 것)
| 무엇 | 어디 |
|---|---|
| 서버 코드·설계서 | `C:\sv\work\proxy_observe_wt` — 브랜치 `feat/billing-session`(HEAD `0c488e78`, 원격과 일치 — 12-03 푸시함). **운영에 배포된 서버 코드는 `6c3d49a1` 기준**이고 버디 삭제(`0c488e78`)는 배포 전. 관찰 로그 커밋 `e1aec41c`도 이 브랜치에 있음. Duo 설계서 `docs/billing_duo_migration_design.md`, 옛 코드 폐기 목록 `docs/billing_legacy_removal_inventory.md` |
| 앱 코드 | `C:\sv\work\billing_app_wt` — 브랜치 `feat/billing-app-client`(HEAD `6687eec1`, 원격과 일치 — 12-03 푸시함). 빌드용 `android/key.properties`·키스토어를 메인에서 복사해 둠(저장소 무시 대상) |
| 시험 스크립트 | `C:\sv\work\billing_tests\` — `killwatch.py`(강제 사망), `q.py`(방·세션·잔액 조회), `bal.py`(시험 계정 잔액 변경, **운영 데이터 쓰기**), `run_cover.sh`(대신 내기 재현), `rcdeploy\`(Remote Config 가져오기·게시용) |
| Remote Config 백업(v37) | `C:\sv\work\billing_tests\rc_template_v37_backup.json` — **운영 비밀값(RevenueCat 키 등)이 들어 있으니 저장소·메신저에 올리지 말 것** |
| 메인 작업 공간 `C:\sv\stealth_vox` | 브랜치 `merge/pc-and-cloud`. Neural2 TTS(`secure_ai_gateway.js` 미커밋)·로비/Duo 등 작업 중인 파일이 있음 — 이번 작업과 섞지 않았다 |

## 3. 실기기 시험 결과 (S25, 시험 계정 1개)
| 시험 | 결과 |
|---|---|
| 입장 → 이용 → 퇴장 | 차감·예약 반환·사용 기록 정확(잔액 차이 = 서버가 센 활성 시간) |
| 무반응 70초 정지 → 재개, 백그라운드 30초 → 복귀, 퇴장 | 정지 시간 과금 제외, 구간별 사용 기록 합계 일치 |
| 방 id 귀속(`room_id`) | 시작 요청 중 방이 만들어지는 경우 누락되던 버그를 고침(`864dd355`) → 기록에 채워짐 |
| 정지 상태에서 앱 종료 후 재입장 | 같은 세션에 재연결, 정지 중 시간 과금 없음 |
| 이용 중 강제 사망(adb `force-stop`) 후 30초 안 재입장 | 같은 세션에 재연결, 죽은 시간(약 27초) 정책대로 과금 |
| 이용 중 강제 사망 후 100초 뒤 재입장 | 청소 스케줄러가 `expired`로 정산(임대 만료 시각까지 90초 과금, 반환 없음), 새 세션 정상 시작 |
| 이중 차감 | 모든 시험에서 옛 차감 호출 없음 |
| 서버 오류 | 시험 중 함수 오류 없음(전부 HTTP 200) |

### 3-1. Duo 통화 실기 시험 (S25 호스트 + M33 게스트, 2026-12-03)
서버 규칙은 `billing_duo.js`. 호출자 회원 여부는 로그인 토큰, 상대는 `real_members`, 직접/통역은 방의 `resolvedMode`로 판정한다.

| 시험 | 결과 |
|---|---|
| 회원↔회원 직접 통화 | 두 폰 모두 `share: own`, `rate 0.5`. 약 150초에 차감 75 |
| 회원↔회원 통역(언어가 서로 다름) | 두 폰 모두 `own`, `rate 1`. S25 73초·M33 58초 차감이 활성 시간과 일치 |
| 통역으로 만든 방에서 언어가 같음 | 방이 `resolvedMode: direct`(`same_origin`)로 잠겨 직접 통화 배율(0.5) 적용 — 오류 아님, 설계대로 |
| 비회원 게스트 입장 | 호스트 `share: both`, `rate 1`, `tier: basic`(비회원이 끼면 기본 음성 고정). 게스트는 서버 세션 0건. 게스트 퇴장 시 호스트 `partner_left`로 종료, 83초 차감 |
| 한쪽 강제 종료 | 그쪽 세션이 `lease_expired`로 정리(임대 끝까지 차감, 예약 반환), 남은 쪽 정상 |
| 한쪽 퇴장 | 퇴장한 쪽 `normal`, 남은 호스트 `partner_left` |
| 잔액 소진 → 대신 내기 | 유예 시작 때 게스트 앱이 호스트에게 알림 → 호스트 승인창(**3초 안에 답 없으면 자동 거절**, 2026-11-10 결정) → 승인 시 게스트 세션 `covered`, 호스트 `share: both`, 통역 `rate 2` |
| 잔액 0 계정의 입장 | 앱이 로비·문 앞에서 막아 방에 못 들어감(대신 내기는 통화 중 잔액이 바닥나는 경우에만 시험됨) |

**시험으로 찾아 고친 것**: `approveCover`가 유예 중인 게스트의 낡은 `reservedPremium`(정산 전까지 옛 값)을 보고 "잔액 있음"으로 거절하던 문제 → 임대(`leaseUntilMs`)가 끝났으면 예약을 다 쓴 것으로 본다(서버 `6c3d49a1`, 운영 배포됨).

**시험하지 않은 것**: 버디 방(호스트 무료·홍보 게스트 무료), 통역에서 한쪽 음성 등급 변경, 비회원 홍보 3분 제한, 구 앱 호스트가 낸 대신 내기 승인.

**시험 방법 메모**: 두 폰 모두 마이크 차단은 `adb shell appops set --uid <패키지> RECORD_AUDIO ignore`(끝나면 `allow`). 초대는 S25가 방을 만든 뒤 `q.py`로 방 id를 읽어 M33에 `stealthvox.onelink.me/31o1/fipsp75p?deep_link_value=duo&deep_link_sub1=<호스트uid>&deep_link_sub2=<방id>…` 링크를 `am start -a VIEW`로 보낸다. M33이 로그아웃 상태면 익명 로그인으로 입장해 비회원이 된다. 화면 시간은 **시:분**(HH:MM)이다. 잔액 소진 시험은 `bal.py`로 시험 계정 잔액을 줄이고, 유예 자격은 60분에 한 번이라 `lastGraceAtMs` 필드를 지워야 다시 시험된다. 시험 뒤 반드시 원래 잔액(M33 계정 31,759초)으로 되돌릴 것.

## 4. 남은 시험 (다음에 할 것)
시험 준비물: S25 `R3CY10DGKJX`(adb 기기 ID), 서버 기록 대조는 Firestore REST + `gcloud logging`을 쓴다. 이용 중 강제 사망은 `python -I C:\sv\work\billing_tests\killwatch.py <출력파일>`로 재현(서버에 새 `active` 세션이 25초 이상 지속되면 앱을 즉시 종료하고 시각을 기록. 내부의 기기 ID·패키지명 확인).

| # | 시험 | 방법 | 확인할 것 |
|---|---|---|---|
| T1 | **두 기기 동시 입장** | 같은 계정으로 S25와 다른 폰(M33 `RFCT61FJC3N` 등)에 같은 빌드를 설치. 두 번째 기기의 설치 ID를 Remote Config 조건에 추가해야 스위치가 켜진다 | 두 번째 기기 입장이 `session_active`로 거절되고 안내가 뜨는지, 첫 기기 과금이 방해받지 않는지 |
| T2 | **로그아웃·계정 전환** | 방에 들어간 상태에서 로그아웃 → 다른 계정 로그인 | 로그아웃 직전 서버 세션이 `ended`(`normal`)로 닫히는지, 새 계정 화면에 옛 계정 잔액이 안 뜨는지, 재연결 표가 지워지는지 |
| T3 | **기본 음성 등급(배율 0.5)** | 로비에서 기본 등급 선택 후 서클톡 2분 | `rate 0.5`, 차감 = 실제 시간의 절반 |
| T4 | **공부방·Keepers·시나리오톡** | 각 모드 입장→이용→퇴장 | 서버 모드명(`history`, `history_keepers`, `scenario_talk`), 사용 기록 `mode`가 옛 이름(`history_list` 등), 검수 중인 방은 과금 안 함 |
| T5 | **비행기 모드(오프라인 2단계)** | 방에서 비행기 모드 켜고 2분 넘게 두기 / 1분 뒤 해제 | 임대 만료 직후 새 AI 토큰 발급 거절, 2분 뒤 방 종료 안내(`offline_timeout`), 2분 안에 복구하면 같은 세션 유지 |
| T6 | **잔액 소진·3분 유예** | 잔액이 적은 시험 계정 필요(잔액을 줄이려면 관리자 조정 등 **운영 데이터 변경 → 승인 필요**) | 잔액 소진 때 유예 180초 무료, 유예 종료 후 `grace_end`와 스토어 이동, 60분 이내 재유예 불가, 잔액 1~59초 시작 |
| T7 | **10분 롤오버** | 서클톡 10분 이상 연속 대화 | `rollBillingSegment`로 사용 기록 구간 분할, 방 id 귀속, 세션 유지 |
| T8 | **스위치 끄기(킬 스위치) 연습** | Remote Config에서 조건을 빼거나 값을 false로 | 다음 방 입장부터 옛 방식으로 정상 동작, 진행 중인 방은 그 세션을 끝까지 서버 방식으로 마침 |
| T9 | ~~Duo 변화 없음~~ → **Duo 서버 과금** | 12-03 Duo가 서버 세션으로 옮겨져 위 3-1에서 시험함. 스위치 꺼진 기기·비회원은 옛 방식 그대로이므로 **스위치 끈 기기의 Duo**가 옛 방식으로 정상인지는 따로 확인 |
| T10 | **콜드 스타트 체감** | 오랜만에 방에 입장 | 첫 시작·하트비트가 2.5초 정도 걸림(관찰됨). 불편하면 새 함수 최소 인스턴스 설정 검토 |
| T11 | **다른 기기** | Galaxy Fold5 등 | 같은 시험이 통과하는지 |

## 5. 정식 활성화 전에 끝내거나 위험을 승인할 것 (후속 작업)
1. **음성 등급(`tier`) 서버 검증**: 앱이 보낸 `basic`을 서버가 그대로 믿는다(변조 앱이 0.5배로 차감받고 프리미엄 음성을 쓸 수 있음).
2. **OpenAI·Deepgram 사용권과 직접 연결 토큰의 서버 세션 종속**: 사용권 2시간, Deepgram 1시간, Realtime 토큰이 세션과 무관하다. 앱의 오프라인 1단계는 새 토큰 발급만 막을 뿐 열린 연결·이미 받은 토큰은 못 끊는다(이 문제가 해결된 것이 아님).
3. **종료 뒤 옛 엔진 재개 경로**: `endSession()` 뒤 `BillingTicker.resume()`을 직접 부르면(무반응 정지 상태에서 나가는 중 활동 이벤트) 옛 방식 엔진이 시작된다. 과금은 정상이나 엔진이 섞인다. 다음 입장의 `setRate`에서 풀리는 잠금으로 막는 것이 계획.
4. **로비 잔액 표시와 예약분 반환 시점**: 세션이 살아 있는 동안 서버 `remainingTime`은 예약분(최대 60초)만큼 적다. 방에서 나오자마자 로비가 읽으면 적게 보이고 잔액 1~59초 사용자는 입장이 막힐 수 있다. 종료 요청 완료 뒤에 읽게 해야 한다.
5. **재연결 표를 자동 백업에서 제외**(`AndroidManifest`에 `allowBackup` 미지정 = 기본 켜짐).
6. **서버 시험 계정 제한**: 지금은 어떤 로그인 사용자도 새 세션 함수를 부를 수 있다(앱이 스위치로만 막고 있음). 필요하면 서버에 허용 목록을 둔다.
7. App Check 실패와 미로그인이 둘 다 `unauthenticated`라 앱 안내("다시 로그인") 문구가 App Check 실패에는 맞지 않는다.
8. 앱이 이용 중에 사망하면 그 구간의 사용 기록이 마지막 방에 붙는다(구간을 닫는 호출이 없어서). 금액에는 영향 없음.
9. 서버 함수 첫 호출 지연(콜드 스타트) 완화(최소 인스턴스).
10. 병합 순서: Neural2 작업(메인 작업 공간 `secure_ai_gateway.js` 미커밋)을 배포하려면 **서버 브랜치를 먼저 병합해야** 관찰 로그·세션 코드가 같이 간다. 앱 브랜치와 서버 브랜치는 둘 다 아직 병합 전.
11. 정책 최종 확정값(설계서 §13): 유예 대기 60분, 정지 세션은 새 시작이 종료, 잔액 1~59초 시작 허용. 시험값은 `app_config/billing_session` 설정 문서로 덮어쓸 수 있음(문서는 아직 없음, 코드 기본값 사용).
12. **Duo 이전의 알려진 위험**: ① 옛 앱 호스트가 낸 대신 내기 승인은 서버가 인정하지 않는다(서버 전용 칸 `hostCoversPartnerServer`만 봄) → 새 앱 게스트가 이중 차감될 수 있음(스위치를 켠 기기가 적을 때만 해당). ② 새로 가입한 회원은 `real_members` 장부 반영이 늦으면 비회원으로 판정될 수 있다. ③ 비회원 홍보 3분 제한은 아직 앱이 센다. ④ Duo 통화 중 음성 등급 변경은 서버에 다시 보내지 않는다(`changeTier`가 Duo에서 무시됨).
13. **대신 내기 승인창 3초 제한**(2026-11-10 결정)은 그대로다. 서버 방식에서도 3초 안에 답하지 않으면 통화가 끝난다.
14. **로비 잔여 시간 읽기 실패**는 고쳤다(`94d1fa09`): 실패하면 "불러오기 완료"로 두지 않고 최대 3번 재시도. 실패 안내 문구는 아직 없다.
15. **옛 과금 코드 폐기**는 목록만 정리(`billing_legacy_removal_inventory.md`), 삭제는 하지 않았다. 전제: Duo 이전 시험 완료, 스위치 100%, 최소 지원 버전 상향, 14일 호출 수 0.
16. 두 브랜치는 푸시했지만 **병합 전**이다. 서버 함수·규칙은 `6c3d49a1`까지 운영에 배포돼 있다.
17. **Duo 버디(대화맨)·비회원 3분 상한 삭제(2026-12-03 결정: 버디 방은 쓰지 않음)**: 앱 `6687eec1`, 서버 `0c488e78`로 코드는 지웠고 **운영 배포는 아직이다**. 삭제 범위: 앱 `duo_buddy_sheet.dart`·신청 함수·방 판정·재게시 안내·3분 타이머, 서버 `duo_talk_host.js`(`setDuoTalkHost`)·`adminSetTalkHost`·게시판의 대화맨 판정·`callLimitSeconds`·`guestCallSeconds`·과금 판정의 버디 분기·AI 자격·`duo_talk_hosts` 규칙·관리자 웹 카드. **남긴 것**: `promoGuestRoom`(비회원이 연 방 표시), 비회원 하루 통화 집계, 비회원 초대 올리기(서버가 비회원 글은 회원만 받게 막아 비회원끼리 통화는 없음), 비회원 통화 끝 안내 카드(가입·공부방 체험), 푸시 받기 문구. 운영의 `duo_talk_hosts` 문서 데이터는 지우지 않았다.
    - **배포 순서**: ① 앱 배포 → ② 옛 앱의 `setDuoTalkHost` 호출이 사라진 것 확인 → ③ 서버 함수 삭제·규칙 배포(`setDuoTalkHost`·`adminSetTalkHost` 삭제는 `--force` 확인 필요). 서버를 먼저 올리면 옛 앱의 버디 신청이 실패하고, `talkHostRoom`이 남은 기존 방은 일반 방처럼 과금된다.
    - 삭제 후 이 문서 3-1의 "버디 방" 관련 서술은 해당 없음. 번역 파일 `DuoInviteCopy`의 `promoThirty*` 키는 쓰이지 않지만 남아 있다.

## 6. 롤백·점검 명령
- **스위치 끄기**: Remote Config 템플릿에서 `billing_server_session`의 조건값을 빼거나 `billing_test_s25` 조건을 삭제해 게시한다(운영 구성 변경이라 승인 필요). 백업 v37은 이 파일 2번 표 참고. 서버 함수는 그대로 두어도 앱이 안 부르면 무해하다.
- **서버 세션 확인**: Firestore `billing_sessions`(서버 전용)와 `users/{uid}/usage_logs`를 조회한다. 함수 호출은 `gcloud logging read`로 `startbillingsession` 등 Cloud Run 서비스 요청 로그를 본다.
- **시험 폰 설치 ID**: 앱을 지우면 바뀐다. 릴리스 빌드는 `debugPrint`를 무음으로 만들어 두므로(`main.dart`) 진단 로그는 `print`로 남겨야 `adb logcat -s flutter`에 보인다. 로그 줄은 `[BILLING-FLAG] installationId=… billing_server_session=…`.
- **앱 빌드**: `C:\sv\work\billing_app_wt`에서 `flutter build apk --release`(약 20분). 같은 서명 키라 `adb install -r`로 덮어쓰기 설치가 된다(데이터·설치 ID 유지).
