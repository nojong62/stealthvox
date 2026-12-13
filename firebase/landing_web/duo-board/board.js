import {initializeApp} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js';
import {
  getAuth, GoogleAuthProvider, onAuthStateChanged, signInWithPopup, signOut,
} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js';
import {doc, getFirestore, onSnapshot} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-firestore.js';
import {getFunctions, httpsCallable} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-functions.js';

const app = initializeApp({
  apiKey: 'AIzaSyCDEDlP9kQltGL38V0f7qS0GYjLzsq86bA',
  authDomain: 'stealth-vox-3p3rq3.firebaseapp.com',
  projectId: 'stealth-vox-3p3rq3',
  appId: '1:450483026108:web:362efbb9c26ec7bb3db8b9',
});
const auth = getAuth(app);
const db = getFirestore(app);
const call = httpsCallable(getFunctions(app), 'duoWebBoard');
const el = id => document.getElementById(id);
const show = (id, visible) => { el(id).hidden = !visible; };
const status = message => { el('status').textContent = message; };
let matchId;
let slotExpiresAt = 0;
let match;
let posts = [];
let busy = false;
let loading = false;
let stopSlot = () => {};
let stopMatch = () => {};

function showError(error) {
  const messages = {
    'auth/popup-blocked': '팝업을 허용한 뒤 다시 로그인해 주세요.',
    'auth/unauthorized-domain': '웹 로그인을 아직 열 수 없습니다.',
    'auth/account-exists-with-different-credential': '이 이메일은 앱에서 다른 로그인 방법으로 등록되어 있습니다.',
    'auth/network-request-failed': '인터넷 연결을 확인하고 다시 시도해 주세요.',
  };
  if (error.code === 'auth/popup-closed-by-user') return;
  const message = messages[error.code] ||
    (error.code?.startsWith('functions/') && error.code !== 'functions/internal' ? error.message : '');
  status(message || '게시판에 연결하지 못했습니다. 잠시 뒤 다시 시도해 주세요.');
}

async function perform(action, data = {}) {
  if (busy) return;
  busy = true;
  status('');
  render();
  try {
    await call({action, ...data});
    if (action === 'publish') el('publish').reset();
    await refreshPosts();
  } catch (error) {
    showError(error);
  } finally {
    busy = false;
    render();
  }
}

async function refreshPosts() {
  const user = auth.currentUser;
  if (!user || loading) return;
  loading = true;
  try {
    const response = await call({action: 'list'});
    if (auth.currentUser !== user) return;
    posts = response.data.posts;
    render();
  } catch (error) {
    if (auth.currentUser === user) showError(error);
  } finally {
    loading = false;
  }
}

function actionButton(label, select, primary = false) {
  const button = document.createElement('button');
  button.type = 'button';
  button.textContent = label;
  button.disabled = busy;
  if (primary) button.className = 'primary';
  button.addEventListener('click', select);
  return button;
}

function render() {
  const user = auth.currentUser;
  const hasSlot = Boolean(user && matchId && slotExpiresAt > Date.now());
  const liveMatch = hasSlot && match?.expiresAt.toMillis() > Date.now() ? match : null;
  show('active', Boolean(liveMatch));
  show('compose', Boolean(user && !hasSlot));
  show('board', Boolean(user));
  show('install', liveMatch?.status === 'accepted' || liveMatch?.status === 'room');
  el('publish').querySelector('button').disabled = busy;

  if (liveMatch) {
    const owns = liveMatch.ownerUid === user.uid;
    const details = {
      open: '다른 사람이 참여를 요청하면 이 화면에서 수락할 수 있어요.',
      requested: owns ? '참여 요청이 왔어요.' : '초대글 작성자의 수락을 기다리고 있어요.',
      accepted: '매칭됐어요. 30분 안에 두 사람 모두 앱에서 통화 준비를 해 주세요.',
      room: '앱에서 통화방을 열 수 있어요.',
    };
    el('topic').textContent = liveMatch.topic;
    el('match-status').textContent = details[liveMatch.status];
    const controls = el('match-actions');
    controls.replaceChildren();
    if (owns && liveMatch.status === 'requested') {
      controls.append(
        actionButton('수락', () => perform('accept', {matchId}), true),
        actionButton('거절', () => perform('decline', {matchId})),
      );
    }
    if (liveMatch.status !== 'room') {
      controls.append(actionButton('초대 취소', () => perform('cancel', {matchId})));
    }
  }

  const items = posts.filter(post => !hasSlot || post.id !== matchId).map(post => {
    const li = document.createElement('li');
    const title = document.createElement('p');
    title.textContent = post.topic;
    li.append(title);
    if (!hasSlot) {
      li.append(actionButton('함께 통화하기', () => perform('request', {matchId: post.id})));
    }
    return li;
  });
  if (!items.length) {
    const empty = document.createElement('li');
    empty.textContent = '지금 참여할 수 있는 초대가 없어요.';
    items.push(empty);
  }
  el('posts').replaceChildren(...items);
}

el('google').addEventListener('click', async () => {
  status('');
  el('google').disabled = true;
  try {
    await signInWithPopup(auth, new GoogleAuthProvider());
  } catch (error) {
    showError(error);
  } finally {
    el('google').disabled = false;
  }
});
el('logout').addEventListener('click', () => signOut(auth).catch(showError));
el('publish').addEventListener('submit', event => {
  event.preventDefault();
  perform('publish', {topic: el('new-topic').value.trim()});
});

onAuthStateChanged(auth, user => {
  stopSlot();
  stopMatch();
  matchId = null;
  slotExpiresAt = 0;
  match = null;
  posts = [];
  show('login', !user);
  show('logout', Boolean(user));
  status('');
  render();
  if (!user) return;
  stopSlot = onSnapshot(doc(db, 'duo_web_slots', user.uid), slot => {
    const data = slot.data();
    slotExpiresAt = data?.expiresAt.toMillis() || 0;
    const id = slotExpiresAt > Date.now() ? data.matchId : null;
    if (id === matchId) {
      render();
      return;
    }
    stopMatch();
    matchId = id;
    match = null;
    if (id) {
      stopMatch = onSnapshot(doc(db, 'duo_web_matches', id), snapshot => {
        match = snapshot.data();
        render();
      }, error => {
        match = null;
        render();
        if (error.code !== 'permission-denied') showError(error);
      });
    }
    render();
    refreshPosts();
  }, showError);
  refreshPosts();
});
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) refreshPosts();
});
setInterval(() => {
  if (!document.hidden && auth.currentUser) refreshPosts();
}, 20000);
