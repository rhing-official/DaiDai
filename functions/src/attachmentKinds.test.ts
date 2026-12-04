import assert from "node:assert/strict";
import { test } from "node:test";

import { attachmentHeadline, attachmentKindOf, bracket } from "./attachmentKinds";

test("拡張子ごとに分類する", () => {
  assert.equal(attachmentKindOf("a.PDF").id, "pdf");
  assert.equal(attachmentKindOf("a.md").id, "markdown");
  assert.equal(attachmentKindOf("a.txt").id, "text");
  assert.equal(attachmentKindOf("a.m4a").id, "audio");
  assert.equal(attachmentKindOf("a.exe").id, "executable");
  assert.equal(attachmentKindOf("a.zip").id, "archive");
  assert.equal(attachmentKindOf("a.xlsx").id, "document");
  assert.equal(attachmentKindOf("noext").id, "other");
  // 拡張子が無くても、MIMEで決める。
  assert.equal(attachmentKindOf("noext", "audio/mp4").id, "audio");
});

test("通知の見出しは「[分類] 名前」", () => {
  assert.equal(attachmentHeadline("資料.pdf", "application/pdf"), "[PDF] 資料.pdf");
  assert.equal(attachmentHeadline("ボイス.m4a"), "[音声] ボイス.m4a");
  assert.equal(attachmentHeadline("議事録.md"), "[マークダウン] 議事録.md");
  assert.equal(attachmentHeadline("", "video/mp4"), "[動画]");
  assert.equal(bracket("ぺったん"), "[ぺったん]");
});
