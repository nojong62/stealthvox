"use strict";
const test=require("node:test"), assert=require("node:assert/strict");
const {issueCloudflareTurn}=require("../cloudflare_turn_provider");
const args={keyId:"test-key-ID",secret:"test-secret",uid:"synthetic-test-uid",now:()=>1000000};
test("valid credentials preserve app contract and hash identifier",async()=>{
 let obs;const r=await issueCloudflareTurn({...args,fetchImpl:async(url,opts)=>{obs={url,opts};return {status:201,json:async()=>({iceServers:[{urls:["stun:stun.cloudflare.com:3478"]},{urls:["turn:turn.cloudflare.com:3478?transport=udp","turns:turn.cloudflare.com:443?transport=tcp"],username:"test-u",credential:"test-c"}]})}}});
 assert.equal(r.expiresAt,1600);assert.equal(r.iceServers.length,2);assert.equal(r.iceServers[1].credential,"test-c");
 assert.equal(obs.opts.headers.Authorization,"Bearer test-secret");assert.equal(JSON.parse(obs.opts.body).customIdentifier.length,64);assert.ok(!obs.opts.body.includes(args.uid));
});
test("reject HTTP error",async()=>assert.rejects(issueCloudflareTurn({...args,fetchImpl:async()=>({status:403})}),/credentials_failed/));
test("reject missing or unauthorized relay",async()=>assert.rejects(issueCloudflareTurn({...args,fetchImpl:async()=>({status:201,json:async()=>({iceServers:[{urls:"turn:other.example:3478",username:"x",credential:"y"},{urls:"turn:turn.cloudflare.com:3478"}]})})}),/no_relay/));
test("reject invalid config",async()=>assert.rejects(issueCloudflareTurn({...args,secret:"",fetchImpl:async()=>{throw Error("should not call")}}),/configuration_invalid/));