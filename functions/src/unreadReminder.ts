/**
 * 未読メッセージの再通知の判定（2026-12-22）。
 *
 * 受け取った側が、読まないまま設定した時間が過ぎたら、1回だけ、もう一度プッシュ通知する。
 * Firestore・FCMには触れず、判定だけを持つ。呼び出し側（`sendUnreadReminders`）が、
 * 問い合わせと送信を行う。
 */

const MINUTE_MS = 60 * 1000;
const HOUR_MS = 60 * MINUTE_MS;
const DAY_MINUTES = 24 * 60;

/** 設定の`hours`として受け付ける値。0以下・数値でないものは、オフとして扱う。 */
export function reminderHours(value: unknown): number | null {
  if (typeof value !== "number" || !Number.isFinite(value) || value <= 0) {
    return null;
  }
  return value;
}

/** 0〜1439の整数だけを、分の値として受け付ける。 */
export function minuteOfDay(value: unknown): number | null {
  if (
    typeof value !== "number" ||
    !Number.isInteger(value) ||
    value < 0 ||
    value >= DAY_MINUTES
  ) {
    return null;
  }
  return value;
}

/**
 * いまが、通知を拒む時間帯の中か。
 *
 * 時間帯は、利用者の端末の時差（`utcOffsetMinutes`）で見た、1日の中の分で決める。始まりは含み、
 * 終わりは含まない。始まりが終わりより後なら、日付をまたぐ（例: 23:00〜07:00）。始まりと終わりが
 * 同じ、またはどちらかが無い時は、時間帯なし。
 */
export function inQuietWindow(params: {
  nowMs: number;
  utcOffsetMinutes: number;
  startMin: number | null;
  endMin: number | null;
}): boolean {
  const { nowMs, utcOffsetMinutes, startMin, endMin } = params;
  if (startMin === null || endMin === null || startMin === endMin) return false;
  const local = Math.floor(nowMs / MINUTE_MS) + utcOffsetMinutes;
  const minute = ((local % DAY_MINUTES) + DAY_MINUTES) % DAY_MINUTES;
  if (startMin < endMin) return minute >= startMin && minute < endMin;
  return minute >= startMin || minute < endMin;
}

/**
 * この会話に、いま再通知を送るか。未読が有り、最後の未読から`hours`時間以上が経ち、まだその未読に
 * 再通知していない時だけ真。
 *
 * `lastUnreadAtMs`が無い会話（この機能の前から溜まっている未読）は、対象にしない。反映の直後に、
 * 古い未読へ一斉に再通知が飛ぶのを防ぐ為。`remindedForMs`は、再通知を送った時点の`lastUnreadAt`で、
 * 同じ未読に2回送らない為の印。新しい未読が付けば`lastUnreadAt`が進み、再び対象になる。
 */
export function reminderDue(params: {
  unreadCount: number;
  lastUnreadAtMs: number | null;
  remindedForMs: number | null;
  hours: number;
  nowMs: number;
}): boolean {
  const { unreadCount, lastUnreadAtMs, remindedForMs, hours, nowMs } = params;
  if (!(unreadCount > 0)) return false;
  if (lastUnreadAtMs === null) return false;
  if (remindedForMs !== null && remindedForMs >= lastUnreadAtMs) return false;
  return nowMs - lastUnreadAtMs >= hours * HOUR_MS;
}

/** 通知の本文。メッセージの中身は載せず、件数だけにする。 */
export function reminderBody(count: number): string {
  return `未読のメッセージが${count}件有ります`;
}
