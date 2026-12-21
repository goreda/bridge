import { r as reactExports, j as jsxRuntimeExports } from './vendor.js?v=20261219-dispatch-subreason-r1';
import { Logo } from './reading.js?v=20261219-dispatch-subreason-r1';
import { backupNote, editorLocalKey, SRC_FILES, stashBackup } from './admin-shared.js?v=20261219-dispatch-subreason-r1';
import { ADMIN_TOKEN_KEY, AdminRings, AdminTitles, SideDoor, adminCall, ringBtn, trayArrow } from './admin.js?v=20261219-dispatch-subreason-r1';

/* Token spans must concatenate back to the source unchanged: edits use the original text. */
function tokenize(src, lang) {
    const out = [];
    const push = (t, s) => { if (s) out.push({ t, s }); };
    /* one pass over js code; stopOnBrace: return at the '}' that closes a ${ (not consumed).
       out null: scan only, keep nothing (the ${} inside a template stays string-colored) */
    function scanJs(i, stopOnBrace, keep) {
        const n = src.length;
        let depth = 0;
        let prev = ''; /* the last significant char: a '/' after a value is division, else a regex opens */
        const KWJS = /^(?:const|let|var|function|return|if|else|for|while|do|break|continue|new|typeof|instanceof|in|of|class|extends|super|this|null|undefined|true|false|try|catch|finally|throw|switch|case|default|delete|void|yield|async|await|import|export|from|static|get|set)\b/;
        const word = /^[A-Za-z_$][\w$]*/;
        const num = /^(?:\d+(?:\.\d+)?|\.\d+)(?:[eE][+-]?\d+)?\b/;
        const pun = /^[[\]();,.:+\-*%=<>!&|?^~@#]+/; /* braces are structure - the { } branches own them, never a pun run */
        const note = (t, s) => {
            if (keep) push(t, s);
            const sig = s.replace(/\s+/g, '');
            if (sig) prev = sig.slice(-1);
            if (t === 'kw' && /^(?:return|typeof|case|in|of|new|delete|void|yield|await|else|do)$/.test(s)) prev = '';
        };
        while (i < n) {
            const c = src[i];
            if (c === '{' ) { depth++; note('pun', c); i++; continue; }
            if (c === '}') {
                if (depth === 0 && stopOnBrace) return i;
                if (depth > 0) depth--;
                note('pun', c); i++; continue;
            }
            if (src.startsWith('/*', i)) {
                const e = src.indexOf('*/', i + 2);
                const end = e === -1 ? n : e + 2;
                note('com', src.slice(i, end)); i = end; continue;
            }
            if (src.startsWith('//', i)) {
                let e = src.indexOf('\n', i + 2);
                if (e === -1) e = n;
                note('com', src.slice(i, e)); i = e; continue;
            }
            if (c === "'" || c === '"') {
                let j = i + 1;
                while (j < n && src[j] !== c && src[j] !== '\n') { if (src[j] === '\\') j++; j++; }
                if (j < n && src[j] === c) j++;
                note('str', src.slice(i, j)); i = j; continue;
            }
            if (c === '/' && !/[\w$)\]'"`]/.test(prev)) {
                let j = i + 1, inClass = false;
                while (j < n) {
                    const d = src[j];
                    if (d === '\\') { j += 2; continue; }
                    if (d === '[') { inClass = true; j++; continue; }
                    if (d === ']') { inClass = false; j++; continue; }
                    if (d === '/' && !inClass) { j++; break; }
                    if (d === '\n') break;
                    j++;
                }
                if (j <= n && src[j - 1] === '/') {
                    while (j < n && /[a-z]/.test(src[j])) j++;
                    note('pun', src.slice(i, j)); i = j; continue;
                }
                note('pun', '/'); i++; continue; /* it was division after all */
            }
            if (c === '`') {
                let j = i + 1;
                while (j < n) {
                    const d = src[j];
                    if (d === '\\') { j += 2; continue; }
                    if (d === '`') { j++; break; }
                    if (d === '$' && src[j + 1] === '{') {
                        j = scanJs(j + 2, true, false); /* the ${} code, scanned by the same machine */
                        j++; /* the } it stopped at */
                        continue;
                    }
                    j++;
                }
                note('str', src.slice(i, j)); i = j; continue;
            }
            let m;
            if ((m = src.slice(i).match(KWJS))) { note('kw', m[0]); i += m[0].length; continue; }
            if ((m = src.slice(i).match(num))) { note('num', m[0]); i += m[0].length; continue; }
            if ((m = src.slice(i).match(word))) { note('nil', m[0]); i += m[0].length; continue; }
            if ((m = src.slice(i).match(pun))) { note('pun', m[0]); i += m[0].length; continue; }
            note('nil', c); i++;
        }
        return i;
    }
    if (lang === 'js') { scanJs(0, false, true); return out; }

    /* css and html stay flat scans - no nesting there */
    let i = 0; const n = src.length;
    const KWCSS = /^(?:@media|@supports|@keyframes|@import|@font-face)\b/;
    const word = /^[A-Za-z_$][\w$-]*/;
    const num = /^(?:\d+(?:\.\d+)?|\.\d+)\b/;
    const pun = /^[{}[\]();,.:+\-*\/%=<>!&|?^~@#]+/;
    while (i < n) {
        const c = src[i];
        let m;
        if (lang === 'html' && src.startsWith('<!--', i)) {
            const e = src.indexOf('-->', i + 4); const end = e === -1 ? n : e + 3;
            push('com', src.slice(i, end)); i = end; continue;
        }
        if (lang === 'css' && src.startsWith('/*', i)) {
            const e = src.indexOf('*/', i + 2); const end = e === -1 ? n : e + 2;
            push('com', src.slice(i, end)); i = end; continue;
        }
        if (c === "'" || c === '"') {
            let j = i + 1;
            while (j < n && src[j] !== c && src[j] !== '\n') { if (src[j] === '\\') j++; j++; }
            if (j < n && src[j] === c) j++;
            push('str', src.slice(i, j)); i = j; continue;
        }
        if (lang === 'css' && (m = src.slice(i).match(KWCSS))) { push('kw', m[0]); i += m[0].length; continue; }
        if (lang === 'css' && (m = src.slice(i).match(/^--[a-zA-Z-]+/))) { push('kw', m[0]); i += m[0].length; continue; }
        if (lang === 'css' && (m = src.slice(i).match(/^#[0-9a-fA-F]{3,8}\b/))) { push('num', m[0]); i += m[0].length; continue; }
        if (lang === 'html' && (m = src.slice(i).match(/^<\/?[a-zA-Z][\w-]*/))) { push('kw', m[0]); i += m[0].length; continue; }
        if ((m = src.slice(i).match(num))) { push('num', m[0]); i += m[0].length; continue; }
        if ((m = src.slice(i).match(word))) { push('nil', m[0]); i += m[0].length; continue; }
        if ((m = src.slice(i).match(pun))) { push('pun', m[0]); i += m[0].length; continue; }
        push('nil', c); i++;
    }
    return out;
}
/* lines(tokens) -> [[{t,s}...] per line]; segments split at newlines, nothing lost */
function lines(tokens) {
    const out = [[]];
    for (const { t, s } of tokens) {
        let start = 0;
        for (let j = 0; j < s.length; j++) {
            if (s[j] === '\n') { out[out.length - 1].push({ t, s: s.slice(start, j) }); out.push([]); start = j + 1; }
        }
        out[out.length - 1].push({ t, s: s.slice(start) });
    }
    return out;
}

/* ---- the code surface: the editor in the site's own hand --------------------
 * A transparent textarea rides over a highlighted view: the view owns the colors
 * and the line numbers, the textarea owns the caret and the keys. Both share one
 * font metric and one wrap: the code reflows to the measure, like the text does -
 * the width grip never covers a line, it re-lays it (his ruling, 27 Sep 20:54).
 * The painted lines sit where a hidden mirror says the textarea wrapped them:
 * measuring beats counting (hanging spaces and punctuation pairs fooled the
 * column arithmetic), so only the lines near the viewport need rendering.
 * Retokenizing waits for a pause in typing, never blocks a keystroke. */
/* Fold ranges are a view of the source, never a change to the saved file. Braces inside
   strings/comments are ignored by the existing tokenizer. HTML uses matching tags. */
function codeBlocks(source, lang) {
    const starts = [0];
    for (let i = 0; i < source.length; i++) if (source[i] === '\n') starts.push(i + 1);
    const lineAt = (at) => {
        let lo = 0, hi = starts.length;
        while (lo + 1 < hi) { const m = (lo + hi) >>> 1; if (starts[m] <= at) lo = m; else hi = m; }
        return lo;
    };
    const out = new Map();
    if (lang === 'html') {
        const stack = [];
        const tags = /<!--([\s\S]*?)-->|<\/?([A-Za-z][\w:-]*)(?:\s+(?:"[^"]*"|'[^']*'|[^'">])*)?\s*\/?>/g;
        for (const m of source.matchAll(tags)) {
            if (!m[2]) continue;
            const closing = m[0].startsWith('</');
            const name = m[2].toLowerCase();
            if (!closing && !m[0].endsWith('/>') && !/^(?:area|base|br|col|embed|hr|img|input|link|meta|param|source|track|wbr)$/.test(name)) stack.push({ name, line: lineAt(m.index) });
            if (closing) {
                const i = stack.findLastIndex(x => x.name === name);
                if (i >= 0) {
                    const open = stack[i]; stack.length = i;
                    const end = lineAt(m.index);
                    if (end > open.line + 1) out.set(open.line, end);
                }
            }
        }
    } else {
        const stack = [];
        let at = 0;
        for (const t of tokenize(source, lang)) {
            if (t.t !== 'str' && t.t !== 'com') {
                for (let i = 0; i < t.s.length; i++) {
                    const c = t.s[i];
                    if (c === '{' || c === '[') stack.push({ c, line: lineAt(at + i) });
                    if (c === '}' || c === ']') {
                        const i0 = stack.findLastIndex(x => x.c === (c === '}' ? '{' : '['));
                        if (i0 >= 0) {
                            const open = stack[i0]; stack.length = i0;
                            const end = lineAt(at + i);
                            if (end > open.line + 1) out.set(open.line, end);
                        }
                    }
                }
            }
            at += t.s.length;
        }
    }
    return out;
}
function foldedSource(source, blocks, folded) {
    const original = source.split('\n');
    const visible = [];
    const sourceLines = [];
    for (let i = 0; i < original.length; i++) {
        visible.push(original[i]); sourceLines.push(i);
        if (folded.has(i) && blocks.has(i)) {
            const end = blocks.get(i);
            if (end > i + 1) { visible.push('  · ·  ' + (end - i - 1) + ' folded'); sourceLines.push(-1); }
            i = end - 1;
        }
    }
    return { text: visible.join('\n'), sourceLines };
}
function CodeSurface({ value, onChange, lang, query, folded, setFolded, readOnly = false }) {
    const blocks = reactExports.useMemo(() => codeBlocks(value, lang), [value, lang]);
    const projection = reactExports.useMemo(() => foldedSource(value, blocks, folded), [value, blocks, folded]);
    const shown = projection.text;
    const isFolded = folded.size > 0;
    const matches = reactExports.useMemo(() => {
        if (!query) return [];
        const out = []; let at = 0; const hay = shown.toLocaleLowerCase(), needle = query.toLocaleLowerCase();
        while ((at = hay.indexOf(needle, at)) !== -1) { out.push(at); at += Math.max(needle.length, 1); }
        return out;
    }, [shown, query]);
    const taRef = reactExports.useRef(null);
    const [selection, setSelection] = reactExports.useState({ start: 0, end: 0, from: 0, to: 0 });
    const updateSelection = () => {
        const t = taRef.current;
        if (!t) return;
        const a = t.value.slice(0, t.selectionStart).split('\n').length - 1;
        const last = t.selectionEnd > t.selectionStart ? t.selectionEnd - 1 : t.selectionEnd;
        const b = t.value.slice(0, last).split('\n').length - 1;
        setSelection({ start: a, end: b, from: t.selectionStart, to: t.selectionEnd });
    };
    reactExports.useEffect(() => {
        document.addEventListener('selectionchange', updateSelection);
        return () => document.removeEventListener('selectionchange', updateSelection);
    }, []);
    const measureRef = reactExports.useRef(null);
    const [win, setWin] = reactExports.useState({ top: 0, vh: 800, lh: 18, w: 0 });
    const [cum, setCum] = reactExports.useState(() => new Float64Array(1));
    const [childV, setChildV] = reactExports.useState(0);
    const [mTick, setMTick] = reactExports.useState(0);
    const [toks, setToks] = reactExports.useState(() => tokenize(shown, lang));
    /* Typing waits a beat to retokenize; a fold changes the textarea projection at
       once, so its painted rows and mirror must change in the same frame. */
    reactExports.useLayoutEffect(() => {
        setToks(tokenize(shown, lang));
    }, [folded, lang]);
    reactExports.useEffect(() => {
        const id = window.setTimeout(() => setToks(tokenize(shown, lang)), 250);
        return () => window.clearTimeout(id);
    }, [shown, lang]);
    reactExports.useEffect(() => {
        const ta = taRef.current;
        if (!ta) return;
        const read = () => {
            const probe = getComputedStyle(ta);
            setWin((w) => ({
                ...w,
                vh: ta.closest('.scroller')?.clientHeight ?? window.innerHeight,
                w: ta.clientWidth,
                lh: parseFloat(probe.lineHeight) || w.lh,
            }));
        };
        read();
        const sc = ta.closest('.scroller');
        const onPageScroll = () => {
            if (!sc) return;
            const relative = ta.getBoundingClientRect().top - sc.getBoundingClientRect().top;
            setWin(w => ({ ...w, top: Math.max(0, -relative), vh: sc.clientHeight }));
        };
        const ro = new ResizeObserver(read);
        ro.observe(ta);
        if (sc) { sc.addEventListener('scroll', onPageScroll, { passive: true }); onPageScroll(); }
        const typographyChanged = () => { read(); setMTick(t => t + 1); };
        const typeObserver = new MutationObserver(typographyChanged);
        if (sc) typeObserver.observe(sc, { attributes: true, attributeFilter: ['style'] });
        document.fonts?.addEventListener('loadingdone', typographyChanged);
        if (document.fonts?.ready) document.fonts.ready.then(typographyChanged);
        return () => {
            ro.disconnect(); typeObserver.disconnect();
            document.fonts?.removeEventListener('loadingdone', typographyChanged);
            if (sc) sc.removeEventListener('scroll', onPageScroll);
        };
    }, []);
    const rows = reactExports.useMemo(() => lines(toks), [toks]);
    /* the wrap map is measured, never computed: a hidden mirror of the text, same box
       and same styles as the textarea, gives back each line's true height - the browser's
       own breaks (hanging spaces, punctuation pairs, tabs) decide where lines wrap, so
       the painted line and the caret's line sit on the same rows at any measure. */
    reactExports.useLayoutEffect(() => {
        const el = measureRef.current;
        if (!el) return;
        const frag = document.createDocumentFragment();
        for (const r of rows) {
            const d = document.createElement('div');
            d.textContent = r.map((t) => t.s).join('');
            frag.appendChild(d);
        }
        el.replaceChildren(frag);
        setChildV((v) => v + 1);
    }, [rows]);
    reactExports.useLayoutEffect(() => {
        const el = measureRef.current;
        const ta = taRef.current;
        if (!el || !ta) return;
        const kids = el.children;
        if (kids.length !== rows.length) return;
        /* the mirror counts each line's rows; the textarea's own line pitch rides a hair
           off the css line-height (its scrollHeight says so), so positions scale to the
           textarea's pitch - the caret and the paint read from one ruler. */
        const mirrorLh = parseFloat(getComputedStyle(el).lineHeight) || 20;
        const padT = parseFloat(getComputedStyle(ta).paddingTop) || 0;
        let rowCount = 0;
        const r = new Float64Array(rows.length + 1);
        for (let i = 0; i < kids.length; i++) {
            r[i] = rowCount;
            rowCount += kids[i].offsetHeight / mirrorLh;
        }
        r[rows.length] = rowCount;
        /* The editor has a viewport-sized min-height. A short folded projection
           cannot fill that viewport, so scrollHeight / rowCount would inflate the
           pitch from 18px to hundreds of pixels. Measure against a temporary
           one-row height that defeats the CSS min-height, then restore it. */
        const oldMin = ta.style.minHeight;
        ta.style.minHeight = '0';
        ta.style.height = '0px';
        const taPitch = rowCount > 0 ? (ta.scrollHeight - padT) / rowCount : mirrorLh;
        const c = new Float64Array(rows.length + 1);
        for (let i = 0; i <= rows.length; i++) c[i] = r[i] * taPitch;
        setCum(c);
        ta.style.height = `${Math.ceil(rowCount * taPitch + padT)}px`;
        ta.style.minHeight = oldMin;
        if (ta.parentElement) ta.parentElement.style.height = ta.style.height;
    }, [rows, childV, win.w, mTick]);
    const findLine = (px) => {
        let lo = 0,
            hi = rows.length - 1;
        while (lo < hi) {
            const m = (lo + hi) >> 1;
            if (cum[m + 1] <= px) lo = m + 1;
            else hi = m;
        }
        return lo;
    };
    const first = Math.max(0, findLine(win.top) - 12);
    const last = Math.min(rows.length - 1, findLine(win.top + win.vh) + 12);
    /* Paint the selected glyphs in the same layer as syntax. The textarea's native
       selection cannot invert text painted behind it, so it supplies only the
       caret/selection geometry; split tokens at the actual UTF-16 selection offsets. */
    const paintRow = (row, offset) => {
        const parts = [];
        let at = offset;
        for (const tk of row) {
            const end = at + tk.s.length;
            const from = Math.max(at, Math.min(end, selection.from));
            const to = Math.max(at, Math.min(end, selection.to));
            const base = tk.t === 'nil' ? '' : `tok-${tk.t}`;
            const put = (text, picked, begin) => {
                if (!text) return;
                const cuts = [0, text.length];
                let lo = 0, hi = matches.length;
                while (lo < hi) { const mid = (lo + hi) >>> 1; if (matches[mid] + query.length <= begin) lo = mid + 1; else hi = mid; }
                const nearby = [];
                for (let index = lo; index < matches.length; index++) {
                    const m = matches[index];
                    if (m >= begin + text.length) break;
                    nearby.push(m);
                    if (m + query.length <= begin) continue;
                    cuts.push(Math.max(0, m - begin), Math.min(text.length, m + query.length - begin));
                }
                cuts.sort((a, b) => a - b);
                for (let k = 1; k < cuts.length; k++) {
                    const a = cuts[k - 1], b = cuts[k];
                    if (a === b) continue;
                    const marked = nearby.some(m => m <= begin + a && m + query.length > begin + a);
                    parts.push(jsxRuntimeExports.jsx('span', {
                        className: [base, picked ? 'code-picked' : '', marked ? 'code-match' : ''].filter(Boolean).join(' ') || undefined,
                        children: text.slice(a, b),
                    }, parts.length));
                }
            };
            put(tk.s.slice(0, from - at), false, at);
            put(tk.s.slice(from - at, to - at), true, from);
            put(tk.s.slice(to - at), false, to);
            at = end;
        }
        return parts;
    };
    const visRows = [];
    const visNums = [];
    const rowOffsets = reactExports.useMemo(() => {
        const offsets = new Uint32Array(rows.length);
        let sourceOffset = 0;
        for (let i = 0; i < rows.length; i++) {
            offsets[i] = sourceOffset;
            sourceOffset += rows[i].reduce((n, tk) => n + tk.s.length, 0) + 1;
        }
        return offsets;
    }, [rows]);
    for (let i = first; i <= last; i++) {
        visRows.push(jsxRuntimeExports.jsx('div', { className: 'code-line', style: { top: cum[i] + 'px' }, children: paintRow(rows[i], rowOffsets[i]) }, i));
        const sourceLine = projection.sourceLines[i];
        const foldEnd = blocks.get(sourceLine);
        visNums.push(jsxRuntimeExports.jsxs('div', { className: `code-num${i >= selection.start && i <= selection.end ? ' active' : ''}`, style: { top: cum[i] + 'px' }, children: [
            foldEnd !== undefined && jsxRuntimeExports.jsx('button', { type: 'button', className: `code-fold${folded.has(sourceLine) ? ' closed' : ''}`, 'aria-label': `${folded.has(sourceLine) ? 'unfold' : 'fold'} lines ${sourceLine + 1}-${foldEnd + 1}`, onClick: () => { const next = new Set(folded); if (next.has(sourceLine)) next.delete(sourceLine); else next.add(sourceLine); setFolded(next); }, children: '·' }),
            sourceLine >= 0 ? String(sourceLine + 1) : '· ·'
        ] }, i));
    }
    const shift = {}; // the whole page scrolls; painted rows use document coordinates
    return jsxRuntimeExports.jsxs('div', {
        className: 'code-surface',
        children: [
            jsxRuntimeExports.jsx('div', { ref: measureRef, className: 'code-measure', 'aria-hidden': 'true' }),
            jsxRuntimeExports.jsx('div', {
                className: 'code-gutter',
                children: jsxRuntimeExports.jsx('div', { className: 'code-shift', style: shift, children: visNums }),
            }),
            jsxRuntimeExports.jsx('div', {
                className: 'code-view',
                'aria-hidden': 'true',
                children: jsxRuntimeExports.jsx('div', { className: 'code-shift', style: shift, children: visRows }),
            }),
            jsxRuntimeExports.jsx('textarea', {
                ref: taRef,
                className: 'code-input',
                value: shown,
                readOnly: isFolded || readOnly,
                spellCheck: false,
                autoCapitalize: 'off',
                autoCorrect: 'off',
                'aria-label': 'the file, as code',
                onChange: (e) => { if (!isFolded && !readOnly) onChange(e.target.value); },
                onSelect: updateSelection, onMouseUp: updateSelection, onKeyUp: updateSelection,
                onFocus: () => { if (isFolded) setFolded(new Set()); },
            }),
        ],
    });
}

/* ---- the code editor (#/admin/edit) --------------------------------------
 * His own source in his own layout: the code's titles where titles live, the
 * text in the main area. Typing costs nothing - the editor keeps its own copy;
 * "apply" hands the file to the preview, "publish" commits what was applied.
 * Neither button fires itself, and publish only after the preview says safe.
 */
function EditorPage({ go }) {
    const [files, setFiles] = reactExports.useState(null);
    const [current, setCurrent] = reactExports.useState(() => { try { return sessionStorage.getItem('middots-admin-file') || 'app.js'; } catch { return 'app.js'; } });
    const [text, setText] = reactExports.useState(null);
    const [applied, setApplied] = reactExports.useState({});
    const [dirty, setDirty] = reactExports.useState(false);
    const [findOpen, setFindOpen] = reactExports.useState(false);
    const [query, setQuery] = reactExports.useState('');
    const [hitIndex, setHitIndex] = reactExports.useState(0);
    const [folded, setFolded] = reactExports.useState(new Set());
    const findInput = reactExports.useRef(null);
    const codeRef = reactExports.useRef(null);
    const [findRight, setFindRight] = reactExports.useState(56);
    reactExports.useEffect(() => {
        const update = () => { const rect = codeRef.current?.getBoundingClientRect(); if (rect) setFindRight(Math.max(56, innerWidth - rect.right)); };
        update(); window.addEventListener('resize', update);
        const ro = new ResizeObserver(update); if (codeRef.current) ro.observe(codeRef.current);
        return () => { window.removeEventListener('resize', update); ro.disconnect(); };
    }, []);
    reactExports.useEffect(() => { setFolded(new Set()); setQuery(''); setFindOpen(false); }, [current]);
    reactExports.useEffect(() => { if (findOpen) findInput.current?.focus(); }, [findOpen]);
    reactExports.useEffect(() => {
        const key = e => { if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'f' && document.querySelector('.editor-page')) { e.preventDefault(); setFindOpen(true); } };
        document.addEventListener('keydown', key); return () => document.removeEventListener('keydown', key);
    }, []);
    const findHits = reactExports.useMemo(() => {
        if (!query || text === null) return [];
        const out = []; const hay = text.toLocaleLowerCase(), needle = query.toLocaleLowerCase(); let i = 0;
        while ((i = hay.indexOf(needle, i)) !== -1) { out.push(i); i += Math.max(needle.length, 1); }
        return out;
    }, [query, text]);
    reactExports.useEffect(() => {
        if (!findHits.length || !query) return;
        const input = codeRef.current?.querySelector('.code-input');
        const sc = input?.closest('.scroller');
        if (!input || !sc) return;
        const line = text.slice(0, findHits[0]).split('\n').length - 1;
        const top = input.getBoundingClientRect().top - sc.getBoundingClientRect().top + sc.scrollTop;
        const mirror = codeRef.current?.querySelector('.code-measure');
        const target = mirror?.children[line];
        if (target) sc.scrollTop = Math.max(0, top + target.offsetTop - sc.clientHeight / 2);
    }, [query, findHits]);
    const moveHit = (delta) => {
        if (!findHits.length) return;
        const next = (hitIndex + delta + findHits.length) % findHits.length;
        setHitIndex(next); setFolded(new Set());
        requestAnimationFrame(() => {
            const input = codeRef.current?.querySelector('.code-input'); if (!input) return;
            input.focus(); input.setSelectionRange(findHits[next], findHits[next] + query.length);
            const line = text.slice(0, findHits[next]).split('\n').length - 1;
            const sc = input.closest('.scroller');
            if (sc) { const top = input.getBoundingClientRect().top - sc.getBoundingClientRect().top + sc.scrollTop; const target = codeRef.current?.querySelector('.code-measure')?.children[line]; if (target) sc.scrollTop = Math.max(0, top + target.offsetTop - sc.clientHeight / 2); }
            findInput.current?.focus();
        });
    };
    const [busy, setBusy] = reactExports.useState(false);
    const [note, setNote] = reactExports.useState('');
    const [lastPub, setLastPub] = reactExports.useState(() => { try { return localStorage.getItem('middots-last-pub') || ''; } catch { return ''; } });
    const currentRef = reactExports.useRef(current);
    currentRef.current = current;
    const textRef = reactExports.useRef(text);
    textRef.current = text;
    const baseRef = reactExports.useRef(''); // what the copy was born against: the applied draft, else the repo

    const refresh = async () => {
        const t = await adminCall('/repo/tree');
        if (t.status === 401) {
            try { localStorage.removeItem(ADMIN_TOKEN_KEY); } catch { }
            return; // the walk-out effect in App does the rest
        }
        if (t.ok) setFiles((await t.json()).files ?? []);
        const d = await adminCall('/repo/drafts');
        if (d.ok) {
            const j = await d.json();
            const m = {};
            for (const x of j.drafts ?? []) m[x.path] = x.saved;
            setApplied(m);
        }
    };
    const load = async (path) => {
        setText(null);
        setNote('');
        let local = null;
        try { local = localStorage.getItem(editorLocalKey(path)) ?? null; } catch { local = undefined; }
        const dr = await adminCall(`/repo/draft?path=${encodeURIComponent(path)}`);
        const draftContent = dr.ok ? (await dr.json()).content : null;
        let base = draftContent;
        if (base === null) {
            const rf = await adminCall(`/repo/file?path=${encodeURIComponent(path)}`);
            base = rf.ok ? (await rf.json()).content : '';
        }
        baseRef.current = base ?? '';
        // his unapplied work comes back first; then the applied draft; then the repo
        const v = local ?? draftContent ?? baseRef.current;
        setText(v);
        try { localStorage.setItem(editorLocalKey(path), v); } catch { }
        setDirty(v !== baseRef.current);
    };
    reactExports.useEffect(() => {
        void refresh().catch(e => { window.__errR = String(e && e.stack || e); });
    }, []);
    /* the admin plus: a new file starts as an empty draft the worker records as made here, then opens */
    reactExports.useEffect(() => {
        const cb = async (e) => {
            const path = e.detail;
            if (!files?.some((f) => f.path === path)) {
                const r = await adminCall('/repo/draft', { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ path, content: '' }) });
                if (!r.ok) { setNote(r.status === 409 ? 'that file already exists' : 'the new file was not made'); return; }
                await refresh();
            }
            try { sessionStorage.setItem('middots-admin-file', path); } catch { }
            setCurrent(path);
        };
        window.addEventListener('admin-new-file', cb); return () => window.removeEventListener('admin-new-file', cb);
    }, [files]);
    /* phone: after a file is picked, its first line lands on the horizon */
    const landOnHorizon = () => {
        if (!window.matchMedia('(max-width: 700px)').matches) return;
        const sc = document.querySelector('.scroller');
        const view = document.querySelector('.editor-story .code-view');
        if (!sc || !view) return;
        const probe = document.createElement('span');
        probe.style.cssText = 'display:inline-block;width:0;height:0;vertical-align:baseline';
        (view.querySelector('div,span') || view).prepend(probe);
        const hp = document.createElement('div');
        hp.style.cssText = 'position:fixed;left:0;top:var(--hline);width:1px;height:0';
        document.body.append(hp);
        const delta = probe.getBoundingClientRect().top - hp.getBoundingClientRect().top;
        probe.remove(); hp.remove();
        sc.scrollTo({ top: sc.scrollTop + delta, behavior: 'smooth' });
    };
    reactExports.useEffect(() => {
        void load(current).then(() => {
            let picked = false;
            try { picked = sessionStorage.getItem('middots-admin-pick') === current; if (picked) sessionStorage.removeItem('middots-admin-pick'); } catch { }
            if (picked) requestAnimationFrame(() => requestAnimationFrame(landOnHorizon));
        }).catch(e => { window.__errL = String(e && e.stack || e); });
    }, [current]);

    const apply = async () => {
        setBusy(true);
        setNote('');
        try {
            const content = textRef.current ?? '';
            const r = await adminCall('/repo/draft', {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ path: currentRef.current, content }),
            });
            if (!r.ok) { setNote('the apply failed'); return; }
            baseRef.current = content;
            setDirty(false);
            await refresh();
            setNote('applied - the preview has it');
        } finally {
            setBusy(false);
        }
    };

    /* publish commits the applied drafts, one commit. Local copies that match what went
       out are let go; copies he kept editing stay, still dirty against the new repo */
    const publish = async () => {
        setBusy(true);
        setNote('');
        try {
            const before = {};
            for (const p of Object.keys(applied)) {
                const rf = await adminCall(`/repo/file?path=${encodeURIComponent(p)}`);
                if (rf.ok) before[p] = (await rf.json()).content;
            }
            const r = await adminCall('/repo/publish-src', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: '{}',
            });
            const j = await r.json().catch(() => ({}));
            if (!r.ok) { setNote(j.error ?? 'the publish failed - nothing moved'); return; }
            if (!j.committed) { setNote('nothing to publish'); return; }
            for (const p of j.paths ?? []) {
                const rf = await adminCall(`/repo/file?path=${encodeURIComponent(p)}`);
                const fresh = rf.ok ? (await rf.json()).content : null;
                let local = null;
                try { local = localStorage.getItem(editorLocalKey(p)); } catch { }
                if (fresh !== null && local === fresh) {
                    try { localStorage.removeItem(editorLocalKey(p)); } catch { }
                }
                if (p === currentRef.current && fresh !== null) {
                    baseRef.current = fresh;
                    setDirty((textRef.current ?? '') !== fresh);
                }
            }
            setApplied({});
            const backup = stashBackup({ when: Date.now(), sha: j.sha, files: before });
            setLastPub(j.sha ?? '');
            try { localStorage.setItem('middots-last-pub', j.sha ?? ''); } catch { }
            setNote(`published ${j.committed} ${j.committed === 1 ? 'file' : 'files'} (${j.sha}) - the page rebuilds in a minute or two` + backupNote(backup, { covered: Object.keys(before).length, wanted: (j.paths ?? []).length || Object.keys(applied).length }));
        } finally {
            setBusy(false);
        }
    };

    /* publish's own undo: the last commit's editable files come back from their parent commit
       through the worker's repo door (the page holds no key of its own), ride the draft door,
       and go out as one new commit. The timeline only ever grows; nothing is rewritten
       (his ruling, 28 Sep) */
    const revert = async () => {
        setBusy(true);
        setNote('');
        try {
            const d = await adminCall('/repo/drafts');
            const dj = d.ok ? await d.json().catch(() => null) : null;
            if (!dj || !Array.isArray(dj.drafts)) { setNote('cannot check applied changes - nothing moved'); return; }
            if (dj.drafts.length) { setNote('applied changes are waiting - publish them or let them go first'); return; }
            const head = await adminCall('/repo/commits?per_page=1').then((r) => (r.ok ? r.json() : null)).catch(() => null);
            const h = Array.isArray(head) ? head[0] : null;
            if (!h?.sha) { setNote('the last publish did not load'); return; }
            if (!lastPub || !h.sha.startsWith(lastPub)) { setNote('a newer publish exists - choose a version from the history'); return; }
            const det = await adminCall(`/repo/commits/${h.sha}`).then((r) => (r.ok ? r.json() : null)).catch(() => null);
            const parent = det?.parents?.[0]?.sha;
            const paths = (det?.files ?? []).map((x) => x.filename).filter((p) => SRC_FILES.includes(p));
            if (!parent || !paths.length) { setNote('the last publish touched nothing the page edits'); return; }
            const before = {}, wanted = {};
            for (const p of paths) {
                const rc = await adminCall(`/repo/file?path=${encodeURIComponent(p)}&ref=${parent}`);
                if (!rc.ok) { setNote(`the old ${p} did not load - nothing moved`); return; }
                wanted[p] = (await rc.json()).content;
                const rf = await adminCall(`/repo/file?path=${encodeURIComponent(p)}`);
                if (rf.ok) before[p] = (await rf.json()).content;
            }
            const freshHead = await adminCall('/repo/commits?per_page=1').then((r) => r.ok ? r.json() : null).catch(() => null);
            if (freshHead?.[0]?.sha !== h.sha) { setNote('a newer publish landed - nothing moved'); return; }
            for (const p of paths) {
                const put = await adminCall('/repo/draft', { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ path: p, content: wanted[p] }) });
                if (!put.ok) { setNote('the revert could not be staged - nothing moved'); return; }
            }
            const r = await adminCall('/repo/publish-src', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ message: `revert ${h.sha.slice(0, 7)}` }) });
            const j = await r.json().catch(() => ({}));
            if (!r.ok || !j.committed) { setNote(j.error ?? 'the revert failed'); return; }
            const backup = stashBackup({ when: Date.now(), sha: j.sha, files: before });
            setLastPub('');
            try { localStorage.removeItem('middots-last-pub'); } catch { }
            await refresh();
            setNote(`reverted ${h.sha.slice(0, 7)} - the page rebuilds in a minute or two` + backupNote(backup, { covered: Object.keys(before).length, wanted: paths.length }));
        } finally {
            setBusy(false);
        }
    };

    const nApplied = Object.keys(applied).length;
    const langOf = (p) => (p.endsWith('.js') ? 'js' : p.endsWith('.css') ? 'css' : p.endsWith('.json') ? 'json' : 'html');
    return jsxRuntimeExports.jsxs('div', {
        className: 'admin-page editor-page',
        children: [
            jsxRuntimeExports.jsx('div', { className: 'logo-slot', children: jsxRuntimeExports.jsx(Logo, { admin: true }) }),
            jsxRuntimeExports.jsx(AdminTitles, { go, on: 'admin/edit', files, current, setCurrent }),
            jsxRuntimeExports.jsxs('div', { className: `admin-finder${findOpen ? ' open' : ''}`, style: { right: findRight + 'px', '--find-width': `${Math.max(34, query.length * 7.3 + 4)}px` }, children: [
                jsxRuntimeExports.jsx('input', { ref: findInput, className: 'admin-find-input', 'aria-label': 'find in code', value: query,
                    onFocus: () => setFindOpen(true), onChange: e => { setFolded(new Set()); setQuery(e.target.value); setHitIndex(0); },
                    onKeyDown: e => { if (e.key === 'Enter') { e.preventDefault(); moveHit(e.shiftKey ? -1 : 1); } if (e.key === 'Escape') { setFindOpen(false); setQuery(''); e.currentTarget.blur(); } }
                }),
                jsxRuntimeExports.jsx('button', { type: 'button', className: 'admin-find-line', 'aria-label': 'find in code',
                    onClick: () => { setFindOpen(true); findInput.current?.focus(); }, children: '' }),
                query && jsxRuntimeExports.jsx('span', { className: 'admin-find-count', children: `${findHits.length ? hitIndex + 1 : 0} / ${findHits.length}` })
            ] }),
            jsxRuntimeExports.jsxs('div', {
                className: 'story editor-story open', /* the body never folds away under the pen; only the file list folds */
                children: [
                    jsxRuntimeExports.jsx('div', {
                        className: 'story-fold editor-fold',
                        children: jsxRuntimeExports.jsx('div', {
                            className: 'story-body editor-body', ref: codeRef,
                            children:
                                text === null
                                    ? jsxRuntimeExports.jsx('div', { className: 'editor-loading' })
                                    : jsxRuntimeExports.jsx(CodeSurface, {
                                          value: text,
                                          lang: langOf(current), query, folded, setFolded,
                                          onChange: (v) => {
                                              setText(v);
                                              setDirty(v !== baseRef.current);
                                              try { localStorage.setItem(editorLocalKey(current), v); } catch { }
                                          },
                                      }),
                        }),
                    }),
                ],
            }),
            jsxRuntimeExports.jsxs(AdminRings, {
                children: [
                    jsxRuntimeExports.jsx('span', { className: 'admin-ring-gap' }),
                    ringBtn(busy ? 'applying' : dirty ? 'apply' : 'applied', jsxRuntimeExports.jsx('span', { 'aria-hidden': true, children: '✓' }), busy || !dirty, () => void apply()),
                    ringBtn(busy ? 'publishing' : nApplied ? 'publish' : 'nothing to publish', trayArrow(true), busy || !nApplied, () => void publish()),
                    lastPub && ringBtn(busy ? 'reverting' : 'revert', trayArrow(false), busy, () => void revert()),
                ],
            }),
            note && jsxRuntimeExports.jsx('p', { className: 'admin-note', children: note }),
        ],
    });
}

/* ---- the changes folder (#/admin/changes) ---------------------------------
 * What stands between the repo and the preview, file by file: the same titles,
 * the same main area, buttons to let a draft go. Reading a title opens the
 * change itself - what leaves, what arrives, with a little around it.
 */
function ChangesPage({ go }) {
    const [rows, setRows] = reactExports.useState(null); // [{path, saved, added, removed, head, tail, a, b}]
    const [openPath, setOpenPath] = reactExports.useState(() => { try { return sessionStorage.getItem('middots-admin-change') || ''; } catch { return ''; } });
    reactExports.useEffect(() => { const cb = e => setOpenPath(e.detail); window.addEventListener('admin-change-path', cb); return () => window.removeEventListener('admin-change-path', cb); }, []);
    const [busy, setBusy] = reactExports.useState(false);
    const [note, setNote] = reactExports.useState('');

    const refresh = async () => {
        const r = await adminCall('/repo/drafts');
        if (r.status === 401) {
            try { localStorage.removeItem(ADMIN_TOKEN_KEY); } catch { }
            return;
        }
        if (!r.ok) { setNote('the drafts did not load'); return; }
        const j = await r.json();
        const out = [];
        for (const d of j.drafts ?? []) {
            const [dr, rf] = await Promise.all([
                adminCall(`/repo/draft?path=${encodeURIComponent(d.path)}`),
                adminCall(`/repo/file?path=${encodeURIComponent(d.path)}`),
            ]);
            if (!dr.ok || !rf.ok) continue;
            const a = (await rf.json()).content.split('\n');
            const b = (await dr.json()).content.split('\n');
            // common edges off, the change itself is what remains between them
            let head = 0;
            while (head < a.length && head < b.length && a[head] === b[head]) head++;
            let tail = 0;
            while (tail < a.length - head && tail < b.length - head && a[a.length - 1 - tail] === b[b.length - 1 - tail]) tail++;
            out.push({ path: d.path, saved: d.saved, added: b.length - head - tail, removed: a.length - head - tail, head, tail, a, b });
        }
        setRows(out);
    };
    reactExports.useEffect(() => {
        void refresh().catch(e => { window.__errR = String(e && e.stack || e); });
    }, []);

    const discard = async (path) => {
        setBusy(true);
        setNote('');
        try {
            await adminCall(`/repo/draft?path=${encodeURIComponent(path)}`, { method: 'DELETE' });
            setNote(`${path} let go - the repo copy stands`);
            if (openPath === path) setOpenPath('');
            await refresh();
        } finally {
            setBusy(false);
        }
    };

    const region = (r) => {
        // 3 lines around, the change between, long blocks folded with a count
        const FOLD = 60;
        const out = [];
        const ctx = r.a.slice(Math.max(0, r.head - 3), r.head);
        for (const l of ctx) out.push({ cls: 'diff-ctx', text: '  ' + l });
        const rem = r.a.slice(r.head, r.a.length - r.tail);
        const add = r.b.slice(r.head, r.b.length - r.tail);
        for (const l of rem.slice(0, FOLD)) out.push({ cls: 'diff-out', text: '- ' + l });
        if (rem.length > FOLD) out.push({ cls: 'diff-ctx', text: `  \u2026 ${rem.length - FOLD} more leave` });
        for (const l of add.slice(0, FOLD)) out.push({ cls: 'diff-in', text: '+ ' + l });
        if (add.length > FOLD) out.push({ cls: 'diff-ctx', text: `  \u2026 ${add.length - FOLD} more arrive` });
        const after = r.a.slice(r.a.length - r.tail, r.a.length - r.tail + 3);
        for (const l of after) out.push({ cls: 'diff-ctx', text: '  ' + l });
        return out;
    };

    const openRow = (rows ?? []).find((r) => r.path === openPath) ?? null;
    return jsxRuntimeExports.jsxs('div', {
        className: 'admin-page changes-page',
        children: [
            jsxRuntimeExports.jsx('div', { className: 'logo-slot', children: jsxRuntimeExports.jsx(Logo, { admin: true }) }),
            jsxRuntimeExports.jsx(AdminTitles, { go, on: 'admin/changes', rows }),
            jsxRuntimeExports.jsxs('div', {
                className: 'story editor-story open',
                children: [
                    jsxRuntimeExports.jsx('div', {
                        className: 'story-fold editor-fold',
                        children: jsxRuntimeExports.jsxs('div', {
                            className: 'story-body editor-body',
                            children: [
            openRow &&
                jsxRuntimeExports.jsxs('div', {
                    className: 'changes-open',
                    children: [
                        jsxRuntimeExports.jsx('button', {
                            className: 'admin-face-del',
                            disabled: busy,
                            onClick: () => void discard(openRow.path),
                            children: 'let go',
                        }),
                        jsxRuntimeExports.jsx('div', {
                            className: 'diff-block',
                            children: region(openRow).map((l, i) =>
                                jsxRuntimeExports.jsx('div', { className: l.cls, children: l.text || '\u00a0' }, i),
                            ),
                        }),
                    ],
                }),
            !openRow && rows !== null && rows.length > 0 && jsxRuntimeExports.jsx('p', { className: 'admin-note', children: 'a title on the left opens its change' }),
            rows !== null && !rows.length && jsxRuntimeExports.jsx('p', { className: 'admin-note', children: 'every file is the repo copy - apply something in the code first' }),
            note && jsxRuntimeExports.jsx('p', { className: 'admin-note', children: note }),
                            ],
                        }),
                    }),
                ],
            }),
        ],
    });
}

export { ChangesPage, CodeSurface, EditorPage };

