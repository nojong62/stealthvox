"use strict";
// Supported scripted pronunciation-assessment locales (Microsoft Speech).
const SUPPORTED_AZURE_LOCALES=new Set(["ar-EG", "ar-SA", "ca-ES", "zh-HK", "zh-CN", "zh-TW", "da-DK", "nl-NL", "en-AU", "en-CA", "en-IN", "en-GB", "en-US", "fi-FI", "fr-CA", "fr-FR", "de-DE", "hi-IN", "it-IT", "ja-JP", "ko-KR", "ms-MY", "nb-NO", "pl-PL", "pt-BR", "pt-PT", "ru-RU", "es-MX", "es-ES", "sv-SE", "ta-IN", "th-TH", "vi-VN"]);
// Azure short-audio Pronunciation Assessment provider. Key and region are passed
// from the server only, never from the app. No automatic fallback to invented scores.
function toAzureWav(wav) {
  if(!Buffer.isBuffer(wav)||wav.length<44||wav.readUInt32LE(24)!==24000) throw Error("invalid-wav");
  const samples=(wav.length-44)/2, n=Math.floor(samples*2/3);
  const b=Buffer.alloc(44+n*2);wav.copy(b,0,0,44);
  b.writeUInt32LE(b.length-8,4);b.writeUInt32LE(16000,24);
  b.writeUInt32LE(32000,28);b.writeUInt32LE(n*2,40);
  // Band-limit to 7.2 kHz before rational 24->16 kHz sampling.
  const radius=16, cutoff=0.6;
  for(let j=0;j<n;j++){
    const x=j*1.5, center=Math.floor(x);let sum=0,weight=0;
    for(let k=center-radius+1;k<=center+radius;k++){
      const d=x-k;if(Math.abs(d)>=radius||k<0||k>=samples)continue;
      const t=Math.PI*d*cutoff;
      const sinc=Math.abs(t)<1e-9?1:Math.sin(t)/t;
      const w=cutoff*sinc*(0.5+0.5*Math.cos(Math.PI*d/radius));
      sum+=w*wav.readInt16LE(44+k*2);weight+=w;
    }
    b.writeInt16LE(Math.max(-32768,Math.min(32767,Math.round(sum/(weight||1)))),44+j*2);
  }
  return b;
}
function score(v){return typeof v==="number"&&Number.isFinite(v)&&v>=0&&v<=100?Math.round(v*10)/10:null;}
function azureResult(raw) {
  if(raw?.RecognitionStatus!=="Success") throw Error("no-recognition");
  const best=raw.NBest?.[0], p=best?.PronunciationAssessment||best;
  const overall=score(p?.PronScore), accuracy=score(p?.AccuracyScore);
  if(overall===null||accuracy===null) throw Error("no-assessment");
  const prosody=score(p.ProsodyScore);
  const words=Array.isArray(best.Words)?best.Words.slice(0,80):[];
  const feedback=w=>(w.PronunciationAssessment||w).Feedback?.Prosody??w.Feedback?.Prosody;
  const hasError=(x,t)=>Array.isArray(x?.ErrorTypes)&&x.ErrorTypes.includes(t);
  const prosodyMonotone=prosody!==null&&words.some(w=>{
    const a=w.PronunciationAssessment||w;
    return a.ErrorType==="Monotone"||hasError(feedback(w)?.Intonation,"Monotone");
  });
  return {provider:"Azure Speech",overall,accuracy,fluency:score(p.FluencyScore),
    completeness:score(p.CompletenessScore),prosody,prosodyMonotone, words:words.map((w,i)=>{
      const a=w.PronunciationAssessment||w;
      let breakBefore=null;
      const f=feedback(w)?.Break;
      if(prosody!==null&&i>0){
        const unexpected=a.ErrorType==="UnexpectedBreak"||hasError(f,"UnexpectedBreak")||
          (typeof f?.UnexpectedBreak?.Confidence==="number"&&f.UnexpectedBreak.Confidence>0.75);
        const missing=a.ErrorType==="MissingBreak"||hasError(f,"MissingBreak")||
          (typeof f?.MissingBreak?.Confidence==="number"&&f.MissingBreak.Confidence>0.75);
        if(unexpected&&!missing)breakBefore="unexpectedBreak";
        else if(missing&&!unexpected)breakBefore="missingBreak";
      }
      return {word:String(w.Word||"").slice(0,100),accuracy:score(a.AccuracyScore),breakBefore,
        errorType:String(a.ErrorType||"None").slice(0,40),
        phonemes:(Array.isArray(w.Phonemes)?w.Phonemes:[]).slice(0,50).map((ph,i)=>{
          const a=ph.PronunciationAssessment||ph;
          const phoneme=typeof ph.Phoneme==="string"?ph.Phoneme.slice(0,30):"";
          const candidates=a.NBestPhonemes??ph.NBestPhonemes;
          const ranked=(Array.isArray(candidates)?candidates:[])
            .filter(c=>typeof c?.Phoneme==="string"&&c.Phoneme.trim()&&score(c.Score)!==null)
            .sort((a,b)=>b.Score-a.Score);
          const top=ranked[0]?.Phoneme;
          return {phoneme,position:i+1,accuracy:score(a.AccuracyScore),
            candidatePhoneme:phoneme&&top&&top!==phoneme?top.slice(0,30):null};
        }).filter(ph=>ph.accuracy!==null)};
    })};
}
async function requestAzure({key,region,take,fetchImpl=fetch}) {
  if(!key||typeof region!=="string"||!/^[a-z0-9]{4,30}$/.test(region)) throw Error("not-configured");
  const locale=take.locale??"en-US";
  if(!SUPPORTED_AZURE_LOCALES.has(locale))throw Error("invalid-locale");
  const b=toAzureWav(take.wav);
  const params=Buffer.from(JSON.stringify({ReferenceText:take.text,GradingSystem:"HundredMark",
    Granularity:"Phoneme",Dimension:"Comprehensive",EnableMiscue:true,
    ...(locale==="en-US"&&{PhonemeAlphabet:"IPA",NBestPhonemeCount:5}),
    ...(locale==="en-US"&&!take.letter&&take.prosody===true&&{EnableProsodyAssessment:true})})).toString("base64");
  const response=await fetchImpl("https://"+region+".stt.speech.microsoft.com/speech/recognition/conversation/cognitiveservices/v1?language="+locale+"&format=detailed",{
    method:"POST",headers:{"Ocp-Apim-Subscription-Key":key,"Content-Type":"audio/wav; codecs=audio/pcm; samplerate=16000","Pronunciation-Assessment":params,"Accept":"application/json"},
    body:b,signal:AbortSignal.timeout(35000)});
  if(!response.ok)throw Error("provider-"+response.status);
  return azureResult(await response.json());
}
module.exports={toAzureWav,azureResult,requestAzure,SUPPORTED_AZURE_LOCALES};
