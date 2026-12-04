import assert from "node:assert/strict";
import { test } from "node:test";

import {
  builtinEmojiToUnicode,
  resolveEmojiInText,
  unicodeEmojiName,
} from "./notificationEmoji";

test("標準の絵文字のパスをUnicode文字にする（連結あり）", () => {
  assert.equal(builtinEmojiToUnicode("builtin/twemoji/1f600.svg"), "\u{1f600}");
  assert.equal(
    builtinEmojiToUnicode("builtin/twemoji/1f62e-200d-1f4a8.svg"),
    "\u{1f62e}‍\u{1f4a8}",
  );
  assert.equal(builtinEmojiToUnicode("groupEmojis/g/a.png"), null);
  assert.equal(builtinEmojiToUnicode("builtin/twemoji/zz.svg"), null);
});

test("標準もカスタムも[名前]にして、カスタムは最初のパスを返す、未登録は触らない", () => {
  const r = resolveEmojiInText("やあ :にっこり: :ねこ: :ぬこ: :未登録:", {
    にっこり: "builtin/twemoji/1f600.svg",
    ねこ: "groupEmojis/g1/neko.png",
    ぬこ: "groupEmojis/g1/nuko.png",
  });
  assert.equal(r.text, "やあ [にっこり] [ねこ] [ぬこ] :未登録:");
  assert.equal(r.firstCustomPath, "groupEmojis/g1/neko.png");
});

test("customEmojisが無くても壊れない", () => {
  const r = resolveEmojiInText("a :bb: c", undefined);
  assert.equal(r.text, "a :bb: c");
  assert.equal(r.firstCustomPath, null);
});

test("本文に直接入ったUnicodeの絵文字を、[名前]にする。表に無いものは[絵文字]", () => {
  assert.equal(unicodeEmojiName("\u{1f600}"), "にっこり");
  assert.equal(resolveEmojiInText("やあ\u{1f600}", undefined).text, "やあ[にっこり]");
  assert.equal(unicodeEmojiName("\u{1f9ff}"), "絵文字");
  // ©や数字は絵文字として扱わない。
  assert.equal(resolveEmojiInText("© 123", undefined).text, "© 123");
});
