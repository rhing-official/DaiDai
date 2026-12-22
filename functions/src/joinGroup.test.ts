import assert from "node:assert/strict";
import { test } from "node:test";

import { decideJoin, newMemberPermissions, pickJoinRole } from "./joinGroup";

test("承認必須（false以外）は拒否する", () => {
  assert.equal(decideJoin({ requiresApproval: true }, "u"), "denied");
  assert.equal(decideJoin({}, "u"), "denied");
});

test("承認不要なら参加できる", () => {
  assert.equal(decideJoin({ requiresApproval: false, memberIds: ["a"] }, "u"), "join");
});

test("既にメンバーなら冪等", () => {
  assert.equal(
    decideJoin({ requiresApproval: false, memberIds: ["u"] }, "u"),
    "already-member",
  );
});

test("新規メンバーの権限は基準ロールのもの", () => {
  assert.deepEqual(
    newMemberPermissions([
      { permissions: ["manageRooms"] },
      { isEveryone: true, permissions: ["createInvite"] },
    ]),
    ["createInvite"],
  );
  assert.deepEqual(newMemberPermissions([]), []);
});

test("BANされた住人は、自由参加の広場にも参加できない", () => {
  assert.equal(
    decideJoin({ memberIds: [], requiresApproval: false }, "u1", true),
    "banned",
  );
  assert.equal(
    decideJoin({ memberIds: [], requiresApproval: false }, "u1", false),
    "join",
  );
});

import {
  canCreateInviteLink,
  canRevokeInviteLink,
  evaluateInviteLink,
  parseInviteOptions,
} from "./groupInviteLink";

test("招待リンクの有効性: 期限・回数・無効", () => {
  const now = 1000;
  assert.equal(evaluateInviteLink(undefined, now), "not-found");
  assert.equal(evaluateInviteLink({ groupId: "g" }, now), "ok");
  assert.equal(evaluateInviteLink({ groupId: "g", revoked: true }, now), "revoked");
  assert.equal(evaluateInviteLink({ groupId: "g", expiresAtMs: 1000 }, now), "expired");
  assert.equal(evaluateInviteLink({ groupId: "g", expiresAtMs: 1001 }, now), "ok");
  assert.equal(
    evaluateInviteLink({ groupId: "g", maxUses: 10, uses: 10 }, now),
    "exhausted",
  );
  assert.equal(evaluateInviteLink({ groupId: "g", maxUses: 10, uses: 9 }, now), "ok");
});

test("発行の引数: 許す値だけ通す", () => {
  assert.deepEqual(parseInviteOptions({ expiryDays: 7, maxUses: null }, 0), {
    expiresAtMs: 7 * 86400000,
    maxUses: null,
  });
  assert.deepEqual(parseInviteOptions({}, 0), { expiresAtMs: null, maxUses: null });
  assert.equal(parseInviteOptions({ expiryDays: 3 }, 0), null);
  assert.equal(parseInviteOptions({ maxUses: 1000 }, 0), null);
});

test("発行・無効化の権限", () => {
  const group = {
    ownerId: "o",
    memberIds: ["o", "a", "b", "c"],
    memberPermissions: { a: ["createInvite"], b: ["manageRoles"], c: [] },
  };
  assert.equal(canCreateInviteLink(group, "o"), true);
  assert.equal(canCreateInviteLink(group, "a"), true);
  assert.equal(canCreateInviteLink(group, "c"), false);
  assert.equal(canCreateInviteLink(group, "x"), false);
  assert.equal(canRevokeInviteLink(group, { createdBy: "a" }, "a"), true);
  assert.equal(canRevokeInviteLink(group, { createdBy: "a" }, "b"), true);
  assert.equal(canRevokeInviteLink(group, { createdBy: "a" }, "c"), false);
  assert.equal(canRevokeInviteLink(group, { createdBy: "a" }, "o"), true);
});

test("参加時に付けるロールは、有効なカスタムロールだけ", () => {
  const roles = [
    { id: "e", isEveryone: true, permissions: ["createInvite"] },
    { id: "r1", permissions: ["manageRooms"] },
  ];
  assert.equal(pickJoinRole("r1", roles)?.id, "r1");
  // 指定なし、消えたロール、基準ロール、型の違う値は付けない。
  assert.equal(pickJoinRole(undefined, roles), null);
  assert.equal(pickJoinRole("", roles), null);
  assert.equal(pickJoinRole("gone", roles), null);
  assert.equal(pickJoinRole("e", roles), null);
  assert.equal(pickJoinRole(5, roles), null);
});

test("参加時のロールの権限は、基準ロールの権限に足され、重複しない", () => {
  const roles = [
    { isEveryone: true, permissions: ["createInvite"] },
    { permissions: ["createInvite", "manageRooms"] },
  ];
  assert.deepEqual(newMemberPermissions(roles, roles[1]), [
    "createInvite",
    "manageRooms",
  ]);
  assert.deepEqual(newMemberPermissions(roles, null), ["createInvite"]);
  // 権限を持たないロール（色だけ、読み取り専用の印など）でも、基準の権限は保たれる。
  assert.deepEqual(newMemberPermissions(roles, { permissions: [] }), [
    "createInvite",
  ]);
});
