#!/bin/sh
# check-structure.sh v6 — gor/gorav code structure checker (199ci + 199ck S4 ruling + 199en gate 12).
# Checks: header form (4 lines), S2 engine boundary, S4 wiring (reference scan),
# F1 namesake presence (partial: manual concept audit still required), F2 names,
# STATIONS.tsv membership, gorav Tests/ placement. Gate 12 (199en), whole-tree gor mode:
# station folder in the CONTRACT map, 4000-line ceiling (the 150 floor was retired 2026-12-11; main.swift is not
# length-checked), zero BEGIN/END marker lines, docs/CONTRACT.md == tree, --no-verify refused.
# Deps: sh + python3 stdlib only.
exec python3 - "$@" <<'PYEOF'
import os, pathlib, re, sys

args = sys.argv[1:]
if '--no-verify' in args:
    print('check-structure: REFUSED: --no-verify is not accepted; gate 12 (199en) cannot be bypassed')
    sys.exit(2)
warn_only = '--warn-only' in args
counts_mode = '--counts' in args
args = [a for a in args if a != '--counts']
files_list = None
if '--files' in args and '--changed-files' not in args:
    args[args.index('--files')] = '--changed-files'
if '--changed-files' in args:
    _i = args.index('--changed-files')
    if _i + 1 >= len(args):
        print('check-structure: usage: check-structure.sh [--warn-only] [--changed-files LISTFILE] ROOT'); sys.exit(2)
    files_list = args[_i + 1]
    args = args[:_i] + args[_i+2:]
roots = [pathlib.Path(a).resolve() for a in args if a != '--warn-only'] or [pathlib.Path.cwd()]
if files_list is not None and len(roots) != 1:
    print('check-structure: usage: --changed-files requires exactly one root'); sys.exit(2)
if counts_mode and (len(roots) != 1 or files_list is not None):
    print('check-structure: usage: --counts requires exactly one root, no --changed-files'); sys.exit(2)
sel_abs, sel_rel, sel_missing = [], [], []
if files_list is not None:
    _r0 = roots[0]
    for _ln in pathlib.Path(files_list).read_text().splitlines():
        _ln = _ln.strip()
        if not _ln: continue
        _p = pathlib.Path(os.path.normpath(str(_r0 / _ln)))  # lexical norm, no symlink resolution: an in-repo alias keeps its git-tracked path identity for analysis/rows
        try: _p.relative_to(_r0)
        except ValueError:
            sel_missing.append(_ln); continue
        if _p.suffix != '.swift' or not _p.is_file():
            sel_missing.append(_ln); continue
        sel_abs.append(str(_p)); sel_rel.append(str(_p.relative_to(_r0)))
violations = []
def viol(m): violations.append(m)

TYPE_RE  = re.compile(r'(?<![\w.])(?:struct|class|enum|actor|protocol|typealias)\s+([A-Za-z_]\w*)')
EXT_RE   = re.compile(r'(?<![\w.])extension\s+([A-Za-z_]\w*)')
MPV_RE   = re.compile(r'(?<![\w])(MPVClient|MPVCommand|mpv_core|ipcCommand)(?![\w])')
GORAV_IMP= re.compile(r'(?<![\w.])import\s+(?:\w+\s+)*GorAV\w*')
IMPORT_RE= re.compile(r'^\s*(?:@?\w+\s+)*import\s')
COND_RE  = re.compile(r'^\s*#(?:if|elseif|else|endif)\b')
HISTORY_RE = re.compile(r'\bhistory\b|\b\d{3}[a-z]{1,2}\b|arch-\d|\b20\d\d-\d\d-\d\d\b|\breceipt\b|\bagent\b', re.I)
# 2026-12-20 ruling: the three literal tokens match as a name segment, not inside an ordinary word, so
# TemporalDepth and VRLookTemplate are not forbidden names. The version and date shapes already had boundaries.
F2_TOKEN = re.compile(r'((?:Stub|Temp|Test|New|Old)(?=$|[A-Z]|s(?![a-z]))|(?<=[a-z0-9])V\d+(?![a-z0-9])|(?<=[a-z0-9])R\d+(?![a-z0-9])|\d{3,4}[a-z]{1,2}(?![A-Za-z0-9]))')
ENTRY_RE = re.compile(r'@main\b')
BLOCK_TOK_RE = re.compile(r'/\*|\*/')
RAW_STR_RE = re.compile(r'(#+)"')
STR_TOK_RE = re.compile(r'\\\(|\\|"|\n')
INTEREST_RE = re.compile(r'[/"#]')

def strip_swift(text):
    """Code-only copy: line/nested-block comments, plain/raw/multiline strings removed.
    Newlines preserved so line numbers stay aligned. Fast scanner; output byte-identical
    to the original per-char version (differential-verified on the full 895-file route
    tree, all fixtures, and an edge-case battery)."""
    out = []
    i, n = 0, len(text)
    block = 0
    while i < n:
        if block:
            m = BLOCK_TOK_RE.search(text, i)
            if not m:
                out.append('\n' * text.count('\n', i)); break
            out.append('\n' * text.count('\n', i, m.start()))
            if m.group(0) == '/*': block += 1
            else: block -= 1
            i = m.end()
            continue
        c = text[i]
        if c == '/':
            if text.startswith('//', i):
                j = text.find('\n', i)
                if j == -1: break
                i = j; continue
            if text.startswith('/*', i):
                block = 1; i += 2; continue
            out.append(c); i += 1; continue
        if c == '#':
            m = RAW_STR_RE.match(text, i)
            if m:
                hashes = m.group(1)
                j = i + len(hashes) + 1
                if text.startswith('"""', j):
                    end = '"""' + hashes
                    k = text.find(end, j + 3)
                    seg = text[i:(k + len(end)) if k != -1 else n]
                    out.append('\n' * seg.count('\n')); i += len(seg); continue
                k = i + len(hashes) + 1
                while True:
                    k = text.find('"' + hashes, k)
                    if k == -1: k = n; break
                    k += 1 + len(hashes); break
                seg = text[i:k]; out.append('\n' * seg.count('\n')); i = k; continue
            out.append(c); i += 1; continue
        if c == '"':
            if text.startswith('"""', i):
                k = text.find('"""', i + 3)
                seg = text[i:(k + 3) if k != -1 else n]
                out.append('\n' * seg.count('\n')); i += len(seg); continue
            j = i + 1
            while j < n:
                m = STR_TOK_RE.search(text, j)
                if not m: j = n; break
                tok = m.group(0); j = m.start()
                if tok == '\\(':
                    depth = 1; k = j + 2
                    while k < n and depth:
                        if text[k] == '(': depth += 1
                        elif text[k] == ')': depth -= 1
                        k += 1
                    out.append(' ' + text[j + 2:k - 1])
                    j = k; continue
                if tok == '\\': j += 2; continue
                break
            seg = text[i:j + 1]; out.append(' ' * (len(seg) - seg.count('\n')) + '\n' * seg.count('\n')); i = j + 1; continue
        m = INTEREST_RE.search(text, i)
        if not m:
            out.append(text[i:]); break
        out.append(text[i:m.start()]); i = m.start()
    return ''.join(out)

def parse_manifest(manifest):
    text = manifest.read_text(encoding='utf-8')
    base = manifest.parent
    res = []
    for m in re.finditer(r'\.(target|executableTarget|testTarget)\s*\(([^)]*)\)', text, re.S):
        kind, body = m.group(1), m.group(2)
        nm = re.search(r'name\s*:\s*"([^"]+)"', body)
        if not nm: continue
        name = nm.group(1)
        pm = re.search(r'path\s*:\s*"([^"]+)"', body)
        if re.search(r'path\s*:\s*[A-Za-z_]', body) and not pm:
            viol(f'gorav manifest: unresolved path expression for target "{name}" in {manifest}')
            continue
        rel = pm.group(1) if pm else ('Tests/' + name if kind == 'testTarget' else 'Sources/' + name)
        p = pathlib.PurePosixPath(rel)
        if p.is_absolute() or '..' in p.parts:
            viol(f'gorav manifest: unsafe target path {rel!r} for target "{name}" in {manifest}')
            continue
        tdir = (base / rel).resolve()
        try: tdir.relative_to(base.resolve())
        except ValueError:
            viol(f'gorav manifest: target path escapes repo: {rel!r} for target "{name}" in {manifest}')
            continue
        res.append((name, tdir, kind, rel))
    return res

for root in roots:
    st = root/'docs'/'STATIONS.tsv'
    if not st.exists() and (root/'STATIONS.tsv').exists(): st = root/'STATIONS.tsv'
    tsv = set()
    if not st.exists():
        viol(f'missing docs/STATIONS.tsv in {root}')
    else:
        rows = [ln for ln in st.read_text().splitlines() if ln.strip()]
        if rows and rows[0].split('\t')[0].strip() in ('station', 'name'): rows = rows[1:]
        tsv = {ln.split('\t')[0].strip() for ln in rows}
        # membership: the TSV is the registry; checker cannot authenticate A3 approval (reported limit)

    is_gor = (root/'Sources'/'gor').is_dir()
    is_gorav = not is_gor and (root/'Sources').is_dir()
    # 199en gate 12 (A9): on the whole gor tree the 199ci-era gor body rules are
    # replaced by gate 12. --changed-files/--counts modes keep the legacy contract
    # for the other tooling that consumes them.
    g12 = is_gor and files_list is None and not counts_mode

    walk_errors = []
    def swift_walk(r):
        out = []
        # Product source is what git tracks. Untracked scratch trees (work/, archive/) are not product and are skipped in both modes.
        if (r / '.git').exists():
            import subprocess
            try:
                lst = subprocess.run(['git', '-C', str(r), 'ls-files', '-z', '--', '*.swift'], capture_output=True, timeout=60, check=True).stdout.decode('utf-8', 'replace').split('\0')
                for rel in lst:
                    if not rel or rel.split('/')[0] in ('work', 'archive') or os.path.basename(rel) == 'Package.swift':
                        continue
                    fp = r / rel
                    if fp.is_file(): out.append(fp)
                return sorted(out)
            except (OSError, subprocess.SubprocessError):
                out = []  # git unavailable: fall back to the directory walk
        for dirpath, dirnames, filenames in os.walk(str(r), onerror=lambda e: walk_errors.append(str(e))):
            dirnames[:] = [d for d in dirnames if d not in ('.git', '.build') and not (dirpath == str(r) and d in ('work', 'archive'))]
            for fn in filenames:
                if fn.endswith('.swift') and fn != 'Package.swift':
                    out.append(pathlib.Path(dirpath) / fn)
        return sorted(out)
    all_swift = swift_walk(root)  # same set as rglob+filter, without descending into .git/.build
    for _we in walk_errors:
        viol(f'unevaluated path (walk error): {_we}')
    src_swift = [p for p in all_swift if p.relative_to(root).parts[0] == 'Sources']

    # gorav manifest placement
    if is_gorav:
        mans = ([root/'Package.swift'] if (root/'Package.swift').exists() else []) + \
               sorted((root/'Packages').glob('*/Package.swift')) if (root/'Packages').is_dir() else \
               ([root/'Package.swift'] if (root/'Package.swift').exists() else [])
        for pm in mans:
            for (name, tdir, kind, rel) in parse_manifest(pm):
                if not tdir.is_dir():
                    viol(f'gorav manifest: target dir missing: {tdir}')
                    continue
                relroot = pathlib.PurePosixPath(rel).parts[0] if pathlib.PurePosixPath(rel).parts else ''
                if relroot == 'Tests':
                    continue  # every test/probe target lives under Tests/
                if relroot == 'Sources':
                    if kind != 'target' or not name.startswith('GorAV'):
                        viol(f'gorav Sources/ product modules only (GorAV<Station> .target): "{name}" ({kind}) at {rel} in {pm}')
                else:
                    viol(f'gorav manifest: target path outside Sources/Tests: {rel} in {pm}')

    # gor placement + stray root files
    if is_gor:
        for f in root.glob('*.swift'):
            if f.name != 'Package.swift':
                viol(f'root-level Swift must live under Sources/gor/<Station>: {f}')

    checked = 0
    sel_set = set(sel_abs)
    src_set = None
    decl_map = {}   # file -> declared type names (code only)
    code_map = {}
    text_map = {}
    for f in all_swift:
        if files_list is not None:
            # files-mode context: S4 needs Sources files only; analysis runs on selected only.
            if src_set is None:
                src_set = {p for p in all_swift if p.relative_to(root).parts[0] == 'Sources'}
            if f not in src_set and str(f) not in sel_set:
                continue
        try:
            text = f.read_text(encoding='utf-8')
        except Exception as e:
            viol(f'unevaluated file (read error: {type(e).__name__}): {f}')
            continue
        text_map[f] = text
        code = strip_swift(text)
        code_map[f] = code
        decl_map[f] = TYPE_RE.findall(code)

    for f in all_swift:
        if f not in text_map:
            continue  # unreadable/unevaluated: violation already recorded, no body to analyze
        if files_list is not None and str(f) not in sel_set:
            continue  # files-mode: per-file analysis (header/F1/F2/S2/placement) only for selected files
        if g12:
            continue  # gate 12 replaces the legacy per-file gor checks (199en A9)
        rel = f.relative_to(root)
        parts = rel.parts
        text = text_map[f]
        code = code_map[f]
        lines = text.split('\n')
        clines = code.split('\n')

        # placement (gor)
        if is_gor and parts[:2] == ('Sources', 'gor'):
            if len(parts) != 4:
                viol(f'gor placement must be one level: {rel}')
            elif tsv and parts[2] not in tsv:
                viol(f'unknown station {parts[2]}: {rel}')

        # header form
        hdr_ok = len(lines) >= 4
        m1 = m2 = m3 = m4 = None
        if hdr_ok:
            # topic token allows hyphens: 199ci topic rule is "topic = actual location"
            # (station/module directory name) and real module dirs are hyphenated
            # (e.g. Sources/n6-native-tests). Placeholder camelCase topics still fail
            # the location comparison; other characters stay rejected.
            m1 = re.match(r'^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$', lines[0])
            m2 = re.match(r'^// \S.*$', lines[1])
            m3 = re.match(r'^// Uses: .+$', lines[2])
            m4 = re.match(r'^// Engine: (mpv|gorav|both|none)\s*$', lines[3])
            hdr_ok = bool(m1 and m2 and m3 and m4)
        if not hdr_ok:
            viol(f'header: missing/inexact 4-line header: {f}')
            # 199cv item 2a: every rule evaluates on every file independently; a header
            # failure never stops the other rules. Header-form-dependent sub-checks
            # (name/station/topic match, above-imports region) stay skipped when unparseable.
            stem = f.stem
        else:
            checked += 1
            topic, stem = m1.group(1), m1.group(2)
        if f.stem != stem:
            viol(f'header name mismatch: {f} header names {stem}.swift')
        # header topic = actual location
        if hdr_ok and is_gor and parts[:2] == ('Sources', 'gor') and len(parts) == 4 and topic != parts[2]:
            viol(f'header station mismatch: {f} header topic {topic}, actual {parts[2]}')
        elif hdr_ok and 'Tests' in parts:
            tdir = parts[parts.index('Tests') + 1] if parts.index('Tests') + 1 < len(parts) - 1 else None
            if tdir and topic != tdir:
                viol(f'header topic mismatch: {f} header topic {topic}, actual Tests/{tdir}')
        elif hdr_ok and is_gorav and parts[0] == 'Sources':
            if topic != parts[1]:
                viol(f'header topic mismatch: {f} header topic {topic}, actual {parts[1]}')

        # above-imports region: only blank + conditional lines; history-pattern comments always banned
        first_imp = next((i for i, ln in enumerate(clines[4:], 4) if IMPORT_RE.match(ln)), None)
        if hdr_ok and first_imp is not None:
            for raw in lines[4:first_imp]:
                s = raw.strip()
                if not s: continue
                if COND_RE.match(s): continue
                viol(f'header: extra content above imports: {f}: {raw.strip()[:60]}')
                break
        elif hdr_ok:
            # header region ends at the first ACTUAL code line (type, free func, let/var, entry code);
            # non-doc comments and other content before it violate
            stop_i = next((i for i, stripped in enumerate(clines[4:], 4)
                           if stripped.strip() and not COND_RE.match(stripped.strip())), len(lines))
            for raw in lines[4:stop_i]:
                rs = raw.strip()
                if not rs: continue
                if COND_RE.match(rs): continue
                if rs.startswith('///'): continue
                viol(f'header: extra content in no-import header region: {f}: {rs[:60]}')
                break

        # F1: namesake type declared in real code (partial automation; concept audit manual)
        decls = decl_map[f]
        exts = EXT_RE.findall(code)
        base = stem.split('+')[0]
        if f.name == 'main.swift':
            decls = decls or [base]  # explicit owner entry-point allowance: no namesake type required
        if decls:
            if base not in decls:
                viol(f'F1: {f} does not declare its namesake type {base}')
        elif exts:
            if base not in exts:
                viol(f'F1: {f} extension does not target {base}')
        else:
            viol(f'F1: no type or extension found in {f}')

        # F2: forbidden name tokens (file + declared types)
        names = list(dict.fromkeys([f.stem] + decls))
        for nm in names:
            for hit in F2_TOKEN.finditer(nm):  # count unit = one per forbidden-token occurrence (199cv P2)
                # 2026-12-20 ruling: the exemption was written for a directory named `Tests` and the tree names its
                # test modules `-tests` and `-test`, so it never fired. Match the module's own spelling, keep the
                # capital-T directory, and exempt only the Test token - a Stub in a tests module is still worth seeing.
                if hit.group(1) == 'Test' and any(p == 'Tests' or p.endswith(('tests', 'test')) for p in parts):
                    continue
                viol(f'F2: forbidden name token {hit.group(1)!r} in {nm} ({f})')

        # S2: only Engine talks to an engine (gor repos)
        if is_gor and parts[:2] == ('Sources', 'gor') and len(parts) == 4 and parts[2] != 'Engine':
            if MPV_RE.search(code):
                viol(f'S2: mpv reference outside Engine: {f}')
            if GORAV_IMP.search(code):
                viol(f'S2: GorAV import outside Engine: {f}')


    # gate 12 (199en), whole-tree gor mode only: map membership via CONTRACT,
    # 4000-line ceiling (no floor since 2026-12-11), zero BEGIN/END markers, docs/CONTRACT.md == tree.
    if is_gor and files_list is None and not counts_mode:
        marker_re = re.compile(r'^// (BEGIN|END) ', re.M)
        station_files = {}
        for f in all_swift:
            parts = f.relative_to(root).parts
            if parts[:2] != ('Sources', 'gor'):
                continue
            if len(parts) != 4:
                viol(f'gate12: file outside the station map (not Sources/gor/<Station>/file): {f}')
                continue
            station_files.setdefault(parts[2], []).append(f.name)
            text = text_map.get(f)
            if text is None:
                continue
            n = text.count('\n')
            # The 4000-line ceiling stays and is the only length rule here: it forces decomposition of a
            # class that has grown too many responsibilities (PPController.swift reached 4074 lines and 148
            # functions), which is a design property. A minimum length was removed on 2026-12-11 (owner
            # decision): it fired only on legitimate single-purpose files (PollDiff.swift at 63 lines,
            # PdfPages.swift at 68) and a floor is not a quality property, so keeping it would only have
            # bought an exemption list with a reason per file. Do not re-add a floor because it looks
            # prudent; if a small file is wrong, name the defect, not the length.
            if n > 4000:
                viol(f'gate12: over-4000 file: {f} ({n} lines)')
            if marker_re.search(text):
                viol(f'gate12: BEGIN/END marker line present: {f}')
        cdoc = root/'docs'/'CONTRACT.md'
        if not cdoc.exists():
            viol(f'gate12: missing docs/CONTRACT.md in {root}')
        else:
            ctext = cdoc.read_text(encoding='utf-8')
            table = {}
            for m in re.finditer(r'^\| ([A-Za-z0-9]+) \| (\d+) \|$', ctext, re.M):
                if m.group(1) in ('Station', 'name') or m.group(1).startswith('-'):
                    continue
                table[m.group(1)] = int(m.group(2))
            lists = {}
            for m in re.finditer(r'^### ([A-Za-z0-9]+) \((\d+)\)\n([^\n]+)$', ctext, re.M):
                lists[m.group(1)] = (int(m.group(2)), sorted(x.strip() for x in m.group(3).split(',')))
            if sorted(table) != sorted(station_files):
                viol(f'gate12: CONTRACT station table != tree: contract={sorted(table)} tree={sorted(station_files)}')
            if sorted(lists) != sorted(station_files):
                viol(f'gate12: CONTRACT file-list sections != tree: sections={sorted(lists)} tree={sorted(station_files)}')
            for st, files in sorted(station_files.items()):
                actual = sorted(files)
                if st in table and table[st] != len(actual):
                    viol(f'gate12: CONTRACT table count {table[st]} != tree {len(actual)} for {st}')
                if st in lists:
                    cn, clist = lists[st]
                    if cn != len(actual):
                        viol(f'gate12: CONTRACT section count {cn} != tree {len(actual)} for {st}')
                    if clist != actual:
                        viol(f'gate12: CONTRACT file list != tree for {st}: contract={clist} tree={actual}')

    if not g12:
        # S4 wiring (199ck): each Sources file wired or entry point; linear token index
        DECL_MASK = re.compile(r'(?<![\w.])(?:struct|class|enum|actor|protocol|typealias)\s+[A-Za-z_]\w*')
        use_index = {}
        for g in src_swift:
            if g not in code_map:
                continue
            masked = DECL_MASK.sub(lambda m: m.group(0).split()[0], code_map[g])
            for tok in set(re.findall(r'[A-Za-z_]\w*', masked)):
                use_index.setdefault(tok, set()).add(g)
        for f in src_swift:
            if f not in code_map:
                continue
            decls = decl_map.get(f, [])
            if f.name == 'main.swift' or ENTRY_RE.search(code_map[f]) or 'AppDelegate' in decls:
                continue
            wired = any(len(use_index.get(t, set()) - {f}) > 0 for t in decls)
            if not wired:
                viol(f'S4: unwired file (no type used from another Sources file, not an entry point): {f}')

    # 199cm: vendored gorav drift read-only report (lock varsa bayt eşleşmesi; yoksa MISSING bulgusu)
    vend = root/'Packages'/'gorav'
    if vend.is_dir():
        lockp = vend/'source-lock.json'
        vsrc = [q for q in vend.rglob('*') if q.is_file() and q.name != 'source-lock.json']
        if not lockp.exists():
            if not vsrc:
                viol(f'vendor-drift: Packages/gorav manifest-only, source-lock.json MISSING: drift unmeasurable, no vendored sources recorded')
            else:
                viol(f'vendor-drift: source-lock.json MISSING with {len(vsrc)} unrecorded vendored files: drift unmeasurable')
        else:
            import hashlib, json as _json
            try:
                lock = _json.loads(lockp.read_text())
                lf = lock.get('files', {})
                bad = miss = 0
                actual = {q.relative_to(vend).as_posix(): q for q in vsrc}
                for path, exp in lf.items():
                    ap = actual.pop(path, None)
                    if ap is None: miss += 1
                    elif hashlib.sha256(ap.read_bytes()).hexdigest() != exp: bad += 1
                if bad or miss or actual:
                    viol(f'vendor-drift: Packages/gorav drifted vs lock rev {lock.get("revision","?")[:12]}: {bad} modified, {miss} missing, {len(actual)} unrecorded')
            except Exception as e:
                viol(f'vendor-drift: source-lock.json unreadable: {type(e).__name__}')

    if checked == 0 and not g12:
        viol(f'nothing checked in {root}: no Swift sources with valid 4-line headers (refuse to PASS)')

def rule_of(v):
    if v.startswith('header station mismatch') or v.startswith('header topic mismatch'): return 'PLACEMENT'
    if v.startswith('header'): return 'HEADER'
    if v.startswith('gor placement') or v.startswith('unknown station') or v.startswith('root-level Swift must live'): return 'PLACEMENT'
    if v.startswith('missing docs/STATIONS.tsv') or v.startswith('missing STATIONS.tsv'): return 'PLACEMENT'
    for t in ('F1', 'F2', 'S2', 'S4'):
        if v.startswith(t + ':'): return t
    return None

def rel_of(v, root):
    rp = str(root) + '/'
    i = v.find(rp)
    if i >= 0:
        m = re.match(r'\S+?\.swift', v[i+len(rp):])
        if m: return m.group(0)
    m = re.search(r'(?<![\w./])(?:Sources|Tests)/\S+?\.swift', v)
    return m.group(0) if m else None

def count_key(v, root):
    """Stable (rule, root-relative path) key for an owned finding, or None if unmappable."""
    if v.startswith('nothing checked'):
        # 199cv 2a: body rules now run independently of header form, so every file WAS
        # evaluated; the zero-valid-header state is a mappable whole-tree signal, not
        # incompleteness. Strict gate refusal in ordinary mode is unchanged.
        return ('.', 'NO-VALID-HEADERS')
    rule = rule_of(v)
    if rule is None:
        if v.startswith('gorav ') and ' in ' in v or v.startswith('gorav manifest'):
            rule = 'MANIFEST'
        elif v.startswith('vendor-drift'):
            rule = 'VENDOR-DRIFT'
        else:
            return None
    rel = rel_of(v, root)
    if rel:
        return (rel, rule)
    if v.startswith('missing docs/STATIONS.tsv'):
        return ('docs/STATIONS.tsv', rule)
    if rule == 'VENDOR-DRIFT':
        return ('Packages/gorav', rule)
    if rule == 'MANIFEST':
        rp = str(root) + '/'
        i = v.rfind(rp)
        if i >= 0:
            return (v[i + len(rp):], rule)
    return None

if counts_mode:
    # 199cv: emit owned structure families as (path, rule, count) rows on stdout;
    # architecture/arch-baseline.tsv composition with legacy families stays with the guard.
    # Every owned finding must map to a stable key; anything unmappable fails INCOMPLETE.
    counts = {}
    incomplete = []
    for v in violations:
        key = count_key(v, roots[0])
        if key is None:
            incomplete.append(v)
        else:
            counts[key] = counts.get(key, 0) + 1
    for k in sorted(counts):
        print(f'{k[0]}\t{k[1]}\t{counts[k]}')
    if incomplete:
        for v in incomplete:
            print(f'check-structure: COUNTS INCOMPLETE: {v}')
        sys.exit(1)
    sys.exit(0)

if files_list is not None:
    def _keep(v):
        if v.startswith('nothing checked'): return False
        if any(a in v for a in sel_abs): return True
        if any(r in v for r in sel_rel): return True
        if v.startswith('missing docs/STATIONS.tsv') and any(r.startswith('Sources/gor/') for r in sel_rel): return True
        return False
    violations = [v for v in violations if _keep(v)]
    for _ln in sel_missing:
        violations.append(f'selected file not found or not a Swift file under root: {_ln}')
    print(f'check-structure: FILES-MODE {len(sel_abs)} file(s) selected under {roots[0]}')
    # 199cv: ratchet/count decisions live in tools/structure_growth_guard.py against
    # architecture/arch-baseline.tsv; the checker stays a strict reporter.

if violations:
    for v in violations: print(f'check-structure: VIOLATION {v}')
    if warn_only:
        print(f'check-structure: WARN-ONLY {len(violations)} violation(s)'); sys.exit(0)
    print('check-structure: FAIL'); sys.exit(1)
print('check-structure: PASS')
PYEOF

