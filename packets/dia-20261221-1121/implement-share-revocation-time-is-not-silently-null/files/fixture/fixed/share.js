/* share - client side of the folder/piece share-link feature (ruling 16:45, relayed).
 * Per-share sealed copies: the client encrypts each share payload with a fresh per-share
 * key; the key rides in the URL fragment and never reaches the server. The server stores
 * only the opaque sealed payload under share:<id> and answers an anonymous GET.
 * This module is pure logic: no DOM, no storage, no top-level fetch. Request wrappers take
 * {syncUrl, token} so tests never touch the network or pieces.js (top-level await). */

const te = new TextEncoder(), td = new TextDecoder();

/* ---- base64 ---------------------------------------------------------------- */
export const b64encode = (bytes) => {
    let bin = '';
    for (let i = 0; i < bytes.length; i += 0x2000) bin += String.fromCharCode(...bytes.subarray(i, i + 0x2000)); // chunked: one spread throws RangeError past ~128KiB (gate C1)
    return btoa(bin);
};
export const b64decode = (s) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
export const b64urlEncode = (bytes) => b64encode(bytes).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
export const b64urlDecode = (s) => b64decode(s.replaceAll('-', '+').replaceAll('_', '/'));

/* ---- crypto: per-share AES-128-GCM (alg 'A128GCM', iv 96-bit) ---------------- */
export function newShareKey() {
    return crypto.getRandomValues(new Uint8Array(16)); // raw 128-bit key; b64url form rides in the fragment
}
const importKey = (raw) => crypto.subtle.importKey('raw', raw, { name: 'AES-GCM' }, false, ['encrypt', 'decrypt']);

export async function sealPayload(keyRaw, obj) {
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const key = await importKey(keyRaw);
    const data = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, key, te.encode(JSON.stringify(obj))));
    return { alg: 'A128GCM', iv: b64encode(iv), data: b64encode(data) };
}
export async function openPayload(keyRaw, payload) {
    if (!payload || payload.alg !== 'A128GCM' || typeof payload.iv !== 'string' || typeof payload.data !== 'string') throw new Error('share: bad envelope');
    const key = await importKey(keyRaw);
    const plain = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: b64decode(payload.iv) }, key, b64decode(payload.data)); // throws on tamper/wrong key
    return JSON.parse(td.decode(plain));
}

/* ---- URL contract (pin 1): https://middots.com/#/s/<id>#<key> ---------------- */
export const SHARE_ID_RE = '[A-Za-z0-9_-]{16,32}';
const SHARE_URL_RE = /^#\/s\/([A-Za-z0-9_-]{16,32})#([A-Za-z0-9_-]+)$/;
export const SHARE_URL_BASE = 'https://middots.com/#/s/';
export function buildShareUrl(id, keyB64url) {
    if (!new RegExp(`^${SHARE_ID_RE}$`).test(id)) throw new Error('share: bad id');
    return `${SHARE_URL_BASE}${id}#${keyB64url}`;
}
export function parseShareUrl(urlOrHash) {
    const hash = String(urlOrHash).includes('#') ? String(urlOrHash).slice(String(urlOrHash).indexOf('#')) : String(urlOrHash);
    const m = SHARE_URL_RE.exec(hash);
    return m ? { id: m[1], key: m[2] } : null;
}

/* ---- payload schemas (v1; no audio) ----------------------------------------- */
/* schema allowlists (gate C2): any top-level key outside the schema rejects the payload,
 * which subsumes the old exact-key audio denylist (audioUrl and friends can no longer slip past) */
const PIECE_KEYS = ['v', 'kind', 'title', 'date', 'blocks', 'presentation'];
const FOLDER_KEYS = ['v', 'kind', 'manifest', 'entries', 'presentation'];
const PIECE_REF_KEYS = ['kind', 'id'];
const onlyKeys = (obj, allowed) => Object.keys(obj).every((k) => allowed.includes(k));
export function validatePiecePayload(p) {
    return !!p && p.v === 1 && p.kind === 'piece' && typeof p.title === 'string' && typeof p.date === 'string'
        && Array.isArray(p.blocks) && p.blocks.every((b) => typeof b === 'string' || (Array.isArray(b) && b.every((x) => typeof x === 'string')))
        && (p.presentation === undefined || validatePresentation(p.presentation))
        && onlyKeys(p, PIECE_KEYS);
}

/* ---- presentation snapshot (v1) --------------------------------------------
 * A sealed copy renders with the owner's profile layout: the snapshot carries the
 * profile's appearance values at mint time, strictly bounded. Numbers are clamped
 * to the controls' own ranges (controls.js TEXT_PT/INDEX_PT/WIDTH_EM), strings to
 * slug shapes, booleans strict. No URLs, no arbitrary CSS, no ids, no account data.
 * cleanPalette (palette.js) runs on the palette BEFORE this object is built and
 * again before it is applied; here the palette is bounded structurally only, so
 * this module stays dependency-free for tests. */
const SLUG = /^[a-z0-9-]{1,40}$/;
const AXIS_TAG = /^[a-z]{4}$/;
const numIn = (v, lo, hi) => typeof v === 'number' && Number.isFinite(v) && v >= lo && v <= hi;
const LANE_FIELDS = {
    fontSizePt: (v) => numIn(v, 8, 48),
    indexSizePt: (v) => numIn(v, 6, 24),
    textWidthEm: (v) => numIn(v, 12, 72),
    lineHeight: (v) => numIn(v, 1, 2.5),
    horizon: (v) => numIn(v, -400, 400),
    textFace: (v) => SLUG.test(v),
    titleFace: (v) => SLUG.test(v),
    layout: (v) => SLUG.test(v),
};
const cleanAxes = (a) => {
    if (!a || typeof a !== 'object' || Array.isArray(a)) return undefined;
    const out = {};
    const slugs = Object.keys(a);
    if (slugs.length > 16) return undefined;
    for (const slug of slugs) {
        if (!SLUG.test(slug)) return undefined;
        const axes = a[slug];
        if (!axes || typeof axes !== 'object' || Array.isArray(axes)) return undefined;
        const tags = Object.keys(axes);
        if (tags.length > 8) return undefined;
        const kept = {};
        for (const tag of tags) {
            if (!AXIS_TAG.test(tag) || !numIn(axes[tag], -2000, 2000)) return undefined;
            kept[tag] = axes[tag];
        }
        if (tags.length) out[slug] = kept;
    }
    return out;
};
const cleanLane = (o) => {
    if (!o || typeof o !== 'object' || Array.isArray(o)) return undefined;
    const out = {};
    for (const [k, ok] of Object.entries(LANE_FIELDS)) if (o[k] !== undefined) { if (!ok(o[k])) return undefined; out[k] = o[k]; }
    if (o.faceAxes !== undefined) { const a = cleanAxes(o.faceAxes); if (!a) return undefined; out.faceAxes = a; }
    return Object.keys(out).length ? out : undefined;
};
const cleanPaletteShape = (pal) => {
    if (!pal || typeof pal !== 'object' || Array.isArray(pal)) return undefined;
    const keys = Object.keys(pal);
    if (keys.length > 41) return undefined;
    const out = { _active: pal._active === true };
    for (const k of keys) {
        if (k === '_active') { if (typeof pal[k] !== 'boolean') return undefined; continue; }
        if (!SLUG.test(k)) return undefined;
        const row = pal[k];
        if (!row || typeof row !== 'object') return undefined;
        if (!/^#[0-9a-f]{6}$/i.test(row.hex)) return undefined;
        if (!['classic', 'extended'].includes(row.edition)) return undefined;
        out[k] = { hex: String(row.hex).toLowerCase(), edition: row.edition, enabled: row.enabled === true };
    }
    return out;
};
export function cleanPresentation(p) {
    if (!p || p.v !== 1) return undefined;
    const out = { v: 1 };
    if (p.global !== undefined) {
        const g = cleanLane(p.global);
        if (!g) return undefined;
        const glob = { ...g };
        if (p.global.palette !== undefined) { const pal = cleanPaletteShape(p.global.palette); if (!pal) return undefined; glob.palette = pal; }
        if (p.global.background !== undefined) {
            if (typeof p.global.background !== 'string' || p.global.background.length > 60) return undefined;
            glob.background = p.global.background;
        }
        for (const b of ['inverted', 'focusDim', 'logoRoaming']) {
            if (p.global[b] !== undefined) { if (typeof p.global[b] !== 'boolean') return undefined; glob[b] = p.global[b]; }
        }
        out.global = glob;
    }
    if (p.piece !== undefined) {
        if (!p.piece || typeof p.piece !== 'object' || Array.isArray(p.piece)) return undefined;
        const lanes = {};
        // 169: shared (faces/axes) and the tablet lane cross the link too; cleanLane bounds every field.
        for (const lane of ['shared', 'desktop', 'mobile', 'tablet']) {
            if (p.piece[lane] !== undefined) { const l = cleanLane(p.piece[lane]); if (!l) return undefined; lanes[lane] = l; }
        }
        if (!onlyKeys(p.piece, ['shared', 'desktop', 'mobile', 'tablet'])) return undefined;
        if (Object.keys(lanes).length) out.piece = lanes;
    }
    if (!onlyKeys(p, ['v', 'global', 'piece'])) return undefined;
    return out.global || out.piece ? out : undefined;
}
export function validatePresentation(p) {
    return cleanPresentation(p) !== undefined;
}
export function validateFolderPayload(p) {
    return !!p && p.v === 1 && p.kind === 'folder' && Array.isArray(p.manifest)
        && p.manifest.every((id) => typeof id === 'string' && id.length > 0)
        && Array.isArray(p.entries) && p.entries.every((e) => validatePiecePayload(e) || (e && e.kind === 'piece-ref' && typeof e.id === 'string' && onlyKeys(e, PIECE_REF_KEYS)))
        && (p.presentation === undefined || validatePresentation(p.presentation))
        && onlyKeys(p, FOLDER_KEYS);
}
export function validatePayload(p) {
    if (p?.kind === 'piece') return validatePiecePayload(p);
    if (p?.kind === 'folder') return validateFolderPayload(p);
    return false;
}

/* ---- registry (client-owned, synced state; tombstoned revocation) ------------ */
export const isShareEntry = (e) => !!e && typeof e.id === 'string'
    && (((e.kind === 'piece' || e.kind === 'folder') && typeof e.createdAt === 'string')
        || (e.kind === null && e.createdAt === null && typeof e.revokedAt === 'string')) /* tombstone-on-absent */
    && (e.revokedAt === undefined || typeof e.revokedAt === 'string');
export function registerShare(state, { id, kind }, at) {
    const shares = Array.isArray(state.shares) ? state.shares.slice() : [];
    if (!shares.some((e) => e.id === id)) shares.push({ id, kind, createdAt: at ?? new Date().toISOString() });
    return { ...state, shares };
}
export function revokeShare(state, id, at) {
    const ts = at ?? new Date().toISOString();
    const shares = (Array.isArray(state.shares) ? state.shares : []).map((e) =>
        e.id === id && e.revokedAt === undefined ? { ...e, revokedAt: ts } : e);
    /* tombstone-on-absent (architect amendment 2026-10-17): a revoke for a share this device never
       registered still records the tombstone, so the revocation merges monotonically everywhere;
       kind/createdAt stay null - unknown is never invented */
    if (!shares.some((e) => e.id === id)) shares.push({ id, kind: null, createdAt: null, revokedAt: ts });
    return { ...state, shares };
}
export const activeShares = (state) => (Array.isArray(state?.shares) ? state.shares : []).filter((e) => e.revokedAt === undefined);

/* ---- request wrappers (thin; contract pinned with the implementer) ------------ */
async function req(syncUrl, method, path, token, body) {
    const r = await fetch(`${syncUrl}${path}`, {
        method,
        headers: { authorization: `Bearer ${token}`, ...(body ? { 'content-type': 'application/json' } : {}) },
        body: body ? JSON.stringify(body) : undefined,
    });
    if (r.status === 401) throw Object.assign(new Error('share: unauthorized'), { code: 'unauthorized', status: 401 });
    if (r.status === 404) throw Object.assign(new Error('share: not_found'), { code: 'not_found', status: 404 });
    if (r.status === 410) {
        let b = null, revokedAtUnreadable = false;
        try { b = await r.json(); } catch { revokedAtUnreadable = true; }
        throw Object.assign(new Error('share: revoked'), { code: 'revoked', status: 410, revokedAt: typeof b?.revokedAt === 'string' ? b.revokedAt : null, revokedAtUnreadable });
    }
    if (r.status === 413) throw Object.assign(new Error('share: too_large'), { code: 'too_large', status: 413 });
    if (!r.ok) throw Object.assign(new Error(`share: HTTP ${r.status}`), { code: 'http', status: r.status });
    return r.json();
}
export const shareCreate = (syncUrl, token, kind, payload) => req(syncUrl, 'POST', '/share', token, { kind, payload });
export const shareGet = (syncUrl, id) => req(syncUrl, 'GET', `/share/${id}`, '');
export const shareDelete = (syncUrl, token, id) => req(syncUrl, 'DELETE', `/share/${id}`, token);
