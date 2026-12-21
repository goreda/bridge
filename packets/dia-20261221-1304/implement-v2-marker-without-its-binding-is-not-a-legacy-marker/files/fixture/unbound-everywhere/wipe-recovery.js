/* CANDIDATE / SYNTHETIC - stranded/unknown wipe recovery, design v1 + architect ruling 2026-10-17.
   Review-stage only: never deploys alone against the deployed server (server receipt contract required).
   Marker payload v2: {v:2, kind:'wipe-unknown', at, account} - account is sha256 of the active sync
   token (never the token itself; design "no bearer" rule kept). Legacy v1 markers (no account) are
   notice-only. Blocking only while the active account matches the bound identity. */
import { r as reactExports, j as jsxRuntimeExports } from './vendor.js?v=20261211-capture-chip-r2';
import { token, hasGrant, wipeReceipt } from './sync.js?v=20261211-capture-chip-r2';
import { BoxWord } from './account.js?v=20261211-capture-chip-r2'; // hoisted function export; used at render only

const KEY = 'unknown-wipe-v1'; // precedent name from the Oct 9 persist harness; holds versioned payloads
const HOLD_MS = 550; // house two-step hold convention (pixel-passed); keyboard still cannot activate it (M8)

const enc = new TextEncoder();
async function accountHash() {
    const t = token();
    if (!t) return null;
    const d = await crypto.subtle.digest('SHA-256', enc.encode(t));
    return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/* storage gates: a disabled store is NEVER unknown-present and NEVER all-clear (ruling 4) */
function probeStore() {
    // probe the marker key itself (key-scoped failures must not slip through), restoring any value
    try {
        const had = localStorage.getItem(KEY);
        localStorage.setItem(KEY, '1');
        if (had === null) localStorage.removeItem(KEY); else localStorage.setItem(KEY, had);
        return true;
    } catch {
        return false;
    }
}
function readMarker() {
    // returns {store:'disabled'} | {store:'ok', marker:null|{...}|'malformed'}
    let raw;
    try {
        raw = localStorage.getItem(KEY);
    } catch {
        return { store: 'disabled' };
    }
    if (raw === null) return { store: 'ok', marker: null };
    try {
        const m = JSON.parse(raw);
        if (!m || m.kind !== 'wipe-unknown' || typeof m.at !== 'string') return { store: 'ok', marker: 'malformed' };
        if (m.v !== 1 && m.v !== 2) return { store: 'ok', marker: 'malformed' };
        return { store: 'ok', marker: m };
    } catch {
        return { store: 'ok', marker: 'malformed' }; // fail closed: treated as unknown without a timestamp
    }
}
function writeMarker(m) {
    localStorage.setItem(KEY, JSON.stringify(m)); // caller checked writability
}

const listeners = new Set();
let state = { status: 'none', marker: null }; // none | disabled | block | notice | fact
let intent = null; // {at, account} recorded when a wipe starts; written into the marker on an unknown outcome

async function compute(markerInfo) {
    if (markerInfo.store === 'disabled') return { status: 'disabled', marker: null };
    const m = markerInfo.marker;
    if (!m) return { status: 'none', marker: null };
    if (m === 'malformed') return { status: 'notice', marker: { v: 0, at: null } }; // unbound -> notice-only (ruling 2)
    if (m.dismissed) return { status: 'fact', marker: m };
    if (m.v === 2 && m.account) {
        const me = await accountHash();
        if (me && me === m.account) return { status: 'block', marker: m };
        return { status: 'notice', marker: m, unbound: false }; // bound to another account: notice-only on this one
    }
    if (m.v === 2) return { status: 'notice', marker: m, unbound: true }; // a v2 marker that lost its binding is not a legacy marker
    return { status: 'notice', marker: m, unbound: true }; // legacy v1: notice-only for any account (ruling 2)
}
async function refresh() {
    state = await compute(readMarker());
    listeners.forEach((f) => f(state));
}

const wipeRecovery = {
    /* gate consulted before ANY wipe is initiated (ruling 4: fail-closed on write) */
    async guardStart() {
        const info = readMarker();
        if (info.store === 'disabled' || !probeStore()) {
            state = { status: 'disabled', marker: null, refused: true };
            listeners.forEach((f) => f(state));
            return { ok: false, error: 'wipe not started: this browser cannot keep a recovery record (storage unavailable)' };
        }
        const s = await compute(info);
        if (s.status === 'block') return { ok: false, error: 'blocked: an earlier wipe outcome is still unknown' };
        intent = { at: new Date().toISOString(), account: await accountHash() };
        return { ok: true };
    },
    /* typed, source-bound success: clears the marker ONLY when it is absent, already dismissed, or
       bound to the account whose wipe just succeeded (architect C1): a foreign undismissed marker
       (another account's unknown) must survive this account's successful wipe. */
    applied() {
        const account = intent?.account ?? null;
        intent = null;
        try {
            const raw = localStorage.getItem(KEY);
            if (raw !== null) {
                let keep = false;
                try {
                    const m = JSON.parse(raw);
                    if (m && m.kind === 'wipe-unknown' && !m.dismissed) {
                        keep = !(m.v === 2 && m.account && account && m.account === account);
                    }
                } catch { keep = true; } // unparseable marker: fail closed, keep it
                if (!keep) localStorage.removeItem(KEY);
            }
        } catch { /* store state handled on next refresh */ }
        return refresh();
    },
    /* any non-typed outcome after the DELETE left the page: marker is written (O8); 4xx never clears (N1) */
    unknown(outcome) {
        const at = intent?.at ?? new Date().toISOString();
        const account = intent?.account ?? null;
        intent = null;
        try {
            /* resumable: the server said the cleanup stopped part way and can be finished. It decides whether the
               page may say that part of the profile is already gone - a plain unknown must never claim that. */
            writeMarker({ v: 2, kind: 'wipe-unknown', at, account, resumable: outcome?.resumable === true }); // a new unknown always re-blocks (ruling 1)
        } catch {
            state = { status: 'disabled', marker: null };
            listeners.forEach((f) => f(state));
            return;
        }
        return refresh();
    },
    /* P1: the only clear after the fact - applied receipt while the grant token is still in memory */
    async receiptCheck() {
        if (!hasGrant()) return { ok: false, error: 'no live grant on this page' };
        const r = await wipeReceipt();
        if (!r.ok) return { ok: false, error: r.error ?? 'no answer' };
        if (r.applied) {
            try { localStorage.removeItem(KEY); } catch { /* handled on refresh */ }
            await refresh();
            return { ok: true, applied: true, at: new Date().toISOString() };
        }
        return { ok: true, applied: false }; // a non-applied or unknown answer never clears (N-rules)
    },
    dismiss() {
        const info = readMarker();
        if (info.store !== 'ok' || !info.marker || info.marker === 'malformed') return;
        writeMarker({ ...info.marker, dismissed: true, dismissedAt: new Date().toISOString() }); // fact retained permanently
        return refresh();
    },
    refresh,
    state: () => state,
    subscribe: (f) => { listeners.add(f); return () => listeners.delete(f); },
};

/* r2 (architect notice inventory A): no fixed box anywhere - the wipe-recovery facts live INSIDE the
   normal sync panel as an inline section. Semantics unchanged: no marker erased, block stands. */
/* HouseWipeNotice look, ported from the share implementer's pixel-passed review-entry (sha1 6c3c3d903ac5):
   reading-UI type on the sync-note idiom, pin-box word buttons, no bordered box, ISO date. The two-step
   hold-to-dismiss semantics stay THIS lane's (M8: a first tap arms, then a continuous pointer hold confirms;
   keyboard never confirms), and the props-driven review contract is unchanged. */
const fmtWhen = (at) => {
    const d = new Date(typeof at === 'number' ? at : Date.parse(at));
    return isNaN(d) ? String(at) : d.toISOString().slice(0, 10);
};
function wipeText(s, cut) {
    const at = s.marker && s.marker.at;
    if (cut) return `the service confirmed the wipe was applied \u00b7 answer from ${fmtWhen(cut)}, not a live status`;
    if (s.status === 'disabled') return s.refused
        ? 'the wipe was not started: this browser cannot keep a recovery record'
        : 'recovery tracking unavailable in this browser mode';
    if (s.status === 'fact') return `a wipe outcome stayed unknown since ${fmtWhen(at)} \u00b7 it was dismissed, not resolved \u00b7 physical deletion is not confirmed`;
    if (s.status === 'block') return `a wipe outcome is unknown since ${fmtWhen(at)} \u00b7 cannot check from this page \u00b7 no new wipe is sent from here while this notice stays \u00b7 physical deletion is not confirmed`;
    return at
        ? `an earlier wipe on this browser has no known outcome since ${fmtWhen(at)} \u00b7 not a block on your account \u00b7 physical deletion is not confirmed`
        : 'a stored wipe notice could not be read \u00b7 treated as an unknown outcome \u00b7 physical deletion is not confirmed';
}
/* pin-box word button with the house two-step hold for the destructive step: a first tap ARMS, then a
   continuous pointer hold (HOLD_MS) confirms; Enter/Space never confirm (M8), they only disarm. */
function HoldWord({ word, label, onDone, busy }) {
    const [armed, setArmed] = reactExports.useState(false);
    const [holding, setHolding] = reactExports.useState(false);
    const timer = reactExports.useRef(null);
    const stop = () => { window.clearTimeout(timer.current); timer.current = null; setHolding(false); };
    reactExports.useEffect(() => stop, []);
    const disarm = () => { stop(); setArmed(false); };
    const startHold = (e) => {
        e.preventDefault();
        if (busy) return;
        if (!armed) { setArmed(true); return; } // step one: arm only
        setHolding(true); timer.current = window.setTimeout(() => { disarm(); onDone(); }, HOLD_MS);
    };
    const words = String(word).split(' ');
    return jsxRuntimeExports.jsx('button', {
        type: 'button', className: 'face-choice box-submit' + (armed ? ' armed' : ''),
        'aria-label': armed ? label + ' - hold to confirm' : label, 'data-tip': label, disabled: !!busy,
        onPointerDown: startHold, onPointerUp: stop, onPointerLeave: stop, onPointerCancel: stop,
        onKeyDown: (ev) => { ev.preventDefault(); disarm(); }, // keyboard never confirms (M8)
        /* multi-word labels: each word stays whole, wrapping happens between words */
        children: jsxRuntimeExports.jsx('span', { className: 'box-words-row', children: words.map((w, k) => jsxRuntimeExports.jsx(BoxWord, { word: w }, k)) }),
    });
}
export function WipeRecoverySection({ state, checkable, onDismiss, onCheckReceipt } = {}) {
    /* review mode (props given): typed state in, recording callbacks out, zero storage writes (notice-review harness).
       production mode (no props): live wipeRecovery state + real actions. */
    const review = state !== undefined;
    const [live, setLive] = reactExports.useState(review ? null : wipeRecovery.state());
    const [cut, setCut] = reactExports.useState(null);
    const [busy, setBusy] = reactExports.useState(false);
    reactExports.useEffect(() => review ? undefined : (wipeRecovery.refresh(), wipeRecovery.subscribe(setLive)), [review]);
    const s = review ? state : live;
    if (s.status === 'none' && !cut) return null; // a fresh confirmation stays visible after the marker clears
    const blocking = s.status === 'block';
    const canCheck = checkable ?? hasGrant();
    const doDismiss = onDismiss ?? (() => wipeRecovery.dismiss());
    const doCheck = async () => {
        setBusy(true);
        const r = onCheckReceipt ? await onCheckReceipt() : await wipeRecovery.receiptCheck();
        setBusy(false);
        if (r && r.ok && r.applied) setCut(r.at || (s.marker && s.marker.at));
    };
    return jsxRuntimeExports.jsxs('div', { className: 'sync-note house-wipe-notice', role: 'status', 'data-wipe-recovery': s.status, children: [
        jsxRuntimeExports.jsx('span', { className: 'note-text', children: wipeText(s, cut) }),
        jsxRuntimeExports.jsxs('span', { className: 'house-wipe-actions', children: [
            !cut && !(s.marker && s.marker.dismissed) && s.status !== 'disabled'
                ? jsxRuntimeExports.jsx(HoldWord, { word: 'dismiss', label: 'dismiss (the outcome stays unknown)', onDone: doDismiss })
                : null,
            !cut && canCheck && blocking
                ? jsxRuntimeExports.jsx(HoldWord, { word: busy ? 'wait' : 'check receipt', label: 'ask the service for the stored receipt of this wipe; read-only', busy, onDone: () => void doCheck() })
                : null,
        ] }),
    ] });
}

/* The page the reset lands on says three things, in the house voice: something was already removed, the profile
   is locked by a cleanup that did not finish, and there is a way to finish it. Only for a cleanup the server
   called resumable - a plain unknown has no partial deletion to report. */
export function strandedText(s) {
    if (!s || !s.marker || s.marker.resumable !== true) return '';
    const when = s.marker.at ? fmtWhen(s.marker.at) : '';
    return `a cleanup stopped part way${when ? ` since ${when}` : ''} \u00b7 part of this profile is deleted and the rest cannot be opened with this code until the cleanup finishes \u00b7 run the wipe again with the same code to finish it`;
}

export { wipeRecovery };
