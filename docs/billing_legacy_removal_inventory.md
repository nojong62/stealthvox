# 옛 과금 방식 폐기 — 지울 코드 목록 (6단계 준비용, 삭제는 아직 하지 않음)

작성: 2026-12-03 · 상태: **목록만 정리. 코드 삭제 없음.** 줄 번호는 앱 브랜치 `feat/billing-app-client`(`e3f31896`)·서버 브랜치 `feat/billing-session`(`35af863f`) 기준이며 코드가 바뀌면 달라진다.

## 0. 삭제 전에 모두 만족해야 하는 조건
1. 서버 세션 시험 T1~T11 통과(`billing_server_session_status.md`).
2. **Duo가 서버 세션으로 이전됨**(`billing_duo_migration_design.md`). Duo가 남아 있으면 `duoBillingRateFor`·옛 엔진을 못 지운다.
3. 음성 등급 서버 검증과 AI 사용권·직접 토큰의 세션 종속이 끝남(없으면 옛 경로만 닫아도 보안 이점이 절반).
4. 신규 앱이 정식 배포되어 **스위치 100%**로 안정 운영.
5. `deductRemainingTime`·`logUsageSession` 호출 수가 **14일 연속 0에 가까움**(Cloud Functions 로그로 확인; 옛 앱 사용자가 남아 있으면 0이 안 된다).
6. **최소 지원 버전 상향 완료**(앱의 `AppUpdateGate`와 Remote Config `android_latest_version`/`min_build_number`를 쓰는 강제 업데이트). 옛 앱이 남은 채 함수를 닫으면 그 사용자는 **차감이 안 되어 무료로 쓰거나 오류**가 난다.
7. 되돌릴 방법 확보(삭제는 별도 브랜치·별도 커밋, 서버 함수 삭제는 배포 직전에 마지막으로).

## 1. 앱 — `lib/custom_code/actions/billing_ticker.dart` (총 1,761줄 중 약 450~520줄)
지울 것(옛 엔진 전용):
| 대상 | 위치(줄, 크기) | 비고 |
|---|---|---|
| `parseDeductRemainingTimeResponse` | 84 (27) | 옛 차감 응답 파서. 시험 `test/billing_http_response_test.dart`도 같이 |
| `_applyExhaustion` + 3분 유예 타이머 필드 | 381 (27) | 서버 방식은 서버 응답이 정함. `_showExhaustionGraceNotice`(411)·`_openExhaustionGraceDialog`(419)는 서버 콜백이 쓰므로 **남김** |
| `_openSegment`/`_beginSegment`/`_captureClosingSegment`/`_closeSegment`/`_persistSegment` + `_DeferredOpen`·`_ClosingSegment` 클래스 | 969~1085, 클래스 ~40줄 | 옛 구간 정산 전부 |
| `rollSegment`의 옛 분기, `saveUsageLog` | 1118, 1165 | 서버 분기만 남김 |
| `flushNow`/`_flushPendingThenNew`/`_callDeductTime` | 1291, 1303, 1355 | 옛 차감 보고(약 76줄) |
| `_callLogUsageSession` | 1392 (46) | 옛 사용 기록 전송 |
| `_onTick`의 옛 차감 분기 | 1232 (35) | 서버 틱(`_onServerTick`)은 남김 |
| `didChangeAppLifecycleState`의 구간 재개 분기, `_pauseFromLifecycle`의 `_closeSegment` | 519, 1210 | 서버 정지 호출만 남김 |
| 옛 엔진 필드 | `_unflushedDeducted`, `_pendingFlushSeconds`, `_pendingFlushRequestId`, `_flushSequence`, `_flushInFlight`, `_lastFlushAt`, `_lastFlushResult`, `_sessionBeforeSeconds`, `_usageLogSaved`, `_usageLogSequence`, `_usageLogRequestId`, `_segmentClosing`, `_lastCloseFailed`, `_deferredOpen`, 옛 `_history` 디버그 목록 | `_fractionalDebt`는 서버 틱의 10분 시계가 쓰므로 **남김** |
| 시험 연결 지점 | `debugUsageLogSender`, `debugDeductSender` | 옛 엔진 시험이 사라지면 같이 |
| 스위치 `BillingServerFlag`와 `_shouldUseServer` 조건 | 파일 앞부분 | 스위치 100% 후 제거(항상 서버 방식). `serverBillingModeFor` 매핑 확장 |

**남겨야 하는 것(지우면 안 됨)**: 서버 엔진 연동 전부, `BillingIdleMixin`(무반응 감지는 앱이 계속 함), `BillingRate` 열거형(음성 등급 매핑에 씀, 이름 정리는 선택), `isBillingBlocked`·`guardBillingEntry`(문 앞 차단), `balanceExhausted`·`balanceGraceActive`·`serverSessionTerminated` 신호, 10분 대화 시계(`kSessionSeconds`, `_advanceConversationSession`), `AppLogLedger`, `_showExhaustionGraceNotice`/다이얼로그.

## 2. 앱 — 그 밖의 파일
| 파일 | 지울 것 |
|---|---|
| `lobby_master.dart`(약 291), `stealth_room_master.dart`(약 356) | 앱 상태 변화 때의 `BillingTicker.instance.flushNow()` 호출 |
| `routine_mode_duo.dart` | 옛 Duo 과금(`_startDuoBilling`, `_stopDuoBilling`, `_myPayShare`, `_duoBillingRate`, `_guestBilling`, `_partnerPaysCall` 등, 약 1,262~1,505줄 일대) — **Duo 이전 때 서버 호출로 대체** |
| `services/duo_billing_policy.dart` (약 66줄) | Duo 이전 후 삭제(규칙은 서버 `billing_duo.js`로) |
| `services/study_access.dart` | `DuoPartnerPays`, `isDuoBillingSuppressed`의 Duo 분기(공부방 체험 분기는 남김) |
| 시험 | `test/billing_http_response_test.dart`, `test/billing_ticker_segment_race_test.dart`, 옛 엔진을 쓰는 부분(`billing_ticker_server_mode_test.dart`의 "스위치 꺼짐" 시험 등) |

## 3. 서버 — `firebase/functions/`
| 대상 | 위치 | 비고 |
|---|---|---|
| `exports.deductRemainingTime` | `index.js` 약 352~417 | 옛 차감 Callable. **마지막에 삭제**(위 조건 5·6 충족 후) |
| `exports.logUsageSession` | `index.js` 약 617~701 | 옛 사용 기록 Callable |
| `usage_log.js`, `test/usage_log.test.js` | 파일 전체 | `writeUsageLogIdempotently`는 옛 경로 전용. 서버 세션은 `billing_session.js`가 직접 씀 |
| 운영 함수 삭제 | 배포된 `deductRemainingTime`, `logUsageSession`(서울, 1세대) | 코드를 지우고 배포하면 함수는 사라진다(확인 후). 삭제 전 마지막 24시간 호출 로그 확인 |

**남겨야 하는 것**: `deduct_time.js`(`deductTimeIdempotently`)는 **쇼츠 링크·녹음 가져오기가 아직 씀**(`shorts_scenario.js`, `recording_scenario.js`) — 지우지 말 것. `test/deduct_time.test.js`도 유지. `users/{uid}/deductions/*` 표식 문서는 위 두 기능이 계속 만든다(쌓이므로 오래된 표식 정리 정책은 별도 과제).

## 4. 설정·규칙·문서
| 대상 | 처리 |
|---|---|
| Remote Config `billing_server_session` 파라미터와 조건 `billing_test_s25` | 스위치 100% 후 제거(앱이 스위치를 안 읽게 된 뒤). 변경 전 템플릿 백업 확보 |
| Firestore 규칙 | 옛 경로 전용 규칙은 없음(함수가 Admin SDK로 씀). Duo 이전 뒤 `hostCoversPartner` 등 클라이언트 쓰기 제한은 **추가** 작업 |
| 설계 문서 | `billing_server_session_design.md` §1 "지금 구조"와 §10 이전 순서를 "완료"로 갱신, `deductRemainingTime` 관련 서술 정리 |
| 메모리·상태 문서 | `billing_server_session_status.md`의 후속 작업 항목에서 폐기 완료 표시 |

## 5. 삭제 순서(권장)
1. (앱) 신규 앱 정식 배포 + 스위치 단계 확대 → 2. 최소 지원 버전 상향(강제 업데이트) → 3. 14일 호출 수 모니터링 → 4. (앱) 옛 엔진·스위치 삭제를 **별도 브랜치**로 → 시험·배포 → 5. (서버) `logUsageSession`·`usage_log.js` 삭제 배포 → 6. (서버) `deductRemainingTime` 삭제 배포(가장 마지막) → 7. Remote Config 정리 → 8. 문서 갱신.
- 5·6은 4번 앱 배포 뒤 옛 앱 호출 수가 0인지 다시 확인한 다음에만 한다.

## 6. 주의
- 이 목록의 줄 번호·크기는 코드 정독과 함수 범위 계산으로 뽑은 것이다. 삭제 작업 때 **심볼 사용처를 다시 검색**해 확인한다.
- `_fractionalDebt`, `BillingRate`, 유예 다이얼로그처럼 **옛 엔진과 서버 엔진이 같이 쓰는 것**이 있어, 함수 단위로 지우지 말고 사용처를 확인하며 지운다.
- 쇼츠·녹음 가져오기는 옛 차감 함수가 아니라 `deductTimeIdempotently`를 쓰므로 `deduct_time.js`를 지우면 그 기능이 깨진다.
