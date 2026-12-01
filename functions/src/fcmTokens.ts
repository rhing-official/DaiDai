/** FCMトークンの一覧の扱い（2026-11-27）。Firestore非依存の純関数。 */

import { createHash } from "node:crypto";

export type FcmTokenEntry = { token: string; platform: string };

/**
 * 旧保存先の一覧[legacy]と`private/fcm`の一覧[current]を、トークンの重複を除いて1つにする。
 * 通知・お便り・通話の着信・送信取消の全ての送信が、ここを通る。
 */
export function mergeFcmTokenEntries(
  legacy: unknown,
  current: unknown,
): FcmTokenEntry[] {
  const merged = new Map<string, FcmTokenEntry>();
  for (const list of [legacy, current]) {
    if (!Array.isArray(list)) continue;
    for (const e of list) {
      if (e && typeof e.token === "string" && typeof e.platform === "string") {
        merged.set(e.token, { token: e.token, platform: e.platform });
      }
    }
  }
  return [...merged.values()];
}

/** 端末の通知の宛先の状態（`deviceNotifications/{deviceId}`、2026-12-01）。 */
export type DeviceNotificationState = {
  activeUid: string;
  onlyActive: boolean;
};

/**
 * 端末の識別子。トークンそのものは保存しない為、SHA-256の16進（小文字）にする。
 * クライアント（`push_notification_repository.dart`）の計算と同じでなければならない。
 */
export function deviceIdOf(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

/**
 * 「他のアカウントの通知も、この端末で受け取る」をオフにした端末（`onlyActive`）では、今
 * 使っているアカウント（`activeUid`）宛ての通知だけを届ける。[states]は、トークンの
 * 識別子（[deviceIdOf]）から端末の状態への対応。状態が無い端末・`onlyActive`が偽の端末は、
 * 今までどおり届ける。
 */
export function filterTokensForUser(
  entries: FcmTokenEntry[],
  userId: string,
  states: ReadonlyMap<string, DeviceNotificationState>,
): FcmTokenEntry[] {
  return entries.filter((e) => {
    const state = states.get(deviceIdOf(e.token));
    if (!state || !state.onlyActive) return true;
    return state.activeUid === userId;
  });
}
