// 住人1人を広場から外す時の後始末。退会させる・BAN・アカウント削除で共通に使う
// （2026-12-07）。アカウント削除は、一番古い寄合からしか除いておらず、他の寄合に残っていた。

/** 広場の文書で、住人のidを鍵にしている対応表。 */
export const MEMBER_MAP_FIELDS = [
  "memberRoles",
  "roleAssignments",
  "memberPermissions",
  "memberJoinedAt",
] as const;

/** 住人のidを`memberIds`に持つ、広場の中のコレクション。 */
export const MEMBER_SCOPED_COLLECTIONS = ["rooms", "boards", "notices"] as const;

/** 広場の文書の更新内容。[remove]は配列からの削除、[erase]は項目の削除の指定を作る。 */
export function groupDetachUpdate<T>(
  userId: string,
  remove: (id: string) => T,
  erase: () => T,
): Record<string, T> {
  const update: Record<string, T> = { memberIds: remove(userId) };
  for (const field of MEMBER_MAP_FIELDS) update[`${field}.${userId}`] = erase();
  return update;
}
