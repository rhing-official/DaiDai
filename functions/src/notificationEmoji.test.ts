import assert from "node:assert/strict";
import { test } from "node:test";

import { builtinEmojiToUnicode, resolveEmojiInText } from "./notificationEmoji";

test("標準の絵文字のパスをUnicode文字にする（連結あり）", () => {
  assert.equal(builtinEmojiToUnicode("builtin/twemoji/1f600.svg"), "\u{1f600}");
  assert.equal(
    builtinEmojiToUnicode("builtin/twemoji/1f62e-200d-1f4a8.svg"),
    "\u{1f62e}‍\u{1f4a8}",
  );
  assert.equal(builtinEmojiToUnicode("groupEmojis/g/a.png"), null);
  assert.equal(builtinEmojiToUnicode("builtin/twemoji/zz.svg"), null);
});

test("標準は文字へ、カスタムは残して最初のパスを返す、未登録は触らない", () => {
  const r = resolveEmojiInText("やあ :にっこり: :ねこ: :ぬこ: :未登録:", {
    にっこり: "builtin/twemoji/1f600.svg",
    ねこ: "groupEmojis/g1/neko.png",
    ぬこ: "groupEmojis/g1/nuko.png",
  });
  assert.equal(r.text, "やあ \u{1f600} :ねこ: :ぬこ: :未登録:");
  assert.equal(r.firstCustomPath, "groupEmojis/g1/neko.png");
});

test("customEmojisが無くても壊れない", () => {
  const r = resolveEmojiInText("a :bb: c", undefined);
  assert.equal(r.text, "a :bb: c");
  assert.equal(r.firstCustomPath, null);
});
