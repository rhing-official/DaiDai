import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

import {
  buildPublicPlazaSummary,
  decideRemoveMember,
  decideSetPublic,
  isPublicPlazaLanguage,
  summaryChanged,
  type PublicPlazaSummary,
} from "./publicPlaza";

/**
 * 公開の広場のFirebase側（2026-12-02）。純粋なロジックは`publicPlaza.ts`。
 *
 * - `setGroupPublic`: 長が、広場を公開・内広場へ切り替える。`groups.isPublic`は
 *   クライアントから書けず（firestore.rules）、ここだけが書く。
 * - `syncPublicPlaza`: 公開の広場の要約`publicPlazas/{groupId}`を、広場の変更に
 *   追従させる。広場の削除・内広場への変更で消す。
 * - `removeGroupMember`・`unbanGroupMember`: 長によるキック・BAN（`groups/{id}/bans/{uid}`、
 *   Admin SDKのみが書く）。
 * - `adminUnpublishPlaza`: 運営が、公開の広場を内広場へ戻す。
 */

const REGION = "asia-northeast1";
const db = () => getFirestore();

function requireUid(request: { auth?: { uid?: string } }): string {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "ログインが必要です");
  return uid;
}

function requireGroupId(data: unknown): string {
  const groupId = (data as { groupId?: unknown } | undefined)?.groupId;
  if (typeof groupId !== "string" || groupId.length === 0) {
    throw new HttpsError("invalid-argument", "groupIdが必要です");
  }
  return groupId;
}

export const setGroupPublic = onCall({ region: REGION }, async (request) => {
  const uid = requireUid(request);
  const groupId = requireGroupId(request.data);
  const makePublic = request.data?.isPublic === true;
  const language = request.data?.language;

  const groupRef = db().doc(`groups/${groupId}`);
  const doc = await groupRef.get();
  if (!doc.exists) throw new HttpsError("not-found", "広場が見つかりません");
  const decision = decideSetPublic({
    group: doc.data()!,
    uid,
    makePublic,
    language,
  });
  if (decision === "not-owner") {
    throw new HttpsError("permission-denied", "広場の長だけが変更できます");
  }
  if (decision === "blocked") {
    throw new HttpsError(
      "permission-denied",
      "運営の判断で、この広場は公開できません",
    );
  }
  if (decision === "bad-language") {
    throw new HttpsError("invalid-argument", "言語を選んでください");
  }
  if (decision === "no-description") {
    throw new HttpsError(
      "failed-precondition",
      "公開するには、広場のカードに説明文が必要です",
    );
  }
  if (makePublic) {
    await groupRef.update({ isPublic: true, publicLanguage: language });
  } else {
    await groupRef.update({
      isPublic: false,
      publicLanguage: FieldValue.delete(),
    });
  }
  // 要約は`syncPublicPlaza`が追従する。
  return { ok: true };
});

export const syncPublicPlaza = onDocumentWritten(
  { document: "groups/{groupId}", region: REGION },
  async (event) => {
    const groupId = event.params.groupId;
    const plazaRef = db().doc(`publicPlazas/${groupId}`);
    const after = event.data?.after?.data();
    if (
      !after ||
      after.isPublic !== true ||
      !isPublicPlazaLanguage(after.publicLanguage)
    ) {
      // 削除・内広場への変更。無ければ何もしない。
      const existing = await plazaRef.get();
      if (existing.exists) await plazaRef.delete();
      return;
    }
    const summary = buildPublicPlazaSummary(after, after.publicLanguage);
    const existing = await plazaRef.get();
    const before = existing.exists
      ? (existing.data() as PublicPlazaSummary)
      : null;
    if (before && !summaryChanged(pickSummary(before), summary)) return;
    await plazaRef.set(
      {
        ...summary,
        ...(existing.exists ? {} : { publishedAt: FieldValue.serverTimestamp() }),
      },
      { merge: true },
    );
  },
);

/** 保存済みの文書から、要約の項目だけを取り出す（日時などを比較から外す）。 */
function pickSummary(data: PublicPlazaSummary): PublicPlazaSummary {
  return {
    name: data.name,
    description: data.description,
    iconUrl: data.iconUrl ?? null,
    backgroundImageUrl: data.backgroundImageUrl ?? null,
    iconFocal: data.iconFocal ?? null,
    backgroundFocal: data.backgroundFocal ?? null,
    memberCount: data.memberCount,
    requiresApproval: data.requiresApproval,
    language: data.language,
  };
}

/** メンバー1人を広場から外す（`leaveGroup`と同じ後始末）。 */
async function removeMemberFromGroup(groupId: string, userId: string) {
  const groupRef = db().doc(`groups/${groupId}`);
  const [rooms, boards, notices, requestDoc] = await Promise.all([
    groupRef.collection("rooms").where("memberIds", "array-contains", userId).get(),
    groupRef.collection("boards").where("memberIds", "array-contains", userId).get(),
    groupRef.collection("notices").where("memberIds", "array-contains", userId).get(),
    groupRef.collection("joinRequests").doc(userId).get(),
  ]);
  const batch = db().batch();
  batch.update(groupRef, {
    memberIds: FieldValue.arrayRemove(userId),
    [`memberRoles.${userId}`]: FieldValue.delete(),
    [`roleAssignments.${userId}`]: FieldValue.delete(),
    [`memberPermissions.${userId}`]: FieldValue.delete(),
    [`memberJoinedAt.${userId}`]: FieldValue.delete(),
  });
  for (const snapshot of [...rooms.docs, ...boards.docs, ...notices.docs]) {
    batch.update(snapshot.ref, { memberIds: FieldValue.arrayRemove(userId) });
  }
  if (requestDoc.exists) batch.delete(requestDoc.ref);
  await batch.commit();
}

export const removeGroupMember = onCall({ region: REGION }, async (request) => {
  const uid = requireUid(request);
  const groupId = requireGroupId(request.data);
  const targetUid = request.data?.userId;
  const ban = request.data?.ban === true;
  if (typeof targetUid !== "string" || targetUid.length === 0) {
    throw new HttpsError("invalid-argument", "userIdが必要です");
  }
  const groupRef = db().doc(`groups/${groupId}`);
  const doc = await groupRef.get();
  if (!doc.exists) throw new HttpsError("not-found", "広場が見つかりません");
  const decision = decideRemoveMember({
    group: doc.data()!,
    actorUid: uid,
    targetUid,
  });
  if (decision === "not-owner") {
    throw new HttpsError("permission-denied", "広場の長だけが外せます");
  }
  if (decision !== "ok") {
    throw new HttpsError("failed-precondition", "この住人は外せません");
  }
  if (ban) {
    await groupRef.collection("bans").doc(targetUid).set({
      bannedBy: uid,
      bannedAt: FieldValue.serverTimestamp(),
    });
  }
  await removeMemberFromGroup(groupId, targetUid);
  return { ok: true };
});

export const unbanGroupMember = onCall({ region: REGION }, async (request) => {
  const uid = requireUid(request);
  const groupId = requireGroupId(request.data);
  const targetUid = request.data?.userId;
  if (typeof targetUid !== "string" || targetUid.length === 0) {
    throw new HttpsError("invalid-argument", "userIdが必要です");
  }
  const groupRef = db().doc(`groups/${groupId}`);
  const doc = await groupRef.get();
  if (!doc.exists) throw new HttpsError("not-found", "広場が見つかりません");
  if (doc.data()!.ownerId !== uid) {
    throw new HttpsError("permission-denied", "広場の長だけが解除できます");
  }
  await groupRef.collection("bans").doc(targetUid).delete();
  return { ok: true };
});

export const adminUnpublishPlaza = onCall({ region: REGION }, async (request) => {
  const uid = requireUid(request);
  if (request.auth?.token.admin !== true) {
    throw new HttpsError("permission-denied", "管理者のみ実行できます");
  }
  const groupId = requireGroupId(request.data);
  const note =
    typeof request.data?.note === "string" ? request.data.note.slice(0, 500) : "";
  const groupRef = db().doc(`groups/${groupId}`);
  const doc = await groupRef.get();
  if (!doc.exists) throw new HttpsError("not-found", "広場が見つかりません");
  await groupRef.update({
    isPublic: false,
    publicLanguage: FieldValue.delete(),
    publicBlockedByAdmin: true,
  });
  await db().collection("adminAuditLogs").add({
    adminUid: uid,
    action: "unpublishPlaza",
    targetUserIds: [],
    groupId,
    note,
    createdAt: FieldValue.serverTimestamp(),
  });
  return { ok: true };
});
