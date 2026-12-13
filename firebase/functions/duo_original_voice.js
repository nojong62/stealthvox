const admin = require("firebase-admin");
const functions = require("firebase-functions/v1");

const collection = "duo_original_voice";
const retentionMs = 30 * 24 * 60 * 60 * 1000;
const noticeVersion = "local-language-practice-v2";
const localRetentionMonths = 6;
const maxSpeakerBytes = 64 * 1024 * 1024;
const maxSpeakerClips = 800;
const docId = /^[A-Za-z0-9_-]{1,128}$/;
const db = () => admin.firestore();
const bucket = () => admin.storage().bucket(
  process.env.DUO_ORIGINAL_VOICE_BUCKET ||
  `${process.env.GCLOUD_PROJECT}.firebasestorage.app`,
);

function history(uid, id) {
  return db().doc(`users/${uid}/chat_history/${id}`);
}

function localVoiceDeadline(now) {
  const until = new Date(now);
  const day = until.getUTCDate();
  until.setUTCDate(1);
  until.setUTCMonth(until.getUTCMonth() + localRetentionMonths);
  const lastDay = new Date(Date.UTC(until.getUTCFullYear(), until.getUTCMonth() + 1, 0));
  until.setUTCDate(Math.min(day, lastDay.getUTCDate()));
  return admin.firestore.Timestamp.fromDate(until);
}

function canEnroll(room, uid) {
  return room.get("isPartnerJoined") === true &&
    room.get("resolvedMode") === "interpreter" &&
    room.get("hostIsMember") === true && room.get("partnerIsMember") === true &&
    room.get("hostUid") !== room.get("partnerUid") &&
    [room.get("hostUid"), room.get("partnerUid")].includes(uid);
}

exports.allowDuoOriginalVoice = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  if (!uid || context.auth.token.firebase?.sign_in_provider === "anonymous") {
    throw new functions.https.HttpsError("permission-denied", "Members only.");
  }
  const { roomId, historyId, acceptedNoticeVersion, noticeLocale } = data || {};
  if (!validId(roomId) || !validId(historyId) ||
      acceptedNoticeVersion !== noticeVersion || !["ko", "en"].includes(noticeLocale)) {
    throw new functions.https.HttpsError("invalid-argument", "Current voice consent is required.");
  }
  const ref = db().collection(collection).doc(roomId);
  await db().runTransaction(async (tx) => {
    const room = await tx.get(db().collection("duo_sessions").doc(roomId));
    const study = await tx.get(history(uid, historyId));
    const grant = await tx.get(ref);
    const hostUid = room.get("hostUid");
    const partnerUid = room.get("partnerUid");
    const hostReport = await tx.get(db().doc(`duo_reports/${roomId}__${hostUid}`));
    const partnerReport = await tx.get(db().doc(`duo_reports/${roomId}__${partnerUid}`));
    if (!canEnroll(room, uid) || study.get("duo_room_id") !== roomId ||
        hostReport.exists || partnerReport.exists) {
      throw new functions.https.HttpsError("failed-precondition", "Voice sharing unavailable.");
    }
    const side = uid === hostUid ? "host" : "partner";
    const field = `${side}HistoryId`;
    const consentField = `${side}Consent`;
    const consent = {
      noticeVersion,
      noticeLocale,
      acceptedAt: admin.firestore.FieldValue.serverTimestamp(),
      purpose: "personal_language_practice",
      localRetentionMonths,
      noExternalSharing: true,
    };
    if (grant.exists) {
      const serverAudioExpiresAt = grant.get("serverAudioExpiresAt") || grant.get("expiresAt");
      if (grant.get("hostUid") !== hostUid || grant.get("partnerUid") !== partnerUid ||
          grant.get("revokedAt") || grant.get(`${side}HistoryDeletedAt`) ||
          !serverAudioExpiresAt ||
          !(grant.get("uploadUntil")?.toMillis() > Date.now()) ||
          (grant.get(field) && grant.get(field) !== historyId)) {
        throw new functions.https.HttpsError("failed-precondition", "Voice sharing unavailable.");
      }
      // Retries preserve the first acceptance and the locale of the notice.
      if (grant.get(consentField)?.noticeVersion !== noticeVersion) {
        tx.update(ref, {
          [field]: historyId,
          [consentField]: consent,
          serverAudioExpiresAt,
          localPlaybackUntil: grant.get("localPlaybackUntil") ||
            localVoiceDeadline(serverAudioExpiresAt.toMillis() - retentionMs),
        });
      }
    } else {
      const now = Date.now();
      const expiresAt = admin.firestore.Timestamp.fromMillis(now + retentionMs);
      tx.create(ref, {
        hostUid,
        partnerUid,
        hostHistoryId: "",
        partnerHistoryId: "",
        [field]: historyId,
        [consentField]: consent,
        uploadUntil: admin.firestore.Timestamp.fromMillis(now + 2 * 60 * 60 * 1000),
        expiresAt,
        serverAudioExpiresAt: expiresAt,
        localPlaybackUntil: localVoiceDeadline(now),
      });
    }
  });
  return { allowed: true };
});

function validId(value) {
  return typeof value === "string" && docId.test(value);
}

// Store through GCS without Firebase bearer download tokens.
exports.uploadDuoOriginalVoice = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  if (!uid || context.auth.token.firebase?.sign_in_provider === "anonymous") {
    throw new functions.https.HttpsError("permission-denied", "Members only.");
  }
  const { roomId, clipId, audio } = data || {};
  if (!validId(roomId) || !validId(clipId) || typeof audio !== "string" ||
      audio.length === 0 || audio.length > 2800000) {
    throw new functions.https.HttpsError("invalid-argument", "Invalid clip.");
  }
  const bytes = Buffer.from(audio, "base64");
  if (bytes.length < 20 || bytes.length >= 2097152 || bytes[0] !== 31 || bytes[1] !== 139) {
    throw new functions.https.HttpsError("invalid-argument", "Invalid audio.");
  }
  const ref = db().collection(collection).doc(roomId);
  const { speaker, receiverHistory } = await db().runTransaction(async (tx) => {
    const grant = await tx.get(ref);
    const side = uid === grant.get("hostUid") ? "host" :
      uid === grant.get("partnerUid") ? "partner" : "";
    if (!side || grant.get("revokedAt") || !grant.get("hostHistoryId") ||
        !grant.get("partnerHistoryId") ||
        grant.get("hostConsent")?.noticeVersion !== noticeVersion ||
        grant.get("partnerConsent")?.noticeVersion !== noticeVersion ||
        !(grant.get("localPlaybackUntil")?.toMillis() > Date.now()) ||
        !(grant.get("expiresAt")?.toMillis() > Date.now()) ||
        !(grant.get("uploadUntil")?.toMillis() > Date.now())) {
      throw new functions.https.HttpsError("permission-denied", "Voice sharing unavailable.");
    }
    const receiver = side === "host" ? "partner" : "host";
    const study = history(grant.get(`${receiver}Uid`), grant.get(`${receiver}HistoryId`));
    if (grant.get(`${receiver}HistoryDeletedAt`) || !(await tx.get(study)).exists) {
      throw new functions.https.HttpsError("permission-denied", "Study room unavailable.");
    }
    const byteField = `${side}Bytes`;
    const countField = `${side}Clips`;
    const byteTotal = (grant.get(byteField) || 0) + bytes.length;
    const clipTotal = (grant.get(countField) || 0) + 1;
    if (byteTotal > maxSpeakerBytes || clipTotal > maxSpeakerClips) {
      throw new functions.https.HttpsError("resource-exhausted", "Voice storage limit reached.");
    }
    tx.update(ref, { [byteField]: byteTotal, [countField]: clipTotal });
    return { speaker: side, receiverHistory: study };
  });
  const file = bucket().file(`duo_original_voice/${roomId}/${speaker}/${clipId}.pcm.gz`);
  try {
    await file.save(bytes, {
      resumable: false,
      preconditionOpts: { ifGenerationMatch: 0 },
      metadata: { contentType: "application/gzip", cacheControl: "private, no-store" },
    });
  } catch (error) {
    if (Number(error.code) !== 412) throw error;
  }
  // Deletion/report can race an upload that was already authorized.
  const receiver = speaker === "host" ? "partner" : "host";
  const latest = await ref.get();
  if (!latest.exists || latest.get("revokedAt") ||
      !(latest.get("expiresAt")?.toMillis() > Date.now()) ||
      !(latest.get("localPlaybackUntil")?.toMillis() > Date.now()) ||
      latest.get(`${receiver}HistoryDeletedAt`) ||
      !(await receiverHistory.get()).exists) {
    await file.delete({ ignoreNotFound: true });
  }
  return { uploaded: true };
});

exports.deleteDuoOriginalVoiceForHistory = functions.runWith({ failurePolicy: true }).firestore
  .document("users/{uid}/chat_history/{historyId}").onDelete(async (snap, context) => {
    const roomId = snap.get("duo_room_id");
    if (typeof roomId !== "string" || !docId.test(roomId)) return;
    const ref = db().collection(collection).doc(roomId);
    const { uid, historyId } = context.params;
    const speaker = await db().runTransaction(async (tx) => {
      const grant = await tx.get(ref);
      if (grant.get("hostUid") === uid && grant.get("hostHistoryId") === historyId) {
        tx.update(ref, { hostHistoryDeletedAt: admin.firestore.FieldValue.serverTimestamp() });
        return "partner";
      }
      if (grant.get("partnerUid") === uid && grant.get("partnerHistoryId") === historyId) {
        tx.update(ref, { partnerHistoryDeletedAt: admin.firestore.FieldValue.serverTimestamp() });
        return "host";
      }
      return null;
    });
    if (speaker) await bucket().deleteFiles({ prefix: `duo_original_voice/${roomId}/${speaker}/` });
  });

exports.expireDuoOriginalVoice = functions.pubsub.schedule("every 60 minutes")
  .onRun(async () => {
    const expired = await db().collection(collection)
      .where("expiresAt", "<=", admin.firestore.Timestamp.now()).limit(200).get();
    for (const doc of expired.docs) {
      await bucket().deleteFiles({ prefix: `duo_original_voice/${doc.id}/` });
      if (doc.get("hostConsent") && doc.get("partnerConsent")) {
        await doc.ref.update({
          expiresAt: admin.firestore.FieldValue.delete(),
          audioPurgedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else {
        await doc.ref.delete();
      }
    }
  });

exports.revokeDuoOriginalVoiceForAccount = async (uid) => {
  const grants = db().collection(collection);
  const related = await Promise.all([
    grants.where("hostUid", "==", uid).get(),
    grants.where("partnerUid", "==", uid).get(),
  ]);
  const writer = db().bulkWriter();
  const revoked = { revokedAt: admin.firestore.Timestamp.now() };
  await Promise.all([
    ...related.flatMap((snap) => snap.docs).map((doc) => writer.update(doc.ref, {
      ...revoked,
      expiresAt: revoked.revokedAt,
    })),
    writer.close(),
  ]);
};
