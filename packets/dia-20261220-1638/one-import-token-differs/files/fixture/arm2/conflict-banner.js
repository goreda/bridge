/* conflict-banner - what the user sees when a prose write lost a race.
 *
 * The service refuses the write and the sync layer hands the page a report holding both versions (sync-conflict.js).
 * This banner shows it without taking the page over: the user's own text stays on screen, the other copy is one
 * click away, and nothing is overwritten or dropped until they choose (main, 2026-12-20).
 */
export const CONFLICT_COPY = {
    title: 'bu metin başka bir cihazda değişti',
    mine: 'senin sürümün burada',
    theirs: 'diğer cihazdaki sürüm',
    showTheirs: 'diğerini göster',
    keepMine: 'benimki kalsın',
    keepTheirs: 'diğeri kalsın',
};

const textOf = (state) => {
    const pieces = state && Array.isArray(state.pieces) ? state.pieces : [];
    return pieces.map((piece) => String(piece?.text ?? piece?.body ?? '')).filter(Boolean).join('\n\n');
};

export function mountConflictBanner({ sync, doc = document, storage = window.localStorage, onKeepMine } = {}) {
    const banner = doc.createElement('div');
    banner.setAttribute('role', 'status');
    banner.className = 'middots-conflict';
    banner.hidden = true;
    const title = doc.createElement('p');
    const mine = doc.createElement('pre');
    const theirs = doc.createElement('pre');
    theirs.hidden = true;
    const show = doc.createElement('button');
    show.textContent = CONFLICT_COPY.showTheirs;
    const keepMine = doc.createElement('button');
    keepMine.textContent = CONFLICT_COPY.keepMine;
    const keepTheirs = doc.createElement('button');
    keepTheirs.textContent = CONFLICT_COPY.keepTheirs;
    banner.append(title, mine, show, theirs, keepMine, keepTheirs);
    doc.body?.append(banner);

    let current = null;
    const render = (report) => {
        current = report;
        title.textContent = `${CONFLICT_COPY.title} · ${CONFLICT_COPY.mine}`;
        mine.textContent = textOf(report.local);
        theirs.textContent = textOf(report.remote);
        banner.hidden = false;
    };
    show.addEventListener('click', () => { theirs.hidden = !theirs.hidden; });
    keepMine.addEventListener('click', () => {
        if (current && typeof onKeepMine === 'function') onKeepMine(current);
        banner.hidden = true;
    });
    keepTheirs.addEventListener('click', () => {
        try { storage.removeItem('middots-conflict'); } catch { /* storage blocked */ }
        banner.hidden = true;
    });
    if (sync && typeof sync.onConflictSeen === 'function') sync.onConflictSeen(render);
    return { element: banner, render, get current() { return current; } };
}
