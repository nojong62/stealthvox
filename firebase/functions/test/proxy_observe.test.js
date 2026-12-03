const test = require("node:test");
const assert = require("node:assert/strict");
const { describeProxyRequest, userTag } = require("../proxy_observe");

const identity = { uid: "user-secret-1", appId: "1:abc:android:def", access: "paid" };

test("chat request logs model and limits but never content or raw uid", () => {
  const body = {
    model: "gpt-6-luna",
    max_tokens: 300,
    stream: true,
    messages: [{ role: "user", content: "비밀 대화 내용" }],
  };
  const entry = describeProxyRequest({
    method: "POST",
    path: "/v1/chat/completions",
    contentType: "application/json",
    rawBody: Buffer.from(JSON.stringify(body)),
    body,
    identity,
  });
  assert.equal(entry.model, "gpt-6-luna");
  assert.equal(entry.maxTokens, 300);
  assert.equal(entry.stream, true);
  assert.equal(entry.messages, 1);
  assert.equal(entry.user, userTag("user-secret-1"));
  const text = JSON.stringify(entry);
  assert.ok(!text.includes("비밀 대화 내용"));
  assert.ok(!text.includes("user-secret-1"));
});

test("speech request logs input length only", () => {
  const body = { model: "gpt-4o-mini-tts", input: "hello there", voice: "female" };
  const entry = describeProxyRequest({
    method: "POST",
    path: "/v1/audio/speech",
    contentType: "application/json",
    rawBody: Buffer.from(JSON.stringify(body)),
    body,
    identity,
  });
  assert.equal(entry.inputChars, 11);
  assert.equal(entry.voice, "female");
  assert.ok(!JSON.stringify(entry).includes("hello there"));
});

test("multipart transcription finds the model field without parsing audio", () => {
  const raw = Buffer.from(
    "--b\r\nContent-Disposition: form-data; name=\"model\"\r\n\r\ngpt-transcribe\r\n" +
      "--b\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.wav\"\r\n\r\nBINARY");
  const entry = describeProxyRequest({
    method: "POST",
    path: "/v1/audio/transcriptions",
    contentType: "multipart/form-data; boundary=b",
    rawBody: raw,
    body: undefined,
    identity,
  });
  assert.equal(entry.multipart, true);
  assert.equal(entry.model, "gpt-transcribe");
  assert.equal(entry.bytes, raw.length);
});

test("GET and missing body do not throw", () => {
  const entry = describeProxyRequest({
    method: "GET",
    path: "/v1/models/gpt-4o-mini",
    contentType: "",
    rawBody: undefined,
    body: undefined,
    identity: undefined,
  });
  assert.equal(entry.bytes, 0);
  assert.equal(entry.model, undefined);
});

const { createUsageTap } = require("../proxy_observe");

test("usage tap reads tokens from a JSON response", () => {
  const tap = createUsageTap();
  tap.push(Buffer.from(JSON.stringify({
    choices: [],
    usage: { prompt_tokens: 10, completion_tokens: 5, total_tokens: 15 },
  })));
  assert.deepEqual(tap.result(), { promptTokens: 10, completionTokens: 5, totalTokens: 15 });
});

test("usage tap finds usage in the tail of a stream", () => {
  const tap = createUsageTap();
  tap.push("data: {\"choices\":[]}\n\n");
  tap.push("data: {\"usage\":{\"prompt_tokens\":7,\"completion_tokens\":3,\"total_tokens\":10}}\n\ndata: [DONE]\n\n");
  assert.deepEqual(tap.result(), { promptTokens: 7, completionTokens: 3, totalTokens: 10 });
});

test("usage tap returns null for audio or unknown bodies", () => {
  const tap = createUsageTap();
  tap.push(Buffer.from([0xff, 0xfb, 0x90, 0x00]));
  assert.equal(tap.result(), null);
});
