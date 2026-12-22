import assert from "node:assert/strict";
import { test } from "node:test";

import {
  assignedNotificationBody,
  dueNotificationBody,
  dueRecipients,
  jstTomorrowWindow,
  newlyAssigned,
  shouldNotifyDue,
} from "./boardDue";

// 日本時間の2026-12-22 09:00 は UTC の 2026-12-22 00:00。
const run = new Date("2026-12-22T00:00:00Z");
// 日本時間の明日 = 2026-12-23 00:00 JST = UTC 2026-12-22 15:00。
const tomorrowStart = Date.parse("2026-12-22T15:00:00Z");
const dayAfterStart = Date.parse("2026-12-23T15:00:00Z");

test("日本時間の明日の範囲を返す", () => {
  const w = jstTomorrowWindow(run);
  assert.equal(w.startMs, tomorrowStart);
  assert.equal(w.endMs, dayAfterStart);
});

test("日本時間の日付の変わり目をまたぐ時刻でも、今日を取り違えない", () => {
  // UTC 2026-12-22 15:30 は、日本時間では 12/23 00:30。明日は 12/24。
  const w = jstTomorrowWindow(new Date("2026-12-22T15:30:00Z"));
  assert.equal(w.startMs, Date.parse("2026-12-23T15:00:00Z"));
});

test("範囲の中の期限だけを通知する", () => {
  const w = jstTomorrowWindow(run);
  const base = { done: false, dueNotifiedForMs: null };
  assert.equal(shouldNotifyDue({ ...base, dueAtMs: tomorrowStart }, w), true);
  assert.equal(shouldNotifyDue({ ...base, dueAtMs: dayAfterStart - 1 }, w), true);
  assert.equal(shouldNotifyDue({ ...base, dueAtMs: tomorrowStart - 1 }, w), false);
  assert.equal(shouldNotifyDue({ ...base, dueAtMs: dayAfterStart }, w), false);
  assert.equal(shouldNotifyDue({ ...base, dueAtMs: null }, w), false);
});

test("完了したカードと、通知済みの期限は通知しない。付け直した期限は通知する", () => {
  const w = jstTomorrowWindow(run);
  const due = tomorrowStart + 3600_000;
  assert.equal(
    shouldNotifyDue({ dueAtMs: due, done: true, dueNotifiedForMs: null }, w),
    false,
  );
  assert.equal(
    shouldNotifyDue({ dueAtMs: due, done: false, dueNotifiedForMs: due }, w),
    false,
  );
  assert.equal(
    shouldNotifyDue({ dueAtMs: due, done: false, dueNotifiedForMs: due - 1000 }, w),
    true,
  );
});

test("宛先は作成者と返信した人のうち、談論のメンバーだけで、重複しない", () => {
  const r = dueRecipients({
    createdBy: "a",
    replySenderIds: ["b", "a", "x", "system:official", "bot:1", "b", ""],
    boardMemberIds: ["a", "b", "c"],
  });
  assert.deepEqual(r, ["a", "b"]);
});

test("作成者が談論のメンバーでなければ除く", () => {
  const r = dueRecipients({
    createdBy: "gone",
    replySenderIds: ["b"],
    boardMemberIds: ["b"],
  });
  assert.deepEqual(r, ["b"]);
});

test("通知の本文は、日本時間の時刻を出す", () => {
  // UTC 2026-12-23 08:05 は日本時間 17:05。
  const ms = Date.parse("2026-12-23T08:05:00Z");
  assert.equal(dueNotificationBody("見積もり", ms), "『見積もり』は明日 17:05 が期限です");
  assert.equal(dueNotificationBody("  ", ms), "カードの期限が明日 17:05 です");
});

test("担当者がいれば、期限の通知は担当者だけ。メンバーでない担当者は数えない", () => {
  const base = { createdBy: "a", replySenderIds: ["b"], boardMemberIds: ["a", "b", "c"] };
  assert.deepEqual(dueRecipients({ ...base, assigneeIds: ["c", "c", "x"] }), ["c"]);
  // 担当者が全員メンバーでなければ、担当者はいない扱いで、今までの宛先に戻る。
  assert.deepEqual(dueRecipients({ ...base, assigneeIds: ["x"] }), ["a", "b"]);
  assert.deepEqual(dueRecipients({ ...base, assigneeIds: [] }), ["a", "b"]);
});

test("割り当ての通知は、増えた人だけで、変えた本人を除く", () => {
  const members = ["a", "b", "c", "d"];
  assert.deepEqual(
    newlyAssigned({ before: ["a"], after: ["a", "b", "c"], assignedBy: "c", boardMemberIds: members }),
    ["b"],
  );
  // 外れた人には送らない。
  assert.deepEqual(
    newlyAssigned({ before: ["a", "b"], after: ["a"], assignedBy: "a", boardMemberIds: members }),
    [],
  );
  // メンバーでない人、変えた人が不明な時。
  assert.deepEqual(
    newlyAssigned({ before: [], after: ["x", "d"], assignedBy: null, boardMemberIds: members }),
    ["d"],
  );
});

test("割り当ての通知の本文", () => {
  assert.equal(assignedNotificationBody("見積もり"), "『見積もり』の担当になりました");
  assert.equal(assignedNotificationBody(" "), "カードの担当になりました");
});
