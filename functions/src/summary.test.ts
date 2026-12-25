import assert from "node:assert/strict";
import { test } from "node:test";
import {
  buildSummaryPrompt,
  parseSummaryRequest,
  summarize,
  SUMMARY_MAX_CHARS,
  SUMMARY_MAX_MESSAGES,
  SummaryError,
  SummaryErrorKind,
} from "./summary";

const message = (text: string, sender = "A") => ({
  sender,
  sentAt: "2026-12-25 10:00",
  text,
});

const kindOf = (kind: SummaryErrorKind) => (e: unknown) =>
  e instanceof SummaryError && e.kind === kind;

const respond = (status: number, body: unknown) =>
  (async () =>
    new Response(JSON.stringify(body), { status })) as unknown as typeof fetch;

const run = (fetchImpl: typeof fetch) =>
  summarize({
    apiKey: "key",
    messages: [message("こんにちは")],
    locale: "ja",
    fetchImpl,
  });

test("空や形の違う入力は拒否する", () => {
  for (const data of [
    undefined,
    { messages: [] },
    { messages: [message("  ")] },
    { messages: [{ text: "x" }] },
  ]) {
    assert.throws(() => parseSummaryRequest(data), kindOf("invalid"));
  }
});

test("件数と文字数の上限を超えたら拒否する", () => {
  const many = Array(SUMMARY_MAX_MESSAGES + 1).fill(message("a"));
  assert.throws(
    () => parseSummaryRequest({ messages: many }),
    kindOf("tooLarge"),
  );
  assert.throws(
    () =>
      parseSummaryRequest({
        messages: [message("a".repeat(SUMMARY_MAX_CHARS))],
      }),
    kindOf("tooLarge"),
  );
});

test("知らない言語は日本語にする", () => {
  const parsed = parseSummaryRequest({ messages: [message("a")], locale: "x" });
  assert.equal(parsed.locale, "ja");
});

test("本文は渡された順に、日時と呼び名を付けて並べる", () => {
  const [, user] = buildSummaryPrompt(
    [message("先", "A"), message("後", "B")],
    "ja",
  );
  assert.equal(
    user.content,
    "[2026-12-25 10:00] A: 先\n[2026-12-25 10:00] B: 後",
  );
});

test("要約とトークン数を取り出す", async () => {
  const result = await run(
    respond(200, {
      choices: [{ message: { content: " 要約 " } }],
      usage: { prompt_tokens: 10, completion_tokens: 20 },
    }),
  );
  assert.deepEqual(result, {
    summary: "要約",
    usage: { inputTokens: 10, outputTokens: 20 },
  });
});

test("空の応答、回数制限、その他の失敗を区別する", async () => {
  await assert.rejects(
    run(respond(200, { choices: [{ message: { content: "" } }] })),
    kindOf("empty"),
  );
  await assert.rejects(run(respond(429, {})), kindOf("rateLimited"));
  await assert.rejects(run(respond(500, {})), kindOf("upstream"));
});

test("時間切れを区別する", async () => {
  const fetchImpl = (async () => {
    throw new DOMException("timeout", "TimeoutError");
  }) as unknown as typeof fetch;
  await assert.rejects(run(fetchImpl), kindOf("timeout"));
});
