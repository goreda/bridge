#!/usr/bin/env python3
"""Pre-push source gate (no compiler): NEW findings versus the remote tip block the push.

A. updater compatibility: every path in the outgoing architecture/delivery.tsv must be matched by the SPARSE_PATHS of the updater
   that is already installed (tools/gor_sidecarless_update.py at the remote tip). A file the installed updater never checks out
   makes the Mac's release integrity step fail ("delivery file missing").
B. symbol resolution over Swift sources, name based (NOT a type checker):
   B1 Type.member where Type is declared in the tree and no declaration of that member exists on Type (or an extension of it);
   B2 an identifier with a project prefix (Photon, Export, Posix, GorAV, MPV, PP) that no declaration in the tree defines;
   B3 a type defined only in a Packages/gorav module and used in a Sources/gor file that does not import that module;
   B4 a member name whose every declaration is private/fileprivate, used in a file that does not declare that name;
   B6 (199u): a NEW Sources/gor/**/*.swift outside the station folders (App Camera Engine Export Media Modes
      Picture Platform Player Session Stereo Subtitles UI), unless listed in tools/station_exceptions.txt. Existing files are baseline.
      There is no minimum length: the 150-line floor was retired by owner decision on 2026-12-11 (see station_size_findings).
   B5 a public/open func or init whose default argument value names an internal type or an internal static member
      (swiftc: "is internal and cannot be referenced from a default argument value", the 00:26 BUILD FAILED).
Findings are keyed (kind, file, name); only keys absent at the remote tip fail. Swift type checking of the gor target needs AppKit/Metal
and cannot run here: a real type error on a resolvable name (wrong argument, wrong return type, wrong isolation) is NOT caught.
"""
import csv, io, os, re, subprocess, sys, tempfile, shutil

PREFIX = 'archive/gor/'
PROJECT = re.compile(r'\b((?:Photon|Export|Posix|GorAV|MPV|PP)[A-Za-z0-9_]*)\b')
DECL = re.compile(r'\b(?:class|struct|enum|protocol|actor|typealias|func|let|var|case|associatedtype)\s+`?([A-Za-z_]\w*)')
TYPEOPEN = re.compile(r'\b(class|struct|enum|protocol|actor|extension)\s+([A-Za-z_][\w\.]*)')
NOTTYPE = {'func', 'var', 'let', 'init', 'subscript', 'final', 'override'}
MEMBER = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*((?:(?:public|open|internal|fileprivate|private(?:\(set\))?|static|class|final|override|lazy|weak|unowned|mutating|nonmutating|required|convenience|indirect|nonisolated)\s+)*)(let|var|func|init|case|subscript|typealias)\s*`?([A-Za-z_]\w*)?')
SKIP_MEMBERS = {'init', 'self', 'Type', 'allCases', 'rawValue', 'hashValue', 'description', 'none', 'some', 'max', 'min', 'zero', 'default', 'shared', 'main'}


ROOT = subprocess.check_output(['git', 'rev-parse', '--show-toplevel'], text=True).strip()


def git(*a):
    return subprocess.check_output(['git', '-C', ROOT, *a], stderr=subprocess.DEVNULL)


def strip(src):
    out = []
    for m in re.finditer(r'#+"""(?:.|\n)*?"""#+|#+"[^\n]*?"#+|"""(?:.|\n)*?"""|"(?:\\.|[^"\\\n])*"|/\*(?:.|\n)*?\*/|//[^\n]*|[^"/]+|/', src):
        t = m.group(0)
        if t.startswith(('"""', '/*')) or (t.startswith('#') and re.match(r'#+"', t)): out.append(re.sub(r'[^\n]', ' ', t))
        elif t.startswith('//'): out.append('')
        elif t.startswith('"'): out.append('""')
        else: out.append(t)
    return ''.join(out)


def module_of(rel):
    m = re.match(r'Packages/gorav/Sources/([^/]+)/', rel)
    if m: return m.group(1)
    if rel.startswith('Sources/gor/'): return 'gor'
    return 'other:' + rel.split('/')[0]


def scan_tree(root):
    files = {}
    for base in ('Sources/gor', 'Packages/gorav/Sources', 'Tests'):
        for d, _, fs in os.walk(os.path.join(root, base)):
            for f in fs:
                if f.endswith('.swift'):
                    p = os.path.join(d, f); rel = os.path.relpath(p, root)
                    try: files[rel] = strip(open(p, errors='replace').read())
                    except OSError: pass
    names, types, members, typemods, access, declfiles = set(), set(), {}, {}, {}, {}
    for rel, s in files.items():
        mod = module_of(rel)
        prod = not rel.startswith('Tests/')
        for m in DECL.finditer(s): names.add(m.group(1)); declfiles.setdefault(m.group(1), set()).add(rel)
        for m in re.finditer(r'\bcase\s+([^\n{:]*)', s):
            for n in re.findall(r'(?:^|,)\s*([A-Za-z_]\w*)', m.group(1)): names.add(n); declfiles.setdefault(n, set()).add(rel)
        for m in re.finditer(r'\b(?:class|struct|enum|protocol|actor)\s+([A-Za-z_]\w*)', s):
            if prod and m.group(1) not in NOTTYPE: types.add(m.group(1)); typemods.setdefault(m.group(1), set()).add(mod)
        stack = []   # [name, header_indent, member_indent or None]
        for line in s.split('\n'):
            if not line.strip(): continue
            ind = len(line) - len(line.lstrip(' \t'))
            while stack and ind <= stack[-1][1] and not (ind == stack[-1][1] and False):
                stack.pop()
            if stack and stack[-1][2] is None: stack[-1][2] = ind
            tm = TYPEOPEN.search(line) if prod else None
            if stack and ind == stack[-1][2] and not (tm and tm.group(2) not in NOTTYPE and '{' in line[tm.end():]):
                mm = MEMBER.match(line)
                if mm:
                    kind, nm = mm.group(2), mm.group(3)
                    if kind == 'case':
                        for c in re.findall(r'(?:^|,)\s*([A-Za-z_]\w*)', line.split('case', 1)[1].split('=')[0].replace('(', ',(').split('(')[0]):
                            members.setdefault(stack[-1][0], set()).add(c)
                    elif nm:
                        acc = 'private' if re.search(r'\bprivate\b(?!\()', mm.group(1)) else 'fileprivate' if 'fileprivate' in mm.group(1) else 'open'
                        members.setdefault(stack[-1][0], set()).add(nm)
                        access.setdefault(nm, []).append((acc, rel))
            if tm and tm.group(2) not in NOTTYPE and '{' in line[tm.end():]:
                stack.append([tm.group(2).split('.')[-1], ind, None])
                for c in re.findall(r'\bcase\s+([A-Za-z_]\w*)', line[line.index('{', tm.end()):]): members.setdefault(stack[-1][0], set()).add(c)
    return files, names, types, members, typemods, access, declfiles


def findings(root):
    files, names, types, members, typemods, access, declfiles = scan_tree(root)
    src = os.path.join(root, 'Packages/gorav/Sources')
    pkg_mods = set(os.listdir(src)) if os.path.isdir(src) else set()
    priv = {n for n, accs in access.items() if all(a != 'open' for a, _ in accs)}
    out = set()
    for rel, s in files.items():
        if rel.startswith('Tests/'): continue
        imports = set(re.findall(r'^\s*(?:@testable\s+)?import\s+(\w+)', s, re.M))
        for m in re.finditer(r'(?<![\w.])([A-Z]\w*)\.([a-z_]\w*)\b', s):
            t, mem = m.groups()
            if t in types and mem not in SKIP_MEMBERS and mem not in members.get(t, set()):
                out.add(('B1 member not declared on type', rel, t + '.' + mem))
        body = re.sub(r'^\s*(?:@testable\s+)?import\s+\w+', '', s, flags=re.M)
        for m in PROJECT.finditer(body):
            n = m.group(1)
            if n not in names and n not in types:
                out.add(('B2 undefined project symbol', rel, n))
            elif n in types and rel.startswith('Sources/gor/'):
                mods = typemods.get(n, set())
                if mods and all(x in pkg_mods for x in mods) and not (mods & imports):
                    out.add(('B3 module not imported', rel, n + ' needs import ' + sorted(mods)[0]))
        idents = set(re.findall(r'[A-Za-z_]\w*', s))
        for n in priv & idents:
            accs = access[n]
            if rel in {f for _, f in accs}: continue
            if declfiles.get(n, set()) - {f for _, f in accs}: continue
            if re.search(r'(?<![\w.])' + re.escape(n) + r'\b\s*[\?\.]', s) and not re.search(r'(?:let|var|func|case)\s+' + re.escape(n) + r'\b|\b' + re.escape(n) + r'\s*:', s):
                out.add(('B4 private member used from another file', rel, n))
    out |= default_arg_findings(files)
    # B8 (build break seen on the owner Mac): one top-level type defined in two files of Sources/gor is "ambiguous for type lookup" at build time.
    where = {}
    for rel, s in files.items():
        if not rel.startswith('Sources/gor/'): continue
        for m in re.finditer(r'^(?:@\w+(?:\([^)]*\))?\s+)*(?:public |open |internal |final |fileprivate |private )*(?:struct|class|enum|protocol|actor)\s+([A-Za-z_]\w*)', strip(s), re.M):
            where.setdefault(m.group(1), set()).add(rel)
    for n, fs in where.items():
        if len(fs) > 1: out.add(('B8 type defined in more than one file', sorted(fs)[0], n + ' also in ' + sorted(fs)[1]))
    return out


def _params(s, start):
    depth = 0
    for i in range(start, len(s)):
        if s[i] == '(': depth += 1
        elif s[i] == ')':
            depth -= 1
            if depth == 0: return s[start + 1:i]
    return ''


STATIONS = {'App', 'Camera', 'Engine', 'Export', 'Media', 'Modes', 'Picture', 'Platform', 'Player', 'Session', 'Stereo', 'Subtitles', 'UI'}


def station_findings(ref, remote):
    out = []
    if not remote or set(remote) == {'0'}: return out
    try:
        names = git('diff', '--name-only', '--diff-filter=A', remote, ref).decode().split('\n')
        exc = set()
        try: exc = {l.split('#')[0].strip() for l in git('show', ref + ':' + PREFIX + 'tools/station_exceptions.txt').decode().split('\n')}
        except subprocess.CalledProcessError: pass
    except subprocess.CalledProcessError: return out
    for n in names:
        if not (n.startswith(PREFIX + 'Sources/gor/') and n.endswith('.swift')): continue
        rel = n[len(PREFIX):]
        if rel in exc: continue
        parts = rel.split('/')
        low = [x.lower() for x in parts[3:-1]]
        if len(parts) >= 4 and parts[2] in STATIONS and any(x.startswith('gor') for x in low):
            out.append('B6 199u Gor-twin folder or gor-inside-gor nesting: ' + rel); continue
        if len(parts) < 4 or parts[2] not in STATIONS:
            out.append('B6 199u new file outside the station folders: ' + rel); continue
        try: lines = git('show', ref + ':' + n).decode(errors='replace').count('\n')
        except subprocess.CalledProcessError: continue
        out.extend(station_size_findings(rel, lines))
    return out


def station_size_findings(rel, lines):
    """The length rule for a NEW file in a station folder: the ceiling only.

    The 150-line floor was retired by owner decision on 2026-12-11. It fired only on legitimate
    single-purpose types (PollDiff.swift at 63 lines, PdfPages.swift at 68), and a minimum length is not a
    quality property: a small file that is wrong is wrong for a reason the gate should name, and a floor that
    can only fire on a legitimate small type is a gate that stalls work. The 4000-line ceiling stays and is
    the only length rule here, because it forces the decomposition of a class that has grown past a readable
    size (PPController.swift reached 4074 lines and 148 functions). Do not re-add a floor here or in
    tools/check-structure.sh; if a new small file is wrong, name the defect, not the length.
    """
    if lines > 4000:
        return ['B6 199u new file over 4000 lines (%d): %s' % (lines, rel)]
    return []


def default_arg_findings(files):
    pub_types, all_types, pub_members, all_members = set(), set(), set(), set()
    for rel, s in files.items():
        if rel.startswith('Tests/'): continue
        for m in re.finditer(r'^[ \t]*((?:@\w+(?:\([^)]*\))?[ \t]+|\w+[ \t]+)*?)(class|struct|enum|actor)[ \t]+([A-Za-z_]\w*)', s, re.M):
            all_types.add(m.group(3))
            if re.search(r'\b(public|open)\b', m.group(1)): pub_types.add(m.group(3))
        for m in re.finditer(r'^[ \t]*([^\n]*?)\b(?:static|class)[ \t]+(?:let|var|func)[ \t]+([A-Za-z_]\w*)', s, re.M):
            all_members.add(m.group(2))
            if re.search(r'\b(public|open)\b|@usableFromInline', m.group(0)): pub_members.add(m.group(2))
    internal_types = all_types - pub_types
    internal_members = all_members - pub_members
    out = set()
    for rel, s in files.items():
        if rel.startswith('Tests/'): continue
        for m in re.finditer(r'\b(?:public|open)\s+(?:static\s+|final\s+|convenience\s+)*(?:func\s+[\w`]+\s*(?:<[^>]*>)?|init\??\s*(?:<[^>]*>)?)\(', s):
            params = _params(s, m.end() - 1)
            for d in re.finditer(r'=\s*([A-Z]\w*)\.([A-Za-z_]\w*)', params):
                t, mem = d.groups()
                if t in internal_types or (t in all_types and mem in internal_members):
                    out.add(('B5 internal symbol in public default argument', rel, t + '.' + mem))
    return out


def contract_findings(ref, remote):
    # B7 (199u): adding or deleting a Swift file under Sources/gor requires docs/CONTRACT.md to change in the same push range.
    if not remote or set(remote) == {'0'}: return []
    try: ns = git('diff', '--name-status', '--no-renames', remote, ref).decode().split('\n')
    except subprocess.CalledProcessError: return []
    touched = set(); contract = False
    for l in ns:
        t = l.split('\t')
        if len(t) < 2: continue
        if t[1] == PREFIX + 'docs/CONTRACT.md': contract = True
        if t[0] in ('A', 'D') and t[1].startswith(PREFIX + 'Sources/gor/') and t[1].endswith('.swift'): touched.add(t[1])
    if touched and not contract:
        return ['B7 199u files added/deleted under Sources/gor without a docs/CONTRACT.md change (%d, e.g. %s)' % (len(touched), sorted(touched)[0])]
    return []


def sparse_paths(src):
    m = re.search(r"SPARSE_PATHS=\['/archive/gor/'\+x for x in \(([^)]*)\)", src)
    return re.findall(r"'([^']+)'", m.group(1)) if m else None


def updater_compat(ref, remote):
    if not remote or set(remote) == {'0'}: return []
    try: old = git('show', remote + ':' + PREFIX + 'tools/gor_sidecarless_update.py').decode()
    except subprocess.CalledProcessError: return []
    paths = sparse_paths(old)
    if paths is None: return ['installed updater SPARSE_PATHS not parseable at ' + remote[:10]]
    rows = list(csv.DictReader(io.StringIO(git('show', ref + ':' + PREFIX + 'architecture/delivery.tsv').decode()), delimiter='\t'))
    return ['delivery file not checked out by the installed updater (' + remote[:10] + '): ' + r['path'] for r in rows
            if not any((x.endswith('/') and r['path'].startswith(x)) or r['path'] == x for x in paths)]


def export(ref, dest):
    p = subprocess.Popen(['git', '-C', ROOT, 'archive', ref, PREFIX + 'Sources/gor', PREFIX + 'Packages/gorav/Sources', PREFIX + 'Tests'], stdout=subprocess.PIPE)
    subprocess.check_call(['tar', '-x', '-C', dest, '--strip-components=2'], stdin=p.stdout); p.wait()


def new_findings(cur, base):
    # Rename tolerant (199ek): a finding is pre-existing when the same kind+detail exists in the remote tree, even if its file moved.
    seen = {(k[0], k[2]) for k in base}
    return {k for k in cur - base if (k[0], k[2]) not in seen}


REVIEWED = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'architecture', 'push-gate-reviewed.tsv')
REVIEWED_ENV = 'GOR_PUSH_GATE_REVIEWED'


def reviewed_path():
    """The reviewed table this run reads: the shipped one, unchanged, unless GOR_PUSH_GATE_REVIEWED
    names a table inside the worktree.

    The override exists so a fixture repository can carry the reviewed table its own tree implies;
    without it, the shipped table is read exactly as before. A path outside the worktree is refused,
    so no environment can point the gate at a table the repository does not contain, and the default
    never moves."""
    override = os.environ.get(REVIEWED_ENV, '').strip()
    if not override:
        return REVIEWED
    real, root = os.path.realpath(override), os.path.realpath(ROOT)
    if real != root and not real.startswith(root + os.sep):
        raise SystemExit('%s must name a reviewed table inside the worktree %s, got: %s' % (REVIEWED_ENV, root, override))
    return real


def load_reviewed():
    """Reviewed findings: one row per (kind, file, name) with a written reason.

    A row suppresses exactly that key, never a pattern, a file or a kind: there is no bulk
    whitelist and no keyword muting. A row whose finding no longer exists is STALE and fails
    the gate, so the table cannot outlive the code it describes, and a row without a reason
    is refused outright."""
    path = reviewed_path()
    if not os.path.exists(path):
        raise SystemExit('reviewed table missing: ' + path)
    rows = {}
    with open(path, encoding='utf-8') as fh:
        head = fh.readline().rstrip('\n').split('\t')
        if head[:4] != ['kind', 'file', 'name', 'reason']:
            raise SystemExit('reviewed table header must be: kind<TAB>file<TAB>name<TAB>reason')
        for i, line in enumerate(fh, 2):
            if not line.strip():
                continue
            parts = line.rstrip('\n').split('\t')
            if len(parts) < 4:
                raise SystemExit('reviewed row %d has %d columns, need 4' % (i, len(parts)))
            key, reason = (parts[0], parts[1], parts[2]), parts[3].strip()
            if not reason:
                raise SystemExit('reviewed row %d carries no reason: %s' % (i, ' | '.join(key)))
            if key in rows:
                raise SystemExit('duplicate reviewed row %d: %s' % (i, ' | '.join(key)))
            rows[key] = reason
    return rows


def gate(ref, remote):
    errors = updater_compat(ref, remote) + station_findings(ref, remote) + contract_findings(ref, remote)
    tdir = tempfile.mkdtemp(prefix='pgate')
    try:
        cur = os.path.join(tdir, 'cur'); os.mkdir(cur); export(ref, cur)
        base = set()
        # Ratchet against the tree this push replaces. With a remote tip that is the
        # remote; without one (local lane work, or a caller that passes no base) it is
        # the ref's parent, so a finding that already exists in the parent is not
        # reported as new just because no remote was named.
        base_ref = remote if remote and set(remote) != {'0'} else ''
        if not base_ref:
            try: base_ref = git('rev-parse', ref + '^').decode().strip()
            except subprocess.CalledProcessError: base_ref = ''
        print('push gate base:', base_ref[:10] if base_ref else 'none (no remote and no parent)')
        if base_ref:
            try:
                b = os.path.join(tdir, 'base'); os.mkdir(b); export(base_ref, b); base = findings(b)
            except subprocess.CalledProcessError: base = set()
        found = findings(cur)
        new = new_findings(found, base)
        reviewed = load_reviewed()
        unreviewed = sorted(k for k in new if k not in reviewed)
        stale = sorted(k for k in reviewed if k not in found)
        errors += [' | '.join(k) for k in unreviewed]
        errors += ['STALE REVIEWED ROW (finding no longer exists, drop the row) | ' + ' | '.join(k) for k in stale]
        print('push gate: %d findings, %d reviewed, %d unreviewed new, %d stale reviewed rows'
              % (len(found), len(reviewed), len(unreviewed), len(stale)))
    finally:
        shutil.rmtree(tdir, ignore_errors=True)
    return errors


if __name__ == '__main__':
    ref = sys.argv[1]; remote = sys.argv[2] if len(sys.argv) > 2 else ''
    errs = gate(ref, remote)
    for e in errs: print('PUSH GATE FAIL:', e, file=sys.stderr)
    print('push gate', 'FAIL' if errs else 'PASS', ref[:10], len(errs), 'new findings')
    sys.exit(1 if errs else 0)
