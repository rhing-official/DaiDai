/** ログインの失敗回数の制限（2026-12-02）。Firestore非依存の純関数。
 * 10分の窓で失敗を数え、上限に達したら15分ロックする。成功は数えない。 */

export const LOGIN_WINDOW_MS = 10 * 60 * 1000;
export const LOGIN_LOCK_MS = 15 * 60 * 1000;
/** 対象のアカウント（Rhing Seed・uid）ごとの上限。 */
export const LOGIN_ACCOUNT_MAX_FAILURES = 5;
/** 呼び出し元のIPごとの上限。学校・家庭のNATで正しい住人が巻き込まれないよう、ゆるくする。 */
export const LOGIN_IP_MAX_FAILURES = 20;

export interface LoginLimitState {
  windowStartMs: number | null;
  failures: number;
  lockedUntilMs: number | null;
}

export const EMPTY_LOGIN_LIMIT_STATE: LoginLimitState = {
  windowStartMs: null,
  failures: 0,
  lockedUntilMs: null,
};

/** ロック中なら残りの秒数（切り上げ）、そうでなければ0。 */
export function lockRemainingSec(state: LoginLimitState, nowMs: number): number {
  if (state.lockedUntilMs === null || state.lockedUntilMs <= nowMs) return 0;
  return Math.ceil((state.lockedUntilMs - nowMs) / 1000);
}

/** 失敗を1件記録した後の状態。窓が切れていれば数え直し、上限に達したらロックを立てる。
 * ロック中の失敗は、ロックを延ばさず、数えもしない。 */
export function recordLoginFailure(
  prev: LoginLimitState,
  nowMs: number,
  maxFailures: number,
): LoginLimitState {
  if (lockRemainingSec(prev, nowMs) > 0) return prev;
  const expired =
    prev.windowStartMs === null || nowMs - prev.windowStartMs >= LOGIN_WINDOW_MS;
  const failures = expired ? 1 : prev.failures + 1;
  const windowStartMs = expired ? nowMs : prev.windowStartMs;
  if (failures >= maxFailures) {
    return { windowStartMs, failures, lockedUntilMs: nowMs + LOGIN_LOCK_MS };
  }
  return { windowStartMs, failures, lockedUntilMs: null };
}

/**
 * 呼び出し元のIPを選ぶ（2026-12-02）。Cloud Run（Cloud Functions 2nd gen）は、受け取った
 * `X-Forwarded-For`の末尾に、Googleのフロントエンドが見た本物の接続元を足す。
 * 先頭側は呼び出し元が自由に書けるので、**末尾**を使う（先頭を使うと、毎回値を変えて
 * IPごとの制限を避けられる）。ヘッダーが無い時だけ、`req.ip`にする。取れない時は空文字。
 */
export function pickClientIp(forwarded: unknown, reqIp: unknown): string {
  const raw = Array.isArray(forwarded) ? forwarded.join(",") : forwarded;
  if (typeof raw === "string") {
    const parts = raw
      .split(",")
      .map((p) => p.trim())
      .filter((p) => p.length > 0);
    if (parts.length > 0) return parts[parts.length - 1];
  }
  return typeof reqIp === "string" ? reqIp.trim() : "";
}
