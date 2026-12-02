import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  buildPublicPlazaSummary,
  decideRemoveMember,
  decideSetPublic,
  summaryChanged,
} from "./publicPlaza";

const group = {
  name: "旧名",
  ownerId: "owner",
  memberIds: ["owner", "a", "b"],
  requiresApproval: true,
  profileCard: { name: "猫の広場", description: "猫の話", iconUrl: "u" },
};

describe("decideSetPublic", () => {
  it("長以外は切り替えられない", () => {
    const result = decideSetPublic({
      group,
      uid: "a",
      makePublic: true,
      language: "ja",
    });
    assert.equal(result, "not-owner");
  });
  it("公開にするには言語が要る", () => {
    const result = decideSetPublic({
      group,
      uid: "owner",
      makePublic: true,
      language: "de",
    });
    assert.equal(result, "bad-language");
  });
  it("公開にするには説明文が要る", () => {
    const result = decideSetPublic({
      group: { ...group, profileCard: { name: "x", description: "  " } },
      uid: "owner",
      makePublic: true,
      language: "ja",
    });
    assert.equal(result, "no-description");
  });
  it("内広場へ戻す時は言語も説明文も要らない", () => {
    const result = decideSetPublic({
      group: { ...group, profileCard: null },
      uid: "owner",
      makePublic: false,
      language: undefined,
    });
    assert.equal(result, "ok");
  });
  it("運営が止めた広場は公開できない", () => {
    const result = decideSetPublic({
      group: { ...group, publicBlockedByAdmin: true },
      uid: "owner",
      makePublic: true,
      language: "ja",
    });
    assert.equal(result, "blocked");
  });
  it("条件が揃えば公開できる", () => {
    const result = decideSetPublic({
      group,
      uid: "owner",
      makePublic: true,
      language: "fr",
    });
    assert.equal(result, "ok");
  });
});

describe("buildPublicPlazaSummary", () => {
  it("カードの名前と説明を使い、メンバーのidを含めない", () => {
    const s = buildPublicPlazaSummary(group, "ja");
    assert.equal(s.name, "猫の広場");
    assert.equal(s.description, "猫の話");
    assert.equal(s.memberCount, 3);
    assert.ok(!JSON.stringify(s).includes("owner"));
  });
  it("承認の欠落は承認必須、falseだけ自由参加", () => {
    const missing = buildPublicPlazaSummary(
      { ...group, requiresApproval: undefined },
      "ja",
    );
    assert.equal(missing.requiresApproval, true);
    const free = buildPublicPlazaSummary(
      { ...group, requiresApproval: false },
      "ja",
    );
    assert.equal(free.requiresApproval, false);
  });
  it("カードが無ければ広場名を使う", () => {
    const s = buildPublicPlazaSummary({ ...group, profileCard: null }, "en");
    assert.equal(s.name, "旧名");
  });
});

describe("summaryChanged", () => {
  it("同じ内容なら変化なし、違えば変化あり", () => {
    const s = buildPublicPlazaSummary(group, "ja");
    assert.equal(summaryChanged(s, { ...s }), false);
    assert.equal(summaryChanged(null, s), true);
    assert.equal(summaryChanged(s, { ...s, memberCount: 4 }), true);
  });
});

describe("decideRemoveMember", () => {
  it("長以外は外せない", () => {
    const result = decideRemoveMember({
      group,
      actorUid: "a",
      targetUid: "b",
    });
    assert.equal(result, "not-owner");
  });
  it("自分は対象外", () => {
    const result = decideRemoveMember({
      group,
      actorUid: "owner",
      targetUid: "owner",
    });
    assert.equal(result, "target-is-self");
  });
  it("メンバーでなければ対象外", () => {
    const result = decideRemoveMember({
      group,
      actorUid: "owner",
      targetUid: "zzz",
    });
    assert.equal(result, "not-member");
  });
  it("長は他のメンバーを外せる", () => {
    const result = decideRemoveMember({
      group,
      actorUid: "owner",
      targetUid: "a",
    });
    assert.equal(result, "ok");
  });
});
