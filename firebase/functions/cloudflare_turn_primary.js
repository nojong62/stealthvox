'use strict';
const {issueCloudflareTurn}=require('./cloudflare_turn_provider');
async function issuePrimary({raw,uid,issue=issueCloudflareTurn,log=console}){let key;try{key=JSON.parse(raw);if(!key||typeof key.keyId!=='string'||typeof key.secret!=='string'||!key.keyId||!key.secret)throw Error('invalid config')}catch(_){log.error('SV_TURN_PRIMARY config_unavailable');throw Error('turn_unavailable')}
try{const response=await issue({keyId:key.keyId,secret:key.secret,uid,ttl:600});log.info('SV_TURN_PRIMARY provider=cloudflare iceServers='+response.iceServers.length);return response}catch(_){log.warn('SV_TURN_PRIMARY cloudflare_unavailable');throw Error('turn_unavailable')}}
module.exports={issuePrimary};