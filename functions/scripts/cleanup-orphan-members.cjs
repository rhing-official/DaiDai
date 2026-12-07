// 広場に居ない住人のidが、寄合・談論・お触れの`memberIds`や、広場の対応表に残っているものを
// 取り除く（2026-12-07）。アカウント削除が、一番古い寄合からしか除いていなかった残り。
//
// 使い方（DaiDaiリポジトリの functions ディレクトリで）:
//   node scripts/cleanup-orphan-members.cjs            … ドライラン（何も書かず、対象を表示）
//   node scripts/cleanup-orphan-members.cjs --apply    … 実際に取り除く
//
// 認証: `gcloud auth application-default login`（rhing.official@gmail.com）。
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

const apply = process.argv.includes("--apply");
initializeApp({ projectId: "daidai-rhing" });
const db = getFirestore();

const COLLECTIONS = ["rooms", "boards", "notices"];
const MAPS = ["memberRoles", "roleAssignments", "memberPermissions", "memberJoinedAt"];

(async () => {
  const groups = await db.collection("groups").get();
  let docs = 0;
  let ids = 0;
  for (const group of groups.docs) {
    const data = group.data();
    // memberIdsの無い壊れた広場は、全員を消してしまうので触らない。
    if (!Array.isArray(data.memberIds) || data.memberIds.length === 0) continue;
    const members = new Set(data.memberIds);
    const name = data.name ?? group.id;

    const erase = {};
    for (const field of MAPS) {
      for (const id of Object.keys(data[field] ?? {})) {
        if (!members.has(id)) erase[`${field}.${id}`] = FieldValue.delete();
      }
    }
    if (Object.keys(erase).length > 0) {
      console.log(`${name}: 広場の対応表 ${Object.keys(erase).length}件`);
      docs++;
      if (apply) await group.ref.update(erase);
    }

    for (const collection of COLLECTIONS) {
      const snapshot = await group.ref.collection(collection).get();
      for (const doc of snapshot.docs) {
        const orphans = (doc.data().memberIds ?? []).filter((id) => !members.has(id));
        if (orphans.length === 0) continue;
        console.log(`${name} / ${collection} / ${doc.data().name ?? doc.id}: ${orphans.length}人`);
        docs++;
        ids += orphans.length;
        if (apply) await doc.ref.update({ memberIds: FieldValue.arrayRemove(...orphans) });
      }
    }
  }
  console.log(`広場: ${groups.size}, 対象の文書: ${docs}, 残っていたid: ${ids}${apply ? "（取り除いた）" : "（ドライラン）"}`);
})().catch((e) => { console.error(e); process.exit(1); });
