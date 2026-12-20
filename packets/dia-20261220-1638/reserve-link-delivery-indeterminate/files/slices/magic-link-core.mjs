/** Transactional magic-link state machine. Not a live route: the store supplied by
 * the caller must serialize every read/write in each method, including budgets.
 * Never use KV read/put as this transaction boundary. */
const enc = new TextEncoder();
export const LINK_TTL_MS = 10 * 60_000;
export const MAX_SENDS_PER_ADDRESS_DAY = 3;
export const MAX_SENDS_PER_SOURCE_DAY = 8;
export const MAX_GLOBAL_SENDS_DAY = 90; // below Resend Free's 100/day; operator still checks current terms
const hex = bytes => Array.from(bytes, x => x.toString(16).padStart(2, '0')).join('');
export async function keyedDigest(secret, purpose, value) {
  const key = await crypto.subtle.importKey('raw', enc.encode(secret), { name:'HMAC', hash:'SHA-256' }, false, ['sign']);
  return hex(new Uint8Array(await crypto.subtle.sign('HMAC', key, enc.encode(`${purpose}\0${value}`))));
}
export function canonicalEmail(input) {
  if (typeof input !== 'string' || input.length > 254 || input !== input.trim() || /[\x00-\x20\x7f]/.test(input)) return null;
  const at = input.lastIndexOf('@');
  if (at < 1 || at > 64 || input.indexOf('@') !== at) return null;
  const local = input.slice(0, at), domain = input.slice(at+1).toLowerCase();
  if (!/^[A-Za-z0-9!#$%&'*+\/=?^_`{|}~-]+(?:\.[A-Za-z0-9!#$%&'*+\/=?^_`{|}~-]+)*$/.test(local)) return null;
  if (!/^[a-z0-9-]+(?:\.[a-z0-9-]+)+$/.test(domain) || domain.split('.').some(x => x.startsWith('-') || x.endsWith('-')) || domain.length > 253) return null;
  return `${local}@${domain}`; // Do not silently lowercase/dot-strip the local part.
}
export function randomKey() {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
}
/** Issue is intentionally split into reserve -> provider send -> markSent. A failed
 * send must not disclose a usable token or mark an account verified. The caller
 * must handle interrupted sends by reconciling provider idempotency, not retrying
 * blindly. The transactional store owns unique code/email reservations. */
export async function reserveLink({ store, secret, address, source, purpose, profileId, reservationId, now, deliver, linkOrigin = 'https://middots.com', limits = {address:MAX_SENDS_PER_ADDRESS_DAY,source:MAX_SENDS_PER_SOURCE_DAY,global:MAX_GLOBAL_SENDS_DAY} }) {
  const email = canonicalEmail(address);
  if (!email || !['register','rekey','recover','wipe','email-old','email-new','verify'].includes(purpose) || !Number.isSafeInteger(now) || !source) throw new TypeError('invalid magic-link request');
  const day = Math.floor(now / 86_400_000);
  const emailKey = await keyedDigest(secret, 'email-index-v1', email);
  const sourceKey = await keyedDigest(secret, 'source-v1', source);
  const key = randomKey();
  const digest = await keyedDigest(secret, 'magic-link-v1', key);
  const state = await store.reserve({emailKey,sourceKey,digest,purpose,profileId,reservationId,day,expiresAt:now+LINK_TTL_MS,
    limits});
  if (!state?.reserved) return {accepted:false,reason:state?.reason??'unavailable'};
  // A mail provider gets only the permitted address and link. The store must
  // hold recoverable address ciphertext under an independent secret elsewhere.
  const origin=new URL(linkOrigin);
  if(origin.origin!==linkOrigin || origin.protocol!=='https:' || (!['https://middots.com','https://www.middots.com','https://middots.abdupala.com'].includes(linkOrigin) && !/^[a-z0-9-]+\.[a-z0-9-]+\.workers\.dev$/.test(origin.hostname)))throw new TypeError('invalid link origin');
  const url = `${linkOrigin}/${key}`;
  // A delivery timeout is indeterminate: the provider might already have sent.
  // Leave the reservation unusable and reconcile by provider submission ID;
  // do not automatically retry or mark failed merely from a network exception.
  let receipt;
  try { receipt = await deliver({email,url,purpose,id:digest,expiresAt:now+LINK_TTL_MS}); }
  catch { return {accepted:false,reason:'delivery indeterminate'}; }
  try { await store.markSent({digest,receipt}); }
  catch { return {accepted:false,reason:'state indeterminate'}; }
  return {accepted:true}; // never return the key in an API response
}
/** Atomic consume returns the matching opaque profile and action at most once.
 * The store implementation MUST check expiry, sent status and current bound
 * email/profile/purpose together in its transaction before marking consumed. */
export async function consumeLink({store,secret,key,now}) {
  if (!/^[A-Za-z0-9_-]{43}$/.test(key) || !Number.isSafeInteger(now)) return null;
  const digest = await keyedDigest(secret,'magic-link-v1',key);
  return store.consume({digest,now});
}

