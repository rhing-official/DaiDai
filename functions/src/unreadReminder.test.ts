import assert from "node:assert/strict";
import { test } from "node:test";

import {
  inQuietWindow,
  minuteOfDay,
  reminderBody,
  reminderDue,
  reminderHours,
} from "./unreadReminder";

const HOUR = 60 * 60 * 1000;
// 日本時間（UTC+9）の時刻を、epoch msにする。
const jst = (iso: string) => Date.parse(`${iso}+09:00`);
const JP = 9 * 60;

test("再通知の時間は、正の数だけを受け付ける", () => {
  assert.equal(reminderHours(3), 3);
  assert.equal(reminderHours(0.05), 0.05);
  assert.equal(reminderHours(0), null);
  assert.equal(reminderHours(-1), null);
  assert.equal(reminderHours("3"), null);
  assert.equal(reminderHours(undefined), null);
  assert.equal(reminderHours(NaN), null);
});

test("分の値は、0〜1439の整数だけを受け付ける", () => {
  assert.equal(minuteOfDay(0), 0);
  assert.equal(minuteOfDay(1439), 1439);
  assert.equal(minuteOfDay(1440), null);
  assert.equal(minuteOfDay(-1), null);
  assert.equal(minuteOfDay(1.5), null);
  assert.equal(minuteOfDay(null), null);
});

test("同じ日の中の時間帯", () => {
  const q = (iso: string) =>
    inQuietWindow({
      nowMs: jst(iso),
      utcOffsetMinutes: JP,
      startMin: 12 * 60,
      endMin: 13 * 60 + 30,
    });
  assert.equal(q("2026-12-22T11:59:00"), false);
  assert.equal(q("2026-12-22T12:00:00"), true);
  assert.equal(q("2026-12-22T13:29:00"), true);
  assert.equal(q("2026-12-22T13:30:00"), false);
});

test("日付をまたぐ時間帯は、前の日の夜も、次の日の朝も含む", () => {
  const q = (iso: string) =>
    inQuietWindow({
      nowMs: jst(iso),
      utcOffsetMinutes: JP,
      startMin: 23 * 60,
      endMin: 7 * 60 + 15,
    });
  assert.equal(q("2026-12-22T22:59:00"), false);
  assert.equal(q("2026-12-22T23:00:00"), true);
  assert.equal(q("2026-12-23T00:00:00"), true);
  assert.equal(q("2026-12-23T07:14:00"), true);
  assert.equal(q("2026-12-23T07:15:00"), false);
  assert.equal(q("2026-12-23T12:00:00"), false);
});

test("端末の時差で、時間帯の見え方が変わる", () => {
  // UTC 15:00 は、日本では 24:00、UTC-5 では 10:00。
  const nowMs = Date.parse("2026-12-22T15:00:00Z");
  const base = { nowMs, startMin: 23 * 60, endMin: 7 * 60 };
  assert.equal(inQuietWindow({ ...base, utcOffsetMinutes: JP }), true);
  assert.equal(inQuietWindow({ ...base, utcOffsetMinutes: -5 * 60 }), false);
});

test("始まりと終わりが同じ、またはどちらかが無ければ、時間帯なし", () => {
  const nowMs = jst("2026-12-22T03:00:00");
  const base = { nowMs, utcOffsetMinutes: JP };
  assert.equal(inQuietWindow({ ...base, startMin: 60, endMin: 60 }), false);
  assert.equal(inQuietWindow({ ...base, startMin: null, endMin: 60 }), false);
  assert.equal(inQuietWindow({ ...base, startMin: 60, endMin: null }), false);
});

const t0 = jst("2026-12-22T10:00:00");

test("設定の時間が過ぎた未読には、再通知する", () => {
  const base = {
    unreadCount: 2,
    lastUnreadAtMs: t0,
    remindedForMs: null,
    hours: 3,
  };
  assert.equal(reminderDue({ ...base, nowMs: t0 + 3 * HOUR - 1 }), false);
  assert.equal(reminderDue({ ...base, nowMs: t0 + 3 * HOUR }), true);
});

test("未読が無ければ、再通知しない", () => {
  assert.equal(
    reminderDue({
      unreadCount: 0,
      lastUnreadAtMs: t0,
      remindedForMs: null,
      hours: 1,
      nowMs: t0 + 5 * HOUR,
    }),
    false,
  );
});

test("同じ未読には、2回送らない。新しい未読が付けば、また対象になる", () => {
  const base = { unreadCount: 1, hours: 1 };
  assert.equal(
    reminderDue({
      ...base,
      lastUnreadAtMs: t0,
      remindedForMs: t0,
      nowMs: t0 + 10 * HOUR,
    }),
    false,
  );
  assert.equal(
    reminderDue({
      ...base,
      lastUnreadAtMs: t0 + 2 * HOUR,
      remindedForMs: t0,
      nowMs: t0 + 3 * HOUR,
    }),
    true,
  );
});

test("最後の未読の時刻が無い会話は、対象にしない", () => {
  assert.equal(
    reminderDue({
      unreadCount: 5,
      lastUnreadAtMs: null,
      remindedForMs: null,
      hours: 1,
      nowMs: t0 + 100 * HOUR,
    }),
    false,
  );
});

test("時間は小数でもよい（実機で短く試す為）", () => {
  assert.equal(
    reminderDue({
      unreadCount: 1,
      lastUnreadAtMs: t0,
      remindedForMs: null,
      hours: 0.05,
      nowMs: t0 + 0.05 * HOUR,
    }),
    true,
  );
});

test("本文は件数だけで、メッセージの中身を含まない", () => {
  assert.equal(reminderBody(3), "未読のメッセージが3件有ります");
});
