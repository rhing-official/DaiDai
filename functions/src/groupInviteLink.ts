/** 広場の招待リンク（2026-12-04追加）。Firestore非依存の純関数。 */

export type InviteLinkStatus =
  | "ok"
  | "not-found"
  | "revoked"
  | "expired"
  | "exhausted";

export interface InviteLinkData {
  groupId?: string;
  createdBy?: string;
  /** 期限のミリ秒。null・欠落は無期限。 */
  expiresAtMs?: number | null;
  /** 使用回数の上限。null・欠落は無制限。 */
  maxUses?: number | null;
  uses?: number;
  revoked?: boolean;
}

/** 許す期限の日数。nullは無期限。 */
export const INVITE_EXPIRY_DAYS = [1, 7, 30] as const;
/** 許す使用回数の上限。nullは無制限。 */
export const INVITE_MAX_USES = [10, 50] as const;

/** リンクが今使えるか。 */
export function evaluateInviteLink(
  link: InviteLinkData | undefined,
  nowMs: number,
): InviteLinkStatus {
  if (!link || typeof link.groupId !== "string") return "not-found";
  if (link.revoked === true) return "revoked";
  if (typeof link.expiresAtMs === "number" && link.expiresAtMs <= nowMs) {
    return "expired";
  }
  if (typeof link.maxUses === "number" && (link.uses ?? 0) >= link.maxUses) {
    return "exhausted";
  }
  return "ok";
}

export interface ParsedInviteOptions {
  expiresAtMs: number | null;
  maxUses: number | null;
}

/** 発行の引数を検査する。不正ならnull。 */
export function parseInviteOptions(
  data: { expiryDays?: unknown; maxUses?: unknown } | undefined,
  nowMs: number,
): ParsedInviteOptions | null {
  const days = data?.expiryDays ?? null;
  const uses = data?.maxUses ?? null;
  if (days !== null && !(INVITE_EXPIRY_DAYS as readonly unknown[]).includes(days)) {
    return null;
  }
  if (uses !== null && !(INVITE_MAX_USES as readonly unknown[]).includes(uses)) {
    return null;
  }
  return {
    expiresAtMs: days === null ? null : nowMs + (days as number) * 86400000,
    maxUses: uses as number | null,
  };
}

export interface InviteGroupData {
  ownerId?: string;
  memberIds?: string[];
  memberPermissions?: Record<string, string[]>;
}

/** 発行できるのは、`createInvite`権限を持つメンバーと長。 */
export function canCreateInviteLink(group: InviteGroupData, uid: string): boolean {
  if (!(group.memberIds ?? []).includes(uid)) return false;
  if (group.ownerId === uid) return true;
  return (group.memberPermissions?.[uid] ?? []).includes("createInvite");
}

/** 無効化できるのは、発行者、長、`manageRoles`を持つメンバー。 */
export function canRevokeInviteLink(
  group: InviteGroupData,
  link: InviteLinkData,
  uid: string,
): boolean {
  if (!(group.memberIds ?? []).includes(uid)) return false;
  if (link.createdBy === uid || group.ownerId === uid) return true;
  return (group.memberPermissions?.[uid] ?? []).includes("manageRoles");
}
