import assert from "node:assert/strict";
import { test } from "node:test";

import {
  canManageEmojis,
  checkEmojiCreate,
  emojiSlotLimit,
  isEmojiStoragePath,
  isValidEmojiName,
} from "./groupEmoji";

test("枠は極みの人がいれば50、いなければ20", () => {
  assert.equal(emojiSlotLimit(false), 20);
  assert.equal(emojiSlotLimit(true), 50);
});

test("名前は2〜32文字の文字・数字・_だけ（日本語も可）", () => {
  for (const ok of ["ab", "smile_01", "A".repeat(32), "えがお", "ぺったん", "笑顔", "ニコニコ_2"]) assert.equal(isValidEmojiName(ok), true, ok);
  for (const ng of ["a", "A".repeat(33), "a b", "あ", "a-b", "笑 顔", "笑・顔", ":ab:", "", 1, null]) {
    assert.equal(isValidEmojiName(ng), false, String(ng));
  }
});

test("長と権限を持つメンバーだけが管理できる", () => {
  const g = { ownerId: "o", memberPermissions: { m: ["manageEmojis"], x: ["manageRooms"] } };
  assert.equal(canManageEmojis(g, "o"), true);
  assert.equal(canManageEmojis(g, "m"), true);
  assert.equal(canManageEmojis(g, "x"), false);
  assert.equal(canManageEmojis(g, "none"), false);
});

test("画像のパスは、その広場の置き場の中だけ", () => {
  assert.equal(isEmojiStoragePath("g1", "groupEmojis/g1/a.webp"), true);
  assert.equal(isEmojiStoragePath("g1", "groupEmojis/g2/a.webp"), false);
  assert.equal(isEmojiStoragePath("g1", "groupEmojis/g1/../g2/a.webp"), false);
  assert.equal(isEmojiStoragePath("g1", undefined), false);
});

const base = {
  group: { ownerId: "o", memberPermissions: {} },
  uid: "o",
  groupId: "g1",
  name: "smile",
  storagePath: "groupEmojis/g1/a.webp",
  existingNameKeys: [] as string[],
  anyMemberKiwami: false,
};

test("作成の判定", () => {
  assert.equal(checkEmojiCreate(base), "ok");
  assert.equal(checkEmojiCreate({ ...base, uid: "u" }), "no-permission");
  assert.equal(checkEmojiCreate({ ...base, name: "x" }), "bad-name");
  assert.equal(checkEmojiCreate({ ...base, storagePath: "other/a.webp" }), "bad-path");
  assert.equal(checkEmojiCreate({ ...base, existingNameKeys: ["smile"], name: "SMILE" }), "duplicate");
});

test("枠がいっぱいなら作れず、極みの人がいれば作れる", () => {
  const twenty = Array.from({ length: 20 }, (_, i) => `e${i}`);
  assert.equal(checkEmojiCreate({ ...base, existingNameKeys: twenty }), "full");
  assert.equal(checkEmojiCreate({ ...base, existingNameKeys: twenty, anyMemberKiwami: true }), "ok");
  const fifty = Array.from({ length: 50 }, (_, i) => `e${i}`);
  assert.equal(checkEmojiCreate({ ...base, existingNameKeys: fifty, anyMemberKiwami: true }), "full");
});
