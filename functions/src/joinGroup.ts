/** 承認不要の広場への参加判定（2026-10-11追加）。Firestore非依存の純関数。 */

export type JoinDecision = "denied" | "banned" | "already-member" | "join";

export interface JoinGroupData {
  memberIds?: string[];
  /** falseの時だけ承認不要。欠落・その他は承認必須（既存データの互換）。 */
  requiresApproval?: boolean;
}

/** 承認必須なら拒否、既にメンバーなら何もしない、それ以外は参加させる。 */
export function decideJoin(
  group: JoinGroupData,
  uid: string,
  banned = false,
): JoinDecision {
  if (banned) return "banned";
  if (group.requiresApproval !== false) return "denied";
  if ((group.memberIds ?? []).includes(uid)) return "already-member";
  return "join";
}

export interface RoleData {
  isEveryone?: boolean;
  permissions?: string[];
}

export interface RoleWithId extends RoleData {
  id: string;
}

/**
 * 参加時に付けるロール（`Group.joinRoleId`、2026-12-22）。指定が無い、ロールが消えている、
 * 基準ロールを指している時は、付けない。
 */
export function pickJoinRole(
  joinRoleId: unknown,
  roles: RoleWithId[],
): RoleWithId | null {
  if (typeof joinRoleId !== "string" || joinRoleId === "") return null;
  const role = roles.find((r) => r.id === joinRoleId);
  if (!role || role.isEveryone === true) return null;
  return role;
}

/**
 * 新規メンバーの実効権限。全員に適用される基準ロールの権限に、参加時に付けるロールの権限を
 * 足す。重複は除く。
 */
export function newMemberPermissions(
  roles: RoleData[],
  joinRole: RoleData | null = null,
): string[] {
  const everyone = roles.find((r) => r.isEveryone === true);
  const base = Array.isArray(everyone?.permissions) ? everyone!.permissions! : [];
  const extra = Array.isArray(joinRole?.permissions) ? joinRole!.permissions! : [];
  return [...new Set([...base, ...extra])];
}
