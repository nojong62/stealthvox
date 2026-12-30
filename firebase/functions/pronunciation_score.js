"use strict";
const {onCall,HttpsError}=require("firebase-functions/v2/https");
const {defineSecret}=require("firebase-functions/params");
const {parseTake}=require("./pronunciation_coach");
const {requestAzure}=require("./pronunciation_azure");
const {effectiveSignInProvider,isRealMemberProvider}=require("./member_registry");
const {usageLogDocumentId}=require("./usage_log");
const crypto=require("crypto");
const azureKey=defineSecret("AZURE_SPEECH_KEY");
const chargeSeconds=wav=>Math.ceil((wav.length-44)/24000);
const balanceOf=data=>typeof data?.remainingTime==="number"&&Number.isFinite(data.remainingTime)?Math.max(0,Math.floor(data.remainingTime)):0;
// No audio or plaintext reference/result is persisted. The exact same take can
// recover its encrypted receipt after a lost response without a second debit.
function receiptKey(take,uid,id){
  const hash=crypto.createHash("sha256").update(uid+":"+id+"\0").update(take.text).update("\0");
  // Preserve already-issued English receipts while binding new Korean receipts to the locale.
  if(take.locale&&take.locale!=="en-US")hash.update(take.locale+"\0");
  if(take.prosody===true)hash.update("prosody\0");
  return hash.update(take.wav).digest();
}
function sealReceipt(key,result){
  const iv=crypto.randomBytes(12), c=crypto.createCipheriv("aes-256-gcm",key,iv);
  const body=Buffer.concat([c.update(JSON.stringify(result)),c.final()]);
  return Buffer.concat([iv,c.getAuthTag(),body]).toString("base64");
}
function openReceipt(key,receipt){
  const b=Buffer.from(receipt,"base64"), d=crypto.createDecipheriv("aes-256-gcm",key,b.subarray(0,12));
  d.setAuthTag(b.subarray(12,28));
  return JSON.parse(Buffer.concat([d.update(b.subarray(28)),d.final()]).toString("utf8"));
}
async function runAssessment({db,uid,id,take,evaluate,timestamp,now=Date.now()}) {
  const seconds=chargeSeconds(take.wav);
  const user=db.doc("users/"+uid);
  const guard=db.doc("pronunciation_guards/"+uid);
  const minute=Math.floor(now/60000);
  // At most one call in flight for each account; throttling protects paid API
  // usage including recordings rejected by the provider. No global pilot cap.
  const marker=db.doc("pronunciation_requests/"+crypto.createHash("sha256").update(uid+":"+id).digest("hex"));
  const log=user.collection("usage_logs").doc(usageLogDocumentId(uid,"pronunciation_"+id));
  const key=receiptKey(take,uid,id);
  const cached=await db.runTransaction(async tx=>{
    const [u,d,m]=await Promise.all([tx.get(user),tx.get(guard),tx.get(marker)]);
    if(m.exists){
      const previous=m.data();
      if(previous.status==="charged"&&previous.receipt){
        try{return {...openReceipt(key,previous.receipt),remainingTime:balanceOf(u.data())}}catch{}
      }
      throw new HttpsError("already-exists","Already submitted.",{chargedSeconds:previous.chargedSeconds||0,status:previous.status});
    }
    if(balanceOf(u.data())<seconds)throw new HttpsError("failed-precondition","Insufficient balance.");
    const state=d.data()||{};
    if(state.inFlightUntil>now)throw new HttpsError("resource-exhausted","Another assessment is running. Retry shortly.");
    const n=state.minute===minute?Number(state.attempts)||0:0;
    if(n>=12)throw new HttpsError("resource-exhausted","Too many assessments. Retry shortly.");
    tx.set(guard,{minute,attempts:n+1,inFlightUntil:now+65000,requestId:id});
    tx.set(marker,{status:"pending",chargedSeconds:0,at:timestamp()});
    return null;
  });
  if(cached)return cached;
  let score;
  try{
    score=await evaluate(take);
    if(!Number.isFinite(score?.overall)||!Number.isFinite(score?.accuracy))throw Error("no-assessment");
  }catch(e){
    await db.runTransaction(async tx=>{
      const g=await tx.get(guard);
      tx.update(marker,{status:"failed"});
      if(g.data()?.requestId===id)tx.update(guard,{inFlightUntil:0});
    }).catch(()=>{});
    console.warn("pronunciation score provider failed",{category:/^provider-\d+$/.test(e.message)?e.message:"invalid-or-timeout"});
    if(e.message==="no-recognition")throw new HttpsError("invalid-argument","Speech not recognized.");
    throw new HttpsError("unavailable","Speech assessment unavailable. No time charged.");
  }
  const remainingTime=await db.runTransaction(async tx=>{
    const [u,m,g]=await Promise.all([tx.get(user),tx.get(marker),tx.get(guard)]);
    if(m.data()?.status!=="pending")throw new HttpsError("already-exists","Already submitted.");
    if(g.data()?.requestId===id)tx.update(guard,{inFlightUntil:0});
    const before=balanceOf(u.data());
    if(before<seconds){
      tx.update(marker,{status:"failed"});
      return null;
    }
    const after=before-seconds;
    tx.update(user,{remainingTime:after});
    tx.set(log,{created_at:timestamp(),mode:"pronunciation",rate:2,seconds_used:seconds,
      actual_seconds:Math.ceil((take.wav.length-44)/48000),locale:take.locale??"en-US",room_id:"",session_id:"",
      request_id:"pronunciation_"+id,before_seconds:before,after_seconds:after});
    tx.update(marker,{status:"charged",chargedSeconds:seconds,completedAt:timestamp(),receipt:sealReceipt(key,{...score,chargedSeconds:seconds,remainingTime:after})});
    return after;
  });
  if(remainingTime===null)throw new HttpsError("failed-precondition","Insufficient balance. No time charged.");
  return {...score,chargedSeconds:seconds,remainingTime};
}
function createPronunciationScore(admin) {
  return onCall({region:"asia-northeast3",enforceAppCheck:true,secrets:[azureKey],timeoutSeconds:60,maxInstances:2,concurrency:8},async request=>{
    const auth=request.auth;
    if(!auth?.uid||!isRealMemberProvider(effectiveSignInProvider(auth.token)))throw new HttpsError("unauthenticated","Member login required.");
    if(request.data?.billingVersion!==2)throw new HttpsError("failed-precondition","Update required.");
    const db=admin.firestore(),flags=(await db.doc("user_flags/"+auth.uid).get()).data()||{};
    if(flags.blocked===true)throw new HttpsError("permission-denied","Account blocked.");
    let take;try{take=parseTake(request.data)}catch{throw new HttpsError("invalid-argument","Record 0.1-20 seconds of clear audio.");}
    const id=request.data.requestId;
    if(typeof id!=="string"||!/^[a-f0-9-]{36}$/.test(id))throw new HttpsError("invalid-argument","Invalid request ID.");
    const key=azureKey.value();if(!key)throw new HttpsError("unavailable","Speech resource not configured.");
    return runAssessment({db,uid:auth.uid,id,take,
      timestamp:()=>admin.firestore.FieldValue.serverTimestamp(),
      evaluate:t=>requestAzure({key,region:"koreacentral",take:t})});
  });
}
module.exports={createPronunciationScore,runAssessment,chargeSeconds};
