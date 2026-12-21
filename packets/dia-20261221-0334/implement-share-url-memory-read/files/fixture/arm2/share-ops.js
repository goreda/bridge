/* share-ops - the owner side of minting and revoking share links (ruling 2026-10-17, relayed).
 * Builds the v1 payloads (no audio), seals them, posts the envelope; binds each share to the
 * piece or folder it was minted from with a `ref` on the registry entry.
 *
 * `ref` is an ADDITIVE registry field, the one gap the accepted contract left open: r3's
 * entries {id,kind,createdAt,revokedAt?} cannot say WHICH piece a share belongs to, and the
 * server assigns share ids, so the binding must live here. r3's isShareEntry checks required
 * keys and never rejects extras, and mergeShares compares/clones whole entries - a ref rides
 * through both untouched. Old ref-less entries stay valid. */
import {
    activeShares, b64urlEncode, buildShareUrl, cleanPresentation, newShareKey, revokeShare, sealPayload,
    shareCreate, shareDelete, validateFolderPayload, validatePiecePayload,
} from './share.js?v=20261219-dispatch-subreason-r1';

export const findActiveShare = (shares, kind, ref) =>
    activeShares({ shares }).find((e) => e.kind === kind && e.ref === ref);

/* the piece a recipient gets: title, its own date stamp, the text blocks - nothing else.
 * Audio never enters a share payload in v1 (the schemas' allowlists enforce it). */
export function piecePayloadOf(p, presentation) {
    const blocks = (Array.isArray(p?.blocks) ? p.blocks : [])
        .filter((b) => typeof b === 'string' || (Array.isArray(b) && b.every((x) => typeof x === 'string')));
    const payload = { v: 1, kind: 'piece', title: String(p?.title ?? ''), date: String(p?.when ?? p?.date ?? ''), blocks };
    const clean = presentation === undefined ? undefined : cleanPresentation(presentation);
    if (presentation !== undefined && !clean) throw new Error('share: presentation snapshot does not validate');
    if (clean) payload.presentation = clean;
    if (!validatePiecePayload(payload)) throw new Error('share: piece payload does not validate');
    return payload;
}

/* a folder share seals the folder's complete normal reading list as inline copies:
 * one manifest, one key (owner ruling 2026-10-18: a folder link shows ALL pieces in the
 * folder). Each piece carries its own presentation lanes; the folder carries the profile
 * snapshot. piece-ref rows are not minted here - a ref's own key is not in this link, so
 * a recipient could never open it. */
export function folderPayloadOf(pieces, presentation, lanePresentationOf) {
    const payload = {
        v: 1, kind: 'folder',
        manifest: pieces.map((p) => String(p.id)),
        entries: pieces.map((p) => piecePayloadOf(p, lanePresentationOf ? lanePresentationOf(p.id) : undefined)),
    };
    const clean = presentation === undefined ? undefined : cleanPresentation(presentation);
    if (presentation !== undefined && !clean) throw new Error('share: presentation snapshot does not validate');
    if (clean) payload.presentation = clean;
    if (!validateFolderPayload(payload)) throw new Error('share: folder payload does not validate');
    return payload;
}

export function registerShareRef(state, { id, kind, ref }, at) {
    const shares = Array.isArray(state.shares) ? state.shares.slice() : [];
    if (!shares.some((e) => e.id === id)) shares.push({ id, kind, ref, createdAt: at ?? new Date().toISOString() });
    return { ...state, shares };
}

/* mint: fresh key, sealed copy, POST; the key returns inside the URL fragment and is never
 * stored anywhere - a minted link can be copied now or never again (re-minting makes a new
 * link and the old one dies with the revoke). */
export async function mintShare({ syncUrl, token, kind, payload }) {
    const keyRaw = newShareKey();
    const sealed = await sealPayload(keyRaw, payload);
    const { id } = await shareCreate(syncUrl, token, kind, sealed);
    const keyB64url = b64urlEncode(keyRaw);
    return { id, keyB64url, url: buildShareUrl(id, keyB64url) };
}

/* the folder alias of the same link: #/f-folder-<share id>#<key>. The key stays in the
 * fragment; without it the alias grants nothing (a bare #/f-folder-<id> opens nothing). */
export const folderShareUrl = (id, keyB64url) => `https://middots.com/#/f-folder-${id}#${keyB64url}`;

/* revoke: DELETE the sealed copy, then tombstone the registry entry. A 404 means the copy
 * is already gone (unknown and revoked are indistinguishable server-side) - the tombstone
 * still stands so the revocation merges everywhere. */
/* the minted link, remembered on THIS device only (owner order 2026-10-21, relayed via main:
 * hovering a shared middot re-copies the link). The synced registry stays key-less - the key
 * still never crosses the server; this map never leaves localStorage. A device whose storage
 * was wiped cannot re-copy: holding the middot mints a fresh link, as before. */
const URL_MEMORY_KEY = 'middots-share-urls-v1';
const readUrlMemory = () => {
    try {
        const m = JSON.parse(localStorage.getItem(URL_MEMORY_KEY));
        return m && typeof m === 'object' && !Array.isArray(m) ? m : {};
    } catch { return {}; }
};
export function rememberShareUrl(id, url) {
    try {
        const m = readUrlMemory();
        m[id] = String(url);
        const next = { ...m, [id]: String(url) }; localStorage.setItem(URL_MEMORY_KEY, JSON.stringify(next));
    } catch { /* storage full or blocked: re-copy is lost, minting still works */ }
}
export function recalledShareUrl(id) {
    const url = readUrlMemory()[id];
    return typeof url === 'string' ? url : null;
}
export function forgetShareUrl(id) {
    try {
        const m = readUrlMemory();
        if (!(id in m)) return;
        delete m[id];
        localStorage.setItem(URL_MEMORY_KEY, JSON.stringify(m));
    } catch { /* forgetting is best-effort: a stale url still opens until the server copy is gone */ }
}

export async function revokeShareOp({ syncUrl, token, shares }, id) {
    try {
        await shareDelete(syncUrl, token, id);
    } catch (e) {
        if (e?.code !== 'not_found') throw e;
    }
    return revokeShare({ shares }, id).shares;
}
