"use strict";
const test=require("node:test"), assert=require("node:assert/strict");
const {runAssessment,chargeSeconds}=require("../pronunciation_score");
function fake(balance=100){
  const docs=new Map([["users/test",{remainingTime:balance}]]);
  const ref=path=>({path,collection:n=>({doc:k=>ref(path+"/"+n+"/"+k)}),update:async data=>docs.set(path,{...docs.get(path),...data})});
  const db={doc:ref,runTransaction:async func=>{
    const changes=[];
    const result=await func({get:async r=>({exists:docs.has(r.path),data:()=>docs.get(r.path)}),
      set:(r,v,opts)=>changes.push(()=>docs.set(r.path,opts?.merge?{...docs.get(r.path),...v}:v)),
      update:(r,v)=>changes.push(()=>docs.set(r.path,{...docs.get(r.path),...v}))});
    changes.forEach(f=>f());return result;
  }};
  return {db,docs};
}
const take={wav:Buffer.alloc(44+24000*5),text:"Hello world"};
const score={overall:85,accuracy:78,words:[{word:"Hello",accuracy:90},{word:"world",accuracy:65}]};
const run=(f,over={})=>runAssessment({db:f.db,uid:"test",id:"same",take,timestamp:()=>123,now:120000,evaluate:async()=>score,...over});
test("2x exact WAV duration, rounding up once",()=>{
  assert.equal(chargeSeconds(take.wav),5);
  assert.equal(chargeSeconds(Buffer.alloc(44+48000*10)),20);
  assert.equal(chargeSeconds(Buffer.alloc(44+48002)),3);
});
test("success atomically charges and retries return score without charging twice",async()=>{
  const f=fake(); const first=await run(f);
  assert.equal(first.chargedSeconds,5);assert.equal(f.docs.get("users/test").remainingTime,95);
  const logs=[...f.docs.entries()].filter(([k])=>k.includes("/usage_logs/"));
  assert.equal(logs.length,1);assert.equal(logs[0][1].rate,2);
  let called=false; const retry=await run(f,{evaluate:async()=>{called=true;return score;}});
  assert.deepEqual(retry,first);assert.equal(called,false);assert.equal(f.docs.get("users/test").remainingTime,95);
  assert.ok(!JSON.stringify([...f.docs]).includes("Hello"));
});
test("provider failure does not charge; no duplicate or bogus score",async()=>{
  const f=fake();await assert.rejects(run(f,{evaluate:async()=>{throw Error("no-recognition");}}),{code:"invalid-argument"});
  assert.equal(f.docs.get("users/test").remainingTime,100);
  await assert.rejects(run(f),{code:"already-exists"});
  assert.equal(f.docs.get("users/test").remainingTime,100);
});
test("insufficient balance rejects before API and race after API does not debit",async()=>{
  const f=fake(4);let called=false;await assert.rejects(run(f,{evaluate:async()=>{called=true;return score;}}),{code:"failed-precondition"});
  assert.equal(called,false);
  const g=fake();await assert.rejects(run(g,{evaluate:async()=>{g.docs.set("users/test",{remainingTime:2});return score;}}),{code:"failed-precondition"});
  assert.equal(g.docs.get("users/test").remainingTime,2);
});

test("paid member requests are throttled per user and cached receipt returns the current balance",async()=>{
  const f=fake(1000);
  const a=await run(f);
  f.docs.get("users/test").remainingTime=700;
  assert.equal((await run(f)).remainingTime,700);
  for(let i=0;i<11;i++)await run(f,{id:"latest-"+i});
  let called=false;
  await assert.rejects(run(f,{id:"too-many",evaluate:async()=>{called=true;return score}}),{code:"resource-exhausted"});
  assert.equal(called,false);
  assert.equal((await run(f,{id:"new-minute",now:180000})).chargedSeconds,5);
});
test("a failed score releases the account guard without debit",async()=>{
  const f=fake();
  await assert.rejects(run(f,{evaluate:async()=>{throw Error("no-recognition")}}),{code:"invalid-argument"});
  assert.equal((await run(f,{id:"another"})).chargedSeconds,5);
  assert.equal(f.docs.get("users/test").remainingTime,95);
});
test("in-flight guard prevents duplicate parallel provider calls",async()=>{
  const f=fake();
  let finish;
  const first=run(f,{evaluate:()=>new Promise(r=>{finish=r})});
  while(!finish)await new Promise(r=>setImmediate(r));
  let called=false;
  await assert.rejects(run(f,{id:"second",evaluate:async()=>{called=true;return score}}),{code:"resource-exhausted"});
  assert.equal(called,false);
  finish(score);await first;
  assert.equal(f.docs.get("users/test").remainingTime,95);
});

test("Korean success uses exact same 2x debit and locale-bound receipt; failure is free",async()=>{
 const f=fake(), ko={...take,text:"가방",locale:"ko-KR"};
 const first=await run(f,{take:ko});
 assert.equal(first.chargedSeconds,5);
 assert.equal(f.docs.get("users/test").remainingTime,95);
 assert.equal((await run(f,{take:ko})).remainingTime,95);
 await assert.rejects(run(f,{take:{...ko,locale:"en-US"}}),{code:"already-exists"});
 assert.equal(f.docs.get("users/test").remainingTime,95);
 await assert.rejects(run(f,{id:"ko-fail",take:ko,evaluate:async()=>{throw Error("no-recognition")}}),{code:"invalid-argument"});
 assert.equal(f.docs.get("users/test").remainingTime,95);
 const logs=[...f.docs.entries()].filter(([k])=>k.includes("/usage_logs/"));
 assert.equal(logs.length,1);assert.equal(logs[0][1].locale,"ko-KR");
});

test("prosody keeps the two-times debit and protects existing receipt semantics",async()=>{
 const f=fake(), prosodyTake={...take,prosody:true};
 const extended={...score,prosody:76,fluency:80,completeness:100};
 const first=await run(f,{take:prosodyTake,evaluate:async()=>extended});
 assert.equal(first.chargedSeconds,5);
 assert.equal(first.prosody,76);
 assert.equal(f.docs.get("users/test").remainingTime,95);
 assert.deepEqual(await run(f,{take:prosodyTake}),first);
 await assert.rejects(run(f,{take:{...take,prosody:false}}),{code:"already-exists"});
 assert.equal(f.docs.get("users/test").remainingTime,95);
});

test("non-English locale binds receipts and uses the same two-times duration",async()=>{
 const f=fake(), fr={...take,text:"Bonjour",locale:"fr-FR"};
 const result=await run(f,{take:fr});
 assert.equal(result.chargedSeconds,5);
 assert.equal(f.docs.get("users/test").remainingTime,95);
 assert.deepEqual(await run(f,{take:fr}),result);
 await assert.rejects(run(f,{take:{...fr,locale:"ja-JP"}}),{code:"already-exists"});
 assert.equal(f.docs.get("users/test").remainingTime,95);
});
