// ====================================================================
// 🎫 [STUDY-ACCESS] 공부방에서 **무엇을 볼 수 있고 무엇을 쓸 수 있는가**.
// --------------------------------------------------------------------
// 두 가지를 절대 같은 것으로 다루지 않는다.
//
//   보기(read)   — 자기가 실제로 한 말. **누구에게도 막지 않는다.**
//                  익명 게스트도, 잔여 시간이 없는 회원도 자기 대화는 본다.
//   쓰기(paid)   — 서버 비용이 새로 나가는 학습 동작(TTS 생성·GPT 재가공·
//                  녹음 전사·에코잉·쉐도잉). 비용을 **누군가 부담할 때만**
//                  연다.
//   배울글(target) — 그 사이에 하나 더 있다. Duo 직접 대화의 기록은 각자
//                  자기 말이라, 배울 언어 글자가 없으면 읽을 것이 모국어
//                  대화록뿐이다. 통화 값은 호스트가 이미 냈고 줄당 한 번만
//                  만들므로 게스트에게도 연다([StudyAccess.canBuildHistoryTarget]).
//
// `isGuestSession == true`는 "Duo 비용을 호스트가 낸다"는 뜻일 뿐,
// "기록을 못 본다"는 뜻이 아니다. 그 둘을 한 조건으로 묶었다가 게스트가
// 방금 자기가 한 말조차 못 보는 화면이 나온 적이 있다.
//
// ⚠️ **버튼과 과금은 반드시 같은 식을 본다.** 버튼만 열리고 차감이 막히면
// 그 구간이 통째로 무료 API 호출이 된다. 그래서 과금 티커의 게스트·체험
// 판정도 이 파일의 [isDuoBillingSuppressed]를 쓴다 — 조건이 두 벌이면
// 한쪽만 고쳐진다. 불변식은 `test/study_access_test.dart`가 지킨다.
// ====================================================================

import 'package:firebase_auth/firebase_auth.dart';

import '/flutter_flow/flutter_flow_util.dart';
import 'taste_trial.dart';

/// 초대 링크로 들어온 익명 비회원에게 허용하는 공부방 열람 시간.
const int kDuoAnonymousGuestStudySeconds = 5 * 60;

/// 회원 게스트는 자기 History로 계속 이용하고, 익명 초대 게스트만 5분 제한한다.
bool shouldLimitDuoGuestStudy({
  required bool isAnonymous,
  required bool isGuestSession,
}) =>
    isAnonymous && isGuestSession;

/// 비용 드는 학습 기능이 막힌 이유. 화면은 이 값으로 안내 문구를 고른다.
enum StudyBlockReason {
  /// 막히지 않았다.
  none,

  /// 아직 회원이 아니다(익명). 로그인하면 열린다.
  notSignedIn,

  /// 지금은 Duo 게스트다. 이 통화의 비용은 호스트가 낸다 — 게스트 쪽에서
  /// 새 비용을 만들지 않는다. 통화가 끝나고 자기 계정으로 돌아오면 열린다.
  duoGuest,
}

/// 지금 이 사람이 공부방에서 할 수 있는 것.
class StudyAccess {
  const StudyAccess._(this.canUsePaidStudy, this.reason);

  /// 새 비용이 나가는 학습 동작을 쓸 수 있는가.
  final bool canUsePaidStudy;

  /// 못 쓴다면 왜인가.
  final StudyBlockReason reason;

  /// 대화 내용을 볼 수 있는가. **언제나 true다.** 필드로 둔 것은 호출부가
  /// "보기도 막히나?"를 묻지 않고 읽을 수 있게 하기 위해서다.
  bool get canReadConversation => true;

  /// 📝 배울글(타겟 문장)을 만들 수 있는가.
  ///
  /// **보기와 쓰기 사이에 이것 하나가 더 있다.** Duo 직접 대화의 기록은 두
  /// 사람이 각자 자기 말로 한 문장이라, 배울 언어 글자는 공부방이 나중에
  /// 만든다. 그게 없으면 게스트에게 남는 것은 자기 모국어 대화록뿐이고,
  /// 그건 공부방이 아니라 그냥 통화 기록이다.
  ///
  /// 이 통화의 값은 이미 호스트가 냈다. 그 기록을 읽을 수 있는 물건으로
  /// 만드는 마지막 한 걸음까지가 그 값에 든다고 본다(실장님 지시,
  /// 2026-08-31). **줄마다 한 번 만들고 저장된다** — 누를 때마다 새로 나가는
  /// 비용이 아니라서 여는 것이다.
  ///
  /// ⚠️ 여는 것은 **이것 하나뿐이다.** 소리 듣기·튜터링·다른 표현·연습
  /// 녹음·에코잉·My English는 그대로 [canUsePaidStudy]가 쥔다. 그쪽은 누를
  /// 때마다 값이 나가므로 판정을 섞지 않는다.
  ///
  /// 로그인 안 한 **일반** 익명 사용자는 여전히 막힌다 — 그쪽은 이 통화를
  /// 낸 사람이 없다.
  bool get canBuildHistoryTarget =>
      canUsePaidStudy || reason == StudyBlockReason.duoGuest;

  /// 잠긴 버튼에 붙일 짧은 한마디. 눌러도 아무 일이 없는 버튼을 두지 않는다.
  String get gateLabel {
    switch (reason) {
      case StudyBlockReason.none:
        return '';
      case StudyBlockReason.notSignedIn:
        return '로그인하면 연습할 수 있어요';
      case StudyBlockReason.duoGuest:
        // ⚠️ 예전 문구는 '통화가 끝나면 연습할 수 있어요'였다. **거짓말이었다.**
        //   이 문구를 보는 사람은 통화가 이미 끝난 익명 게스트다 — 회원 게스트는
        //   통화를 나가는 순간 딱지가 떨어져(`routine_mode_duo`의 GUEST-EXIT
        //   갈래) 이 상태로 공부방에 오지 않는다. 익명은 그대로 남으므로,
        //   끝난 통화가 끝나기를 기다리라는 말을 읽고 '다시 시도'를 반복해
        //   누르게 된다(2026-08-30 실장님 확인). 실제로 잠금을 푸는 행동은
        //   로그인이다.
        //
        //   ⚠️ 이 문구가 가리키는 것은 이제 **연습뿐이다.** 배울글은
        //   게스트에게도 만들어진다([canBuildHistoryTarget], 2026-08-31).
        //   판정(`canUsePaidStudy`)은 여전히 손대지 않았다 — 게스트 구간의
        //   차감은 안 돌고, 그 정책은 그대로다.
        return '로그인하면 연습할 수 있어요';
    }
  }
}

const StudyAccess _kAllowed = StudyAccess._(true, StudyBlockReason.none);
const StudyAccess _kNotSignedIn =
    StudyAccess._(false, StudyBlockReason.notSignedIn);
const StudyAccess _kDuoGuest = StudyAccess._(false, StudyBlockReason.duoGuest);

/// 지금 차감을 **하지 않기로 되어 있는** 상태인가.
///
/// 과금 티커의 차감 조건과 이 파일의 버튼 조건이 같은 자리를 보게 하려고
/// 따로 뽑았다. 의도된 무료는 둘이다.
///   · Duo 게스트 — 회원이든 아니든 초대한 호스트만 부담한다
///   · 공부방 체험 10분 — 인트로 버튼으로 들어온 체험 화면이 살아 있는 동안
///     ([StudyTrialSession.active]). AI 자격은 서버가 10분으로 묶는다.
bool isDuoBillingSuppressed({
  required bool isDuoGuest,
  bool isStudyTrial = false,
}) =>
    isDuoGuest || isStudyTrial;

/// 🤝 Duo 버디 방에서 회원 게스트가 통화 시간을 내는 중인가. Duo 방만 켜고
/// 끈다. 켜져 있으면 그 게스트는 "무료 Duo 게스트"가 아니다 — 차감도 돌고
/// 공부 기능도 열린다(서버가 방에 billPartner를 박았을 때만).
class DuoPartnerPays {
  DuoPartnerPays._();
  static bool active = false;
}

/// 🎟️ 공부방 체험 화면이 지금 떠 있는가. 체험 화면만 켜고 끈다.
class StudyTrialSession {
  StudyTrialSession._();
  static bool active = false;
}

/// 상태 셋으로 권한을 정한다. **순서가 정책이다.**
///
///   ① 초대 비회원의 5분 공부방 — 호스트가 만든 대화로 한 번 제공하는
///      가입 전 체험이다. 이 화면이 살아 있는 동안만 호출부가 명시적으로 연다.
///   ② Duo 게스트 — 회원이어도 막는다. 이 구간은 차감이 안 되므로, 버튼만
///      열어 두면 무료 API 호출이 된다.
///   ③ 익명 — 잔여 시간도 구매 권한도 없다. 볼 수는 있고, 쓰지는 못한다.
///
/// [isSignedInMember]는 "익명이 아닌 Firebase 사용자"다. 로그인 여부와
/// Duo 게스트 여부는 **다른 축이다** — 넷(A·B·C·D)이 전부 성립한다.
StudyAccess resolveStudyAccess({
  required bool isDuoGuest,
  required bool isSignedInMember,
  bool hasDuoGuestStudyPreview = false,
  bool hasStudyTrial = false,
  bool isTasteTrial = false,
}) {
  // ⓪ 공부방 체험 — 인트로 버튼으로 받은 사본 하나. 그 화면이 넘겨줄 때만.
  if (hasStudyTrial) return _kAllowed;
  // 🍬 맛보기 — 익명이지만 자기 1시간에서 차감되므로 회원처럼 연다.
  //   (Duo 게스트 중이면 아래 ②가 그대로 막는다 — 그 구간은 차감이 없다.)
  if (isTasteTrial && !isDuoGuest) return _kAllowed;
  // 통화 뒤 5분 체험 화면이 넘겨준 미리보기. 초대받은 게스트뿐 아니라 홍보
  // 기간 비회원 초대자(게스트 표시가 없다)도 같은 5분을 쓴다.
  if ((isDuoGuest || !isSignedInMember) && hasDuoGuestStudyPreview) {
    return _kAllowed;
  }
  if (isDuoGuest) return _kDuoGuest;
  if (!isSignedInMember) return _kNotSignedIn;
  return _kAllowed;
}

/// 지금 이 앱의 상태로 판정한다. 화면은 이것만 부른다.
StudyAccess currentStudyAccess({
  bool hasDuoGuestStudyPreview = false,
  bool hasStudyTrial = false,
}) {
  final user = FirebaseAuth.instance.currentUser;
  return resolveStudyAccess(
    isDuoGuest: FFAppState().isGuestSession,
    isSignedInMember: user != null && !user.isAnonymous,
    hasDuoGuestStudyPreview: hasDuoGuestStudyPreview,
    hasStudyTrial: hasStudyTrial,
    isTasteTrial: TasteTrial.active,
  );
}
