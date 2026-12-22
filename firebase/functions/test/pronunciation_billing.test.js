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
const run=(f,over={})=>runAssessment({db:f.db,uid:"test",id:"same",take,timestamp:()=>123,day:"2026-12-22",evaluate:async()=>score,...over});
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
