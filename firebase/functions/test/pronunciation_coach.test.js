"use strict";
const test=require("node:test"), assert=require("node:assert/strict");
const {parseTake,parseCoach,requestCoach}=require("../pronunciation_coach");
function wav(){const b=Buffer.alloc(44+4800);b.write("RIFF");b.writeUInt32LE(b.length-8,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(24000,24);b.writeUInt32LE(48000,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(b.length-44,40);for(let i=44;i<b.length;i+=2)b.writeInt16LE(1000,i);return b;}
test("valid recording and text; rejects malformed and silence",()=>{const b=wav(); assert.equal(parseTake({reference:"World",wav:b.toString("base64")}).wav.length,b.length);assert.throws(()=>parseTake({reference:"World",wav:"AAAA"}));b.fill(0,44);assert.throws(()=>parseTake({reference:"World",wav:b.toString("base64")}));});
test("coach uses audio, returns verified structured feedback, no fabricated score",async()=>{const take=parseTake({reference:"World",wav:wav().toString("base64")});const result=await requestCoach({key:"test",take,fetchImpl:async (url,opt)=>{const b=JSON.parse(opt.body);assert.equal(b.contents[0].parts[1].inlineData.mimeType,"audio/wav");return {ok:true,json:async()=>({candidates:[{content:{parts:[{text:JSON.stringify({hasSpeech:true,feedback:"연습하세요."})}]}}]})};}});assert.deepEqual(result,{hasSpeech:true,feedback:"연습하세요."});assert.throws(()=>parseCoach({}));});

test("assessment locale is explicitly whitelisted and legacy requests default to English",()=>{
 const data={reference:"안녕하세요",wav:wav().toString("base64")};
 assert.equal(parseTake(data).locale,"en-US");
 assert.equal(parseTake({...data,locale:"ko-KR"}).locale,"ko-KR");
 assert.throws(()=>parseTake({...data,locale:"other"}),/invalid-locale/);
});

test("only new English non-letter assessments opt in to prosody",()=>{
 const data={reference:"Good morning",wav:wav().toString("base64")};
 assert.equal(parseTake(data).prosody,false);
 assert.equal(parseTake({...data,prosody:true}).prosody,true);
 assert.equal(parseTake({...data,locale:"ko-KR",prosody:true}).prosody,false);
 assert.equal(parseTake({...data,letter:true,prosody:true}).prosody,false);
});

test("supported multilingual take is accepted and never requests prosody outside en-US",()=>{
 const data={reference:"Bonjour",wav:wav().toString("base64"),prosody:true};
 assert.equal(parseTake({...data,locale:"fr-FR"}).locale,"fr-FR");
 assert.equal(parseTake({...data,locale:"fr-FR"}).prosody,false);
 assert.throws(()=>parseTake({...data,locale:"id-ID"}),/invalid-locale/);
});
