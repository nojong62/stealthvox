const test = require("node:test");
const assert = require("node:assert/strict");
const { GoogleAuth } = require("google-auth-library");

// Google is faked before the gateway is loaded: no network, no credentials.
const VOICES = [
  { name: "en-US-Neural2-C", ssmlGender: "FEMALE" },
  { name: "en-US-Neural2-A", ssmlGender: "MALE" },
];
let failing = [];
let asked = [];
GoogleAuth.prototype.getClient = async () => ({
  request: async options => {
    if (options.method === "GET") return { data: { voices: VOICES } };
    const name = options.data.voice.name;
    asked.push(name);
    if (failing.some(part => name.includes(part))) throw new Error("down");
    return { data: { audioContent: Buffer.from("audio").toString("base64") } };
  },
});
const { synthesizeForTier } = require("../secure_ai_gateway");

const body = { input: "Hello.", voice: "female", voice_tier: "basic",
  response_format: "mp3" };

async function run(parts, locale = "en-US") {
  failing = parts;
  asked = [];
  return (await synthesizeForTier(body, locale)).provider;
}

test("basic tier uses WaveNet first", async () => {
  assert.equal(await run([]), "google-wavenet-");
  assert.equal(asked.length, 1);
});

test("WaveNet failure falls back to Neural2 of the same gender", async () => {
  assert.equal(await run(["-Wavenet-"]), "google-neural2-");
  assert.equal(asked.at(-1), "en-US-Neural2-C");
});

test("Chirp only when Neural2 fails too or the locale has none", async () => {
  assert.match(await run(["-Wavenet-", "-Neural2-"]), /chirp/);
  assert.match(await run(["-Wavenet-"], "ko-KR"), /chirp/);
  assert.ok(!asked.some(name => name.includes("-Neural2-")));
});
