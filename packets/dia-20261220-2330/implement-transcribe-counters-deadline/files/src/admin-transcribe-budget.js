// Same-browser profile budget only. Other devices remain bounded by server429 feedback.
export function createRequestBudget({scope,storage=globalThis.localStorage,locks=globalThis.navigator?.locks,now=Date.now,sleep=ms=>new Promise(r=>setTimeout(r,ms)),id=globalThis.crypto?.randomUUID?.()||Math.random().toString(36),visible=()=>globalThis.document?.visibilityState!=='hidden'}={}){
 const key='middots-tx-budget:'+scope;let captured=false,dead=false;const windowMs=60000,ceiling=50;
 const abort=()=>Object.assign(Error('session ended'),{localBudget:true});
 const deferred=(message,extra={})=>Object.assign(Error(message),{localDeferred:true,...extra});
 const read=()=>{let x;try{x=JSON.parse(storage.getItem(key)||'{}');}catch{throw deferred('shared budget storage unavailable');}return{requests:Array.isArray(x.requests)?x.requests.filter(t=>Number.isFinite(t)&&t>now()-windowMs&&t<=now()):[],polls:x.polls||{},captures:Object.fromEntries(Object.entries(x.captures||{}).filter(([,until])=>Number.isFinite(until)&&until>now()))};};
 const write=state=>{try{storage.setItem(key,JSON.stringify(state));}catch{throw deferred('shared budget storage unavailable');}};
 const critical=fn=>locks?.request?locks.request(key,fn):Promise.reject(deferred('cross-tab budget unavailable',{retryAfterMs:5000}));
 const capture=on=>{captured=on;return critical(()=>{const state=read();if(on&&!dead)state.captures[id]=now()+15*60000;else delete state.captures[id];write(state);}).catch(()=>{});};
 return{capture,stop:()=>{dead=true;void capture(false);},async reserve(kind,job='',{signal}={}){
  const check=()=>{if(dead)throw abort();if(signal?.aborted)throw signal.reason||new DOMException('Aborted','AbortError');};check();
  while(true){const decision=await critical(()=>{check();const state=read(),at=now();
   const urgent=kind==='upload'||kind==='finish';
   if(captured)state.captures[id]=at+15*60000;
   if(kind==='recovery'&&(captured||Object.keys(state.captures).length))return{skip:true};
   if(kind==='poll'&&(!visible()||(state.polls[job]?.until>at&&state.polls[job]?.id!==id)))return{skip:true};
   // Reserve8 slots for upload/finish. No local wait is mislabeled as server429.
   const limit=urgent?ceiling:ceiling-8;
   if(state.requests.length>=limit)return{wait:Math.max(1,state.requests[0]+windowMs+1-at)};
   state.requests.push(at);if(kind==='poll'){state.polls={...state.polls,[job]:{id,until:at+4000}};for(const k of Object.keys(state.polls))if(state.polls[k].until<=at)delete state.polls[k];}
   write(state);return{ok:true};});check();
   if(decision.wait&&!['upload','finish'].includes(kind))throw deferred('local budget wait',{retryAfterMs:decision.wait});
   if(decision.skip)throw deferred('local request deferred');if(decision.ok)return;
   await sleep(Math.min(decision.wait,1000));check();
  }
 }};
}
