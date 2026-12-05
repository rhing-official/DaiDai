/// Google Playの課金（極みの月額、2026-12-05）。購入トークンの検証結果から、極みを付与してよいかを
/// 決める判定だけを、純粋な関数にしておく（Play Developer APIの呼び出しは`index.ts`側）。
/// 判定は、`purchases.subscriptionsv2.get`の`subscriptionState`と、各明細の期限による。

/// Play側の商品ID。Play Consoleの定期購入の商品IDと同じ値にする。
export const PLAY_KIWAMI_PRODUCT_ID = "kiwami_monthly";

/// アプリのパッケージ名。
export const PLAY_PACKAGE_NAME = "jp.rhing.daidai";

/// 極みを有効としてよい状態。猶予期間・一時停止でない解約済み（期限まで）も、期限までは有効。
const ACTIVE_STATES = new Set([
  "SUBSCRIPTION_STATE_ACTIVE",
  "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
  "SUBSCRIPTION_STATE_CANCELED",
]);

export type PlaySubscriptionSnapshot = {
  subscriptionState?: string | null;
  lineItems?: { productId?: string | null; expiryTime?: string | null }[] | null;
};

export type PlayDecision = {
  /// 極みを有効にしてよいか。
  active: boolean;
  /// 期限（ミリ秒）。分からなければnull。
  expiryMillis: number | null;
};

/// [snapshot]から、[productId]の明細の状態を判定する。商品IDが違う、状態が有効でない、
/// 期限が過ぎている場合は、有効にしない。
export function decidePlaySubscription(
  snapshot: PlaySubscriptionSnapshot,
  nowMillis: number,
  productId: string = PLAY_KIWAMI_PRODUCT_ID,
): PlayDecision {
  const item = (snapshot.lineItems ?? []).find((line) => line.productId === productId);
  if (!item) return { active: false, expiryMillis: null };
  const parsed = item.expiryTime ? Date.parse(item.expiryTime) : Number.NaN;
  const expiryMillis = Number.isFinite(parsed) ? parsed : null;
  const stateOk = ACTIVE_STATES.has(snapshot.subscriptionState ?? "");
  const notExpired = expiryMillis === null || expiryMillis > nowMillis;
  return { active: stateOk && notExpired, expiryMillis };
}
