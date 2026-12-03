# 앱 연동 설계서 — BillingTicker를 서버 세션 방식으로

작성: 2026-12-03 · 상태: **결정 5개 확정(2026-12-03) — 코드 변경은 단계별 승인 후** · 상위 문서: `billing_server_session_design.md`(서버 세션 설계·확정 정책)

## 0. 목표와 원칙
- 잔여 시간의 **차감량·배율·유예·종료 판정은 서버가** 한다. 앱은 세션을 요청하고 서버 응답을 표시한다.
- **방 화면 코드는 거의 건드리지 않는다.** 사용처가 `BillingTicker`의 작은 공개 API로 모여 있으므로, 그 안쪽 엔진만 모드별로 바꾼다(파사드 유지).
- **한 번에 갈아타지 않는다.** Remote Config 스위치 하나로 옛 방식과 새 방식을 오갈 수 있게 하고(킬스위치), 새 방식이 꺼져 있으면 지금과 100% 같게 동작한다.
- Duo와 무과금 구간은 이번 단계에서 **지금 방식 그대로**다.

## 1. 현재 앱 구조 (코드 확인)
`BillingTicker`(`lib/custom_code/actions/billing_ticker.dart`, 싱글톤)를 쓰는 파일 10개, 호출 수는 다음과 같다.

| 호출 | 횟수 | 의미 |
|---|---|---|
| `resumeFromActivity` | 41 | 사용자·AI 활동 감지 시 재개(유휴 정지에서 복귀) |
| `pause` | 15 | 방 나감·유휴·소진 정지 |
| `setSessionIdentifiers` | 14 | usage_logs에 실을 방·세션 문서 id 지정(**세션 도중에도 호출**) |
| `setRate` | 10 | 배율 지정 |
| `balanceExhausted` / `balanceGraceActive` | 9 / 3 | 소진·유예 신호를 화면이 구독 |
| `remainingSecondsNotifier`, `billingState` | 6, 6 | 표시용(HH:MM, 과금 점) |
| `resume`, `logMode`, `start`, `rollSegment`, `sessionRolloverDue` 등 | 소수 | 방 입장·10분 롤오버 |

현재 동작: 1초마다 앱이 `remainingTime`을 직접 깎고(배율 곱함) 60초마다 `deductRemainingTime`으로 서버에 보고한다. 구간(usage_logs)은 앱이 닫을 때 `logUsageSession`으로 기록한다. 무반응 60초 정지·백그라운드 3초 후 정지·3분 유예는 모두 앱이 처리한다.

## 2. 전략: 파사드 유지 + 모드별 엔진 선택
`BillingTicker`의 공개 API와 notifier(`remainingSecondsNotifier`, `billingState`, `sessionRemainingNotifier`, `sessionRolloverDue`, `balanceExhausted`, `balanceGraceActive`, `appInForeground`)는 **그대로 둔다.** `logMode(mode)` 시점에 엔진을 고른다.

| 앱 모드 이름(`billingModeName`) | 엔진 | 서버 모드 | 비고 |
|---|---|---|---|
| `circle_talk` | 서버 세션 | `circle_talk` | |
| `scenario_talk` | 서버 세션 | `scenario_talk` | |
| `history` (공부방) | 서버 세션 | `history` | 검수 중 방(`_billingHeldForDraft`)은 지금처럼 확정 전까지 시작하지 않음 |
| `history_list` (Keepers) | 서버 세션 | `history_keepers` | 서버 모드명이 다르다. 배율은 지금처럼 **프리미엄 고정**(`setRate(full)`)으로 보낸다 |
| `duo` | **옛 방식 유지** | — | 서버가 Duo를 거절(`unsupported_mode`)한다. D단계 후 이전 |
| 무과금(Duo 게스트·공부방 체험·로비·스토어) | 과금 없음 | — | 서버 세션을 만들지 않는다(지금의 `_billingSuppressed` 판정 그대로) |

서버 엔진을 쓰는 조건: `Remote Config 스위치 켜짐 && 모드가 위 표의 서버 모드 && 과금 대상(_billingSuppressed 아님) && 로그인 상태`. 하나라도 아니면 옛 엔진.

## 3. 서버 쪽 보완 — **구현·시험 완료(2026-12-03, 미배포·미커밋)**
앱 설계를 하다 보니 현재 서버 응답·함수에 **부족한 것 4가지**를 확인했다. 서버 변경이므로 별도 승인·시험·배포가 필요하다.

1. **표시용 잔액에 예약분 포함**: 서버는 예약 60초를 **미리 잔액에서 뺀다.** 응답의 `remainingTime`은 예약을 뺀 값이라 앱이 그대로 보여 주면 시작 때 60초가 갑자기 줄어 보인다. 응답에 `reservedPremium`을 추가하고 앱은 `표시 잔액 = remainingTime + reservedPremium`을 쓴다.
2. **서버 시각(`serverNowMs`)을 응답에 포함**: 앱이 임대 만료 시각을 안전하게 추정하려면 시계 차이를 알아야 한다. `leaseUntilMs`와 `serverNowMs`의 차이로 "남은 임대 시간"만 쓴다(기기 시계에 의존하지 않음).
3. **세션 도중 방·기록 id 갱신**: 지금 앱은 방 문서가 처음 저장될 때 `setSessionIdentifiers(roomId, sessionDocId)`를 호출한다(세션 시작 이후). 서버 세션은 시작 때만 `roomId`를 받는다. 하트비트·정지·종료 요청에 선택 항목 `roomId`, `historyId`를 받아 서버가 최신 값으로 갱신하게 한다.
4. **10분 롤오버용 구간 정산 함수**: 지금 롤오버는 "구간을 정산해 usage_logs에 옛 방 id로 기록 → 새 방 id로 다음 구간"이며 **세션(과금)은 끊지 않는다.** 서버에 `rollBillingSegment({sessionId, seq})`를 추가한다: 지금까지의 사용분을 정산해 사용 기록 한 줄(현재 방 id)을 쓰고, 예약·세션은 유지한다. (종료 후 재시작은 예약 반환·재예약·동시 세션 거절 위험이 있어 쓰지 않는다.)

## 4. 앱 구성요소

### 4.1 `BillingSessionClient` (새 파일, `custom_code/services/`)
- Callable 6개를 `cloud_functions`(`region: asia-northeast3`)로 호출한다. SDK가 App Check 토큰을 자동으로 붙인다.
- 세션 상태를 가진다: `sessionId`, 단조 증가 `seq`(하트비트·정지·재개·구간정산 **공통 하나**, 종료는 번호 불필요), 마지막 서버 응답, `leaseUntil`까지 남은 시간(서버 시각 차이로 환산).
- **재연결 표**(`resumeToken`)를 `shared_preferences`에 `billing_resume_<uid>`로 저장한다(세션 id와 함께). 표는 세션 하나의 짧은 수명 값이며 자기 로그인 계정에서만 쓸 수 있고 재연결마다 갱신된다. 로그아웃·계정 전환 시 삭제한다.
- 앱 버전(`package_info_plus`)과 `deviceId`(기존 `AndroidId`)를 시작 요청에 넣는다(진단용, 인증에는 쓰지 않음).
- 모든 호출은 짧은 타임아웃과 지수 재시도(같은 `seq` 재전송)를 한다. 서버는 같은 번호 재전송을 무해하게 처리한다.

### 4.2 `BillingTicker` 내부 상태기계 (서버 엔진)
```
 idle ──start──▶ active ──pause──▶ paused ──resume──▶ active
                  │  ▲               │
                  │  └──heartbeat────┘(30초)
                  ├──임대 만료(응답 없음)──▶ offline(로컬 정지) ──재시도 성공──▶ active/new
                  ├──grace(서버가 알림)──▶ grace ──end/grace_end──▶ exhausted
                  └──ended/expired 응답──▶ 사유별 처리(§5.6)
```
- **1초 틱은 표시용으로만 남는다.** `remainingTime`·`remainingSecondsNotifier`를 부드럽게 줄이되 서버에 차감 보고(`deductRemainingTime`)는 하지 않는다. 하트비트 응답이 오면 표시 잔액을 서버 값으로 **교정**한다.
- `sessionRemainingNotifier`(10분 대화 시계)는 지금처럼 "실제로 차감된 초"를 센다. 서버 엔진에서는 로컬 틱에서 `rate`만큼 증가시키고 `rollBillingSegment` 성공 시 리셋한다.

## 5. 흐름 상세

### 5.1 방 입장 (`logMode`)
1. 서버 엔진이면 `startBillingSession`(`mode`, `tier`, 저장된 재연결 표, `requestId`=새 UUID)을 호출한다.
2. `ok`이면 상태·`resumeToken`을 저장하고 틱 시작. 실패 응답:
   - `insufficient_balance` → 지금의 `guardBillingEntry`와 같이 스토어로 안내(문 앞에서 이미 막으므로 드묾).
   - `session_active` → 다른 기기가 이용 중. "다른 기기에서 이용 중입니다"(남은 시간 `retryAfterMs` 표시) 안내 후 방에 들어가지 않음.
   - 네트워크 오류 → 입장은 허용하되 서버 세션 없이는 AI 사용권이 없으므로(4단계 이후) 재시도 표시. **현 단계에서는 옛 엔진으로 폴백하지 않는다**(이중 과금 위험). 시작 재시도 3회 후 입장 실패 안내.
3. 처음 `startBillingSession` 전에 `setRate`/`setSessionIdentifiers`가 불린다. 값은 엔진이 보관했다가 시작·이후 하트비트에 실어 보낸다(§3-3).

### 5.2 진행 중 (하트비트 30초)
- `billingHeartbeat({sessionId, seq, roomId?, historyId?})`. 응답으로 표시 잔액·`leaseUntil`·상태를 갱신한다.
- 응답 `status`: `active`(정상) / `grace`(유예 중, `graceUntilMs`) / `paused` / `ended` / `expired`.
- 실패(네트워크): 같은 `seq`로 재시도. 서버가 받아 처리했다면 "이미 처리됨"으로 안전하게 돌려준다.

### 5.3 유휴 정지·재개 (`pause`/`resumeFromActivity`)
- 기존 60초 무반응 감지·정지 버튼은 **그대로** 두고, `pause()`→`pauseBillingSession`, `resumeFromActivity()`→`resumeBillingSession`으로만 바꾼다.
- 서버는 정지 요청을 **받은 시각까지만** 과금하고 남은 예약을 즉시 반환한다. 앱이 보내는 정지 시각은 없다.
- 재개 응답이 `ended`/`expired`(정지 중 다른 기기가 시작했거나 시간 초과)이면 **오류 없이 새 세션을 조용히 시작**한다. 새 시작이 `session_active`면 그때만 "다른 기기에서 이용 중" 안내(확정 정책 §2).
- 41곳의 `resumeFromActivity`는 같은 함수를 부르므로 호출부 수정은 없다. 짧은 시간에 여러 번 불려도 한 번만 서버에 보내도록 엔진이 합친다(진행 중이면 대기, 이미 active면 무시).

### 5.4 백그라운드·복귀
- 지금처럼 3초 유예 뒤 정지(`pauseBillingSession`), 복귀 시 재개. 앱 종료·강제 종료는 서버가 임대 만료로 정리하며 **마지막 예약 구간(최대 60초 프리미엄)까지 과금**된다(확정 정책).
- 앱을 다시 켜고 방에 들어갈 때 저장된 재연결 표로 `startBillingSession`을 부르면, 임대가 살아 있는 동안은 같은 세션에 붙고 지났다면 정산 후 새 세션이 열린다.

### 5.5 방 나감 (`pause()` 후 화면 종료)
- 방 `dispose`가 부르는 `pause()`는 서버 엔진에서 `endBillingSession`으로 바뀐다(방을 떠나면 세션 종료·미사용 예약 반환). 같은 모드 방으로 곧바로 다시 들어가는 경우도 새 시작으로 처리한다.
- 종료 호출이 실패하면 서버가 임대 만료로 정리한다(손해는 최대 예약 1구간).
- **정지(휴식)와 종료(퇴장)를 구분**하는 호출부 신호가 필요하다. 지금 `pause()`는 둘 다에 쓰이므로(`pause` 15곳), 퇴장 지점(`dispose`/나가기)에서만 `BillingTicker.instance.endSession()`을 부르도록 **호출부 몇 곳을 수정**해야 한다(§8 변경 목록). 수정 전까지는 `pause()`만으로도 안전하다(정지 후 30분 뒤 서버가 정리, 돈은 걸려 있지 않음).

### 5.6 서버가 세션을 닫았을 때(`ended`/`expired`, `endReason`)
| endReason | 앱 동작 |
|---|---|
| `balance`, `grace_end` | 지금의 소진 경로(`balanceExhausted`) — 저장 → 종료 → 스토어 |
| `max_duration` | 조용히 새 세션 시작(잔액이 있으면). 대화는 끊지 않는다 |
| `superseded` | 다른 기기에서 시작됨. 안내 후 방에서 나감(저장 경로 사용) |
| `blocked` | 이용 제한 안내, 방에서 나감 |
| `lease_expired` / `pause_timeout` | 재시작 시도(조용히). 실패하면 오프라인 안내 |

### 5.7 소진·유예 (`balanceExhausted`/`balanceGraceActive`)
- 서버 엔진에서는 앱의 3분 타이머를 쓰지 않는다. 서버 응답 `status=grace`이면 `balanceGraceActive=true`와 안내 다이얼로그를 띄우고, 남은 시간은 `graceUntilMs`로 표시한다(표시용).
- `ended`(`balance`/`grace_end`)이면 `balanceExhausted=true`. 화면들이 이미 이 신호를 구독하므로 **화면 코드는 그대로**다.
- 잔액 0 로비 진입 차단(`guardBillingEntry`, `isBillingBlocked`)은 `remainingTime`(표시 잔액) 기준으로 지금 그대로 쓴다. 서버가 최종 거절하는 것(`insufficient_balance`)은 보조 안전장치다.

### 5.8 10분 롤오버
- `rollSegment()` → `rollBillingSegment`(§3-4). 정산이 실패하면(서버 오류) 지금처럼 `false`를 반환하고 30초 쿨다운 후 재시도한다(History 교체 금지 규칙 유지).
- 정산 후 앱이 새 방을 만들면 `setSessionIdentifiers(newRoom)`이 다음 하트비트에 실려 서버 기록의 방 id가 바뀐다.

### 5.9 연결 끊김
- 임대 만료 예상 시각(서버 시각 차이로 계산)까지 응답이 없으면 `offline`: 로컬 틱을 멈추고 "연결 확인 중" 표시, AI 요청은 이미 네트워크가 없어 실패한다. 연결이 돌아오면 `resume`/`start`를 시도해 세션을 복구한다.
- 서버는 이미 마지막 예약 구간까지 과금했을 수 있다(안내문에 "네트워크 단절 시 최대 약 60초 오차" 명시, 확정 정책).

## 6. 표시값 규칙
- 잔여 시간 표시 = `서버 remainingTime + reservedPremium − (마지막 교정 이후 로컬에서 흐른 프리미엄 초)`. 하트비트마다 교정되므로 오차는 최대 30초 분량이다.
- HH:MM 표시는 지금과 같다. 숫자가 갑자기 줄거나 늘지 않도록 교정은 부드럽게 반영한다.
- 구매·쿠폰·가입 보너스로 서버 잔액이 올라간 경우(스토어 `remainingTime` 갱신)는 지금 경로 그대로 `remainingSecondsNotifier`를 갱신하고, 다음 하트비트가 서버의 정확한 값으로 교정한다.

## 7. 옛 방식이 남는 곳
- `duo` 모드, 서버 모드가 꺼져 있는 모든 경우, 서버 세션이 지원하지 않는 상황. 이때는 지금의 `deductRemainingTime`·`logUsageSession`을 그대로 쓴다.
- **혼용 안전성**: 서버 세션을 쓰는 앱 한 대와 옛 방식 앱(또는 Duo) 한 대가 같은 계정을 동시에 써도 잔액은 모두 서버 트랜잭션으로 줄어 장부는 깨지지 않는다(동시 이용 자체는 지금도 가능한 구조이며 이번 변경이 악화시키지 않는다).
- 서버 모드에서는 **같은 구간을 두 번 과금하지 않도록** 옛 엔진의 `flushNow`·`_callDeductTime`·`logUsageSession` 경로를 비활성화한다(엔진 분기에서 호출 차단).

## 8. 롤아웃·안전장치
1. **Remote Config `billing_server_session`(불리언, 기본 false)**. 앱이 시작할 때 읽고 방 입장 시점에 모드별로 평가한다. 값을 끄면 **다음 방 입장부터** 옛 방식으로 돌아간다(진행 중인 방은 그 세션을 끝까지 서버 방식으로 마친다).
2. 단계: ① 개발·테스트 계정만(조건: 사용자 속성 또는 버전) → ② 신규 버전 사용자 10% → ③ 100% → ④ 30일 후 옛 방식 폐기(서버 설계서 §10).
3. **서버 시험 계정**: 운영 프로젝트에서 시험 계정으로 실제 기기 시나리오 검증 후 단계 확대. 로그(서버 `billing_sessions`·사용 기록)와 앱 표시를 대조한다.
4. 문제가 생기면 스위치를 끄고, 서버 세션은 임대 만료로 정리된다. 서버 함수는 그대로 둔다.

## 9. 변경 대상 파일
| 파일 | 변경 |
|---|---|
| `custom_code/services/billing_session_client.dart` | **새 파일** — Callable 래퍼, seq·재연결 표·재시도 |
| `custom_code/actions/billing_ticker.dart` | 엔진 분기, 서버 엔진 상태기계, 옛 경로 차단, `endSession()` 추가 |
| `routine_mode_circle_talk.dart`, `routine_mode_scenario_talk.dart`, `chat_history_master.dart`, `chat_history_list_master.dart` | 방 퇴장 지점에서 `endSession()` 호출(그 외 변경 없음) |
| `lobby_master.dart`, `stealth_room_master.dart` | 로비·스텔스룸의 `flushNow()`·`pause()` 호출이 서버 모드에서 무해한지 확인(원칙적으로 변경 없음) |
| `origin_surface_localization.dart` 등 | 안내 문구 6종 추가(다른 기기 이용 중, 연결 확인 중, 세션 종료 사유 등) |
| `lobby_master.dart`(원격 구성 읽기) | `billing_server_session` 값 읽기 |

## 10. 테스트 계획
- **단위(Dart)**: 상태기계(시작·하트비트·정지·재개·종료·롤오버·유예·소진·오프라인·`session_active`·`superseded`)를 가짜 Callable로 시험. 같은 `seq` 재시도, 재개 응답이 `ended`일 때 조용한 재시작, 표시 잔액 교정.
- **기기 시나리오**(시험 계정, 스위치 켠 상태): ① 서클톡 3분 이용·종료 후 잔액·사용 기록 확인 ② 무반응 60초 정지→재개 ③ 백그라운드 30초→복귀 ④ 앱 강제 종료→재시작 후 입장(재연결) ⑤ 비행기 모드 2분→복귀 ⑥ 두 기기 동시 입장(거절 안내) ⑦ 잔액 소진→유예→종료 ⑧ 10분 롤오버 ⑨ 기본 음성 등급(배율 0.5) ⑩ Duo(옛 방식 그대로) ⑪ 공부방 Keepers ⑫ 스위치 끄고 복귀.
- **대조**: 같은 시나리오를 옛 방식에서 돌려 잔액 차감량 비교(서버 방식이 같거나 약간 유리해야 함).

## 11. 작업 순서
1. **서버 보완**(§3의 4가지) + 시험 + 배포 승인 → 서버 함수 배포
2. `BillingSessionClient` + 단위 시험
3. `BillingTicker` 서버 엔진(스위치 꺼진 채로 병합)
4. 호출부 `endSession()` 연결 + 안내 문구
5. 시험 계정 기기 시나리오 → 스위치 단계적 확대
6. (이후) 사용권·직접 연결 토큰의 세션 종속(서버 설계서 4단계), Duo(D단계), 30일 뒤 옛 경로 폐기

## 12. 확정된 결정 (2026-12-03 실장님, 권장안 그대로)
1. **Remote Config 스위치(`billing_server_session`, 기본 false)로 단계 롤아웃**한다. 신규 버전은 스위치가 꺼진 채 배포된다.
2. **서버 보완 4가지(§3)를 서버 배포보다 먼저 구현**한다. 앱이 `reservedPremium`·`serverNowMs`·`rollBillingSegment`·세션 도중 `roomId` 갱신에 의존한다.
3. **Keepers·튜터링은 프리미엄 고정 요율을 유지**한다(현행). 기본 음성 사용자도 Keepers는 1배로 차감되는 기존 불일치는 이번에 고치지 않는다(별도 정책 결정 사항으로 남김).
4. **시작 실패(네트워크) 때 옛 방식으로 폴백하지 않는다**(이중 과금 방지). 시작 재시도 3회 후 입장 실패 안내를 허용한다.
5. **퇴장 지점 `endSession()` 연결을 앱 수정 범위에 포함**한다(호출부 4개 파일).

### 다음 작업(승인 단위)
- **1단계 서버 보완**: §3의 4가지를 구현·시험(단위·에뮬레이터)하고 로컬 커밋. 배포는 별도 승인.
- 이후 §11의 순서(클라이언트 → 엔진 → 호출부 → 시험 계정 롤아웃).

## 13. 위험
- 서버 세션 호출이 방 입장 지연을 늘린다(Callable 왕복 + 최초 호출 시 콜드 스타트). 새 함수에 `minInstances` 검토.
- 하트비트 30초 × 동시 사용자 수의 Firestore 읽기·쓰기 비용(트랜잭션 3~4회). 배포 후 측정.
- 호출부(`dispose` 등)에서 `endSession()`이 누락되는 경로(탭 이동·라우트 교체)는 임대 만료가 안전망이다(최대 1구간 과금).
- 서버 모드와 Duo가 같은 앱에서 공존하는 동안 `BillingTicker`의 엔진 전환이 모드 전환 중에 새지 않게 해야 한다(모드 진입 시 이전 엔진을 완전히 정리).
- 이 설계는 앱 코드를 직접 실행해 확인하지 않고 코드 읽기와 호출 횟수 집계로 작성했다. 구현 단계에서 호출부별 동작(특히 `resumeFromActivity` 41곳, 퇴장 경로)을 하나씩 다시 대조해야 한다.
