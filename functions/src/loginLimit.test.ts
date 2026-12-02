import assert from "node:assert/strict";
import { test } from "node:test";

import {
  EMPTY_LOGIN_LIMIT_STATE,
  LOGIN_ACCOUNT_MAX_FAILURES,
  LOGIN_IP_MAX_FAILURES,
  LOGIN_LOCK_MS,
  LOGIN_WINDOW_MS,
  lockRemainingSec,
  pickClientIp,
  recordLoginFailure,
} from "./loginLimit";

const T0 = 1_000_000;

function fail(n: number, start = T0, step = 1000, max = LOGIN_ACCOUNT_MAX_FAILURES) {
  let s = EMPTY_LOGIN_LIMIT_STATE;
  for (let i = 0; i < n; i++) s = recordLoginFailure(s, start + i * step, max);
  return s;
}

test("4回まではロックしない、5回目でロックする", () => {
  assert.equal(lockRemainingSec(fail(4), T0 + 5000), 0);
  const s = fail(5);
  assert.equal(s.lockedUntilMs, T0 + 4000 + LOGIN_LOCK_MS);
  assert.equal(lockRemainingSec(s, T0 + 4000), LOGIN_LOCK_MS / 1000);
});

test("ロックの残り秒数は切り上げ、過ぎたら0", () => {
  const s = fail(5);
  assert.equal(lockRemainingSec(s, T0 + 4000 + LOGIN_LOCK_MS - 1), 1);
  assert.equal(lockRemainingSec(s, T0 + 4000 + LOGIN_LOCK_MS), 0);
});

test("窓が切れたら数え直す", () => {
  let s = fail(4);
  s = recordLoginFailure(s, T0 + LOGIN_WINDOW_MS + 1, LOGIN_ACCOUNT_MAX_FAILURES);
  assert.equal(s.failures, 1);
  assert.equal(s.lockedUntilMs, null);
});

test("ロック中の失敗は数えず、ロックも延ばさない", () => {
  const locked = fail(5);
  const again = recordLoginFailure(locked, T0 + 10_000, LOGIN_ACCOUNT_MAX_FAILURES);
  assert.deepEqual(again, locked);
});

test("ロックが明けた後は、窓が切れていれば数え直す", () => {
  const locked = fail(5);
  const after = T0 + 4000 + LOGIN_LOCK_MS + 1;
  const s = recordLoginFailure(locked, after, LOGIN_ACCOUNT_MAX_FAILURES);
  assert.equal(s.failures, 1);
  assert.equal(s.lockedUntilMs, null);
});

test("IPは上限が別（20回）", () => {
  assert.equal(lockRemainingSec(fail(19, T0, 1000, LOGIN_IP_MAX_FAILURES), T0 + 20_000), 0);
  assert.ok(lockRemainingSec(fail(20, T0, 1000, LOGIN_IP_MAX_FAILURES), T0 + 20_000) > 0);
});

test("IPは、X-Forwarded-Forの末尾を使う（先頭は呼び出し元が書ける）", () => {
  assert.equal(pickClientIp("1.1.1.1, 2.2.2.2, 3.3.3.3", "9.9.9.9"), "3.3.3.3");
  assert.equal(pickClientIp("3.3.3.3", undefined), "3.3.3.3");
  assert.equal(pickClientIp(["1.1.1.1", "4.4.4.4"], undefined), "4.4.4.4");
});

test("X-Forwarded-Forが無い・空の時は、req.ipにする。どちらも無ければ空文字", () => {
  assert.equal(pickClientIp(undefined, "9.9.9.9"), "9.9.9.9");
  assert.equal(pickClientIp(" , ", "9.9.9.9"), "9.9.9.9");
  assert.equal(pickClientIp(undefined, undefined), "");
});
