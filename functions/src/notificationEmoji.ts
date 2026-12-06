/** 通知本文の`:名前:`（絵文字）の整形（2026-12-01追加）。Firestore非依存の純関数。
 * 標準の絵文字はUnicode文字へ置き換え、広場のカスタム絵文字は本文に残して画像を添える。 */

import emojiNamesJson from "./emojiNames.json";
import { bracket } from "./attachmentKinds";

const BUILTIN_PREFIX = "builtin/twemoji/";

const EMOJI_NAMES = emojiNamesJson.names as Record<string, string>;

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
  /** iOS向け（2026-12-06追加）: 標準の絵文字は実際の文字のまま、広場の独自絵文字だけ
   * `[名前]`にした本文。iOS・Apple Watchは絵文字グリフの表示に制約が無いため。 */
  iosText: string;
  /** 本文に残ったカスタム絵文字のうち最初の1つのStorageパス。無ければnull。 */
  firstCustomPath: string | null;
  /** 本文が独自絵文字1個だけか（前後の空白を除く、2026-12-06追加）。trueの時は、
   * 画像を添えるだけで文字は空にする（ぺったん・画像と同じ扱い）。 */
  soleCustomEmoji: boolean;
}

const EMOJI_SHORTCODE = /:([\p{L}\p{N}\p{M}_]{2,32}):/gu;
const SOLE_EMOJI_SHORTCODE = /^:([\p{L}\p{N}\p{M}_]{2,32}):$/u;

/** 本文に直接入っているUnicodeの絵文字（OSのキーボードで入力したもの）の並び。 */
const UNICODE_EMOJI =
  /(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F)(?:\u200D(?:\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F?))*\p{Emoji_Modifier}?/gu;

/** Unicodeの絵文字1つの名前（標準の絵文字の表から）。表に無ければ「絵文字」。 */
export function unicodeEmojiName(emoji: string): string {
  const key = Array.from(emoji)
    .map((c) => c.codePointAt(0)!.toString(16))
    .filter((p) => p !== "fe0f")
    .join("-");
  return EMOJI_NAMES[key] ?? "絵文字";
}

/** [content]の`:名前:`を、[customEmojis]（名前→パス）に従って、`[名前]`の文字にする
 * （スマートバンドは絵文字を表示できず、空欄になる為、2026-12-04）。本文に直接入っている
 * Unicodeの絵文字も、`[名前]`にする。未登録の名前はそのまま残す。 */
export function resolveEmojiInText(
  content: string,
  customEmojis: unknown,
): EmojiPreview {
  const map =
    customEmojis && typeof customEmojis === "object"
      ? (customEmojis as Record<string, unknown>)
      : {};
  let firstCustomPath: string | null = null;
  const text = content.replace(EMOJI_SHORTCODE, (whole, name) => {
    const path = map[name];
    if (typeof path !== "string") return whole;
    if (builtinEmojiToUnicode(path) !== null) return bracket(name);
    if (firstCustomPath === null && !path.startsWith(BUILTIN_PREFIX)) {
      firstCustomPath = path;
    }
    return bracket(name);
  });
  const iosText = content.replace(EMOJI_SHORTCODE, (whole, name) => {
    const path = map[name];
    if (typeof path !== "string") return whole;
    const unicode = builtinEmojiToUnicode(path);
    return unicode ?? bracket(name);
  });
  const soleMatch = content.trim().match(SOLE_EMOJI_SHORTCODE);
  const solePath = soleMatch ? map[soleMatch[1]] : undefined;
  const soleCustomEmoji =
    typeof solePath === "string" && builtinEmojiToUnicode(solePath) === null;
  return {
    text: text.replace(UNICODE_EMOJI, (e) => bracket(unicodeEmojiName(e))),
    iosText,
    firstCustomPath,
    soleCustomEmoji,
  };
}
