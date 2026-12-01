import assert from "node:assert/strict";
import { test } from "node:test";

import {
  deviceIdOf,
  filterTokensForUser,
  mergeFcmTokenEntries,
  type DeviceNotificationState,
} from "./fcmTokens";

test("旧保存先と重複するトークンは1件にまとめる", () => {
  const result = mergeFcmTokenEntries(
    [{ token: "a", platform: "android" }],
    [
      { token: "a", platform: "android" },
      { token: "b", platform: "web" },
    ],
  );
  assert.deepEqual(result, [
    { token: "a", platform: "android" },
    { token: "b", platform: "web" },
  ]);
});

test("配列でない・壊れた要素は無視する", () => {
  assert.deepEqual(mergeFcmTokenEntries(null, "x"), []);
  assert.deepEqual(
    mergeFcmTokenEntries(undefined, [null, { token: 1 }, { token: "a" }]),
    [],
  );
});

test("端末の識別子は、トークンのSHA-256（16進）", () => {
  assert.equal(
    deviceIdOf("abc"),
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
  );
});

const tokens = [
  { token: "a", platform: "android" },
  { token: "b", platform: "web" },
];

function states(
  entries: Record<string, DeviceNotificationState>,
): Map<string, DeviceNotificationState> {
  return new Map(Object.entries(entries).map(([t, s]) => [deviceIdOf(t), s]));
}

test("状態が無い端末は、今までどおり届ける", () => {
  assert.deepEqual(filterTokensForUser(tokens, "u1", new Map()), tokens);
});

test("onlyActiveが偽の端末は、他のアカウント宛てでも届ける", () => {
  const result = filterTokensForUser(
    tokens,
    "u1",
    states({ a: { activeUid: "u2", onlyActive: false } }),
  );
  assert.deepEqual(result, tokens);
});

test("onlyActiveの端末は、今使っているアカウント宛てだけ届ける", () => {
  const s = states({ a: { activeUid: "u2", onlyActive: true } });
  assert.deepEqual(filterTokensForUser(tokens, "u1", s), [tokens[1]]);
  assert.deepEqual(filterTokensForUser(tokens, "u2", s), tokens);
});
