import { j as runtime, r as React } from './vendor.js?v=20261219-dispatch-subreason-r1';
import { SYNC_URL, newestFirst, workDate } from './pieces.js?v=20261219-dispatch-subreason-r1';
import { token } from './sync.js?v=20261219-dispatch-subreason-r1';
import { Cover, Story } from './reading.js?v=20261219-dispatch-subreason-r1';

const jsx = runtime.jsx;
/* Shelf data remains read-only. Viewing choices are stored by the authenticated viewer. */
function bridgeShelf(archive, state) {
    const work = state?.pieces;
    const pieces = Array.isArray(work) ? newestFirst(work, workDate).map(p => {
        const v = p.versions?.[p.current] ?? p.versions?.[0];
        if (!v) throw new Error('shelf unavailable');
        return { id: p.id, folder: p.folder ?? 'unarchive', title: v.title ?? p.title,
            when: v.when, blocks: v.lines ?? [], runs: true, endmark: p.hasEndmark,
            audio: p.audio ?? [], note: p.note, dialogue: p.dialogue };
    }) : newestFirst(archive?.pieces ?? [], p => p.when).map(p => ({ ...p, folder: p.folder ?? 'unarchive' }));
    const gone = new Set(state?.goneFolders ?? []);
    const names = state?.folderNames ?? {};
    const folders = new Map();
    for (const f of [...(archive?.folders ?? [{ id: 'unarchive', title: 'unarchive' }]), ...(state?.folders ?? [])]) {
        if (f && typeof f.id === 'string' && typeof f.title === 'string' && !gone.has(f.id))
            folders.set(f.id, { id: f.id, title: names[f.id] || f.title });
    }
    // An old archive can omit its folder metadata; never silently drop that folder's pieces.
    for (const p of pieces) if (!gone.has(p.folder) && !folders.has(p.folder))
        folders.set(p.folder, { id: p.folder, title: names[p.folder] || p.folder });
    return { folders: [...folders.values()], pieces: pieces.filter(p => !gone.has(p.folder)).map(p => ({ ...p,
        audio: (p.audio ?? []).map(a => {
            const name = a.file ?? a.src?.split('/').pop();
            if (!name || !/^[A-Za-z0-9_.-]+$/.test(name)) throw new Error('shelf unavailable');
            return { ...a, src: `${SYNC_URL}/bridge/instinct/audio/${encodeURIComponent(name)}` };
        }),
    })) };
}
function InstinctShelf({ measure, onMeasure, onNavigation, folds = {}, onFoldChange }) {
    const [shelf, setShelf] = React.useState(null);
    const [note, setNote] = React.useState('');
    const [folder, setFolder] = React.useState(null);
    const open = folds;
    const choose = React.useCallback(id => {
        setFolder(id);
        document.querySelector('.scroller')?.scrollTo({ top: 0 });
    }, []);
    React.useEffect(() => {
        const goToHit = hit => {
            choose(hit.folder); onFoldChange?.(hit.id, true);
            requestAnimationFrame(() => requestAnimationFrame(() => {
                const section = document.getElementById(hit.id);
                const target = hit.line < 0 ? section?.querySelector('.story-title') : section?.querySelectorAll('.story-text > p')[hit.line];
                target?.scrollIntoView({ block: 'center' });
            }));
        };
        onNavigation({ folders: shelf?.folders ?? [], folder, choose, goToHit,
            items: (shelf?.pieces ?? []).map(piece => ({ id: piece.id, folder: piece.folder, title: piece.title,
                lines: piece.blocks.map(block => typeof block === 'string' ? block : block.map(run => typeof run === 'string' ? run : run.text ?? '').join('')) })) });
        return () => onNavigation(null);
    }, [shelf, folder, choose, onNavigation, onFoldChange]);
    React.useEffect(() => {
        let active = true;
        const owner = token();
        const read = async path => {
            const r = await fetch(`${SYNC_URL}/bridge/instinct/${path}`, { headers: { Authorization: `Bearer ${owner}` }, cache: 'no-store', redirect: 'error' });
            if (r.status === 404) return null; // shelfLoadState
            if (!r.ok) throw new Error('shelf unavailable');
            return r.json();
        };
        Promise.all([read('archive'), read('state')]).then(([archive, current]) => {
            if (!active || owner !== token()) return;
            const next = bridgeShelf(archive, current?.state);
            setShelf(next);
        }).catch(() => { if (active) setNote('shelf unavailable'); });
        return () => { active = false; };
    }, []);
    if (!shelf) return jsx('div', { className: 'instinct-shelf', children: note ? jsx('p', { className: 'admin-note', role: 'status', children: note }) : null });
    if (!folder) return jsx('div', { className: 'instinct-shelf', children: jsx(Cover, {
        folders: shelf.folders, count: id => shelf.pieces.filter(p => p.folder === id).length,
        onOpen: choose, readOnly: true, showLogo: false,
    }) });
    const list = shelf.pieces.filter(p => p.folder === folder);
    return jsx('div', { className: 'instinct-shelf', children: list.length ? list.map((piece, i) => jsx(Story, {
        piece, num: list.length - i, open: open[piece.id] !== false, measure, onMeasure,
        onToggle: () => onFoldChange?.(piece.id, open[piece.id] === false),
    }, piece.id)) : jsx('section', { className: 'story', children: [
        jsx('div', { className: 'story-head', children: jsx('span', { className: 'story-title', children: shelf.folders.find(f => f.id === folder)?.title }) }, 'title'),
        jsx('div', { className: 'story-body', children: jsx('p', { className: 'admin-note', role: 'status', children: 'no pieces yet' }) }, 'empty'),
    ] }) });
}
export { InstinctShelf, bridgeShelf };
