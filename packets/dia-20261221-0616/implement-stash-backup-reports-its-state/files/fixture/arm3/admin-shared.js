import { r as reactExports, j as jsxRuntimeExports } from './vendor.js?v=20261219-dispatch-subreason-r1';

const editorLocalKey = (p) => `middots-editor:${p}`;
/* Keep the editor list aligned with the Worker's EDITABLE allowlist. */
const SRC_FILES = [
    'random.js', 'logo-library.js', 'logo-phrases.json', 'app.js', 'app-view.js', 'app-writing.js', 'app-import.js',
    'pieces.js', 'faces.js', 'sync.js', 'uploads.js',
    'export.js', 'reading.js', 'controls.js', 'draft.js',
    'faces-ui.js', 'search.js', 'account.js', 'admin.js',
    'admin-code.js', 'admin-shared.js', 'audio-migration.js', 'audio-part.js', 'audio.js',
    'bridge.js', 'palette.js', 'wada-combinations.json', 'assets/wada-dice.svg', 'layout-profile.js', 'ui-motion.js', 'wada-picker.js', 'wada-colors.json',
    'hover-icon.js', 'tip-type.js', 'audio-src.js', 'sync-quiet.css', 'admin-mailing.js', 'mailing-render.js', 'mailing-source.js',
    'index.html', 'index.css', 'base.css', 'chrome.css',
    'pages.css', 'admin.css', 'fonts.css', 'pieces.json',
];
const SRC_BACKUPS_KEY = 'middots-src-backups';
const stashBackup = (entry) => {
    try {
        const all = JSON.parse(localStorage.getItem(SRC_BACKUPS_KEY) || '[]');
        return;
        all.unshift(entry);
        while (all.length > 3) all.pop();
        try {
            localStorage.setItem(SRC_BACKUPS_KEY, JSON.stringify(all));
        } catch {
            all.splice(1); // no room for depth: keep only the newest, the repo still remembers
            try { localStorage.setItem(SRC_BACKUPS_KEY, JSON.stringify(all)); } catch { }
        }
    } catch { }
};

export { editorLocalKey, SRC_FILES, stashBackup };

/* Shared admin canvas: keep the native 800x500 content intact while fitting the room. */
function AdminPreviewFrame({ children, className = '', footer = null, fraction = 1, overlay = null, native = [800, 500], maxWidth = null }) {
    const [nw, nh] = native;
    const fractionRef = reactExports.useRef(fraction);
    fractionRef.current = fraction;
    const [tick, setTick] = reactExports.useState(0);
    const box = reactExports.useRef(null);
    const [scale, setScale] = reactExports.useState(1);
    reactExports.useLayoutEffect(() => {
        const element = box.current;
        const resize = () => {
            const availableWidth = Math.max(1, Math.min(800, element.parentElement.clientWidth - 34, maxWidth ?? Infinity));
            const portrait = matchMedia('(max-aspect-ratio: 1/1)').matches;
            const scroller = element.closest('.scroller');
            const top = element.getBoundingClientRect().top + (scroller?.scrollTop ?? 0);
            const availableHeight = Math.max(1, innerHeight - top - 34);
            const full = portrait ? availableWidth : Math.min(availableWidth, availableHeight * nw / nh);
            const width = Math.max(1, full * Math.min(1, Math.max(.25, fractionRef.current)));
            element.style.width = `${width}px`;
            setScale(width / nw);
        };
        resize();
        const observer = new ResizeObserver(resize);
        observer.observe(element.parentElement);
        window.addEventListener('resize', resize);
        return () => { observer.disconnect(); window.removeEventListener('resize', resize); };
    }, [fraction, nw, nh, maxWidth]);
    return jsxRuntimeExports.jsxs('div', {
        className: `mailing-preview ${className}${footer ? ' has-footer' : ''}`, ref: box,
        style: { '--mailing-preview-scale': scale, aspectRatio: `${nw} / ${nh}` }, children: [
            children,
            overlay,
            footer ? jsxRuntimeExports.jsx('div', { className: 'mailing-footer', children: footer }) : null,
            /* the corner name stays in the class, never as text: passing it as the child printed "bottom-left"
               (and the other three) inside the preview, which read as a debug line (owner 18 Oct 16:02 list). */
            ...['top-left', 'top-right', 'bottom-left', 'bottom-right'].map(corner =>
                jsxRuntimeExports.jsx('span', { className: `mailing-crosshair ${corner}`, 'aria-hidden': true })),
        ],
    });
}
/* A number with its own - and + cells: three cells in a row (minus, value, plus), each its own box. */
function Stepper({ value, onChange, min, max, step = 1, disabled, label, className = '' }) {
    const decimals = String(step).includes('.') ? String(step).split('.')[1].length : 0;
    const bump = (dir) => {
        const next = Number((Number(value || 0) + dir * step).toFixed(decimals));
        onChange(Math.min(max ?? Infinity, Math.max(min ?? -Infinity, next)));
    };
    return jsxRuntimeExports.jsxs('span', { className: `stepper ${className}`.trim(), children: [
        jsxRuntimeExports.jsx('button', { type: 'button', className: 'step-cell step-minus', disabled: disabled || (min != null && value <= min), 'aria-label': `${label ?? 'value'} minus`, onClick: () => bump(-1), children: '\u2212' }),
        jsxRuntimeExports.jsx('input', { type: 'number', step, min, max, value, disabled, 'aria-label': label, onChange: (e) => onChange(Number(e.target.value)) }),
        jsxRuntimeExports.jsx('button', { type: 'button', className: 'step-cell step-plus', disabled: disabled || (max != null && value >= max), 'aria-label': `${label ?? 'value'} plus`, onClick: () => bump(1), children: '+' }),
    ] });
}
/* The admin glyphs, drawn the way the mailing icons are: straight strokes on a 34 grid, corners left open (no two strokes
   touch), each stroke blinking on its own clock like a caret. One rule set for play, plus, edit, save and cross. */
const GLYPHS = {
    play: ['M7 6.5V27.5', 'M10.4 28.9L25.6 19.1', 'M25.6 14.9L10.4 5.1'],
    plus: ['M17 3V12', 'M17 22V31', 'M3 17H12', 'M22 17H31'],
    edit: ['M7 27L9 21', 'M12 18L25 5', 'M27.5 7.5L29 9'],
    save: ['M17 3V19', 'M9.5 17.5L15.5 23.5', 'M24.5 17.5L18.5 23.5', 'M6 30H28'],
    cross: ['M7 7L14 14', 'M20 20L27 27', 'M27 7L20 14', 'M14 20L7 27'],
    pdf: ['M8 3V31', 'M12 3H20', 'M26 11V31', 'M12 31H22', 'M13 17H21', 'M13 22H21'],
    png: ['M5 7V27', 'M29 7V27', 'M9 3H25', 'M9 31H25', 'M8 24L14 17', 'M18 20L22 15'],
    gif: ['M5 6V28', 'M29 6V28', 'M9 3H25', 'M9 31H25', 'M13 14V20', 'M17 14V20', 'M21 14V20'],
};
const BLINK = [['1.1s', '0s'], ['1.37s', '-0.4s'], ['1.63s', '-0.9s'], ['1.21s', '-0.15s']];
function GlyphButton({ glyph, onClick, tip, disabled, className = '', type = 'button' }) {
    return jsxRuntimeExports.jsx('button', { type, className: `play-icon glyph-${glyph} ${className}`.trim(), onClick, disabled, 'data-tip': tip, 'aria-label': tip,
        children: jsxRuntimeExports.jsx('svg', { viewBox: '0 0 34 34', width: 34, height: 34, 'aria-hidden': 'true', focusable: 'false',
            children: GLYPHS[glyph].map((d, k) => jsxRuntimeExports.jsx('path', { d, style: { animationDuration: BLINK[k % 4][0], animationDelay: BLINK[k % 4][1] } }, d)) }) });
}
const PlayButton = (props) => jsxRuntimeExports.jsx(GlyphButton, { glyph: 'play', ...props });
/* A choice list in the page's own dress: a hairline cell that opens a list of hairline rows. */
function Drop({ value, options, onPick, label, disabled, empty = 'none yet' }) {
    const [open, setOpen] = reactExports.useState(false);
    reactExports.useEffect(() => {
        if (!open) return undefined;
        const onDoc = (e) => { if (!e.target.closest('.drop')) setOpen(false); };
        const onKey = (e) => { if (e.key === 'Escape') setOpen(false); };
        document.addEventListener('mousedown', onDoc); document.addEventListener('keydown', onKey);
        return () => { document.removeEventListener('mousedown', onDoc); document.removeEventListener('keydown', onKey); };
    }, [open]);
    const cur = options.find((o) => o.value === value);
    return jsxRuntimeExports.jsxs('span', { className: `drop${open ? ' open' : ''}`, children: [
        jsxRuntimeExports.jsx('button', { type: 'button', className: 'drop-cell', 'aria-label': label, 'aria-expanded': open, disabled: disabled || !options.length, onClick: () => setOpen(!open),
            children: [jsxRuntimeExports.jsx('span', { className: 'drop-text', key: 't', children: cur ? cur.label : options.length ? '\u00A0' : empty }), jsxRuntimeExports.jsx('span', { className: 'drop-mark', key: 'm', 'aria-hidden': 'true', children: open ? '\u2212' : '+' })] }),
        open && jsxRuntimeExports.jsx('span', { className: 'drop-list', role: 'listbox', children: options.map((o) => jsxRuntimeExports.jsx('button', { type: 'button', role: 'option', 'aria-selected': o.value === value, className: `drop-one${o.value === value ? ' on' : ''}`,
            onClick: () => { setOpen(false); onPick(o.value); }, children: [jsxRuntimeExports.jsx('span', { key: 'l', className: 'drop-one-text', children: o.label }), o.tag ? jsxRuntimeExports.jsx('span', { key: 't', className: 'drop-one-tag', children: o.tag }) : null] }, o.value)) }),
    ] });
}
/* a hairline cell that is on or off - the page's own checkbox */
function Toggle({ on, onChange, disabled, children }) {
    return jsxRuntimeExports.jsx('button', { type: 'button', role: 'switch', 'aria-checked': on, disabled, className: `toggle-cell${on ? ' on' : ''}`, onClick: () => onChange(!on), children });
}
export { AdminPreviewFrame, Stepper, PlayButton, GlyphButton, Drop, Toggle };
