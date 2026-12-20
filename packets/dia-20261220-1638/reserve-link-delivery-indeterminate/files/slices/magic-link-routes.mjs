import { canonicalEmail, keyedDigest, randomKey, reserveLink, consumeLink } from './magic-link-core.mjs';
const encoder = new TextEncoder();
const decoder = new TextDecoder();
const CODE_OK = code => typeof code === 'string' && Array.from(code).length === 4 && !/[\p{Cc}\p{Cf}]/u.test(code);
const NEW_CODE_OK=code=>CODE_OK(code) && [/\p{Ll}/u,/\p{Lu}/u,/\p{Nd}/u,/[^\p{L}\p{N}\p{Z}\p{C}]/u].every(kind=>kind.test(code));
const reply = (body, status=200) => Response.json(body, {status,headers:{'Cache-Control':'no-store'}});
export const magicEnabled = env => env.MAGIC_LINK_ENABLED === 'true';
function configured(env) {
    return env.AUTH_REGISTRY && env.AUTH_ADDRESS_KEY && env.AUTH_INDEX_SECRET && env.MAIL_SERVICE && env.MAIL_ENQUEUE_KEY && Number.isSafeInteger(Number(env.AUTH_MAIL_DAY_CAP)) && Number(env.AUTH_MAIL_DAY_CAP)>0;
}
async function registry(env, action, body) {
    const stub = env.AUTH_REGISTRY.get(env.AUTH_REGISTRY.idFromName('authority-v1'));
    const r = await stub.fetch(new Request(`https://authority${action}`,{method:'POST',body:JSON.stringify({...body,now:Date.now()})}));
    if (!r.ok) throw new Error('authority unavailable');
    return r.json();
}
async function addressKey(env) {
    const bytes = Uint8Array.from(atob(env.AUTH_ADDRESS_KEY),c=>c.charCodeAt(0));
    return crypto.subtle.importKey('raw',bytes,'AES-GCM',false,['encrypt','decrypt']);
}
async function sealDescriptor(env, descriptor) {
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const ct = new Uint8Array(await crypto.subtle.encrypt({name:'AES-GCM',iv,additionalData:encoder.encode('middots-identity-v1')},await addressKey(env),encoder.encode(JSON.stringify(descriptor))));
    const bytes = new Uint8Array(iv.length+ct.length); bytes.set(iv); bytes.set(ct,12);
    return btoa(String.fromCharCode(...bytes));
}
async function openDescriptor(env, sealed) {
    const bytes = Uint8Array.from(atob(sealed),c=>c.charCodeAt(0));
    const plain = await crypto.subtle.decrypt({name:'AES-GCM',iv:bytes.slice(0,12),additionalData:encoder.encode('middots-identity-v1')},await addressKey(env),bytes.slice(12));
    return JSON.parse(decoder.decode(plain));
}
function sessionId(req) {
    const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer /,'');
    return /^ml1\.[A-Za-z0-9_-]{43}$/.test(token) ? token.slice(4) : null;
}

/* v3 5.5, main's decision of 2026-12-11: the registry is the single authority for wipe state and content
 * generation, and the host reads it at write time. A generation carried by a session or a header is a CLAIM:
 * if it is not the registry's value the write is refused. An unreadable registry refuses the write too, and
 * says so in the log - a blocked write comes back, a write into a deleted account does not. */
export async function admitWrite(env, d, generation) {
    const accountId = d && d.accountId;
    if (!accountId) return { allow: false, reason: 'no-account' };
    const claimed = generation ?? d.generation ?? null;
    let verdict;
    try { verdict = await registry(env, '/gate-admit', { accountId, generation: claimed }); }
    catch { return { allow: false, reason: 'authority-unavailable' }; }
    if (verdict.allow) return { allow: true, generation: verdict.generation };
    return { allow: false, reason: verdict.state === 'idle' ? 'stale-generation' : verdict.state, generation: verdict.generation };
}
export async function gateBegin(env, accountId, actorAccountId = accountId) { return registry(env, '/gate-begin', { accountId, actorAccountId }); }
/* The operator exit from 'recovering'. Reached only through the admin path (the Worker checks isAdmin before it
 * calls this), never through a session route, and it carries a reason that is recorded with the generation it
 * moved. */
export async function gateForceOpen(env, accountId, reason) { return registry(env, '/gate-begin', { accountId, force: true, actor: 'operator', reason }); }
export async function gateComplete(env, accountId, ok) { return registry(env, '/gate-complete', { accountId, ok: ok === true }); }
export async function magicDevice(env, req) {
    if (!configured(env)) return null;
    const session = sessionId(req);
    if (!session) return null;
    const p = await registry(env,'/session',{session:await keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',session)});
    if (!p) return null;
    // A legacy-style wipe in progress on this bucket revokes every session, including registry ones.
    if (await env.SYNC.get(`b:${p.id}:wiping`) !== null) return null;
    const descriptor = await openDescriptor(env,p.sealed);
    const raw = Uint8Array.from(atob(descriptor.dataKey),c=>c.charCodeAt(0));
    /* accountId is the fence identity (v3 section 2); profileId is storage routing only. Null when the
     * registry has not backfilled this profile yet, so a caller that needs the fence fails closed. */
    return {bucket:p.id,key:await crypto.subtle.importKey('raw',raw,'AES-GCM',false,['encrypt','decrypt']),magic:true,profileId:p.id,accountId:p.accountId ?? null,generation:p.generation ?? 0,emailKey:p.email,codeDigest:p.code,descriptor,session,admin:!!p.admin};
}
async function digestCode(env, code) { return keyedDigest(env.AUTH_INDEX_SECRET,'code-index-v1',code); }
/* Whitelisted so nothing from the request can ride into the log: an unknown reason becomes 'other'. */
const DELIVERY_REASONS = new Set(['delivery indeterminate','state indeterminate','unavailable','occupied','exhausted','expired','budget']);
export function deliveryOutcomeLine(purpose, reason) {
    const why = DELIVERY_REASONS.has(reason) ? String(reason).replace(/ /g,'-') : 'other';
    const what = ['register','recover','rekey','wipe','email-old','email-new','verify'].includes(purpose) ? purpose : 'unknown';
    return JSON.stringify({event:'magic-link-not-delivered',purpose:what,reason:why});
}
async function mail(env, path, body) {
    const r = await env.MAIL_SERVICE.fetch(new Request(`https://mail${path}`,{method:'POST',headers:{Authorization:`Bearer ${env.MAIL_ENQUEUE_KEY}`,'Content-Type':'application/json'},body:JSON.stringify(body)}));
    if (!r.ok) throw new Error('mail unavailable');
    return r.json();
}
async function start(env, req, purpose, body) {
    const {code} = body;
    const anchored=['rekey','wipe','email-old'].includes(purpose);
    const current=anchored?await magicDevice(env,req):null;
    if(anchored&&!current)return reply({error:'not joined'},401);
    const input=['wipe','email-old'].includes(purpose)?current.descriptor.email:body.email;
    const email = canonicalEmail(input);
    if(env.E2E_FIXTURE==='true' && (env.E2E_RECIPIENT!=='enk2xg@mail.instinct.com' || email!==env.E2E_RECIPIENT))return reply({error:'test recipient rejected'},403);
    /* The gate is "was a code supplied", not "which purpose": a code that arrives on any of these routes
       becomes a credential (register and wipe set one; recover/rekey write it as the next code at
       magic-link-registry.mjs:228-230), so it must pass the four-class rule wherever it arrives. Recover and
       rekey may arrive with NO code at all - registry:218-223: they run on email alone, the click issues a
       session on the existing profile with its code intact - and that path is untouched here. email-old is
       excluded because its code verifies an existing one instead of becoming a new credential. */
    const codeIsCredential = purpose === 'register' || purpose === 'wipe' || (typeof code === 'string' && code.length > 0);
    if ((codeIsCredential && !NEW_CODE_OK(code)) || !email) return reply({error:'check code and email'},400);
    const source = req.headers.get('CF-Connecting-IP') ?? 'unknown';
    const emailKey = await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',email);
    const sourceKey = await keyedDigest(env.AUTH_INDEX_SECRET,'source-v1',source);
    const id = `p_${randomKey()}`;
    const dataKey = btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32))));
    const sealed = await sealDescriptor(env,{email,dataKey});
    const prepared = await registry(env,'/prepare',{id,code:code?await digestCode(env,code):null,email:emailKey,source:sourceKey,sealed,purpose,profileId:current?.profileId});
    /* A register for an address that already has an active profile is the one case where the person asked for a
       mail and none would be sent: /prepare used to refuse before any enqueue, so the uniform 200 below was the
       whole answer and the mail never existed. Now /prepare hands back that profile (existing:true) on the SAME
       reservation, and the route sends it the sign-in link the recover route issues. One attempt, one budget
       slot; a free address still takes the register path unchanged, and the answer stays uniform. */
    const sendAs = prepared.ok ? (prepared.existing === true ? 'recover' : purpose) : null;
    if (sendAs) {
        const store = {
            reserve:async v=>{
                const reserved=await registry(env,'/reserve',v);
                if(reserved.reserved)await registry(env,'/queued',{digest:v.digest,receipt:{id:v.digest}});
                return reserved;
            },
            // Queue acceptance isn't provider acceptance. Only reconcile at click
            // after mail service reports accepted, then activate the token.
            markSent:({digest,receipt})=>registry(env,'/queued',{digest,receipt}),
        };
        const chosen = prepared;
        const outcome = await reserveLink({store,secret:env.AUTH_INDEX_SECRET,address:email,source,purpose:sendAs,linkOrigin:env.E2E_FIXTURE==='true'?env.E2E_ORIGIN:undefined,profileId:chosen.profileId,reservationId:chosen.reservationId ?? null,now:Date.now(),limits:{address:3,source:8,global:Number(env.AUTH_MAIL_DAY_CAP)},deliver:async v=> {
            const queued = await mail(env,'/enqueue',{id:v.id,kind:sendAs,recipient:v.email,url:v.url,expiresAt:v.expiresAt,...(env.E2E_FIXTURE==='true'?{test:true}:{})});
            if (queued.id !== v.id) throw new Error('mail receipt mismatch');
            return {id:queued.id};
        }});
        /* The client answer below is uniform on purpose, so a delivery that never happened looks exactly like one
           that did: 200 {checkMail:true} is not evidence the job was accepted. That blindness is what hid the e2e
           mail drop on 2026-12-11, so the outcome is written server-side. Reason only - never the address, the
           link, the job id or the body. */
        if (!outcome || outcome.accepted !== true) {
            /* Two records, not one: the log line for a reader, and a stored row for the weeks when nobody is reading
               logs. Neither may be assumed - the row is written through the same registry the decision came from. */
            console.log(deliveryOutcomeLine(sendAs, outcome && outcome.reason));
            await registry(env,'/delivery-outcome',{purpose:sendAs,reason:(outcome && outcome.reason) || 'unavailable'}).catch(()=>{});
        }
    }
    // Same result for unknown, occupied, exhausted and provider-indeterminate.
    return reply({checkMail:true});
}
export async function magicRoute(req,env,path) {
    if (!magicEnabled(env)) return reply({error:'email flow not enabled'},503);
    if (!configured(env)) return reply({error:'email flow unavailable'},503);
    if (req.method !== 'POST') return reply({error:'method'},405);
    // Enforce actual streamed byte cap, not just Content-Length.
    if(Number(req.headers.get('content-length')||0)>2048)return reply({error:'too large'},413);
    const reader=req.body?.getReader();
    if(!reader)return reply({error:'bad request'},400);
    const chunks=[];let size=0;
    for(;;){const {done,value}=await reader.read();if(done)break;size+=value.length;if(size>2048){await reader.cancel();return reply({error:'too large'},413);}chunks.push(value);}
    const bytes=new Uint8Array(size);let offset=0;for(const c of chunks){bytes.set(c,offset);offset+=c.length;}
    let body;
    try { body=JSON.parse(decoder.decode(bytes)); } catch { return reply({error:'bad request'},400); }
    if (!body || typeof body!=='object' || Array.isArray(body)) return reply({error:'bad request'},400);
    try {
        const purpose = {'/auth/register':'register','/auth/recover':'recover','/auth/rekey':'rekey','/auth/wipe':'wipe','/auth/email-old':'email-old'}[path];
        if (purpose) return await start(env,req,purpose,body);
        if(path==='/auth/email/start')return await startBinding(env,req,body);
        if (path === '/auth/consume') {
            const key = body.key;
            if (typeof key!=='string' || !/^[A-Za-z0-9_-]{43}$/.test(key)) return reply({error:'link expired or used'},400);
            const digest = await keyedDigest(env.AUTH_INDEX_SECRET,'magic-link-v1',key);
            const delivery = await registry(env,'/delivery',{digest});
            if (!delivery) return reply({error:'link expired or used'},400);
            if (!delivery.sent) {
                const id=delivery.receipt.provider?.id;
                if (!id) return reply({error:'mail pending'},503);
                const status=await mail(env,'/status',{id});
                if (status.id!==id || status.status!=='accepted') return reply({error:'mail pending'},503);
                await registry(env,'/sent',{digest,receipt:{id}});
            }
            const session=randomKey();
            const sessionDigest=await keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',session);
            const store={consume:v=>registry(env,'/consume',{...v,session:sessionDigest})};
            const result=await consumeLink({store,secret:env.AUTH_INDEX_SECRET,key,now:Date.now()});
            if(result?.purpose==='verify')return reply({purpose:'verify',verified:true});
            if(result && ['wipe','email-old','email-new'].includes(result.purpose)){
                const grant=`wg1.${session}`;
                if(result.purpose==='email-new'){
                    const g=await readGrant(env,grant);
                    if(!g||g.purpose!=='email-rebind')return reply({error:'link expired or used'},400);
                    const old=await openDescriptor(env,g.sealed);
                    const pending=await registry(env,'/pending-address',{grant:g.digest});
                    if(!pending)return reply({error:'link expired or used'},400);
                    const next=await openDescriptor(env,pending.sealed);
                    const changed=await registry(env,'/rebind',{grant:g.digest,email:g.payload,sealed:await sealDescriptor(env,{...old,email:next.email})});
                    if(!changed.ok)return reply({error:'link expired or used'},400);
                    return reply({purpose:'email-new',changed:true});
                }
                return reply({purpose:result.purpose,grant});
            }
            return result ? reply({token:`ml1.${session}`,created:result.purpose==='register',admin:false}) : reply({error:'link expired or used'},400);
        }
        if (path === '/auth/receipt') {
            if(typeof body.grant!=='string'||!/^wg1\.[A-Za-z0-9_-]{43}$/.test(body.grant))return reply({error:'bad request'},400);
            const grant=await keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',body.grant.slice(4));
            const receipt=await registry(env,'/receipt',{grant});
            if(receipt?.applied===true)return reply({applied:true,at:receipt.at,admin:receipt.admin===true});
            return reply({applied:false,status:'unknown'},404);
        }
        if (path === '/auth/login') {
            /* How many characters arrived, not only that the count was wrong: the same body shape the worker's own
             * join answers with (worker.ts:185), because a code pasted with a space or one character short refuses
             * exactly like a typo. This is the live path whenever magic is on, which it is in production - measured
             * 20 Dec: POST /join {"code":"abc"} answered from this line and the worker's own check never ran. */
            if (!CODE_OK(body.code)) {
                const codeLength = Array.from(typeof body.code === 'string' ? body.code : '').length;
                return reply({ error: `a code is exactly 4 characters (got ${codeLength})`, reason: 'code-length', codeLength }, 400);
            }
            const source=await keyedDigest(env.AUTH_INDEX_SECRET,'source-v1',req.headers.get('CF-Connecting-IP')??'unknown');
            const session=randomKey();
            const result=await registry(env,'/login',{code:await digestCode(env,body.code),source,session:await keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',session)});
            if (result?.locked) return reply({error:'locked',retryInSeconds:86400},429);
            if(result && ['wipe','email-old','email-new'].includes(result.purpose)){
                const grant=`wg1.${session}`;
                if(result.purpose==='email-new'){
                    const g=await readGrant(env,grant);
                    if(!g||g.purpose!=='email-rebind')return reply({error:'link expired or used'},400);
                    const old=await openDescriptor(env,g.sealed);
                    const pending=await registry(env,'/pending-address',{grant:g.digest});
                    if(!pending)return reply({error:'link expired or used'},400);
                    const next=await openDescriptor(env,pending.sealed);
                    const changed=await registry(env,'/rebind',{grant:g.digest,email:g.payload,sealed:await sealDescriptor(env,{...old,email:next.email})});
                    if(!changed.ok)return reply({error:'link expired or used'},400);
                    return reply({purpose:'email-new',changed:true});
                }
                return reply({purpose:result.purpose,grant});
            }
            /* A code the registry does not know is named too: without a word the page can only say "no", and the
             * owner cannot tell a typo from a profile that was never created (measured 20 Dec: POST /join zzzz
             * answered {"exists":false} with no reason while three characters carried one). */
            return result ? reply({token:`ml1.${session}`,created:false,admin:false}) : reply({exists:false,reason:'code-unknown'},404);
        }
        return reply({error:'not found'},404);
    } catch { return reply({error:'email flow unavailable'},503); }
}
async function readGrant(env,token){
    if(typeof token!=='string'||!/^wg1\.[A-Za-z0-9_-]{43}$/.test(token))return null;
    const digest=await keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',token.slice(4));
    const g=await registry(env,'/grant',{grant:digest});
    return g?{...g,digest}:null;
}
async function gone(env,email){
    const id=await keyedDigest(env.AUTH_INDEX_SECRET,'notice-v1',randomKey());
    return mail(env,'/enqueue',{id,kind:'gone',recipient:email,url:null,expiresAt:Date.now()+600000});
}
async function startBinding(env,req,body){
    const g=await readGrant(env,(req.headers.get('Authorization')??'').replace(/^Bearer /,''));
    if(!g||g.purpose!=='email-bind')return reply({error:'link expired or used'},403);
    const email=canonicalEmail(body.email);
    if(!email)return reply({error:'check email'},400);
    const emailKey=await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',email);
    const old=await openDescriptor(env,g.sealed);
    const staged=await registry(env,'/bind-pending',{grant:g.digest,profileId:g.profileId,email:emailKey,sealed:await sealDescriptor(env,{...old,email})});
    let queued=null;
    if(staged.ok){
        const source=req.headers.get('CF-Connecting-IP')??'unknown';
        const store={reserve:v=>registry(env,'/reserve',v),markSent:v=>registry(env,'/queued',v)};
        queued=await reserveLink({store,secret:env.AUTH_INDEX_SECRET,address:email,source,purpose:'email-new',profileId:g.profileId,now:Date.now(),limits:{address:3,source:8,global:Number(env.AUTH_MAIL_DAY_CAP)},deliver:async v=>{
            const q=await mail(env,'/enqueue',{id:v.id,kind:'email-new',recipient:email,url:v.url,expiresAt:v.expiresAt});
            if(q.id!==v.id)throw Error('mail receipt mismatch');return {id:q.id};
        }});
    }
    /* Only a staged bind may say "check your mail". The uniform reply belongs to the unauthenticated start()
       routes (anti-enumeration: unknown, occupied, exhausted and provider-indeterminate must look alike). Here the
       caller already holds a valid email-bind grant, so there is nothing to enumerate - and a concurrent second
       request that lost the /bind-pending race must not be told to wait for a mail that was never queued. */
    if(!staged?.ok)return reply({error:'link expired or used'},403);
    /* The caller holds a valid email-bind grant, so there is nothing to enumerate here: if the new address's mail was
       not queued, say so with the reason instead of telling them to check a mailbox nothing was sent to. */
    if(!queued || queued.accepted !== true){
        const reason=(queued && queued.reason) || 'unavailable';
        console.log(deliveryOutcomeLine('email-new', reason));
        await registry(env,'/delivery-outcome',{purpose:'email-new',reason}).catch(()=>{});
        return reply({error:'mail not queued', reason},503);
    }
    return reply({checkMail:true});
}
export async function magicWipe(env,req,body){
    const g=await readGrant(env,body?.grant);
    if(!g||g.purpose!=='wipe')return null;
    const revoked=await registry(env,'/wipe-grant',{grant:g.digest});
    if(!revoked)return null;
    const descriptor=await openDescriptor(env,revoked.sealed);
    return {...revoked,receipt:{grant:g.digest,admin:!!revoked.admin},notify:async()=>{}};
}
export async function markMagicWipeReceipt(env,receipt){
    if(!receipt?.grant)return {ok:false};
    return registry(env,'/wipe-receipt',{grant:receipt.grant,admin:receipt.admin===true});
}

/* Operator-only, one-time import of the legacy code-only admin profile. The caller (worker.ts) derives the
 * legacy bucket id, the code-derived data key and the code from the admin pointer; none of them leave this
 * function. The response carries booleans and counts only. */
export async function importAdmin(env,req,{code,bucket,dataKey,primary,backup,dryRun,sendMail,message}){
    if(!configured(env))return {error:'email flow unavailable'};
    const first=canonicalEmail(primary),second=canonicalEmail(backup);
    if(!first||!second||first===second)return {error:'two distinct valid addresses required'};
    const keys=[await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',first),await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',second)];
    const codeDigest=await digestCode(env,code);
    const check=()=>registry(env,'/admin-check',{id:bucket,code:codeDigest,emailKeys:keys});
    if(dryRun)return {dryRun:true,check:await check()};
    const sealed=[await sealDescriptor(env,{email:first,dataKey}),await sealDescriptor(env,{email:second,dataKey})];
    const imported=await registry(env,'/import-admin',{id:bucket,code:codeDigest,emailKeys:keys,sealed});
    if(!imported.ok)return {imported:false,reason:imported.reason,check:await check()};
    const mails=[];
    if(sendMail){
        const source=req.headers.get('CF-Connecting-IP')??'unknown';
        const store={
            reserve:async v=>{const reserved=await registry(env,'/reserve',v);if(reserved.reserved)await registry(env,'/queued',{digest:v.digest,receipt:{id:v.digest}});return reserved;},
            markSent:({digest,receipt})=>registry(env,'/queued',{digest,receipt}),
        };
        for(const address of [first,second]){
            const out=await reserveLink({store,secret:env.AUTH_INDEX_SECRET,address,source,purpose:'verify',profileId:bucket,now:Date.now(),limits:{address:3,source:8,global:Number(env.AUTH_MAIL_DAY_CAP)},deliver:async v=>{
                // The mail card for an address confirmation is the join card: verify this address.
                const queued=await mail(env,'/enqueue',{id:v.id,kind:'register',recipient:v.email,url:v.url,expiresAt:v.expiresAt,...(message?{custom:message}:{})});
                if(queued.id!==v.id)throw new Error('mail receipt mismatch');
                return {id:queued.id};
            }});
            mails.push(!!out?.accepted||out?.accepted===undefined&&!out?.reason);
        }
    }
    return {imported:true,mailsQueued:mails,check:await check()};
}

/* Operator-only, one-off import of ONE legacy code-only profile with ONE address (no admin rights). The caller (worker.ts)
 * derives the bucket and data key from the code. Nothing in the response carries the code, key or address. If the profile was
 * already imported with this same still-unverified address, the call only (re)sends the verify mail. */
export async function importProfile(env,req,{code,bucket,dataKey,address,dryRun,sendMail,message}){
    if(!configured(env))return {error:'email flow unavailable'};
    const email=canonicalEmail(address);
    if(!email)return {error:'valid address required'};
    const emailKey=await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',email);
    const codeDigest=await digestCode(env,code);
    const check=async()=>{const c=await registry(env,'/profile-check',{id:bucket,code:codeDigest,emailKey});return {profile:!!c.profile,admin:!!c.admin,active:!!c.active,codeMatches:!!c.codeMatches,addresses:c.addresses,verified:c.verified,primaryMatches:!!c.primaryMatches,addressTaken:!!c.addressTaken,loginResolves:!!c.loginResolves};};
    const before=await check();
    if(dryRun)return {dryRun:true,check:before};
    const resendOnly=before.profile&&!before.admin&&before.active&&before.codeMatches&&before.primaryMatches&&before.verified===0;
    if(!resendOnly){
        if(before.profile||before.addressTaken)return {imported:false,reason:'exists',check:before};
        const sealed=await sealDescriptor(env,{email,dataKey});
        const imported=await registry(env,'/import-profile',{id:bucket,code:codeDigest,emailKey,sealed});
        if(!imported.ok)return {imported:false,reason:imported.reason,check:await check()};
    }
    let mailQueued=null;
    if(sendMail){
        const source=req.headers.get('CF-Connecting-IP')??'unknown';
        const store={
            reserve:async v=>{const reserved=await registry(env,'/reserve',v);if(reserved.reserved)await registry(env,'/queued',{digest:v.digest,receipt:{id:v.digest}});return reserved;},
            markSent:({digest,receipt})=>registry(env,'/queued',{digest,receipt}),
        };
        const out=await reserveLink({store,secret:env.AUTH_INDEX_SECRET,address:email,source,purpose:'verify',profileId:bucket,now:Date.now(),limits:{address:3,source:8,global:Number(env.AUTH_MAIL_DAY_CAP)},deliver:async v=>{
            const queued=await mail(env,'/enqueue',{id:v.id,kind:'register',recipient:v.email,url:v.url,expiresAt:v.expiresAt,...(message?{custom:message}:{})});
            if(queued.id!==v.id)throw new Error('mail receipt mismatch');
            return {id:queued.id};
        }});
        mailQueued=!!out?.accepted||out?.accepted===undefined&&!out?.reason;
    }
    return {imported:true,resendOnly,mailQueued,check:await check()};
}

/* Operator-only: send a fresh verify mail to one address already bound to the admin profile. On a verified address the link
 * is inert (the click changes nothing); on an unverified one it is a real verify. Every send reserves a fresh link, checks
 * the live budget first, and cancels the address's earlier unconsumed verify links. */
export async function resendAdmin(env,req,{bucket,address,dryRun,message}){
    if(!configured(env))return {error:'email flow unavailable'};
    const email=canonicalEmail(address);
    if(!email)return {error:'valid address required'};
    const source=req.headers.get('CF-Connecting-IP')??'unknown';
    const limits={address:3,source:8,global:Number(env.AUTH_MAIL_DAY_CAP)};
    const now=Date.now(),day=Math.floor(now/86_400_000);
    const emailKey=await keyedDigest(env.AUTH_INDEX_SECRET,'email-index-v1',email);
    const sourceKey=await keyedDigest(env.AUTH_INDEX_SECRET,'source-v1',source);
    const state=await registry(env,'/admin-address',{id:bucket,emailKey,sourceKey,day,limits});
    const view={admin:!!state.admin,active:!!state.active,bound:!!state.bound,verified:!!state.verified,openLinks:state.openLinks,remaining:state.remaining};
    if(dryRun)return {dryRun:true,...view,sent:false};
    if(!view.admin||!view.active||!view.bound)return {dryRun:false,...view,sent:false,reason:'address not bound to the admin profile'};
    if(Object.values(view.remaining).some(n=>!(n>0)))return {dryRun:false,...view,sent:false,reason:'budget'};
    const store={
        reserve:async v=>{const reserved=await registry(env,'/reserve',v);if(reserved.reserved)await registry(env,'/queued',{digest:v.digest,receipt:{id:v.digest}});return reserved;},
        markSent:({digest,receipt})=>registry(env,'/queued',{digest,receipt}),
    };
    let fresh=null;
    const out=await reserveLink({store,secret:env.AUTH_INDEX_SECRET,address:email,source,purpose:'verify',profileId:bucket,now,limits,deliver:async v=>{
        fresh=v.id;
        const queued=await mail(env,'/enqueue',{id:v.id,kind:'register',recipient:v.email,url:v.url,expiresAt:v.expiresAt,...(message?{custom:message}:{})});
        if(queued.id!==v.id)throw new Error('mail receipt mismatch');
        return {id:queued.id};
    }});
    if(!out?.accepted)return {dryRun:false,...view,sent:false,reason:out?.reason??'unavailable'};
    const revoked=(await registry(env,'/revoke-verify',{id:bucket,emailKey,except:fresh})).revoked;
    return {dryRun:false,...view,sent:true,revoked};
}

/* No session or code leaves the bridge. Lookup is by an operator-configured profile id. */
export async function bridgeDevice(env) {
    if (!configured(env) || !/^[A-Za-z0-9_-]{16,80}$/.test(env.INSTINCT_PROFILE_ID || '')) return null;
    const p = await registry(env,'/bridge-profile',{id:env.INSTINCT_PROFILE_ID});
    if (!p || await env.SYNC.get(`b:${p.id}:wiping`) !== null) return null;
    const descriptor = await openDescriptor(env,p.sealed);
    const raw = Uint8Array.from(atob(descriptor.dataKey),c=>c.charCodeAt(0));
    return {bucket:p.id,key:await crypto.subtle.importKey('raw',raw,'AES-GCM',false,['decrypt'])};
}
