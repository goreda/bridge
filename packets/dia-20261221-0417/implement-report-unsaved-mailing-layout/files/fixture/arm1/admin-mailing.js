import { AdminPreviewFrame, Stepper, PlayButton, GlyphButton } from './admin-shared.js?v=20261219-dispatch-subreason-r1';
import { integer } from './random.js?v=20261219-dispatch-subreason-r1';
import { r as reactExports, j as jsxRuntimeExports } from './vendor.js?v=20261219-dispatch-subreason-r1';
import { Logo } from './reading.js?v=20261219-dispatch-subreason-r1';
import { EXPORTS, saveBlob } from './mailing-export.js?v=20261219-dispatch-subreason-r1';
import { AdminTitles } from './admin.js?v=20261219-dispatch-subreason-r1';
import { CodeSurface } from './admin-code.js?v=20261219-dispatch-subreason-r1';
import { MAILING_SOURCE } from './mailing-source.js?v=20261219-dispatch-subreason-r1';
import { renderMail, variants, admissibleWidths, LAYOUT_POLICY, ROAM_GEOMETRY, validateLayout } from './mailing-render.js?v=20261219-dispatch-subreason-r1';

/* ---- the mailing (#/admin/mailing) ------------------------------------------
 * Live edit of the mail as it is drawn: kind, copy, width, horizon, logo. The frame
 * is the engine's own renderMail, so nothing here draws a second design. Edits are
 * apply-only: they live in this browser and never reach the mailing worker or its repo.
 * The certified fit tables describe the shipped copy only, so edited copy is measured
 * here and always carries the "uncertified" mark.
 */
const KINDS = ['join', 'back', 'edit', 'wipe', 'gone', 'email-old', 'email-new'];
const POLICY = LAYOUT_POLICY;
const certifiedWidths = (kind, variant) => { try { return admissibleWidths(kind, variant, LAYOUT_POLICY); } catch { return []; } };
const firstShipping = (kind) => Math.max(0, variants[kind].findIndex((_, i) => certifiedWidths(kind, i).length));
const KEY = 'middots-admin-mailing';
/* roaming logo contract (engine r2-safe-date + v10): x 4..796, y 4..480, anchor right when x + the logo's widest frame passes 796; it sits behind the text and may overlap it */
const anchorOf = (logo, x) => (x + ROAM_GEOMETRY[logo].maxWidth > 796 ? 'right' : 'left');
const draw = (lo, n) => integer(lo, lo + n - 1);
const clamp = (v, a, b) => Math.min(b, Math.max(a, Number.isFinite(v) ? v : a));
const load = () => { try { return JSON.parse(localStorage.getItem(KEY) || '{}'); } catch { return {}; } };

/* same rule as the engine's acceptsLines: every line two words or more, and at least the
 * minimum for its words; only the last line is exempt */
function fitRules(lines) {
    const bad = [];
    lines.forEach((words, i) => {
        const letters = words.reduce((n, w) => n + (w.match(/\p{L}/gu) || []).length, 0);
        const need = letters / words.length >= POLICY.longWordLetters ? POLICY.longWordMinimum : POLICY.shortWordMinimum;
        if (words.length < 2) bad.push(`line ${i + 1} is one word`);
        else if (i < lines.length - 1 && words.length < need) bad.push(`line ${i + 1} has ${words.length} words, needs ${need}`);
    });
    return bad;
}
function measureLines(doc) {
    const out = [];
    for (const p of doc.querySelectorAll('.copy p')) {
        const words = []; const walker = doc.createTreeWalker(p, NodeFilter.SHOW_TEXT);
        const rows = new Map();
        for (let n = walker.nextNode(); n; n = walker.nextNode()) {
            for (const m of n.data.matchAll(/\S+/g)) {
                const r = doc.createRange(); r.setStart(n, m.index); r.setEnd(n, m.index + m[0].length);
                const top = Math.round(r.getBoundingClientRect().top);
                if (!rows.has(top)) rows.set(top, []); rows.get(top).push(m[0]);
            }
        }
        for (const t of [...rows.keys()].sort((a, b) => a - b)) words.push(rows.get(t));
        out.push(...words);
    }
    return out;
}

/* Fit the real 800x500 mail canvas; scaling must not reflow the email. */
function MailingPreview({ html, frameRef, onLoad, footer, crop, overlay, size = [800, 500] }) {
    /* the frame is cut at the verizon: the iframe's own box ends on the line, the document keeps
     * its full canvas width, so the right edge of the preview IS the verizon (owner 01:56:36). */
    return jsxRuntimeExports.jsx(AdminPreviewFrame, { footer, overlay, native: [crop, size[1]], children:
        jsxRuntimeExports.jsx('iframe', { ref: frameRef, title: 'the mailing preview',
            className: 'mailing-frame', width: crop, height: size[1], style: { width: crop, height: size[1] },
            sandbox: 'allow-same-origin', srcDoc: html.replace('</head>', `<style>html,body{width:${size[0]}px!important;height:${size[1]}px!important;overflow:hidden!important}</style></head>`), onLoad }),
    });
}

function MailingPage({ go }) {
    const saved = reactExports.useMemo(load, []);
    const [kind, setKind] = reactExports.useState(saved.kind ?? 'join');
    const [variant, setVariant] = reactExports.useState(saved.variant ?? firstShipping(saved.kind ?? 'join'));
    const [text, setText] = reactExports.useState(saved.text ?? null); /* null = shipped copy */
    const [textWidth, setTextWidth] = reactExports.useState(saved.textWidth ?? certifiedWidths(saved.kind ?? 'join', saved.variant ?? firstShipping(saved.kind ?? 'join'))[0] ?? 360);
    const [mailW, setMailW] = reactExports.useState(saved.mailW ?? 800);
    const [mailH, setMailH] = reactExports.useState(saved.mailH ?? 500);
    const [horizon, setHorizon] = reactExports.useState(saved.horizon ?? 149);
    const [logo, setLogo] = reactExports.useState(saved.logo ?? 0);
    const [logoX, setLogoX] = reactExports.useState(saved.logoX ?? 560);
    const [logoY, setLogoY] = reactExports.useState(saved.logoY ?? 40);
    const [fit, setFit] = reactExports.useState({ bad: [], lines: 0 });
    const [typing, setTyping] = reactExports.useState(false);
    const [choosing, setChoosing] = reactExports.useState(false);
    const [busy, setBusy] = reactExports.useState('');
    const [problem, setProblem] = reactExports.useState('');
    const frame = reactExports.useRef(null);
    /* a child under "the mailing" opens that source file read-only in the code surface; 'preview' is the live mail */
    const [file, setFile] = reactExports.useState(() => { try { return sessionStorage.getItem('middots-admin-mailing-file') || 'preview'; } catch { return 'preview'; } });
    const [folded, setFolded] = reactExports.useState(new Set());
    reactExports.useEffect(() => { const cb = (e) => { setFile(e.detail); setFolded(new Set()); }; window.addEventListener('admin-mailing-file', cb); return () => window.removeEventListener('admin-mailing-file', cb); }, []);
    const shipped = variants[kind][variant] ?? variants[kind][0];
    const body = text ?? shipped.join('\n\n');
    /* the admin plus: start a copy of this mail to write over (the shipped copy stays untouched), pen in the text */
    const copyRef = reactExports.useRef(null);
    copyRef.current = { text, body };
    reactExports.useEffect(() => {
        const cb = (e) => {
            if (e.detail !== 'admin/mailing') return;
            try { sessionStorage.setItem('middots-admin-mailing-file', 'preview'); } catch { }
            setFile('preview'); setFolded(new Set()); setTyping(true);
            if (copyRef.current.text === null) setText(copyRef.current.body);
            setTimeout(() => document.querySelector('.mailing-text')?.focus(), 60);
        };
        window.addEventListener('admin-plus', cb); return () => window.removeEventListener('admin-plus', cb);
    }, []);
    reactExports.useEffect(() => { try { localStorage.setItem(KEY, JSON.stringify({ kind, variant, text, textWidth, horizon, logo, logoX, logoY, mailW, mailH })); } catch (e) { setProblem('not saved: ' + e.message); } }, [kind, variant, text, textWidth, horizon, logo, logoX, logoY, mailW, mailH]);
    const w = clamp(textWidth, POLICY.minWidth, POLICY.maxWidth);
    const html = reactExports.useMemo(() => {
        try {
            const presentation = { version: 1, kind, variant: variants[kind][variant] ? variant : 0, logo: clamp(logo, 0, 19), logoX: clamp(Math.round(logoX), 4, 796), logoY: clamp(Math.round(logoY), 4, 480), logoAnchor: anchorOf(clamp(logo, 0, 19), clamp(Math.round(logoX), 4, 796)), horizon: clamp(horizon, 0, 500), textWidth: w, verizonX: POLICY.textLeft + w };
            return renderMail({ kind, to: 'preview@example.com', url: kind === 'gone' ? null : 'https://middots.com/' + 'x'.repeat(43), sendAt: new Date().toISOString().replace(/\.\d+Z$/, '.000Z'), presentation, custom: text ?? undefined, size: { width: mailW, height: mailH } }).html;
        } catch (e) { return `<p style="color:#ccc;font:12px monospace">${String(e.message).replace(/</g, '&lt;')}</p>`; }
    }, [kind, variant, text, w, horizon, logo, logoX, logoY, mailW, mailH]);
    const measure = () => {
        const doc = frame.current?.contentDocument; if (!doc?.fonts) return;
        doc.fonts.ready.then(() => { const lines = measureLines(doc); setFit({ bad: fitRules(lines), lines: lines.length }); });
    };
    const reset = () => { setText(null); };
    const redraw = () => { const l = draw(0, 20), x = draw(4, 793); setLogo(l); setLogoX(x); setLogoY(draw(4, 477)); };
    const anchor = anchorOf(clamp(logo, 0, 19), clamp(Math.round(logoX), 4, 796));
    const certified = (() => {
        if (text !== null || mailW !== 800 || mailH !== 500) return false;
        try { validateLayout(kind, variant, { layoutVersion: 2, terminalMinimum: POLICY.terminalMinimum, textWidth: w, verizonX: POLICY.textLeft + w, horizon }, POLICY); return true; } catch { return false; }
    })();
    const download = async (type) => {
        const doc = frame.current?.contentDocument;
        if (!doc) { setProblem('the preview is not ready'); return; }
        setBusy(type); setProblem('');
        try { await doc.fonts?.ready; saveBlob(await Promise.race([EXPORTS[type](doc), new Promise((_, no) => setTimeout(() => no(new Error('the download took too long')), 20000))]), `middots-${kind}-${variant}.${type}`); setChoosing(false); }
        catch (e) { setProblem(e.message || 'the download failed'); }
        finally { setBusy(''); }
    };
    const overlay = jsxRuntimeExports.jsxs('div', { className: `mailing-hit${choosing ? ' open' : ''}`, role: 'button', tabIndex: 0, 'aria-label': 'download the mail',
        onClick: () => setChoosing(!choosing), onKeyDown: (e) => { if (e.key === 'Escape') setChoosing(false); if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); setChoosing(!choosing); } },
        children: choosing ? jsxRuntimeExports.jsx('span', { className: 'mailing-formats', children: ['pdf', 'png', 'gif'].map((type, i) =>
            jsxRuntimeExports.jsxs('span', { className: 'mailing-format', style: { animationDelay: `${i * 70}ms` }, children: [
                jsxRuntimeExports.jsx(GlyphButton, { glyph: type, className: 'big', tip: busy === type ? 'preparing' : `download ${type}`, disabled: !!busy, onClick: (e) => { e.stopPropagation(); void download(type); } }),
                jsxRuntimeExports.jsx('span', { className: 'mailing-format-name', children: type }),
            ] }, type)) }) : null });
    /* the preview's right edge sits exactly on the verizon line and grows with it (owner 01:56:36).
     * The cut is the verizon's canvas x; extra mail width goes to the text area, so the line and
     * the cut move together. */
    const verizonCut = POLICY.textLeft + w + Math.max(0, mailW - 800);
    return jsxRuntimeExports.jsxs('div', { className: 'admin-page mailing-page', children: [
        jsxRuntimeExports.jsx('div', { className: 'logo-slot', children: jsxRuntimeExports.jsx(Logo, { admin: true }) }),
        jsxRuntimeExports.jsx(AdminTitles, { go, on: 'admin/mailing' }),
        MAILING_SOURCE[file] && jsxRuntimeExports.jsx('div', { className: 'story editor-story open', children: jsxRuntimeExports.jsx('div', { className: 'story-fold editor-fold', children: jsxRuntimeExports.jsx('div', { className: 'story-body editor-body', children:
            jsxRuntimeExports.jsx(CodeSurface, { value: MAILING_SOURCE[file].text, lang: MAILING_SOURCE[file].lang, query: '', folded, setFolded, readOnly: true, onChange: () => { } }) }) }) }),
        !MAILING_SOURCE[file] && jsxRuntimeExports.jsx('div', { className: 'story editor-story open', children: jsxRuntimeExports.jsx('div', { className: 'story-fold editor-fold', children: jsxRuntimeExports.jsxs('div', { className: 'story-body editor-body mailing-body', children: [
            jsxRuntimeExports.jsx('div', { className: 'mailing-kinds', children: KINDS.map(k => jsxRuntimeExports.jsx('button', { type: 'button', className: `admin-child${k === kind ? ' on' : ''}`, onClick: () => { setKind(k); setVariant(firstShipping(k)); setText(null); }, children: k }, k)) }),
            jsxRuntimeExports.jsx('div', { className: 'mailing-kinds', children: variants[kind].map((_, i) => jsxRuntimeExports.jsx('button', { type: 'button', title: certifiedWidths(kind, i).length ? 'ships' : 'never ships: no certified width', className: `admin-child${i === variant && text === null ? ' on' : ''}${certifiedWidths(kind, i).length ? '' : ' dim'}`, onClick: () => { setVariant(i); setText(null); }, children: String(i + 1).padStart(2, '0') }, i)) }),
            jsxRuntimeExports.jsx(MailingPreview, { html, frameRef: frame, onLoad: measure, crop: verizonCut, overlay, size: [mailW, mailH], footer: jsxRuntimeExports.jsxs('span', { className: 'mailing-tools', children: [jsxRuntimeExports.jsx(PlayButton, { key: 'p', onClick: redraw, tip: 'draw the logo' }), jsxRuntimeExports.jsx(GlyphButton, { key: 't', glyph: typing ? 'cross' : 'plus', className: 'small', tip: typing ? 'close the copy' : 'edit the copy', onClick: () => setTyping(!typing) })] }) }),
            problem && jsxRuntimeExports.jsx('p', { className: 'admin-note', role: 'status', children: problem }),
            typing && jsxRuntimeExports.jsx('textarea', { className: 'mailing-text', spellCheck: false, value: body, onChange: e => setText(e.target.value), rows: 6 }),
            ...[['width', w, setTextWidth, POLICY.minWidth, POLICY.maxWidth], ['horizon', horizon, setHorizon, 0, 500], ['logo', logo, setLogo, 0, 19], ['logo x', logoX, setLogoX, 4, 796], ['logo y', logoY, setLogoY, 4, 480], ['mail width', mailW, setMailW, 640, 1600], ['mail height', mailH, setMailH, 400, 1200]].map(([label, val, set, lo, hi]) =>
                jsxRuntimeExports.jsxs('label', { className: 'mailing-field', children: [jsxRuntimeExports.jsx('span', { children: label }), jsxRuntimeExports.jsx(Stepper, { min: lo, max: hi, value: val, label, onChange: set })] }, label)),
            jsxRuntimeExports.jsx('p', { className: 'admin-note', children: certified ? `certified: ${certifiedWidths(kind, variant).length} widths fit this copy` : `uncertified${fit.bad.length ? ': ' + fit.bad.join('; ') : ''}` }),
            jsxRuntimeExports.jsx('p', { className: 'admin-note', children: `logo ${anchor === 'left' ? 'types left to right' : 'types right to left'}, behind the text` }),
                        text !== null && jsxRuntimeExports.jsx('button', { type: 'button', className: 'admin-child', onClick: reset, children: 'back to shipped copy' }),
        ] }) }) }),
    ] });
}
export { MailingPage };
