"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const {dateRange, validateConfig, addMoney, openaiCosts, deepgramCosts, googleCosts,
  googleQuery, failureCode, syncCosts, adminGetApiCosts, adminRefreshApiCosts,
  adminSaveApiCostSettings} = require("../api_costs");

const dates = ["2026-12-09", "2026-12-10"];
const config = {openaiProjectId: "proj_app", deepgramProjectId: "5ce7a17f-1c27-4b42-8b21-d42cc710fee0",
  billingTable: "stealth-vox-3p3rq3.billing.gcp_billing_export_v1_ABC", billingLocation: "US"};
const ok = body => ({ok: true, json: async () => body});

test("UTC days remain unchanged across the Korean midnight boundary", () => {
  assert.deepEqual(dateRange(Date.parse("2026-12-10T00:01:00+09:00"), 2), ["2026-12-08", "2026-12-09"]);
  assert.deepEqual(dateRange(Date.parse("2026-12-10T09:00:00+09:00"), 2), dates);
});
test("configuration accepts partial setup and rejects SQL injection and unrelated export tables", () => {
  assert.equal(validateConfig().billingLocation, "US");
  assert.deepEqual(validateConfig(config), config);
  for (const billingTable of ["a.b.c` UNION SELECT 1", "stealth-vox-3p3rq3.billing.users", "stealth-vox-3p3rq3.billing.gcp_billing_export_resource_v1_ABC"]) {
    assert.throws(() => validateConfig({...config, billingTable}), /테이블/);
  }
});
test("amounts keep currencies separate, permit credits, and reject missing/nonfinite amounts", () => {
  const result = {};
  addMoney(result, "USD", "1.25"); addMoney(result, "KRW", 300); addMoney(result, "USD", -0.25);
  assert.deepEqual(result, {USD: 1, KRW: 300});
  for (const value of [null, undefined, "", NaN, Infinity, "abc"]) assert.throws(() => addMoney({}, "USD", value));
});
test("OpenAI costs paginate with the project filter retained and sum each bucket", async () => {
  const urls = [];
  const result = await openaiCosts({key: "test", config, dates, fetchImpl: async url => {
    urls.push(String(url));
    return ok(url.searchParams.has("page") ? {data: [{start_time: Date.parse(dates[1]) / 1000,
      results: [{amount: {currency: "usd", value: 0.5}}]}], has_more: false} :
    {data: [{start_time: Date.parse(dates[0]) / 1000, results: [
      {amount: {currency: "usd", value: 1.25}}, {amount: {currency: "usd", value: 0.25}}]}], has_more: true, next_page: "cursor"});
  }});
  assert.deepEqual(result.daily, {"2026-12-09": {USD: 1.5}, "2026-12-10": {USD: 0.5}});
  assert.equal(urls.length, 2);
  assert.ok(urls.every(url => new URL(url).searchParams.get("project_ids[]") === "proj_app"));
});
test("missing keys, missing project filters and supplier permission failures never turn into zero cost", async () => {
  await assert.rejects(openaiCosts({key: "", config, dates}), /KEY_REQUIRED/);
  await assert.rejects(openaiCosts({key: "test", config: {}, dates}), /PROJECT_REQUIRED/);
  await assert.rejects(deepgramCosts({key: "test", config, dates, fetchImpl: async () => ({ok: false, status: 403})}), /HTTP_403/);
});
test("Deepgram costs aggregate daily line items, and reject nondaily responses", async () => {
  const result = await deepgramCosts({key: "test", config, dates, fetchImpl: async () => ok({
    resolution: {units: "day", amount: 1}, results: [
      {dollars: 0.1, grouping: {start: dates[0]}}, {dollars: 0.2, grouping: {start: dates[0]}},
    ],
  })});
  assert.ok(Math.abs(result.daily[dates[0]].USD - 0.3) < 1e-10);
  await assert.rejects(deepgramCosts({key: "test", config, dates, fetchImpl: async () => ok({
    resolution: {units: "month", amount: 1}, results: [],
  })}), /INVALID_DAILY_RESOLUTION/);
});
test("Google costs apply project filter, credits, UTC and query cap; currencies stay separate", async () => {
  let request;
  const result = await googleCosts({config, dates, client: {request: async input => {
    request = input;
    return {data: {jobComplete: true, rows: [
      {f: [dates[0], "gemini", "USD", "0.1"].map(v => ({v}))},
      {f: [dates[0], "googleTts", "KRW", "200"].map(v => ({v}))},
    ]}};
  }}});
  assert.deepEqual(result.gemini.daily[dates[0]], {USD: 0.1});
  assert.deepEqual(result.googleTts.daily[dates[0]], {KRW: 200});
  assert.equal(request.data.maximumBytesBilled, "1073741824");
  assert.match(googleQuery(config.billingTable), /SUM\(c.amount\)/);
  assert.equal(request.data.queryParameters[2].parameterValue.value, "stealth-vox-3p3rq3");
});
test("Google pending/paginated results are not presented as a complete bill", async () => {
  for (const body of [{jobComplete: false}, {jobComplete: true, pageToken: "next"}]) {
    await assert.rejects(googleCosts({config, dates, client: {request: async () => ({data: body})}}), /QUERY_INCOMPLETE/);
  }
  assert.equal(failureCode(new Error("sensitive response content")), "FETCH_FAILED");
  assert.equal(failureCode({response: {status: 403}, message: "private"}), "HTTP_403");
});
test("all cost read/write/refresh callables reject unauthenticated and non-admin callers before I/O", async () => {
  for (const callable of [adminGetApiCosts, adminRefreshApiCosts, adminSaveApiCostSettings]) {
    for (const auth of [null, {uid: "member", token: {admin: false}}]) {
      await assert.rejects(callable.run({auth, data: {}}), error => ["unauthenticated", "permission-denied"].includes(error.code));
    }
  }
});
test("failed refresh preserves last successful values and throttle prevents repeated provider queries", async () => {
  const docs = new Map([
    ["api_cost_reports/config", {}],
    ["api_cost_reports/latest", {providers: {openai: {ok: true, checkedAt: 100,
      value: {daily: {"2026-12-09": {USD: 1}}}}}}],
  ]);
  const snap = path => ({exists: docs.has(path), data: () => docs.get(path), get: field => docs.get(path)?.[field]});
  const db = {doc: path => ({path, get: async () => snap(path)}), runTransaction: async fn => fn({
    get: async ref => snap(ref.path), set: (ref, value) => docs.set(ref.path, value),
  })};
  const now = Date.parse("2026-12-10T02:00:00Z");
  await syncCosts({db, now, client: {request: async () => {throw new Error("HTTP_403");}}});
  const state = docs.get("api_cost_reports/latest").providers.openai;
  assert.equal(state.ok, false);
  assert.equal(state.lastSuccessAt, 100);
  assert.deepEqual(state.value.daily["2026-12-09"], {USD: 1});
  await assert.rejects(syncCosts({db, now: now + 1}), error => error.code === "resource-exhausted");
});
