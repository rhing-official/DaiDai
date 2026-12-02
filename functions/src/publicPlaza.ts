/**
 * 公開の広場（旧称: 表広場、2026-12-02）の純粋なロジック。Firestore非依存。
 *
 * 公開の広場は、`groups`の`isPublic`が真で、`publicPlazas/{groupId}`に一覧用の
 * 要約（名前・説明・アイコン・人数・参加方法・言語）を持つ。要約は誰でも
 * 一覧できるが、メッセージ・メンバー一覧は`groups`側のまま（メンバーだけ）。
 */

export const PUBLIC_PLAZA_LANGUAGES = ["ja", "en", "fr"] as const;
export type PublicPlazaLanguage = (typeof PUBLIC_PLAZA_LANGUAGES)[number];

export function isPublicPlazaLanguage(value: unknown): value is PublicPlazaLanguage {
  return (
    typeof value === "string" &&
    (PUBLIC_PLAZA_LANGUAGES as readonly string[]).includes(value)
  );
}

/** 公開にする広場に必要な最低条件の説明文の長さ（空の広場を並べない）。 */
export const PUBLIC_PLAZA_MIN_DESCRIPTION_LENGTH = 1;

export interface PlazaProfileCard {
  name?: string;
  description?: string;
  iconUrl?: string | null;
  iconStoragePath?: string | null;
  backgroundImageUrl?: string | null;
  iconFocal?: unknown;
  backgroundFocal?: unknown;
}

export interface PlazaSource {
  name?: string;
  ownerId?: string;
  memberIds?: string[];
  requiresApproval?: boolean;
  isPublic?: boolean;
  /** 運営が公開を止めた広場。長は再び公開にできない。 */
  publicBlockedByAdmin?: boolean;
  profileCard?: PlazaProfileCard | null;
}

/** 公開にする操作の判定結果。 */
export type SetPublicDecision =
  | "ok"
  | "not-owner"
  | "blocked"
  | "bad-language"
  | "no-description";

/**
 * 公開・非公開の切り替えを許すか。長だけが切り替えられる。公開にする時は、
 * 言語の指定と説明文（一覧で見える）が必要。内広場へ戻す時は言語は要らない。
 */
export function decideSetPublic(params: {
  group: PlazaSource;
  uid: string;
  makePublic: boolean;
  language: unknown;
}): SetPublicDecision {
  const { group, uid, makePublic, language } = params;
  if (group.ownerId !== uid) return "not-owner";
  if (!makePublic) return "ok";
  if (group.publicBlockedByAdmin === true) return "blocked";
  if (!isPublicPlazaLanguage(language)) return "bad-language";
  const description = (group.profileCard?.description ?? "").trim();
  if (description.length < PUBLIC_PLAZA_MIN_DESCRIPTION_LENGTH) {
    return "no-description";
  }
  return "ok";
}

/** 一覧用の要約（`publicPlazas/{groupId}`の内容、日時以外）。 */
export interface PublicPlazaSummary {
  name: string;
  description: string;
  iconUrl: string | null;
  backgroundImageUrl: string | null;
  iconFocal: unknown;
  backgroundFocal: unknown;
  memberCount: number;
  requiresApproval: boolean;
  language: PublicPlazaLanguage;
}

/** 広場の文書から、一覧用の要約を作る。メンバーのidは含めない。 */
export function buildPublicPlazaSummary(
  group: PlazaSource,
  language: PublicPlazaLanguage,
): PublicPlazaSummary {
  const card = group.profileCard ?? {};
  return {
    name: String(card.name ?? group.name ?? ""),
    description: String(card.description ?? ""),
    iconUrl: card.iconUrl ?? null,
    backgroundImageUrl: card.backgroundImageUrl ?? null,
    iconFocal: card.iconFocal ?? null,
    backgroundFocal: card.backgroundFocal ?? null,
    memberCount: (group.memberIds ?? []).length,
    // 欠落は承認必須（`joinGroup`と同じ）。
    requiresApproval: group.requiresApproval !== false,
    language,
  };
}

/** 一覧の要約を作り直す必要が有るか（人数・名前・説明などの変化）。 */
export function summaryChanged(
  before: PublicPlazaSummary | null,
  after: PublicPlazaSummary,
): boolean {
  if (!before) return true;
  return JSON.stringify(before) !== JSON.stringify(after);
}

/** メンバーを外す操作の判定結果。 */
export type RemoveMemberDecision =
  | "ok"
  | "not-owner"
  | "target-is-owner"
  | "target-is-self"
  | "not-member";

/** 長だけが、長以外のメンバーを外せる（自分自身は退会の操作を使う）。 */
export function decideRemoveMember(params: {
  group: PlazaSource;
  actorUid: string;
  targetUid: string;
}): RemoveMemberDecision {
  const { group, actorUid, targetUid } = params;
  if (group.ownerId !== actorUid) return "not-owner";
  if (targetUid === actorUid) return "target-is-self";
  if (targetUid === group.ownerId) return "target-is-owner";
  if (!(group.memberIds ?? []).includes(targetUid)) return "not-member";
  return "ok";
}

/** 一覧の最大取得件数（クライアントの検索・絞り込みの対象）。 */
export const PUBLIC_PLAZA_LIST_LIMIT = 200;
