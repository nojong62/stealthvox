// 관찰 전용: AI 중계 서버(openAiProxy)를 지나는 요청의 "모양"만 로그에 남긴다.
// 목적은 모델·경로·크기 상한을 정하기 전에 실제 사용 기준선을 얻는 것이다
// (docs/billing_server_session_design.md §10 0단계). 요청을 막거나 바꾸지 않는다.
//
// 남기는 것: 경로, 메서드, 모델 이름, 본문 바이트, max 토큰 값, stream 여부,
//   TTS 입력 글자 수, 접속 종류(access)·appId. 사용자는 해시 앞 8자로만 남긴다.
// 남기지 않는 것: 대화 내용, 프롬프트, 음성 원본, 사용자 uid 원문.
const crypto = require("crypto");

const MULTIPART_SCAN_BYTES = 4096;

function userTag(uid) {
  return crypto.createHash("sha256").update(String(uid || "")).digest("hex").slice(0, 8);
}

function numberOrNull(value) {
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

// multipart(전사 업로드)는 JSON이 아니라 model 칸만 앞부분에서 찾는다.
function multipartModel(rawBody) {
  if (!rawBody || !rawBody.length) return null;
  const head = rawBody.slice(0, MULTIPART_SCAN_BYTES).toString("latin1");
  const match = /name="model"\r?\n\r?\n([^\r\n]{1,80})/.exec(head);
  return match ? match[1] : null;
}

function describeProxyRequest({ method, path, contentType, rawBody, body, identity }) {
  const entry = {
    method: String(method || ""),
    path: String(path || ""),
    bytes: rawBody ? rawBody.length : 0,
    user: userTag(identity && identity.uid),
    appId: String((identity && identity.appId) || ""),
    access: String((identity && identity.access) || ""),
  };
  const type = String(contentType || "").toLowerCase();
  if (type.startsWith("multipart/")) {
    entry.model = multipartModel(rawBody);
    entry.multipart = true;
    return entry;
  }
  if (body && typeof body === "object") {
    entry.model = typeof body.model === "string" ? body.model.slice(0, 80) : null;
    entry.maxTokens = numberOrNull(body.max_tokens);
    entry.maxCompletionTokens = numberOrNull(body.max_completion_tokens);
    entry.stream = body.stream === true;
    if (typeof body.input === "string") entry.inputChars = body.input.length;
    if (Array.isArray(body.messages)) entry.messages = body.messages.length;
    if (typeof body.voice === "string") entry.voice = body.voice.slice(0, 40);
    if (typeof body.engine === "string") entry.engine = body.engine.slice(0, 20);
  }
  return entry;
}

// 응답에서 실제 사용 토큰만 뽑는다. 응답은 그대로 흘려보내고(pipe) 사본만 읽는다.
// JSON 응답은 앞 256KB까지, 스트림(SSE)은 마지막 8KB 꼬리에서 usage를 찾는다.
const JSON_CAP = 256 * 1024;
const TAIL_CAP = 8 * 1024;

function extractUsage(text) {
  try {
    const parsed = JSON.parse(text);
    return usageFrom(parsed && parsed.usage);
  } catch (_) {
    const match = /"usage"\s*:\s*(\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\})/.exec(text);
    if (!match) return null;
    try { return usageFrom(JSON.parse(match[1])); } catch (__) { return null; }
  }
}

function usageFrom(usage) {
  if (!usage || typeof usage !== "object") return null;
  const pick = key => (typeof usage[key] === "number" ? usage[key] : null);
  const out = {
    promptTokens: pick("prompt_tokens") ?? pick("input_tokens"),
    completionTokens: pick("completion_tokens") ?? pick("output_tokens"),
    totalTokens: pick("total_tokens"),
  };
  return out.promptTokens === null && out.completionTokens === null &&
    out.totalTokens === null ? null : out;
}

function createUsageTap() {
  let json = [];
  let jsonBytes = 0;
  let tail = "";
  return {
    push(chunk) {
      const text = Buffer.isBuffer(chunk) ? chunk.toString("utf8") : String(chunk);
      if (jsonBytes < JSON_CAP) {
        json.push(text);
        jsonBytes += text.length;
      }
      tail = (tail + text).slice(-TAIL_CAP);
    },
    result() {
      if (jsonBytes < JSON_CAP) {
        const whole = extractUsage(json.join(""));
        if (whole) return whole;
      }
      return extractUsage(tail);
    },
  };
}

module.exports = { describeProxyRequest, userTag, createUsageTap, extractUsage };
