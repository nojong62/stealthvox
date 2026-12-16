// Admin-only data comes from a read-only callable; don't read private collections here.
import {initializeApp} from "https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js";
import {getAuth, GoogleAuthProvider, onAuthStateChanged, signInWithPopup, signOut}
  from "https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js";
import {getFunctions, httpsCallable}
  from "https://www.gstatic.com/firebasejs/10.14.1/firebase-functions.js";

const app = initializeApp({
  apiKey: "AIzaSyCDEDlP9kQltGL38V0f7qS0GYjLzsq86bA",
  authDomain: "stealth-vox-3p3rq3.firebaseapp.com",
  projectId: "stealth-vox-3p3rq3",
  storageBucket: "stealth-vox-3p3rq3.firebasestorage.app",
  messagingSenderId: "450483026108",
  appId: "1:450483026108:web:362efbb9c26ec7bb3db8b9",
});
const auth = getAuth(app);
const queryTrials = httpsCallable(getFunctions(app, "asia-northeast3"), "adminListTasteTrials");
const $ = id => document.getElementById(id);
const kstDate = ms => new Date(ms + 9 * 3600000).toISOString().slice(0, 10);
const fmtAt = new Intl.DateTimeFormat("ko-KR", {timeZone: "Asia/Seoul",
  year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit",
  hourCycle: "h23"});
const statusLabel = {member: "가입 전환", active: "사용 중", unavailable: "시간 기록 없음",
  split: "통화·공부방 분리", shared: "1시간 통합"};
const fmt = n => n == null ? "—" : `${Math.floor(n / 60)}분 ${n % 60}초`;
let ready = false;
let generation = 0;

function renderRow(parent, values) {
  const tr = document.createElement("tr");
  for (const value of values) {
    const td = document.createElement("td");
    td.textContent = String(value);
    tr.append(td);
  }
  parent.append(tr);
}

async function load() {
  if (!ready) return;
  const current = ++generation;
  $("run").disabled = true;
  $("results").hidden = true;
  $("rows").replaceChildren();
  $("daily").replaceChildren();
  $("status").textContent = "불러오는 중…";
  try {
    const {data} = await queryTrials({startDate: $("startDate").value, endDate: $("endDate").value});
    if (current !== generation) return;
    const days = new Map();
    for (const row of data.rows) {
      const day = kstDate(row.grantedAt);
      days.set(day, (days.get(day) || 0) + 1);
      renderRow($("rows"), [fmtAt.format(row.grantedAt), statusLabel[row.status] || "—",
        fmt(row.usedSeconds), fmt(row.remainingSeconds), fmt(row.talkRemaining), fmt(row.studyRemaining)]);
    }
    for (const [day, count] of days) renderRow($("daily"), [day, count]);
    $("results").hidden = !data.rows.length;
    $("status").textContent = data.truncated
      ? `최근 ${data.rows.length}건만 표시합니다. 전체를 보려면 날짜 범위를 좁혀 주세요.`
      : (data.rows.length ? `이 기간에 체험을 시작한 기기 ${data.rows.length}대` : "이 기간에 시작한 비회원 무료 체험이 없습니다.");
  } catch (err) {
    if (current !== generation) return;
    $("status").textContent = err.code === "functions/invalid-argument" ?
      "날짜 순서를 확인하고 31일 이내로 선택해 주세요." : "체험 기록을 불러오지 못했습니다. 관리자 로그인과 연결 상태를 확인해 주세요.";
  } finally {
    if (current === generation) $("run").disabled = false;
  }
}

$("startDate").value = kstDate(Date.now() - 6 * 86400000);
$("endDate").value = kstDate(Date.now());
$("range").addEventListener("submit", event => { event.preventDefault(); load(); });
$("signIn").addEventListener("click", () => signInWithPopup(auth, new GoogleAuthProvider())
  .catch(() => { $("gateMsg").textContent = "로그인하지 못했습니다."; }));
$("signOut").addEventListener("click", () => signOut(auth));
onAuthStateChanged(auth, async user => {
  const current = ++generation;
  ready = false;
  $("results").hidden = $("console").hidden = true;
  $("rows").replaceChildren();
  $("daily").replaceChildren();
  $("gate").hidden = false;
  $("signOut").hidden = !user;
  $("who").textContent = "";
  $("gateMsg").textContent = "";
  if (!user) return;
  let token;
  try { token = await user.getIdTokenResult(); } catch {}
  if (current !== generation) return;
  if (token?.claims.admin !== true) {
    $("gateMsg").textContent = "관리자 권한이 필요합니다.";
    return;
  }
  ready = true;
  $("who").textContent = user.email || "";
  $("gate").hidden = true;
  $("console").hidden = false;
  load();
});
