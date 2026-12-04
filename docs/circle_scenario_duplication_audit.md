# 서클톡·시나리오톡 코드 중복 분류 (2026-12-03, 조사만 — 코드 변경 없음)

대상: `routine_mode_circle_talk.dart`(8,845줄), `routine_mode_scenario_talk.dart`(7,868줄). 앱 브랜치 `feat/billing-app-client` `1f8abef6` 기준.

## 0. 방법과 한계
- 클래스 멤버 함수를 줄 단위로 뽑아 **공백·주석을 빼고** 이름이 같은 120개를 비교했다. 내용까지 같은 것 44개(한쪽 354줄), 다른 것 76개.
- 76개를 유사도(줄 단위 `difflib`)로 나누고, 그중 **약 14개는 차이를 직접 읽어** 성격을 확인했다. 나머지는 유사도와 키워드로 추정한 것이라 **분류가 틀릴 수 있다**(표의 "추정" 표시).
- 파서가 단순해 일부 함수 경계·같은 이름의 다른 클래스(예: `TtsCache`)가 섞였을 수 있다. 처음 보고서의 수치(34개·275줄, 55개·약 3,300줄)와 이 숫자가 다른 것은 세는 기준 차이로 보이며 보고서의 기준은 알 수 없다.
- 이 문서는 **리팩터링 전 지도**다. 무엇을 합칠지는 정하지 않았다.

## 1. 한눈에
| 묶음 | 함수 수(추정) | 성격 | 다룰 방법 |
|---|---|---|---|
| A. 1~2줄만 다른 복사 | 5 | 모드 값·가드 한 줄 차이 | 합치기 쉬움. 차이를 매개변수로 |
| B. 갈라진 수정(한쪽에만 보호·계측) | 약 20 | 한쪽에만 있는 가드·계측·과금 판정 | **버그 후보**. 먼저 어느 쪽이 맞는지 정해 맞춘다 |
| C. 모드 고유 차이 | 약 15 | 저장 문서 필드·말풍선·상단바 등 의도된 차이 | 그대로 두거나 훅으로 분리 |
| D. 구조가 크게 다른 큰 함수 | 약 14 | 파이프라인·청취·연결 | 합치기 어렵다. 마지막에 |
| E. 같은 이름 클래스의 통째 복사 | 클래스 6개 | `TtsCache`·`ConversationHistory`·`UnifiedBrain`·`DeepgramV2VoiceManager`·`_LangIconPainter` 등 | **가장 먼저 공용 파일로** 옮길 후보 |
| 내용이 같은 함수 | 44 | 복사 그대로 | 공용으로 바로 뺄 수 있음 |

## 2. 묶음 A — 거의 같은 복사 (유사도 0.9 이상)
| 함수 | 줄수(서클/시나리오) | 유사도 | 위치(줄) |
|---|---|---|---|
| `streamChat` | 51/51줄 | 0.98 | 서클 7739 · 시나리오 5815 |
| `_resetContinuationState` | 17/17줄 | 0.941 | 서클 3261 · 시나리오 2297 |
| `_startOriginRestoration` | 17/16줄 | 0.909 | 서클 6200 · 시나리오 4818 |
| `_updatePendingUserPreview` | 14/14줄 | 0.929 | 서클 3636 · 시나리오 2596 |
| `_repaintContinuationHint` | 12/12줄 | 0.917 | 서클 3248 · 시나리오 2284 |
읽어 본 차이: `streamChat`은 모델 상수 이름만(`kCircleDialogBrainModel`/`kDialogBrainModel`), `_resetContinuationState`는 `_activeUtterance = null` 대 `_activeUtterances.clear()`, `_startOriginRestoration`은 `caller` 문자열과 `useCircleDecisionGate` 하나.

## 3. 묶음 B — 갈라진 수정 후보 (버그 가능성) ※ 일부 추정
한쪽에만 있는 보호·계측이 있다. 아래는 **직접 읽어 확인한 예**다.
- `_repaintContinuationHint`: 시나리오톡에만 `_isDisposing` 검사가 있다(서클은 `mounted`만).
- `_ensureStreamingSession`: 서클은 연결 뒤 `_isDisposing` 검사, 시나리오는 `mounted`만.
- `_bindStreamingHandlers`: 서클에만 `onFirstAudioSent`(첫 소리 계측)·`_isDisposing`.
- `_onStreamingTranscriptDelta`: 서클은 `_isStreamingTurnOwner()`로 턴 주인을 확인하고, 시나리오는 `mounted && _isConversationActive`만 본다. 서클은 `_markConversationActivity()`, 시나리오는 `isBillingBusy`·`resetBillingIdle`처럼 **이름이 다른 별개 판정**이다.
- `_resolveContinuation`·`_ingestContinuationSegment`: 서클에만 `_logTurnPerf`, `_markConversationActivity`, `expectedPipelineGeneration`(세대 보호)가 있다.
- `_saveTurnToFirestore`: **서클톡에만 익명 체험 처리(`total_sessions` 갱신 생략)** 가 있고 시나리오톡은 없다. 익명 사용자가 시나리오톡을 쓸 수 있다면 의도된 차이인지 확인이 필요하다.
- `_onStreamingSpeechStarted`·`_maybeStartContinuation`: 서클은 `_markConversationActivity`·`_isPipelineRunning`, 시나리오는 `resetBillingIdle`·`isBillingBusy`. 같은 일을 다른 이름으로 한다.
| 함수 | 줄수(서클/시나리오) | 유사도 | 위치(줄) |
|---|---|---|---|
| `_repaintContinuationHint` | 12/12줄 | 0.917 | 서클 3248 · 시나리오 2284 |
| `_ensureStreamingSession` | 43/42줄 | 0.871 | 서클 2765 · 시나리오 1892 |
| `_bindStreamingHandlers` | 22/19줄 | 0.878 | 서클 2811 · 시나리오 1937 |
| `_onStreamingTranscriptDelta` | 28/27줄 | 0.836 | 서클 3348 · 시나리오 2370 |
| `_resolveContinuation` | 45/40줄 | 0.847 | 서클 3151 · 시나리오 2207 |
| `_ingestContinuationSegment` | 46/40줄 | 0.837 | 서클 3563 · 시나리오 2544 |
| `_maybeStartContinuation` | 24/23줄 | 0.894 | 서클 3046 · 시나리오 2126 |
| `_onStreamingSpeechStarted` | 9/9줄 | 0.889 | 서클 2919 · 시나리오 2036 |
| `_saveTurnToFirestore` | 62/66줄 | 0.828 | 서클 5983 · 시나리오 4603 |
| `_handleConversationCancelCommand` | 46/37줄 | 0.699 | 서클 2326 · 시나리오 1645 |
| `_abortStreamingTurn` | 22/16줄 | 0.684 | 서클 3323 · 시나리오 2351 |
| `_processStreamingFinalTranscript` | 85/72줄 | 0.65 | 서클 3437 · 시나리오 2442 |
| `_onStreamingTranscriptCompleted` | 37/31줄 | 0.676 | 서클 3385 · 시나리오 2400 |
| `_armStreamingTranscriptTimeout` | 17/14줄 | 0.581 | 서클 3305 · 시나리오 2336 |
| `_onForegroundChanged` | 20/25줄 | 0.578 | 서클 2379 · 시나리오 1706 |
| `_handleDisconnect` | 33/25줄 | 0.586 | 서클 7377 · 시나리오 5759 |
| `cleanup` | 26/39줄 | 0.769 | 서클 7982 · 시나리오 5966 |
| `dispose` | 29/20줄 | 0.571 | 서클 1377 · 시나리오 1213 |
| `_initPermissions` | 5/3줄 | 0.5 | 서클 1447 · 시나리오 1236 |
| `_stopEverything` | 46/32줄 | 0.487 | 서클 2246 · 시나리오 1386 |
(위 20개 중 읽어 확인한 것은 앞의 약 8개다. 나머지는 키워드·유사도 추정.)

## 4. 묶음 C — 모드 고유 차이 (의도된 것으로 추정)
서클은 `circle_description`·`user_label: the user`, 시나리오는 `scenario_situation`·`scenario_keyword`·`user_role`·`ai_role`을 저장하는 식의 차이다. 저장 문서·프롬프트·화면 구성이 다르다. `_handleAutoSaveAndExit`·`_saveTurnToFirestore`의 큰 차이는 대부분 여기에 해당한다(읽어 확인).
| 함수 | 줄수(서클/시나리오) | 유사도 | 위치(줄) |
|---|---|---|---|
| `_handleAutoSaveAndExit` | 73/81줄 | 0.844 | 서클 6227 · 시나리오 4844 |
| `_saveHistoryMessages` | 48/47줄 | 0.8 | 서클 6127 · 시나리오 4747 |
| `_ensureHistoryRef` | 32/34줄 | 0.697 | 서클 6062 · 시나리오 4682 |
| `generateOpener` | 79/62줄 | 0.738 | 서클 7458 · 시나리오 6695 |
| `generateCleanOriginal` | 76/75줄 | 0.808 | 서클 8413 · 시나리오 7509 |
| `generateExpandedFromConversation` | 70/76줄 | 0.822 | 서클 8022 · 시나리오 6929 |
| `_performSessionRollover` | 34/33줄 | 0.806 | 서클 610 · 시나리오 988 |
| `_closeContinuationWindow` | 16/13줄 | 0.828 | 서클 3017 · 시나리오 2103 |
| `_openContinuationWindow` | 29/24줄 | 0.83 | 서클 2969 · 시나리오 2074 |
| `_buildControlArea` | 83/113줄 | 0.765 | 서클 6730 · 시나리오 5327 |
| `_buildTopBar` | 107/96줄 | 0.808 | 서클 6409 · 시나리오 5055 |
| `build` | 36/45줄 | 0.79 | 서클 6322 · 시나리오 4949 |
| `_log` | 7/7줄 | 0.714 | 서클 740 · 시나리오 322 |
| `billingModeName` | 1/1줄 | 0.0 | 서클 578 · 시나리오 962 |
| `_scrollToCurrentTop` | 15/18줄 | 0.788 | 서클 2143 · 시나리오 1367 |

## 5. 묶음 D — 구조가 크게 다른 큰 함수
같은 이름이지만 사실상 다른 구현이다. 합치려면 먼저 요구를 정리해야 한다.
| 함수 | 줄수(서클/시나리오) | 유사도 | 위치(줄) |
|---|---|---|---|
| `_processRelayPipeline` | 722/578줄 | 0.277 | 서클 5082 · 시나리오 3861 |
| `_startDeepgramListening` | 188/59줄 | 0.316 | 서클 2441 · 시나리오 1737 |
| `_connect` | 130/93줄 | 0.538 | 서클 7137 · 시나리오 5591 |
| `_commitAndProcessInner` | 98/67줄 | 0.218 | 서클 3739 · 시나리오 2716 |
| `_commitAndProcessLegacy` | 98/18줄 | 0.155 | 서클 4683 · 시나리오 2814 |
| `_startStreamingListening` | 86/46줄 | 0.348 | 서클 2663 · 시나리오 1837 |
| `streamUserTranslation` | 75/170줄 | 0.441 | 서클 8258 · 시나리오 7316 |
| `_buildTextBlock` | 42/111줄 | 0.327 | 서클 6549 · 시나리오 5182 |
| `_startStreamingCapture` | 42/40줄 | 0.488 | 서클 2839 · 시나리오 1961 |
| `_stopMicAndProcess` | 53/30줄 | 0.578 | 서클 3655 · 시나리오 2621 |
| `_speakRetryAndListen` | 6/35줄 | 0.146 | 서클 5075 · 시나리오 3807 |
| `_startAssistantTurn` | 13/8줄 | 0.476 | 서클 3209 · 시나리오 2254 |
| `_startConfiguredListening` | 16/12줄 | 0.429 | 서클 2414 · 시나리오 1821 |
| `initState` | 66/51줄 | 0.393 | 서클 1290 · 시나리오 1118 |
`_processRelayPipeline`(서클 722줄/시나리오 578줄), `_startDeepgramListening`(188/59), `_commitAndProcess*`는 한쪽만 고쳐지면 동작이 갈라지는 가장 위험한 자리다.

## 6. 묶음 E — 통째로 복사된 클래스
서클톡 파일 안의 클래스 중 이름이 시나리오톡 파일과 같은 것: `ConversationHistory`, `DeepgramV2VoiceManager`, `UnifiedBrain`, `TtsCache`, `_LangIconPainter`. 함수 비교에서 `get`/`put`/`invalidate`/`_key`(TtsCache), `paint`/`_drawText`/`shouldRepaint`(페인터)로 잡힌 것들이다.
- **`TtsCache`가 두 벌**이다. 로비·공부방·공부방 목록은 `routine_mode_scenario_talk.dart`의 것만 가져다 쓴다(`import ... show TtsCache`). 서클톡은 자기 파일의 사본을 쓴다. 캐시 이름·무효화 규칙이 갈라지면 한쪽에서 바꾼 음성 캐시가 다른 쪽에서 안 지워질 수 있다.
- 시나리오톡 파일에만 `TtsQueueManager`, `ChunkedTtsFetcher`, `RelayPipeline`, `HybridTtsPlayer`가 있다. 서클톡은 이 기능을 클래스가 아니라 `_RoutineModeCircleTalkState` 안의 함수(`_processRelayPipeline` 722줄)로 들고 있는 것으로 보인다 — 같은 역할이 다른 모양으로 두 번 구현됐다(추정).

## 7. 나머지 (분류 보류)
`_appendTurnPcm`, `_armContinuationTranscriptTimeout`, `_buildChatList`, `_estimatedTokens`, `_handleMessage`, `_invalidateAssistantTurn`, `_isStreamingTurnOwner`, `_onStreamingSpeechStopped`, `_removeLastExchange`, `_snapshotTurnPcm`, `_stopStreamingCaptureInner`, `dispose#2`, `isBillingBusy`, `onBillingIdleTick`, `start`, `stop`

## 8. 권장 순서 (제안, 아직 하지 않음)
1. **E**: `TtsCache`·`ConversationHistory`·`_LangIconPainter` 등 같은 클래스를 한 파일로 뽑는다(동작 변화가 가장 적다).
2. 내용이 같은 함수 44개를 공용 믹스인·헬퍼로 뺀다.
3. **B**를 한 건씩 확인해 어느 쪽이 맞는지 정하고 맞춘다 — 특히 `_saveTurnToFirestore`의 익명 처리와 `_isDisposing` 가드. 이 단계가 사실상 버그 수정이다.
4. **A**를 매개변수화해 합친다.
5. **D**는 마지막에, 필요가 분명할 때만.
- 매 단계마다 `flutter analyze`와 두 방의 시험(`user_line_fix_test` 등 기존 실패 4건 제외)을 돌리고 실기기에서 서클톡·시나리오톡을 한 번씩 확인한다.

## 9. 3단계 판정 (갈라진 수정, 2026-12-03) — 코드 변경 없음
앞서 읽은 항목을 코드로 확인해 판정했다. "확인"은 코드를 직접 읽은 것, "추정"은 읽지 않은 부분이 남았다는 뜻이다.

| # | 항목 | 서클톡 | 시나리오톡 | 판정 | 권장 |
|---|---|---|---|---|---|
| 1 | `_saveTurnToFirestore` 익명 처리 | 익명이면 `total_sessions` 갱신 생략(`isAnonymous` 검사) | 검사 없음 | **버그 아님(확인)**. 익명(Duo 비회원)은 Intro에 머물고 정식 회원만 로비→서클·시나리오에 들어간다(`intro_master.dart:304`). 서클의 검사는 옛 익명 체험 흔적 | 그대로 두거나 시나리오에도 같은 한 줄(무해). 급하지 않음 |
| 2 | `_isDisposing` 가드 | `_repaintContinuationHint`에 없음 | `_ensureStreamingSession`·`shouldReconnect`·`onFatalError`·`_isStreamingTurnOwner`에 없음 | **양방향으로 갈라짐, 영향은 작음(확인)**. `dispose()`는 동기라 끝나면 `mounted`가 거짓이 된다. 가드가 막는 것은 dispose 본문 중간뿐 | 양쪽에 같은 가드를 더하는 것이 안전. 동작 변화 없음 |
| 3 | `_markConversationActivity` 대 `resetBillingIdle` | 래퍼 함수 | 직접 호출 | **같은 일을 다른 이름으로(확인)**. `_markConversationActivity() => resetBillingIdle()`이라 동작 차이 없음 | 이름만 통일 |
| 4 | `_isStreamingTurnOwner` | `_micOwner == openaiStreaming` 모델 | `_streamingCaptureOpen` | **구조 차이(확인)**. 서클은 마이크 소유자(`CircleTalkMicOwner`)를 두고 시나리오는 캡처 열림 여부로 판단 | 합치지 않음(묶음 D) |
| 5 | 스트리밍 턴 중단 뒤 청취 재시작의 세대 보호(`expectedPipelineGeneration`) | 재시작이 "내가 시작한 파이프라인 세대일 때만" | 무조건 `_startConfiguredListening()` | **실제 갈라진 보호(확인), 영향은 재현 필요**. 서클은 64곳에서 세대를 확인하고 시나리오는 0곳. 늦게 도착한 중단이 새 파이프라인 위에 청취를 다시 여는 경쟁이 시나리오에서 가능해 보임 | 먼저 시나리오에서 재현 가능한지 확인한 뒤 수정 여부 결정 |
| 6 | `_trialAuthoring`(체험 제작 중 입력칸만 듣기) | 있음(8곳) | 없음 | **의도된 차이로 추정**. 공부방 체험 대화 제작은 서클톡 경로로 보임(시나리오 쪽 사용처 없음) | 그대로 |
| 7 | `_logTurnPerf` 등 턴 계측 | 14곳 | 0곳 | **계측만 다름(확인)** | 그대로. 필요하면 시나리오에 추가 |
| 8 | `[MEANING-CHECK]`·`_meaningSttAuto`·`transcriptFitsLanguages`·`isHesitationOnlyTranscript` | 있음 | 있음 | 양쪽에 있음(확인). 일부 호출 위치만 다름 | 확인 보류 |

**남은 B 항목**(`_onForegroundChanged`, `_handleDisconnect`, `_armStreamingTranscriptTimeout`, `_processStreamingFinalTranscript`, `_handleConversationCancelCommand` 등)은 아직 읽지 않았다.

**수정 후보 우선순위**: ① #5(시나리오의 세대 보호, 재현 후) ② #2(양쪽 `_isDisposing` 정렬, 무해) ③ #3 이름 통일. #1·#6·#7은 손대지 않는다.

## 10. 3단계 판정 — 남은 B 항목 (2026-12-03, 코드 변경 없음)
나머지 약 30개를 차이 단위로 읽어 판정했다. 요약 먼저, 근거는 아래 표.

**결론: 진짜 갈라진 버그 후보는 5건, 나머지는 기능이 한쪽에만 있는 의도된 차이이거나 이름·로그 차이다.**

### 10-1. 진짜 갈라진 후보 (손볼 가치 있음)
| # | 대상 | 무엇이 다른가 | 영향 | 권장 |
|---|---|---|---|---|
| R1 | `DeepgramV2VoiceManager`(클래스 사본) | 서클 사본에는 `_keepAliveTimer`·`_micWatchdog`·대기 PCM 버퍼·준비 캡처 정리·`_disconnectInProgress`(재연결 중복 방지)가 있고, 시나리오 사본에는 **하나도 없다**(0곳). `dispose`도 서클 23줄/시나리오 13줄(타이머·캡처 정리 누락) | 시나리오톡의 Deepgram 대체 경로에서 유휴 끊김·재연결 중복·정리 누락 가능. Deepgram은 OpenAI 스트리밍이 연결에 실패할 때만 쓰는 대체 경로라 빈도는 낮음 | **클래스를 한 벌로**(1단계 E). 시나리오 사본이 옛 버전이다 |
| R2 | `_stopMicAndProcess`·`_handleMessage`(Deepgram 결과 처리) | 서클은 최신(첫 발화 대기, `isDuplicateFinalTranscript` 중복 final 무시, 단어·신뢰도 수집). 시나리오는 옛 방식(`_getCommitWaitMs`) | R1과 같은 Deepgram 대체 경로. 중복 final이 합쳐질 수 있음 | R1과 함께 |
| R3 | `TtsCache.cleanup` | 시나리오 사본만 10분 지난 `.part` 임시 파일을 지우고 빈 폴더를 정리한다. **서클 사본에는 없다** | 서클톡이 쓰는 음성 캐시에 미완성 `.part` 파일이 쌓일 수 있음(저장 공간) | 클래스를 한 벌로(공부방·로비는 이미 시나리오 사본을 씀) |
| R4 | `_ensureHistoryRef` | 서클은 `_myHistoryRef`를 **`set()` 전에** 대입한다. 시나리오는 성공한 뒤에만 대입한다 | 서클에서 `set()`이 거절되면(권한 등) 존재하지 않는 방 문서를 가리키는 참조가 남아, 뒤 저장이 그 방에 쓰려 할 수 있음. Firestore는 오프라인이어도 보통 예외를 안 던지므로 드묾 | 서클을 시나리오 방식(성공 후 대입)으로 |
| R5 | 스트리밍 청취 재시작의 세대 보호(앞 절 #5 재게시) | 서클은 `expectedPipelineGeneration`(64곳), 시나리오는 0곳. `_abortStreamingTurn`·`_handleConversationCancelCommand`·`_onForegroundChanged`·`_armStreamingTranscriptTimeout`·`_processStreamingFinalTranscript`가 모두 같은 패턴 | 늦은 중단·시간 초과가 새 파이프라인 위에 청취를 다시 열 수 있음. **재현 필요** | 시나리오에서 재현 확인 후 결정 |

### 10-2. 의도된 차이(서클에만 있는 기능)로 판정 — 손대지 않음
| 항목 | 근거 |
|---|---|
| `_recentHistory`(38곳)·`_characterShortTermMemory`(11곳)·`_typedTurn`/`_kAuthorItemPrefix`(9곳) | 시나리오톡에는 0곳. 서클의 캐릭터 기억·입력칸(체험 제작) 기능. `_removeLastExchange`·`_handleConversationCancelCommand`·`_onStreamingTranscriptCompleted`·`_processStreamingFinalTranscript`의 차이 대부분이 이것 |
| `_trialAuthoring`·`studyTrialRoomFields`·`_authorInput` | 서클에만 있는 체험 대화 제작. `_ensureHistoryRef`·`dispose`·`_buildControlArea`의 차이 |
| `_stopEverything`의 투기 번역·prefetch·첫 발화 판정·`_openerDone` 되돌리기 | 서클에만 있는 기능(투기 번역 등). 시나리오는 `_ttsQueueManager` 정리. `_openerDone` 되돌림은 시나리오에 변수가 없다 |
| `_performSessionRollover` | 서클은 `_recentHistory`·`_applyRolloverContext`, 시나리오는 `_currentRoomStartIndex`·`_lastExchangeMsgIds`·`_rolloverSummary`. 모드별 상태 차이 |
| `dispose`(`_costTracker`·`_forceSaveToFirestore`) | 서클은 비용 추적, 시나리오는 종료 시 저장. 구조 차이 |
| `_buildControlArea`·`_buildChatList`·`_buildTextBlock` 등 화면 | 색(보라/초록), 제목, 입력칸, 오프너 중 표시 등 화면 차이 |
| `_closeContinuationWindow`·`_openContinuationWindow`·`_isStreamingTurnOwner`·`_stopStreamingCaptureInner` | 서클은 마이크 소유자(`_micOwner`) 모델, 시나리오는 `_streamingCaptureOpen`. 구조 차이(묶음 D) |

### 10-3. 이름·로그·상수만 다름 — 정리 후보(동작 변화 없음)
`_snapshotTurnPcm`(변수명), `_appendTurnPcm`(상수 이름 `kFreeTalkTurnPcmBufferMaxBytes` 대 `_turnPcmBufferMaxBytes`, **값은 같다** 60초), `_estimatedTokens`, `_onStreamingSpeechStopped`(성능 계측), `_armContinuationTranscriptTimeout`(로그 문구), `_armStreamingTranscriptTimeout`(상수 이름, **값 8000ms로 같다**; 서클만 `_isPipelineRunning` 추가 확인), `_scrollToCurrentTop`(로그), `_initPermissions`(서클만 권한 결과로 자유 대화 시작), `_startAssistantTurn`/`_invalidateAssistantTurn`(`_processCircleTalkTurn`↔`_processScenarioTalkTurn`, `_activeUtterance` 하나↔여럿).

### 10-4. 확인 못 한 것
- `_startConfiguredListening`: 서클은 AI 오프너가 재생되는 동안 청취를 건너뛰고(`_isAiOpenerPlaying`) 시나리오는 건너뛰지 않는다. 시나리오가 오프너 중 마이크를 여는지는 `_buildControlArea`의 오프너 표시(스피너)로 막는 것으로 보이나 **확인하지 않았다**.
- `_onForegroundChanged`의 시나리오 쪽 "끊긴 매니저 정리"가 서클에도 필요한지(서클은 마이크 소유자 모델이라 다르게 처리하는 것으로 보임)는 판단 보류.
- 여기까지는 코드를 읽은 판정이며 **실기기 재현은 하지 않았다**.

### 10-5. 결과로 바뀌는 단계 순서
- R1·R2·R3은 "클래스를 한 벌로" 하면 같이 해결된다(1단계 E). 서클이 최신이라 서클 사본을 기준으로 삼되, **R3는 시나리오 사본이 최신**이라 둘을 합친 한 벌이 필요하다(양쪽의 최신 부분을 모은다).
- R4는 서클의 한 군데를 고치는 작은 변경.
- R5는 재현이 먼저.

## 11. 4단계 진행 기록 (2026-12-03, 작업 브랜치 `refactor/circle-scenario-dedup`)
- **R4 수정·커밋(`1466bc92`)**: 서클 `_ensureHistoryRef`를 성공 뒤 대입으로 바꾸고, 같은 순간의 두 저장이 방 문서를 둘 만들지 않게 진행 중 생성을 함께 기다리게 했다. 시나리오톡에는 이 동시 생성 보호가 없다(같은 위험, 미수정).
- **R3 정정**: 두 `TtsCache`는 같은 폴더(`tts_cache`)를 쓰고, 로비의 `cleanupOnce()`가 그 폴더를 청소하므로 서클 캐시에 `.part`가 쌓이는 문제는 없다(서클 사본의 `cleanup()`은 호출처가 없다). 다만 **캐시 키 규칙이 서로 다르다**(서클: 공급자 태그·속도·언어, 시나리오: 텍스트|음성). 한 벌로 합치면 시나리오톡·공부방·목록의 캐시 키가 바뀌어 한 번 다시 받는다 → 키 규칙 결정 전까지 통합 보류.
- **R1·R2 재판단**: `DeepgramV2VoiceManager` 두 사본은 옛/새가 아니라 서로 다른 구현(서클: 비용 추적·예열·재전사·준비 캡처 인자, 시나리오: 단순 + `isConnected`). 한 벌 통합은 위험. 필요하면 시나리오 사본에 연결 유지·마이크 감시만 이식(대체 경로 시험 필요).
- **통합 완료(미커밋)**: `ConversationHistory`(변수 이름만 다른 복사본)와 `_LangIconPainter`(주석·변수 이름만 다른 복사본, 공용 이름 `LangIconPainter`)를 `services/conversation_history.dart`·`services/lang_icon_painter.dart` 한 벌로 합치고 두 방 파일에서 사본을 삭제했다. `UnifiedBrain`은 357줄 대 79줄로 크게 달라 합치지 않는다. `chat_history_master.dart`의 `_LangIconPainter`는 `mode`를 받는 별개 그림이라 손대지 않았다.
