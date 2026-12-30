"use strict";
const test=require("node:test"),assert=require("node:assert/strict");
const {toAzureWav,azureResult,requestAzure}=require("../pronunciation_azure");
function wav(){const b=Buffer.alloc(44+48000);b.write("RIFF"); b.writeUInt32LE(b.length-8,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(24000,24);b.writeUInt32LE(48000,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(b.length-44,40);for(let i=44;i<b.length;i+=2)b.writeInt16LE(1000,i);return b;}
const result={RecognitionStatus:"Success",NBest:[{PronScore:86,AccuracyScore:83,FluencyScore:90,CompletenessScore:100,Words:[{Word:"world",AccuracyScore:83,Phonemes:[{Phoneme:"w",AccuracyScore:80}]}]}]};
test("16 kHz WAV output length/header and stable signal",()=>{const b=toAzureWav(wav());assert.equal(b.length,32044);assert.equal(b.readUInt32LE(24),16000);assert.equal(b.readInt16LE(300),1000);});
test("scores must originate from provider and be valid",()=>{assert.equal(azureResult(result).overall,86);assert.equal(azureResult(result).words[0].phonemes[0].accuracy,80);assert.throws(()=>azureResult({RecognitionStatus:"Success",NBest:[{}]}));});
test("sends documented reference and audio, rejects malformed region",async()=>{const r=await requestAzure({key:"test",region:"koreacentral",take:{text:"world",wav:wav()},fetchImpl:async (url,opt)=>{assert.match(url,/koreacentral\.stt\.speech\.microsoft\.com/);assert.equal(JSON.parse(Buffer.from(opt.headers["Pronunciation-Assessment"],"base64")).ReferenceText,"world");assert.equal(opt.body.readUInt32LE(24),16000);return {ok:true,json:async()=>result}}});assert.equal(r.accuracy,83);await assert.rejects(()=>requestAzure({key:"test",region:"../bad",take:{}}));});

test("Korean requests use ko-KR with exact Korean reference; omitted locale remains English",async()=>{
 const check=async(locale,expected)=>requestAzure({key:"test",region:"koreacentral",take:{text:"안녕하세요",wav:wav(),locale},fetchImpl:async(url,opt)=>{
   assert.equal(new URL(url).searchParams.get("language"),expected);
   const payload=JSON.parse(Buffer.from(opt.headers["Pronunciation-Assessment"],"base64"));
   assert.equal(payload.ReferenceText,"안녕하세요");
   return {ok:true,json:async()=>({...result,NBest:[{...result.NBest[0],Words:[{Word:"안녕하세요",AccuracyScore:93}]}]})};
 }});
 assert.equal((await check("ko-KR","ko-KR")).words[0].accuracy,93);
 await check(undefined,"en-US");
 await assert.rejects(check("en-US&format=bad","en-US"),/invalid-locale/);
});

test("prosody is opt-in only for English non-letter requests",async()=>{
 const check=async(take,expected)=>requestAzure({key:"test",region:"koreacentral",take:{text:"Good morning.",wav:wav(),...take},fetchImpl:async(url,opt)=>{
   const payload=JSON.parse(Buffer.from(opt.headers["Pronunciation-Assessment"],"base64"));
   assert.equal(payload.EnableProsodyAssessment,expected);
   return {ok:true,json:async()=>result};
 }});
 await check({},undefined);
 await check({locale:"en-US",prosody:true},true);
 await check({locale:"ko-KR",prosody:true},undefined);
 await check({locale:"en-US",prosody:true,letter:true},undefined);
});
test("extracts Azure prosody, explicit word breaks and whole-utterance monotone",()=>{
 const raw={RecognitionStatus:"Success",NBest:[{PronScore:86,AccuracyScore:83,FluencyScore:90,CompletenessScore:100,ProsodyScore:71.4,Words:[
  {Word:"I",AccuracyScore:90,Feedback:{Prosody:{Intonation:{ErrorTypes:["Monotone"]}}}},
  {Word:"want",AccuracyScore:85,Feedback:{Prosody:{Break:{UnexpectedBreak:{Confidence:0.9},MissingBreak:{Confidence:0.1}}}}},
  {Word:"to",PronunciationAssessment:{AccuracyScore:91,Feedback:{Prosody:{Break:{MissingBreak:{Confidence:0.9}}}}}},
  {Word:"go",AccuracyScore:82,Feedback:{Prosody:{Break:{UnexpectedBreak:{Confidence:0.75}}}}},
  {Word:"home",AccuracyScore:92,Feedback:{Prosody:{Break:{UnexpectedBreak:{Confidence:0.9},MissingBreak:{Confidence:0.9}}}}}
 ]}]};
 const r=azureResult(raw);
 assert.equal(r.prosody,71.4);
 assert.equal(r.prosodyMonotone,true);
 assert.deepEqual(r.words.map(w=>w.breakBefore),[null,"unexpectedBreak","missingBreak",null,null]);
 assert.equal(azureResult(result).prosody,null);
 assert.equal(azureResult(result).prosodyMonotone,false);
});

test("the supported locales use their own recognition language without prosody",async()=>{
 for(const locale of ["ja-JP","zh-CN","es-ES","fr-FR","de-DE","pt-BR","ru-RU","vi-VN","th-TH","hi-IN","ar-SA","nl-NL"]){
  await requestAzure({key:"test",region:"koreacentral",take:{text:"example",wav:wav(),locale,prosody:true},fetchImpl:async(url,opt)=>{
   assert.equal(new URL(url).searchParams.get("language"),locale);
   assert.equal(JSON.parse(Buffer.from(opt.headers["Pronunciation-Assessment"],"base64")).EnableProsodyAssessment,undefined);
   return {ok:true,json:async()=>result};
  }});
 }
 await assert.rejects(()=>requestAzure({key:"test",region:"koreacentral",take:{text:"bad",wav:wav(),locale:"id-ID"}}),/invalid-locale/);
});

test("English requests IPA + spoken phoneme candidates, other locales retain baseline",async()=>{
 for(const locale of ["en-US","ko-KR","ja-JP"]){
  await requestAzure({key:"test",region:"koreacentral",take:{text:"world",wav:wav(),locale},fetchImpl:async(url,opt)=>{
   const p=JSON.parse(Buffer.from(opt.headers["Pronunciation-Assessment"],"base64"));
   assert.equal(p.PhonemeAlphabet,locale==="en-US"?"IPA":undefined);
   assert.equal(p.NBestPhonemeCount,locale==="en-US"?5:undefined);
   return {ok:true,json:async()=>result};
  }});
 }
});
test("only real sound scores and best ranked different candidate are returned",()=>{
 const raw={RecognitionStatus:"Success",NBest:[{PronScore:90,AccuracyScore:85,Words:[
  {Word:"world",AccuracyScore:80,Phonemes:[
   {Phoneme:"w",PronunciationAssessment:{AccuracyScore:95,NBestPhonemes:[{Phoneme:"w",Score:99}]}},
   {Phoneme:"r",PronunciationAssessment:{AccuracyScore:60,NBestPhonemes:[{Phoneme:"r",Score:60},{Phoneme:"l",Score:90}]}},
   {Phoneme:"d",AccuracyScore:null},
   {AccuracyScore:78}
  ]}
 ]}]};
 const ph=azureResult(raw).words[0].phonemes;
 assert.equal(ph.length,3);
 assert.deepEqual(ph[0],{phoneme:"w",position:1,accuracy:95,candidatePhoneme:null});
 assert.deepEqual(ph[1],{phoneme:"r",position:2,accuracy:60,candidatePhoneme:"l"});
 assert.deepEqual(ph[2],{phoneme:"",position:4,accuracy:78,candidatePhoneme:null});
});
