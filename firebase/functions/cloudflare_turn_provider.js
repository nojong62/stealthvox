"use strict";
// Local candidate only: no real key and no production changes.
const { createHash } = require("node:crypto");
async function issueCloudflareTurn({keyId, secret, uid, fetchImpl=globalThis.fetch, now=Date.now, ttl=600}) {
  if (typeof keyId!=="string" || !/^[A-Za-z0-9_-]{8,128}$/.test(keyId) || typeof secret!=="string" || !secret || typeof uid!=="string" || !uid || !Number.isInteger(ttl) || ttl<60 || ttl>7200) throw Error("cloudflare_turn_configuration_invalid");
  const start=now();
  const res=await fetchImpl("https://rtc.live.cloudflare.com/v1/turn/keys/"+encodeURIComponent(keyId)+"/credentials/generate-ice-servers",{
    method:"POST", headers:{Authorization:"Bearer "+secret,"Content-Type":"application/json"},
    body:JSON.stringify({ttl,customIdentifier:createHash("sha256").update(uid).digest("hex")}), signal:AbortSignal.timeout(4000)
  });
  if(!res || res.status!==201) throw Error("cloudflare_turn_credentials_failed");
  const data=await res.json();
  if(!Array.isArray(data?.iceServers)) throw Error("cloudflare_turn_response_invalid");
  const iceServers=[];
  for(const entry of data.iceServers){
    const urls=(Array.isArray(entry?.urls)?entry.urls:[entry?.urls]).filter(url=>typeof url==="string" && /^(stun:stun\.cloudflare\.com|turns?:turn\.cloudflare\.com)(?::\d+)?(?:\?transport=(?:udp|tcp))?$/.test(url));
    if(!urls.length) continue;
    const turn=urls.some(url=>/^turns?:/.test(url));
    if(turn && (typeof entry.username!=="string" || !entry.username || typeof entry.credential!=="string" || !entry.credential)) continue;
    iceServers.push(turn?{urls,username:entry.username,credential:entry.credential}:{urls});
  }
  if(!iceServers.some(e=>e.urls.some(u=>/^turns?:/.test(u)))) throw Error("cloudflare_turn_no_relay");
  return {iceServers,expiresAt:Math.floor(start/1000)+ttl};
}
module.exports={issueCloudflareTurn};