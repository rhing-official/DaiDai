/** 広場のカスタム絵文字（2026-12-01追加）。Firestore非依存の純関数。 */

/** 無料の広場の枠。 */
export const EMOJI_FREE_SLOTS = 20;
/** 広場に極みの人が1人でもいる時の枠。 */
export const EMOJI_KIWAMI_SLOTS = 50;

export const EMOJI_NAME_MIN = 2;
export const EMOJI_NAME_MAX = 32;

/** 枠の数。広場に極みのメンバーが1人でもいれば広がる。 */
export function emojiSlotLimit(anyMemberKiwami: boolean): number {
  return anyMemberKiwami ? EMOJI_KIWAMI_SLOTS : EMOJI_FREE_SLOTS;
}

/** 絵文字の名前（`:名前:`）として使えるか。2〜32文字の文字・数字・`_`（日本語も可、2026-12-01）。 */
export function isValidEmojiName(name: unknown): name is string {
  return (
    typeof name === "string" &&
    name.length >= EMOJI_NAME_MIN &&
    name.length <= EMOJI_NAME_MAX &&
    /^[\p{L}\p{N}\p{M}_]+$/u.test(name)
  );
}

/** 名前の重複判定用（大文字小文字を区別しない）。 */
export function emojiNameKey(name: string): string {
  return name.toLowerCase();
}

export interface EmojiGroupData {
  ownerId?: string;
  memberIds?: string[];
  memberPermissions?: Record<string, string[]>;
}

/** 絵文字を作る・名前を変える権限が有るか（長は常に可）。 */
export function canManageEmojis(group: EmojiGroupData, uid: string): boolean {
  if (group.ownerId === uid) return true;
  const perms = group.memberPermissions?.[uid];
  return Array.isArray(perms) && perms.includes("manageEmojis");
}

/** 画像のパスが、その広場の絵文字の置き場の中か。 */
export function isEmojiStoragePath(groupId: string, path: unknown): path is string {
  return (
    typeof path === "string" &&
    path.startsWith(`groupEmojis/${groupId}/`) &&
    !path.includes("..") &&
    path.length <= 200
  );
}

export type EmojiCreateCheck =
  | "ok"
  | "no-permission"
  | "bad-name"
  | "bad-path"
  | "duplicate"
  | "full";

/** 作成の可否。[existingNameKeys]は、広場に有る絵文字の[emojiNameKey]。 */
export function checkEmojiCreate(args: {
  group: EmojiGroupData;
  uid: string;
  groupId: string;
  name: unknown;
  storagePath: unknown;
  existingNameKeys: string[];
  anyMemberKiwami: boolean;
}): EmojiCreateCheck {
  if (!canManageEmojis(args.group, args.uid)) return "no-permission";
  if (!isValidEmojiName(args.name)) return "bad-name";
  if (!isEmojiStoragePath(args.groupId, args.storagePath)) return "bad-path";
  if (args.existingNameKeys.includes(emojiNameKey(args.name))) return "duplicate";
  if (args.existingNameKeys.length >= emojiSlotLimit(args.anyMemberKiwami)) return "full";
  return "ok";
}
