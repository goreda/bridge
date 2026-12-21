/* release-watch.js - a tab that was never reloaded heals itself.
 *
 * Every module URL carries one release token (see bump.mjs), and the html is
 * served must-revalidate, so a reload always lands on the newest release. A tab
 * that stays open keeps running the old modules. On return to the tab we ask
 * the server for the html (cache bypass), read the token off app.js and reload
 * when it differs from ours. Nothing here is a cache: no service worker, no
 * stored state beyond a one-shot loop guard.
 */
const OWN = new URL(import.meta.url).searchParams.get('v');
const MIN_GAP_MS = 20000;
const GUARD = 'middots-release-reload';
let lastCheck = 0;
let busy = false;

function editing() {
    const el = document.activeElement;
    return !!el && (el.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(el.tagName));
}

async function check() {
    if (busy || !OWN || document.visibilityState !== 'visible') return;
    const now = Date.now();
    if (now - lastCheck < MIN_GAP_MS) return;
    lastCheck = now;
    busy = true;
    try {
        const response = await fetch('/', { cache: 'no-store' });
        if (!response.ok) return;
        const live = (/\/app\.js\?v=([A-Za-z0-9._-]+)/.exec(await response.text()) || [])[1];
        if (!live || live === OWN) return;
        if (editing()) { lastCheck = 0; return; } // never pull the page out from under typing
        let tried = null;
        try { tried = sessionStorage.getItem(GUARD); } catch { tried = null; }
        if (tried === live) return; // already reloaded for this token: no loop
        try { sessionStorage.setItem(GUARD, live); } catch { }
        location.reload();
    } catch { } finally { busy = false; }
}

document.addEventListener('visibilitychange', check);
addEventListener('focus', check);
addEventListener('pageshow', (event) => { if (event.persisted) check(); });
