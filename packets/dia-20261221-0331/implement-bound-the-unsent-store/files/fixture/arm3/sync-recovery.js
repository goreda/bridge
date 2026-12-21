/* Private recovery for sync merges and dictation text that could not be placed. Owner's own browser storage only:
 * nothing here is logged, sent, or written to a repo.
 * Recovery stores the supplied piece snapshots on this device. It is bounded to six entries and can fail when
 * storage is full. It does not preserve root-scalar differences: root-scalar deltas (state fields outside
 * pieces[]) are uncovered recovery scope. */
const KEY = 'middots-recovery';
const CAP = 6;
const read = () => { try { const value = JSON.parse(localStorage.getItem(KEY) || '[]'); return Array.isArray(value) ? value : []; } catch { return []; } };
const write = (list) => {
    for (let n = Math.min(list.length, CAP); n >= 1; n--) { // quota full: drop the OLDEST entries, never the new one
        try { const text = JSON.stringify(list.slice(0, n)); localStorage.setItem(KEY, text); return localStorage.getItem(KEY) === text; } catch { /* try fewer */ }
    }
    return false;
};
/* When even the minimal recovery write fails, the clashed text stays reachable with zero storage need:
 * inline in the note (bounded, expandable) and as a one-tap download. In-memory only - no new storage
 * key, no server call. Each entry lives until the user downloads it or dismisses the note. */
const fallbackEntries = []; // newest first, in-memory only
const FALLBACK_CAP = 3;
const INLINE_LIMIT = 4000;
