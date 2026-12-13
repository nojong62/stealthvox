"use strict";

// Provider-reported daily costs. Never derive supplier bills from user time balances.
// All providers use UTC dates; display this explicitly (09:00–09:00 in Korea).
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {GoogleAuth} = require("google-auth-library");
const admin = require("firebase-admin");
const {requireAdmin} = require("./admin_ops");

const PROJECT = "stealth-vox-3p3rq3";
const CONFIG = "api_cost_reports/config";
const REPORT = "api_cost_reports/latest";
const LOCK = "api_cost_reports/lock";
const SECRET_IDS = {openai: "ADMIN_COSTS_OPENAI_KEY", deepgram: "ADMIN_COSTS_DEEPGRAM_KEY"};
const OPTIONS = {region: "asia-northeast3", timeoutSeconds: 300,
  serviceAccount: `${PROJECT}@appspot.gserviceaccount.com`};
const auth = new GoogleAuth({scopes: ["https://www.googleapis.com/auth/cloud-platform"]});

function dateRange(now = Date.now(), count = 30) {
  const end = Math.floor(now / 86400000) * 86400000;
  return Array.from({length: count}, (_, i) =>
    new Date(end - (count - 1 - i) * 86400000).toISOString().slice(0, 10));
}

function validateConfig(data = {}) {
  const text = key => typeof data[key] === "string" ? data[key].trim() : "";
  const out = {openaiProjectId: text("openaiProjectId"), deepgramProjectId: text("deepgramProjectId"),
    billingTable: text("billingTable"), billingLocation: text("billingLocation") || "US"};
  if (out.openaiProjectId && !/^proj_[A-Za-z0-9_-]{1,100}$/.test(out.openaiProjectId)) {
    throw new HttpsError("invalid-argument", "OpenAI 프로젝트 ID를 확인하세요.");
  }
  if (out.deepgramProjectId && !/^[a-f0-9-]{36}$/i.test(out.deepgramProjectId)) {
    throw new HttpsError("invalid-argument", "Deepgram 프로젝트 ID를 확인하세요.");
  }
  if (out.billingTable && !/^[a-z][a-z0-9-]{4,62}\.[A-Za-z0-9_]+\.gcp_billing_export_v1_[A-Za-z0-9_]+$/.test(out.billingTable)) {
    throw new HttpsError("invalid-argument", "Google 표준 비용 내보내기 테이블(project.dataset.gcp_billing_export_v1_...)을 입력하세요.");
  }
  if (!/^[A-Za-z0-9-]{2,40}$/.test(out.billingLocation)) {
    throw new HttpsError("invalid-argument", "BigQuery 위치를 확인하세요.");
  }
  return out;
}

function addMoney(target, currency, amount) {
  const number = Number(amount);
  if (amount === null || amount === "" || !Number.isFinite(number) || !/^[A-Z]{3}$/.test(currency)) {
    throw new Error("INVALID_COST_DATA");
  }
  target[currency] = (target[currency] || 0) + number;
}

async function jsonFetch(url, key, prefix = "Bearer", fetchImpl = fetch) {
  const response = await fetchImpl(url, {headers: {Authorization: `${prefix} ${key}`},
    signal: AbortSignal.timeout(25000)});
  if (!response.ok) throw new Error(`HTTP_${response.status}`);
  return response.json();
}

async function openaiCosts({key, config, dates, fetchImpl}) {
  if (!key) throw new Error("KEY_REQUIRED");
  if (!config.openaiProjectId) throw new Error("PROJECT_REQUIRED");
  const daily = Object.fromEntries(dates.map(day => [day, {}]));
  const url = new URL("https://api.openai.com/v1/organization/costs");
  url.searchParams.set("start_time", String(Date.parse(dates[0]) / 1000));
  url.searchParams.set("end_time", String(Date.parse(dates.at(-1)) / 1000 + 86400));
  url.searchParams.set("limit", "31");
  url.searchParams.set("project_ids[]", config.openaiProjectId);
  let pages = 0;
  while (true) {
    const body = await jsonFetch(url, key, "Bearer", fetchImpl);
    if (!Array.isArray(body.data)) throw new Error("INVALID_COST_DATA");
    for (const bucket of body.data) {
      const day = new Date(bucket.start_time * 1000).toISOString().slice(0, 10);
      if (!daily[day]) continue;
      if (!Array.isArray(bucket.results)) throw new Error("INVALID_COST_DATA");
      for (const row of bucket.results) {
        addMoney(daily[day], String(row.amount?.currency || "").toUpperCase(), row.amount?.value);
      }
    }
    if (!body.has_more) break;
    if (!body.next_page || ++pages > 10) throw new Error("INCOMPLETE_PAGINATION");
    url.searchParams.set("page", body.next_page);
  }
  return {daily, currency: "USD", scope: config.openaiProjectId};
}

async function deepgramCosts({key, config, dates, fetchImpl}) {
  if (!key) throw new Error("KEY_REQUIRED");
  if (!config.deepgramProjectId) throw new Error("PROJECT_REQUIRED");
  const url = new URL(`https://api.deepgram.com/v1/projects/${config.deepgramProjectId}/billing/breakdown`);
  url.searchParams.set("start", dates[0]);
  url.searchParams.set("end", dates.at(-1));
  const body = await jsonFetch(url, key, "Token", fetchImpl);
  if (!Array.isArray(body.results) || body.resolution?.units !== "day" || body.resolution?.amount !== 1) {
    throw new Error("INVALID_DAILY_RESOLUTION");
  }
  const daily = Object.fromEntries(dates.map(day => [day, {}]));
  for (const row of body.results) {
    const day = String(row.grouping?.start || "").slice(0, 10);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(day)) throw new Error("INVALID_COST_DATA");
    if (daily[day]) addMoney(daily[day], "USD", row.dollars);
  }
  return {daily, currency: "USD", scope: config.deepgramProjectId};
}

function googleQuery(table) {
  // Identifiers are strictly validated before interpolation; dates/project are parameters.
  return `SELECT CAST(DATE(usage_start_time, 'UTC') AS STRING) AS day,
    CASE WHEN REGEXP_CONTAINS(LOWER(CONCAT(service.description, ' ', sku.description)), r'gemini|generative language') THEN 'gemini'
      WHEN service.description = 'Cloud Text-to-Speech API' THEN 'googleTts'
      ELSE 'otherGoogle' END AS provider,
    currency, SUM(cost + IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) c), 0)) AS amount
    FROM \`${table}\`
    WHERE usage_start_time >= TIMESTAMP(@start) AND usage_start_time < TIMESTAMP(@end)
      AND project.id = @project
    GROUP BY day, provider, currency ORDER BY day`;
}

async function googleCosts({config, dates, client}) {
  if (!config.billingTable) throw new Error("EXPORT_REQUIRED");
  const queryProject = config.billingTable.split(".")[0];
  const last = new Date(Date.parse(dates.at(-1)) + 86400000).toISOString().slice(0, 10);
  const result = await client.request({
    url: `https://bigquery.googleapis.com/bigquery/v2/projects/${queryProject}/queries`, method: "POST",
    data: {query: googleQuery(config.billingTable), useLegacySql: false,
      location: config.billingLocation, maximumBytesBilled: "1073741824", timeoutMs: 200000,
      parameterMode: "NAMED", queryParameters: [
        {name: "start", parameterType: {type: "STRING"}, parameterValue: {value: dates[0]}},
        {name: "end", parameterType: {type: "STRING"}, parameterValue: {value: last}},
        {name: "project", parameterType: {type: "STRING"}, parameterValue: {value: PROJECT}},
      ]}, timeout: 220000,
  });
  const body = result.data;
  if (!body.jobComplete || body.pageToken || body.errors?.length) throw new Error("QUERY_INCOMPLETE");
  const providers = {};
  for (const provider of ["gemini", "googleTts", "otherGoogle"]) {
    providers[provider] = {daily: Object.fromEntries(dates.map(day => [day, {}])), scope: PROJECT,
      empty: !body.rows?.length};
  }
  for (const row of body.rows || []) {
    const [day, provider, currency, amount] = row.f.map(field => field.v);
    if (!providers[provider]?.daily[day]) throw new Error("INVALID_COST_DATA");
    addMoney(providers[provider].daily[day], currency, amount);
  }
  return providers;
}

function failureCode(error) {
  const message = String(error?.message || "");
  if (/^[A-Z_]+(?:_\d{3})?$/.test(message)) return message;
  const status = error?.response?.status || error?.code;
  return Number.isInteger(status) ? `HTTP_${status}` : "FETCH_FAILED";
}

async function readKey(client, provider) {
  const response = await client.request({url:
    `https://secretmanager.googleapis.com/v1/projects/${PROJECT}/secrets/${SECRET_IDS[provider]}/versions/latest:access`,
  timeout: 15000});
  const key = Buffer.from(response.data.payload.data, "base64").toString("utf8").trim();
  return key === "UNCONFIGURED" ? "" : key;
}

async function syncCosts({db, client, now = Date.now()}) {
  const id = require("crypto").randomUUID();
  await db.runTransaction(async tx => {
    const lock = await tx.get(db.doc(LOCK));
    if (lock.exists && lock.get("until") > now) throw new HttpsError("resource-exhausted", "집계 중이거나 마지막 갱신 후 5분 이내입니다. 잠시 후 다시 실행하세요.");
    tx.set(db.doc(LOCK), {id, until: now + 300000});
  });
  const config = validateConfig((await db.doc(CONFIG).get()).data());
  const dates = dateRange(now);
  const outcomes = {};
  await Promise.all(["openai", "deepgram", "google"].map(async provider => {
    try {
      const value = provider === "google" ? await googleCosts({config, dates, client}) :
        await ({openai: openaiCosts, deepgram: deepgramCosts}[provider])({
          config, dates, key: await readKey(client, provider)});
      outcomes[provider] = {ok: true, checkedAt: now, value};
    } catch (error) {
      outcomes[provider] = {ok: false, checkedAt: now, code: failureCode(error)};
    }
  }));
  await db.runTransaction(async tx => {
    const previous = (await tx.get(db.doc(REPORT))).data() || {};
    const lock = await tx.get(db.doc(LOCK));
    if (lock.get("id") !== id) throw new HttpsError("aborted", "다른 집계가 시작됐습니다. 다시 불러오세요.");
    const providers = {...previous.providers};
    for (const [name, outcome] of Object.entries(outcomes)) {
      providers[name] = outcome.ok ? outcome : {...outcome,
        ...(providers[name]?.value ? {value: providers[name].value, lastSuccessAt: providers[name].lastSuccessAt || providers[name].checkedAt} : {})};
    }
    tx.set(db.doc(REPORT), {dates, checkedAt: now, timezone: "UTC", providers});
  });
  return {checkedAt: now, outcomes: Object.fromEntries(Object.entries(outcomes).map(([k, v]) => [k, {ok: v.ok, code: v.code || null}]))};
}

const adminGetApiCosts = onCall(OPTIONS, async request => {
  requireAdmin(request);
  const db = admin.firestore();
  const [config, report] = await Promise.all([db.doc(CONFIG).get(), db.doc(REPORT).get()]);
  return {config: validateConfig(config.data()), report: report.data() || null};
});

const adminSaveApiCostSettings = onCall(OPTIONS, async request => {
  const uid = requireAdmin(request);
  const config = validateConfig(request.data);
  const client = await auth.getClient();
  for (const provider of ["openai", "deepgram"]) {
    const value = request.data?.[`${provider}Key`];
    if (value === undefined || value === "") continue;
    if (typeof value !== "string" || value.trim().length < 20 || value.length > 1000 || /\s/.test(value.trim())) {
      throw new HttpsError("invalid-argument", "API 키 형식을 확인하세요.");
    }
    try {
      await client.request({url: `https://secretmanager.googleapis.com/v1/projects/${PROJECT}/secrets/${SECRET_IDS[provider]}:addVersion`,
        method: "POST", data: {payload: {data: Buffer.from(value.trim()).toString("base64")}}, timeout: 15000});
    } catch (_) {
      throw new HttpsError("internal", "키를 저장하지 못했습니다. Secret Manager 권한을 확인하세요.");
    }
  }
  const db = admin.firestore();
  const batch = db.batch();
  batch.set(db.doc(CONFIG), config);
  batch.set(db.collection("admin_audit").doc(), {action: "api_cost_settings", adminUid: uid,
    at: admin.firestore.FieldValue.serverTimestamp(), config});
  await batch.commit();
  return {ok: true};
});

const adminRefreshApiCosts = onCall(OPTIONS, async request => {
  requireAdmin(request);
  return syncCosts({db: admin.firestore(), client: await auth.getClient()});
});

const dailyApiCosts = onSchedule({...OPTIONS, schedule: "30 9 * * *", timeZone: "Asia/Seoul",
  retryCount: 1}, async () => {
  await syncCosts({db: admin.firestore(), client: await auth.getClient()});
});

module.exports = {dateRange, validateConfig, addMoney, openaiCosts, deepgramCosts, googleCosts,
  googleQuery, failureCode, syncCosts, adminGetApiCosts, adminSaveApiCostSettings, adminRefreshApiCosts, dailyApiCosts};
