import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  MEMBER_SCOPED_COLLECTIONS,
  groupDetachUpdate,
} from "./groupMembership";

describe("広場から住人を外す", () => {
  it("memberIdsと、住人のidを鍵にした対応表を全て消す", () => {
    const update = groupDetachUpdate(
      "u1",
      (id) => `remove:${id}`,
      () => "erase",
    );
    assert.deepEqual(update, {
      memberIds: "remove:u1",
      "memberRoles.u1": "erase",
      "roleAssignments.u1": "erase",
      "memberPermissions.u1": "erase",
      "memberJoinedAt.u1": "erase",
    });
  });
  it("寄合・談論・お触れの全てが対象", () => {
    assert.deepEqual([...MEMBER_SCOPED_COLLECTIONS], [
      "rooms",
      "boards",
      "notices",
    ]);
  });
});
