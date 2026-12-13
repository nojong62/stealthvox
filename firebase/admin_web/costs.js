import {initializeApp} from "https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js";
import {getAuth, GoogleAuthProvider, onAuthStateChanged, signInWithPopup} from "https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js";
import {getFunctions, httpsCallable} from "https://www.gstatic.com/firebasejs/10.14.1/firebase-functions.js";

const app = initializeApp({
  apiKey: "AIzaSyCDEDlP9kQltGL38V0f7qS0GYjLzsq86bA", authDomain: "stealth-vox-3p3rq3.firebaseapp.com",
  projectId: "stealth-vox-3p3rq3", storageBucket: "stealth-vox-3p3rq3.firebasestorage.app",
  messagingSenderId: "450483026108", appId: "1:450483026108:web:362efbb9c26ec7bb3db8b9",
});
const auth = getAuth(app);
const functions = getFunctions(app, "asia-northeast3");
const call = (name, data = {}) => httpsCallable(functions, name, {timeout: 310000})(data).then(r => r.data);
const $ = id => document.getElementById(id);
const columns = ["openai", "deepgram", "gemini", "googleTts", "otherGoogle"];
const names = {openai: "OpenAI", deepgram: "Deepgram", google: "Google(Gemini·음성합성·기타)"};
let report = null;

function element(tag, text, className) {
  const node = document.createElement(tag);
  node.textContent = text;
  if (className) node.className = className;
  return node;
}
function money(amounts, currency) {
  const entries = Object.entries(amounts || {});
  if (!entries.length) return currency ? new Intl.NumberFormat("ko-KR", {style: "currency", currency, minimumFractionDigits: 4}).format(0) : "보고 금액 없음";
  return entries.map(([unit, value]) => new Intl.NumberFormat("ko-KR", {
    style: "currency", currency: unit, minimumFractionDigits: unit === "KRW" ? 0 : 4, maximumFractionDigits: unit === "KRW" ? 2 : 4,
  }).format(value)).join(" / ");
}
function sum(target, values) {
  for (const [unit, amount] of Object.entries(values || {})) target[unit] = (target[unit] || 0) + amount;
}
function stamp(ms) {
  return new Date(ms).toLocaleString("ko-KR", {timeZone: "Asia/Seoul", hour12: false});
}
function reason(provider, code) {
  const errors = {KEY_REQUIRED: "비용 조회 키 입력 필요", PROJECT_REQUIRED: "프로젝트 ID 입력 필요",
    EXPORT_REQUIRED: "Google 결제 내보내기 연결 필요", HTTP_401: "키 인증 실패",
    HTTP_403: "비용 조회 권한 부족", HTTP_404: "키 또는 결제 테이블을 찾을 수 없음",
    HTTP_429: "공급사 조회 제한 · 잠시 후 재시도", QUERY_INCOMPLETE: "Google 조회 미완료 · 테이블과 조회 상한 확인",
    INVALID_DAILY_RESOLUTION: "공급사가 일별 자료를 반환하지 않음"};
  return errors[code] || `${names[provider]} 조회 실패 (${code || "미연동"})`;
}
function source(column) {
  const provider = ["gemini", "googleTts", "otherGoogle"].includes(column) ? "google" : column;
  const state = report?.providers?.[provider];
  const value = provider === "google" ? state?.value?.[column] : state?.value;
  return {state, value};
}
function render() {
  $("connections").replaceChildren(...Object.keys(names).map(provider => {
    const state = report?.providers?.[provider];
    const description = state?.ok ? "연결됨 · 공급사 보고 금액(잠정)" : reason(provider, state?.code);
    const last = state?.checkedAt ? ` · 조회 ${stamp(state.checkedAt)}` : "";
    return element("p", `${names[provider]}: ${description}${last}${!state?.ok && state?.value ? ` · 이전 성공 자료 유지(${stamp(state.lastSuccessAt)})` : ""}`, state?.ok ? "ok" : "error");
  }));
  const totals = {};
  let allComplete = true;
  const rows = (report?.dates || []).slice().reverse().map(day => {
    const row = document.createElement("tr");
    row.append(element("td", day));
    const dayTotal = {};
    let complete = true;
    for (const column of columns) {
      const {state, value} = source(column);
      const amounts = value?.daily?.[day];
      const available = state?.ok && amounts && !value.empty;
      if (!available) complete = false;
      const cell = element("td", amounts ? `${money(amounts, value.currency)}${!state.ok ? " (이전)" : ""}` : "연동 필요", available ? "num" : "error");
      if (value?.empty) cell.textContent = "내보내기 자료 대기";
      row.append(cell);
      if (available) {
        sum(dayTotal, amounts);
        totals[column] ||= {};
        sum(totals[column], amounts);
      }
    }
    if (!complete) allComplete = false;
    row.append(element("td", `${money(dayTotal)}${complete ? "" : " (일부)"}`, "num"));
    return row;
  });
  $("days").replaceChildren(...rows);
  $("totals").replaceChildren();
  if (rows.length) {
    const row = document.createElement("tr");
    const grandTotal = {};
    row.append(element("th", "기간 합계"));
    for (const column of columns) {
      row.append(element("td", totals[column] ? money(totals[column], source(column).value?.currency) : "—", "num"));
      sum(grandTotal, totals[column]);
    }
    row.append(element("td", `${money(grandTotal)}${allComplete ? "" : " (일부)"}`, "num"));
    $("totals").append(row);
  }
  $("caption").textContent = report?.checkedAt ? `최근 30일 · 마지막 갱신 ${stamp(report.checkedAt)}(한국시간)` : "연결 설정 저장 후 ‘지금 갱신’을 눌러 주세요.";
}
async function load(fillSettings = false) {
  const data = await call("adminGetApiCosts");
  report = data.report;
  if (fillSettings) for (const [key, value] of Object.entries(data.config)) $(key).value = value;
  render();
}
$("signIn").addEventListener("click", async () => {
  try { await signInWithPopup(auth, new GoogleAuthProvider()); }
  catch (error) { $("gateMsg").textContent = error.message; }
});
$("reload").addEventListener("click", async () => {
  try { await load(); $("status").textContent = "저장된 자료를 불러왔습니다."; }
  catch (error) { $("status").textContent = error.message; }
});
$("refresh").addEventListener("click", async () => {
  $("refresh").disabled = true;
  $("status").textContent = "공급사 비용 조회 중…";
  try {
    const result = await call("adminRefreshApiCosts");
    await load();
    $("status").textContent = Object.values(result.outcomes).every(v => v.ok) ? "갱신했습니다." : "조회 완료 · 연결 필요 항목을 확인해 주세요.";
  } catch (error) { $("status").textContent = error.message; }
  finally { $("refresh").disabled = false; }
});
$("settings").addEventListener("submit", async event => {
  event.preventDefault();
  $("save").disabled = true;
  $("saveStatus").textContent = "저장 중…";
  const data = Object.fromEntries(["openaiProjectId", "deepgramProjectId", "billingTable", "billingLocation", "openaiKey", "deepgramKey"].map(id => [id, $(id).value.trim()]));
  try {
    await call("adminSaveApiCostSettings", data);
    $("saveStatus").textContent = "저장했습니다. ‘지금 갱신’을 눌러 주세요.";
  } catch (error) { $("saveStatus").textContent = error.message; }
  finally {
    $("openaiKey").value = ""; $("deepgramKey").value = "";
    data.openaiKey = ""; data.deepgramKey = "";
    $("save").disabled = false;
  }
});
onAuthStateChanged(auth, async user => {
  $("console").hidden = true; $("gate").hidden = false;
  $("who").textContent = user?.email || "";
  if (!user) return;
  try {
    const token = await user.getIdTokenResult(true);
    if (token.claims.admin !== true) { $("gateMsg").textContent = "관리자 권한이 없습니다."; return; }
    await load(true);
    $("console").hidden = false; $("gate").hidden = true;
  } catch (error) { $("gateMsg").textContent = error.message; }
});
