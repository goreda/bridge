/* 401 with unsent edits: keep the preset documents aside, never delete or replace anything (task 166c, KEEP scope).
 * Pure over an injected storage so the policy is testable. Nothing here is applied automatically or shown. */
export const UNSENT_PREFIX = 'middots-unsent-401-';

/* Exact bytes decide identity: a stored snapshot with the same serialized text (the capture time aside) is the same
 * snapshot; a different one always gets its own slot. No hash, no cap, no eviction. */
const body = (snap) => JSON.stringify({ ...snap, at: 0 });

/* returns { ok:true, kept:'new'|'same', key } or { ok:false, reason } - on failure nothing existing is touched */
export function keepUnsent(storage, snap) {
    try {
        const text = body(snap), keys = [];
        for (let i = 0; i < storage.length; i++) { const k = storage.key(i); if (k && k.startsWith(UNSENT_PREFIX)) keys.push(k); }
        for (const k of keys) {
            let cur = null; try { cur = JSON.parse(storage.getItem(k)); } catch { cur = null; }
            if (cur && body(cur) === text) return { ok: true, kept: 'same', key: k };
        }
        let n = keys.length;
        while (keys.includes(UNSENT_PREFIX + n)) n++;
        while (keys.length > 32) { try { storage.removeItem(keys.shift()); } catch { } }
        const key = UNSENT_PREFIX + n, value = JSON.stringify(snap);
        storage.setItem(key, value);
        if (storage.getItem(key) !== value) { try { storage.removeItem(key); } catch { } return { ok: false, reason: 'readback' }; }
        return { ok: true, kept: 'new', key };
    } catch { return { ok: false, reason: 'storage' }; }
}

/* the fresh-page reset: which keys it removes. Unsent keeps survive an automatic reset; the explicit whole-device wipe
 * (preserveLegacy false, the user's own grant) removes everything as before. */
export function resetRemoves(k, preserveLegacy) {
    if (!(k.startsWith('middots') || k.startsWith('wt-'))) return false;
    if (!preserveLegacy) return true;
    return !(['middots-admin-typography', 'middots-admin-layout-profiles'].includes(k) || k.startsWith(UNSENT_PREFIX));
}
