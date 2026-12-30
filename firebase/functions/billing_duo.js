"use strict";

// Duo 통화의 부담 주체·배율 판정 (docs/billing_duo_migration_design.md §3).
//
// 규칙은 앱의 duo_billing_policy.dart(2026-11-10 결정)를 그대로 옮긴 것이다.
// 다른 점: 앱은 방 문서의 앱이 쓴 값(hostIsMember 등)을 믿었지만, 서버는
//   · 호출자의 회원 여부는 **로그인 토큰**으로,
//   · 상대의 회원 여부는 **real_members 장부**(서버만 씀)로,
//   · 대신 내기는 **서버 함수가 쓴 hostCoversPartnerServer**로,
// 판정한다. 그래서 상대 회원 여부를 모르는 경우(null)는 없다.

const { hasTasteMarker } = require("./taste_trial");

const SHARE = Object.freeze({ none: "none", own: "own", both: "both" });

/** 직접 통화인가: 서버가 잠근 resolvedMode가 우선, 없으면 방의 mode. */
function isDirectRoom(room) {
  const resolved = String(room.resolvedMode || "");
  if (resolved) return resolved === "direct";
  return String(room.mode || "") === "direct";
}

/**
 * 순수 판정. facts는 모두 서버가 확인한 값이다.
 * { callerIsHost, callerIsMember, hostIsMember, partnerIsMember,
 *   hostCoversPartner }
 * 돌려주는 값: { share, reason }
 */
function duoShareFor(f) {
  if (!f.callerIsMember) return { share: SHARE.none, reason: "non_member" };
  const otherIsMember = f.callerIsHost ? f.partnerIsMember : f.hostIsMember;
  if (!otherIsMember) return { share: SHARE.both, reason: "other_non_member" };
  if (f.hostCoversPartner) {
    return f.callerIsHost
      ? { share: SHARE.both, reason: "covering_partner" }
      : { share: SHARE.none, reason: "covered" };
  }
  return { share: SHARE.own, reason: "member_pair" };
}

/**
 * 음성 등급: 비회원이 낀 방은 기본 음성으로 고정(회원이 양쪽을 내도 기본 음성).
 * 나머지는 요청한 등급을 따른다(등급 서버 검증은 별도 후속 작업).
 */
function effectiveTier(f, requestedTier) {
  if (!f.hostIsMember || !f.partnerIsMember) return "basic";
  return requestedTier === "basic" ? "basic" : "premium";
}

/** 프리미엄 초 단위 배율. none이면 null. (앱 duoBillingRateFor와 같은 표) */
function duoRateFor(share, { direct, tier }) {
  const basic = tier === "basic";
  switch (share) {
    case SHARE.own: return direct ? 0.5 : (basic ? 0.5 : 1);
    case SHARE.both: return direct ? 1 : (basic ? 1 : 2);
    default: return null;
  }
}

const isMemberDoc = snap => Boolean(snap && snap.exists && snap.data().isRealMember === true);

// 맛보기 체험자(taste_trial.js)는 Duo에서 회원처럼 자기 몫을 자기 시간에서 낸다
// (2026-12-10 실장님). 장부의 회원이거나 맛보기 표시가 있으면 "내는 사람"이다.
async function paysAsMember(tx, db, uid) {
  if (isMemberDoc(await tx.get(db.doc(`real_members/${uid}`)))) return true;
  return hasTasteMarker(tx, db, uid);
}

// Old rooms lack a reservation nonce. For negotiated seats the guest
// acknowledges transport readiness separately from the admission write.
function connectedRoom(room) {
  if (room.isPartnerJoined !== true || !room.partnerUid || room.privateInviteWaiting === true ||
      room.isDuoEnabled === false || room.ended_at) return false;
  if (!room.privateHostOwner) return true;
  if (!room.privateHostReadyAt || room.privatePendingGuestUid !== room.partnerUid) return false;
  if (!room.privateReservationId) return !room.privateAdmissionId; // pre-upgrade guest
  const id = room.privateReservationId;
  return room.privatePendingGuestUid === room.partnerUid && room.privateAdmissionId === id &&
    room.privateConfirmed === id && room.privateConnected === id;
}

/**
 * 방 문서와 장부를 읽어 판정한다. 트랜잭션 안에서 부르면 읽기가 쓰기보다
 * 앞서야 한다(Firestore 규칙) — 호출 위치를 맨 앞에 둘 것.
 * 반환: { ok:false, reason } 또는 { ok:true, share, rate, tier, reason, direct }
 */
async function resolveDuo({ tx, db, uid, roomId, callerIsMember, requestedTier }) {
  if (!roomId) return { ok: false, reason: "room_required" };
  const roomSnap = await tx.get(db.doc(`duo_sessions/${roomId}`));
  if (!roomSnap.exists) return { ok: false, reason: "room_not_found" };
  const room = roomSnap.data() || {};
  const hostUid = String(room.hostUid || "");
  const partnerUid = String(room.partnerUid || "");
  const callerIsHost = hostUid === uid;
  if (!callerIsHost && partnerUid !== uid) return { ok: false, reason: "not_participant" };
  if (!connectedRoom(room)) return { ok: false, reason: "not_joined" };

  // 상대 쪽 회원 여부만 장부에서 읽는다(내 쪽은 토큰으로 안다).
  const otherUid = callerIsHost ? partnerUid : hostUid;
  const otherIsMember = await paysAsMember(tx, db, otherUid);
  const facts = {
    callerIsHost,
    callerIsMember: Boolean(callerIsMember),
    hostIsMember: callerIsHost ? Boolean(callerIsMember) : otherIsMember,
    partnerIsMember: callerIsHost ? otherIsMember : Boolean(callerIsMember),
    hostCoversPartner: room.hostCoversPartnerServer === true,
  };
  const { share, reason } = duoShareFor(facts);
  const direct = isDirectRoom(room);
  const tier = effectiveTier(facts, requestedTier);
  return { ok: true, share, reason, direct, tier, rate: duoRateFor(share, { direct, tier }) };
}

/**
 * 호스트가 게스트(잔액 소진) 몫까지 대신 내기로 승인한다. 방에는 서버 전용
 * 칸(hostCoversPartnerServer)만 쓴다 — 앱이 쓰는 hostCoversPartner는 판정에 안 쓴다.
 * 조건: 호출자가 호스트·회원, 게스트가 입장한 회원이고 잔액이 소진돼 있을 것.
 */
async function approveCover({ db, uid, roomId, callerIsMember, nowMs }) {
  if (!roomId) return { ok: false, reason: "room_required" };
  return db.runTransaction(async tx => {
    const roomRef = db.doc(`duo_sessions/${roomId}`);
    const roomSnap = await tx.get(roomRef);
    if (!roomSnap.exists) return { ok: false, reason: "room_not_found" };
    const room = roomSnap.data() || {};
    if (String(room.hostUid || "") !== uid) return { ok: false, reason: "not_host" };
    if (!callerIsMember) return { ok: false, reason: "host_not_member" };
    const partnerUid = String(room.partnerUid || "");
    if (!connectedRoom(room)) return { ok: false, reason: "not_joined" };
    if (room.hostCoversPartnerServer === true) return { ok: true, already: true };
    if (!await paysAsMember(tx, db, partnerUid)) return { ok: false, reason: "partner_not_member" };
    const userSnap = await tx.get(db.doc(`users/${partnerUid}`));
    const user = userSnap.exists ? userSnap.data() : {};
    const balance = Number(user.remainingTime) || 0;
    // 게스트 세션이 예약을 쥐고 있으면 잔액이 0으로 보인다: 예약이 남아 있으면 소진이 아니다.
    let reserved = 0;
    const sid = typeof user.activeBillingSessionId === "string" ? user.activeBillingSessionId : "";
    if (sid) {
      const sSnap = await tx.get(db.doc(`billing_sessions/${sid}`));
      if (sSnap.exists && sSnap.data().uid === partnerUid &&
          (sSnap.data().status === "active" || sSnap.data().status === "paused")) {
        const sd = sSnap.data();
        // 임대(lease)가 이미 끝났으면(= 유예 중) 예약은 다 쓴 것이다. 예약 칸(reservedPremium)은
        // 다음 정산 때까지 옛 값이 남으므로, 그 값만 보면 소진된 게스트를 잔액 있음으로 오판한다.
        const leaseOver = Number(sd.leaseUntilMs) > 0 && Number(sd.leaseUntilMs) <= nowMs;
        reserved = leaseOver ? 0 : (Number(sd.reservedPremium) || 0);
      }
    }
    if (balance >= 1 || reserved > 0) return { ok: false, reason: "partner_has_balance" };
    tx.update(roomRef, {
      hostCoversPartnerServer: true, hostCoversPartnerAtMs: nowMs,
    });
    return { ok: true };
  });
}

module.exports = { approveCover, SHARE, duoShareFor, duoRateFor, effectiveTier, isDirectRoom, resolveDuo };
