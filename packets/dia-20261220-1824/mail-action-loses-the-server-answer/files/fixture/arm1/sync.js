}
function noteAdminProbe(attempt, forToken, value) {
    if (attempt !== loginAttempt || forToken !== token()) return; // a stale probe (older attempt or older profile) never writes the current attempt
    diagNote(attempt, 'admin', value);
}
async function mailAction(purpose,code,email) {
    try {
        const r=await call(`/auth/${purpose}`,{method:'POST',body:JSON.stringify({code,email})});
        const body=await r.json().catch(()=>({}));
        return r.ok ? {ok:true,...body} : {ok:false,error:body.error};
    } catch { return {ok:false,error:'the sync service did not answer'}; }
}
/* new address after the old address confirmed: the grant is the only credential */
async function bindEmail(email) {
    if(!heldGrant)return {ok:false,error:'link expired or used'};
    try {
        const r=await fetch(SYNC_URL+'/auth/email/start',{method:'POST',headers:{Authorization:`Bearer ${heldGrant}`,'Content-Type':'application/json'},body:JSON.stringify({email})});
        const body=await r.json().catch(()=>({}));
        if(!r.ok)return {ok:false,error:body.error};
        heldGrant=null;
        return {ok:true};
    } catch { return {ok:false,error:'the sync service did not answer'}; }
}
async function consumeMailLink() {
    const mine = attempts.begin();
