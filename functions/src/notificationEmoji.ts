/** 通知本文の`:名前:`（絵文字）の整形（2026-12-01追加）。Firestore非依存の純関数。
 * 標準の絵文字はUnicode文字へ置き換え、広場のカスタム絵文字は本文に残して画像を添える。 */

const BUILTIN_PREFIX = "builtin/twemoji/";

/** `builtin/twemoji/1f62e-200d-1f4a8.svg`をUnicode文字へ。標準の絵文字で無ければnull。 */
export function builtinEmojiToUnicode(path: string): string | null {
  if (!path.startsWith(BUILTIN_PREFIX) || !path.endsWith(".svg")) return null;
  const file = path.slice(BUILTIN_PREFIX.length, -".svg".length);
  const points = file.split("-");
  if (points.length === 0 || !points.every((p) => /^[0-9a-f]{1,6}$/i.test(p))) {
    return null;
  }
  try {
    return String.fromCodePoint(...points.map((p) => parseInt(p, 16)));
  } catch {
    return null;
  }
}

export interface EmojiPreview {
  /** 標準の絵文字を文字にした本文（切り詰め前）。 */
  text: string;
  /** 本文に残ったカスタム絵文字のうち最初の1つのStorageパス。無ければnull。 */
  firstCustomPath: string | null;
}

/** [content]の`:名前:`を、[customEmojis]（名前→パス）に従って置き換える。
 * 未登録の名前はそのまま残す。 */
export function resolveEmojiInText(
  content: string,
  customEmojis: unknown,
): EmojiPreview {
  const map =
    customEmojis && typeof customEmojis === "object"
      ? (customEmojis as Record<string, unknown>)
      : {};
  let firstCustomPath: string | null = null;
  const text = content.replace(/:([\p{L}\p{N}\p{M}_]{2,32}):/gu, (whole, name) => {
    const path = map[name];
    if (typeof path !== "string") return whole;
    const unicode = builtinEmojiToUnicode(path);
    if (unicode !== null) return unicode;
    if (firstCustomPath === null && !path.startsWith(BUILTIN_PREFIX)) {
      firstCustomPath = path;
    }
    return whole;
  });
  return { text, firstCustomPath };
}
