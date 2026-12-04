# Duo 과금을 서버 세션으로 옮기는 설계서

작성: 2026-12-03 · 상태: **초안(코드 변경 없음, 결정 필요 항목은 §7)** · 상위 문서: `billing_server_session_design.md`, `billing_app_integration_design.md`

## 0. 목표와 원칙
- Duo 통화의 **부담 주체·배율 판정을 서버가** 한다. 앱은 "이 방에서 시작/정지/종료"를 요청하고 결과를 표시한다.
- **방 문서에서 앱이 쓰는 값은 판정 근거로 쓰지 않는다.** 지금 앱은 `hostIsMember`·`partnerIsMember`·`hostCoversPartner`·`voice_tier` 같은 값을 방 문서에서 읽어 몫을 정하는데, 방 참가자는 이 필드를 쓸 수 있다(`firestore.rules` `duo_sessions` 갱신 규칙). 서버는 회원 여부를 직접 확인하고, 대신 내기는 서버 함수가 쓴 값만 믿는다.
- 서버 세션의 기존 보장(예약·정산·재연결·동시 세션 1개)을 그대로 쓴다. Duo만의 규칙은 **"어떤 방에서 누가 얼마를 내는가"를 서버가 계산하는 한 군데**에만 둔다.

## 1. 지금 Duo 과금 규칙 (코드 확인)
출처: `lib/custom_code/services/duo_billing_policy.dart`, `routine_mode_duo.dart`(1262~1505, 7425~7460), `study_access.dart`, 서버 `duo_board.js`(604~650).

| 상황 | 내는 사람 | 몫 |
|---|---|---|
| 회원 ↔ 회원 | 각자 자기 시간 | `own` |
| 회원 ↔ 비회원 | 회원이 양쪽 몫 | `both`(회원 쪽), 비회원 `none` |
| 비회원 ↔ 비회원 | 아무도 안 냄(서버 부담, 기본 음성) | 둘 다 `none` |
| 상대 회원 잔액이 없을 때 호스트가 대신 내기를 승인 | 호스트가 양쪽 몫 | 호스트 `both`, 게스트 `none` |
| Duo 버디 방(`talkHostRoom`) | 버디(호스트)는 안 내고 **회원 게스트**가 냄 | 호스트 `none`, 게스트 `own`(비회원 게스트면 홍보 3분, 서버 부담) |
| 옛 앱 방(상대 회원 여부를 모름) | 호스트가 냄 | 호스트 `both`, 게스트 `none` |

**배율**(`duoBillingRateFor`): `own`은 직접 통화 0.5, 통역은 음성 등급 배율(프리미엄 1, 기본 0.5). `both`는 직접 통화 1.0, 통역은 프리미엄 2.0, 기본 1.0.

**시점**: 호스트는 게스트가 입장한 뒤부터 과금하고(`_startDuoBilling`), 게스트는 자기가 낼 때만 입장 직후부터 과금한다(`_guestBilling`). 호스트 대기 중에는 정지 상태다. 통화가 1분간 조용하면 정지(`BillingIdleMixin`)한다. 몫은 통화 중에 바뀔 수 있다(상대 입장·이탈, 대신 내기 승인, 직접/통역 결정).

**음성 등급**: 비회원은 항상 기본 음성. 비회원이 연 방에 회원이 들어오면 회원이 양쪽 몫을 내되 기본 음성(2026-11-10 결정). 대신 내게 된 회원 게스트는 호스트 등급을 따른다.

**소진**: 게스트(자기 몫) 잔액이 0이면 `partnerBalanceEmpty`로 호스트에게 알리고, 호스트가 승인하면 `hostCoversPartner`를 방 문서에 써서 호스트가 양쪽을 낸다(`_askHostToCover`).

## 2. 이전할 때 생기는 문제(현재 구조의 약점)
1. 몫 판정 입력이 **방 문서의 앱 쓰기 값**이다. 게스트가 `hostCoversPartner: true`를 써서 자기 몫을 호스트에게 떠넘길 수 있다(호스트는 모르고 양쪽을 냄). 서버 세션에서는 이 값을 근거로 삼을 수 없다.
2. "회원 여부"는 앱이 `isAnonymous`로 판정한다. 서버는 **내 계정은 토큰으로**, **상대 계정은 `real_members` 장부나 계정 기록으로** 확인해야 한다. 카카오 등 커스텀 토큰 로그인은 `providerData`가 비어 있어 계정 기록만으로는 틀린다(`coupons.js`의 `isLinkedAccount`, `member_registry.js`의 `effectiveSignInProvider`가 같은 문제를 풀어 둔 방식). 이 판정 소스를 정해야 한다(§7-1).
3. Duo 몫이 통화 중에 바뀌는데, 서버 세션의 배율은 시작 때 정해진다. 몫·배율을 다시 계산하는 연산이 필요하다.

## 3. 서버 구조

### 3.1 판정 함수 `duoShareFor(room, callerUid, facts)` (새 모듈 `billing_duo.js`, 순수 함수)
입력(서버가 확인한 값만):
- `room`: `duo_sessions/{roomId}`에서 `hostUid`, `partnerUid`, `isPartnerJoined`, `isDuoEnabled`, `resolvedMode`(직접/통역, 규칙으로 호스트만 쓰고 검증됨), `mode`
- `facts.callerIsMember`, `facts.hostIsMember`, `facts.partnerIsMember`: **서버가 직접 확인**(§7-1)
- `facts.talkHost`: `duo_talk_hosts/{hostUid}` 서버 문서(활성 버디인가), `facts.billPartner`: 버디 방에서 서버가 정한 값
- `facts.hostCoversPartner`: **서버 함수만 쓰는** 필드(§3.3)
- `tier`: 요청값(§3.4)

출력: `{share: none|own|both, rate, reason}`. 규칙은 §1 표와 `duoPayShareFor`를 그대로 옮긴다. 호출자가 방 참가자(호스트·게스트)가 아니면 `not_participant`로 거절한다.

### 3.2 세션 함수 변경
- **`startBillingSession({mode:'duo', roomId, tier, ...})`**:
  1. 호출자가 `hostUid`/`partnerUid`인지, 파트너가 입장했는지(`isPartnerJoined`) 확인(호스트가 아직 대기 중이면 `not_joined`).
  2. `duoShareFor`로 몫·배율 판정. `none`이면 **세션을 만들지 않고** `{ok:true, billable:false, share:'none', reason}`을 돌려준다(예약·동시 세션 슬롯을 쓰지 않는다. 앱은 무료 구간으로 본다).
  3. 과금 대상이면 기존 시작과 같은 예약·재연결·동시 세션 규칙을 따른다. 세션 문서에 `roomId`, `share`, `duoRole`(host/guest)을 기록한다.
- **`refreshBillingSession({sessionId, seq})`(새)**: 방 문서와 확인된 사실로 몫·배율을 다시 계산한다.
  - 배율이 바뀌면 지금까지를 옛 배율로 정산해 사용 기록에 남기고 새 배율로 이어간다(예약은 잔액에서 다시 맞춘다).
  - 몫이 `none`이 되면(상대 퇴장, 대신 내기 승인으로 내 몫이 사라짐) 세션을 `covered`/`partner_left` 사유로 정산·종료한다.
  - 앱은 방 문서의 변화(입장·이탈·승인·모드 결정)를 이미 구독하고 있으므로 변화가 있을 때와 하트비트 응답의 `needsRefresh`를 볼 때 호출한다.
- 하트비트는 서버가 방 문서를 읽어 몫이 바뀐 것을 알면 응답에 `needsRefresh: true`를 싣는다(앱이 구독을 놓친 경우의 안전망). 비용은 하트비트마다 방 문서 읽기 1회다.

### 3.3 대신 내기(커버) — 서버가 쓰는 값으로
- **`approveDuoCover({roomId})`(새 Callable)**: 호스트만 호출. 호스트가 회원이고 게스트가 회원이며 게스트 잔액 소진 신호(`partnerBalanceEmpty` 또는 게스트 세션 `balance` 종료)가 있을 때만 `hostCoversPartner`를 방 문서에 쓴다(서버 전용 값 `hostCoversPartnerServer`로 분리하는 안도 가능, §7-3).
- 규칙 변경: 호환 기간이 끝나면 `duo_sessions`의 `hostCoversPartner`를 클라이언트가 못 쓰게 막는다. 옛 앱은 이 필드를 직접 쓰므로 **호환 기간 동안은 서버가 옛 앱이 쓴 값도 인정하되, 호스트 uid가 쓴 것만**(규칙에서 쓴 사람은 알 수 없어서 `hostCoversPartner`와 함께 `hostCoverRequestedBy`를 기록하는 서버 트리거 방식 검토, §7-3).

### 3.4 음성 등급 규칙(서버가 아는 만큼)
- 호스트가 비회원 → 기본 음성 강제. 비회원 호스트 방에 들어온 회원 게스트 → 기본 음성 강제(`both` 몫, 배율 통역 기본 1.0).
- 그 외는 요청의 `tier`를 따른다. 변조 앱이 `basic`을 보내 싸게 쓰는 문제는 다른 모드와 같은 후속 작업(음성 등급 서버 검증)에 묶는다.

### 3.5 홍보(비회원 호스트) 3분
- 3분 제한은 지금처럼 앱이 센다(`_armPromoCallLimit`). 비회원 호스트 방의 비회원 게스트는 `none`이라 서버 세션이 없다. 서버가 3분을 강제하는 것은 별도 과제로 남긴다.

## 4. 앱 변경 범위
- `routine_mode_duo.dart`: `_startDuoBilling`/`_stopDuoBilling`/`_myPayShare`/`_duoBillingRate`/`_partnerIsMember`/`_hostCoversPartner`/`_guestBilling` 판정 로직을 걷어내고 서버 호출로 대체. `BillingTicker.logMode('duo')` 대신 엔진에 `mode: 'duo', roomId`로 시작. 몫이 바뀔 만한 이벤트(파트너 입장·이탈, 승인, 모드 결정)에서 `refresh`를 호출하고, 응답의 `share`/`billable`로 무료/과금 표시를 갱신.
- `ServerBillingEngine`/`BillingSessionClient`: `roomId` 시작 인자, `refresh` 호출, `billable:false` 처리, `covered`/`partner_left` 종료 사유 처리.
- `billing_ticker.dart`: `serverBillingModeFor('duo')`를 `duo`로 열되 방 id가 있을 때만. `_billingSuppressed`/`DuoPartnerPays`는 서버 방식에서는 쓰지 않는다.
- `duo_billing_policy.dart`: 서버 이전이 끝나면 삭제(규칙은 `billing_duo.js`로 이동, 단위 시험은 JS로 옮겨 서버 판정과 대조).
- 안내 문구: 대신 내기·소진·상대 이탈 문구는 기존 것을 재사용(서버 사유 값만 매핑).

## 5. 서버 변경 범위
| 파일 | 변경 |
|---|---|
| `billing_duo.js`(새) | 판정 함수, 회원 확인, 시험 |
| `billing_session.js` | `duo` 모드, `roomId`·`share` 기록, `refresh`, 하트비트 `needsRefresh` |
| `billing_session_functions.js` | `refreshBillingSession`, `approveDuoCover` 노출, 입력 검증 |
| `firestore.rules` | 호환 기간 뒤 `hostCoversPartner` 등 클라이언트 쓰기 제한 |
| 시험 | 단위(조합 전수), 에뮬레이터(동시성·방 문서 변화), 규칙 시험 |

## 6. 시험 계획
- **판정표 전수 시험**(JS): 회원/비회원 × 호스트/게스트 × 직접/통역 × 커버 × 버디방 × 옛 앱 방 × 입장 전/후. 기대값은 `duo_billing_policy.dart`의 기존 단위 시험과 **같은 표**로 비교.
- **에뮬레이터**: 방 문서가 바뀌는 중 `refresh`(입장·이탈·승인·모드 결정)와 하트비트·정지 경합, 두 참가자가 동시에 시작.
- **규칙 시험**: 게스트가 `hostCoversPartner`를 써도 판정에 쓰이지 않음, 호스트가 아닌 사람의 `approveDuoCover` 거절.
- **실기기**: 폰 2대(S25 + 다른 기기)로 회원↔회원, 회원↔비회원, 직접·통역, 소진→대신 내기, 한쪽 강제 종료. 두 기기 모두 같은 앱 버전·스위치 조건 필요.

## 7. 결정이 필요한 것
1. **상대 회원 판정 소스**: `real_members` 장부(서버가 이미 관리)를 쓰는 안을 권장. 이 장부가 빠짐없이 채워지는지(특히 카카오·복구 계정) 구현 전에 확인한다.
2. **몫이 `none`일 때 세션을 만들지 않는 방식**을 확정할지(권장). 만들면 동시 세션 슬롯을 차지한다.
3. **대신 내기 값의 신뢰**: 서버 전용 필드(`hostCoversPartnerServer`)로 분리하고 옛 앱 값은 호환 기간 동안만 호스트가 쓴 경우로 제한하는 안(권장)과, 옛 앱 호환을 포기하고 바로 서버 함수만 허용하는 안 중 선택.
4. **통화 중 직접↔통역 전환 시 배율 변경 처리**: 지금도 가능한지 확인 필요(결정되면 `resolvedMode`는 잠금). 가능하면 `refresh`가 정산 후 새 배율로 잇는다.
5. **Duo 통화 중 동시 세션 제한**: Duo 세션도 계정당 1개에 포함된다(통화 중 다른 방 입장 거절). 의도한 동작인가.
6. 홍보 3분의 서버 강제는 이번 범위 밖으로 둘지.

## 8. 위험
- 규칙이 많아 판정 오류가 곧 요금 오류다. 기존 판정표와 서버 판정을 **같은 시험 데이터로 대조**하는 것이 필수.
- 두 사람이 서로 다른 앱 버전(옛 앱)일 때: 옛 앱은 서버 세션을 모르므로 옛 방식으로 과금한다. 한쪽만 새 앱이면 **그 사람 몫만 서버 방식**이 되고 상대 몫은 옛 방식이 되어, 호환 기간 동안 몫이 일관되게 갈리는지(양쪽이 다 내거나 다 안 내지 않는지) 시험해야 한다. 옛 규칙의 "상대 회원 여부를 모르면 호스트가 낸다" 기본값과 충돌하지 않게 설계한다.
- 하트비트마다 방 문서를 읽는 비용(통화 수 × 30초당 1회).

## 9. 작업 순서
1. §7 결정 확정 → 2. `billing_duo.js` 판정 모듈과 단위 시험 → 3. 세션 함수(`duo`, `refresh`, `approveDuoCover`) + 에뮬레이터·규칙 시험 → 4. 서버 배포(별도 승인) → 5. 앱 변경 + 시험 → 6. 실기기 2대 시험 → 7. 스위치 확대 시 Duo 포함 여부 결정.
