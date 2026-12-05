import assert from "node:assert/strict";
import { test } from "node:test";

import { decidePlaySubscription, PLAY_KIWAMI_PRODUCT_ID } from "./playBilling";

const now = Date.parse("2026-12-05T00:00:00Z");
const future = "2026-12-20T00:00:00Z";
const past = "2026-11-20T00:00:00Z";
const line = (expiryTime: string, productId = PLAY_KIWAMI_PRODUCT_ID) => [
  { productId, expiryTime },
];

test("有効・猶予期間・解約済みで期限前は、有効", () => {
  for (const state of [
    "SUBSCRIPTION_STATE_ACTIVE",
    "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
    "SUBSCRIPTION_STATE_CANCELED",
  ]) {
    const decision = decidePlaySubscription(
      { subscriptionState: state, lineItems: line(future) },
      now,
    );
    assert.equal(decision.active, true, state);
    assert.equal(decision.expiryMillis, Date.parse(future));
  }
});

test("期限切れ・保留・一時停止・失効は、有効にしない", () => {
  for (const state of [
    "SUBSCRIPTION_STATE_EXPIRED",
    "SUBSCRIPTION_STATE_ON_HOLD",
    "SUBSCRIPTION_STATE_PAUSED",
    "SUBSCRIPTION_STATE_PENDING",
  ]) {
    assert.equal(
      decidePlaySubscription({ subscriptionState: state, lineItems: line(future) }, now).active,
      false,
      state,
    );
  }
  assert.equal(
    decidePlaySubscription(
      { subscriptionState: "SUBSCRIPTION_STATE_ACTIVE", lineItems: line(past) },
      now,
    ).active,
    false,
  );
});

test("商品IDが違う・明細が無い・状態が無いなら、有効にしない", () => {
  assert.equal(
    decidePlaySubscription(
      { subscriptionState: "SUBSCRIPTION_STATE_ACTIVE", lineItems: line(future, "other") },
      now,
    ).active,
    false,
  );
  assert.equal(decidePlaySubscription({ subscriptionState: "SUBSCRIPTION_STATE_ACTIVE" }, now).active, false);
  assert.equal(decidePlaySubscription({ lineItems: line(future) }, now).active, false);
});
