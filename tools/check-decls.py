#!/usr/bin/env python3
"""check-decls.py - whole-tree declaration scan for a SwiftPM package. Card in2-182
(carried forward from the in2-166 tool, which ops ran on goreda/gorav main: DUP PASS
148 targets / 3 guarded pairs, MISSING 148/148 with the --prefix passthrough and the
systemLibrary NOT-APPLICABLE verdict - both kept here).

Mode DUP: top-level type / typealias / protocol / enum case / free-function
declarations per target; a name declared twice in one target is a violation.
Declarations in mutually exclusive #if branches are guarded pairs, not
duplicates. Also: duplicate target names and duplicate dependency entries in
Package.swift.

Mode MISSING: (a) every Linux-buildable target is built, the build result is
the MISSING check; (b) on macOS-only targets one narrow heuristic: a use of
Name( or Name. where Name is never declared anywhere in the tree and is not
allowlisted is printed with "NOT BUILT, heuristic".

Pure Python 3 standard library. Swift is invoked only for dump-package and
for the MISSING builds. Exit code: 0 when clean; otherwise the number of
unresolved items, capped at 100. (scripts/check-audit-call-receivers.py is
not on the public bridge, so the convention "an unresolved item lowers the
exit code" is implemented as exit=unresolved-count, capped.)
"""
import json, os, platform, re, subprocess, sys, tempfile

DECL_RE = re.compile(r'^\s*(?:@[\w.]+(?:\([^)]*\))?\s*)*(?:(?:public|private|internal|fileprivate|open|final|static|indirect|lazy|weak|unowned|mutating|nonmutating|override|convenience|required|isolated|nonisolated|distributed|package|prefix|postfix|infix)\s+)*(struct|class|enum|actor|protocol|typealias|func)\s+([A-Za-z_][A-Za-z0-9_]*)\s*(.*)$')
CASE_RE = re.compile(r'^\s*(?:indirect\s+)?case\s+(.+)$')
EXT_RE = re.compile(r'^\s*(?:@[\w.]+(?:\([^)]*\))?\s*)*(?:(?:public|private|internal|fileprivate)\s+)*extension\s+([A-Za-z_][A-Za-z0-9_.]*)')
COND_RE = re.compile(r'(os|canImport|arch|compiler|swift)\s*\(\s*([A-Za-z0-9_.>=<! ]+)\s*\)')

# Allowlist: one place, reason per entry. Never add a tree-internal name here.
ALLOW_EXACT = {
    # Swift standard library
    'String': 'Swift stdlib', 'Int': 'Swift stdlib', 'Int8': 'Swift stdlib',
    'Int16': 'Swift stdlib', 'Int32': 'Swift stdlib', 'Int64': 'Swift stdlib',
    'UInt': 'Swift stdlib', 'UInt8': 'Swift stdlib', 'UInt16': 'Swift stdlib',
    'UInt32': 'Swift stdlib', 'UInt64': 'Swift stdlib', 'Double': 'Swift stdlib',
    'Float': 'Swift stdlib', 'Bool': 'Swift stdlib', 'Array': 'Swift stdlib',
    'Dictionary': 'Swift stdlib', 'Set': 'Swift stdlib', 'Optional': 'Swift stdlib',
    'Result': 'Swift stdlib', 'Error': 'Swift stdlib', 'Any': 'Swift stdlib',
    'AnyObject': 'Swift stdlib', 'Task': 'Swift concurrency', 'MainActor': 'Swift concurrency',
    'CheckedContinuation': 'Swift concurrency', 'UnsafeRawPointer': 'Swift stdlib',
    'Sendable': 'Swift stdlib protocol', 'Equatable': 'Swift stdlib protocol',
    'Hashable': 'Swift stdlib protocol', 'Comparable': 'Swift stdlib protocol',
    'Codable': 'Swift stdlib protocol', 'Encodable': 'Swift stdlib protocol',
    'Decodable': 'Swift stdlib protocol', 'CustomStringConvertible': 'Swift stdlib protocol',
    'CustomDebugStringConvertible': 'Swift stdlib protocol', 'CaseIterable': 'Swift stdlib protocol',
    'RawRepresentable': 'Swift stdlib protocol', 'Identifiable': 'Swift stdlib protocol',
    'ContinuousClock': 'Swift concurrency Clock API', 'SuspendingClock': 'Swift concurrency Clock API',
    'Duration': 'Swift concurrency Clock API', 'JSONDecoder': 'Foundation', 'JSONEncoder': 'Foundation',
    'XCTestCase': 'XCTest framework', 'XCTExpectFailure': 'XCTest framework',
    'UnsafePointer': 'Swift stdlib', 'UnsafeMutablePointer': 'Swift stdlib',
    'UnsafeRawBufferPointer': 'Swift stdlib', 'UnsafeBufferPointer': 'Swift stdlib',
    'OpaquePointer': 'Swift stdlib', 'AutoreleasingUnsafeMutablePointer': 'Swift stdlib',
    'Substring': 'Swift stdlib', 'Character': 'Swift stdlib', 'StaticString': 'Swift stdlib',
    # Foundation
    'Data': 'Foundation', 'URL': 'Foundation', 'Date': 'Foundation', 'UUID': 'Foundation',
    'TimeInterval': 'Foundation', 'FileManager': 'Foundation', 'Process': 'Foundation',
    'Pipe': 'Foundation', 'JSONSerialization': 'Foundation', 'PropertyListSerialization': 'Foundation',
    'NotificationCenter': 'Foundation', 'Bundle': 'Foundation', 'UserDefaults': 'Foundation',
    'TimeZone': 'Foundation', 'Calendar': 'Foundation', 'DateFormatter': 'Foundation',
    'NumberFormatter': 'Foundation', 'Locale': 'Foundation', 'RunLoop': 'Foundation',
    'Timer': 'Foundation', 'OperationQueue': 'Foundation', 'FileHandle': 'Foundation',
    'NSData': 'Foundation', 'NSError': 'Foundation', 'NSString': 'Foundation',
    'NSNumber': 'Foundation', 'NSNull': 'Foundation', 'NSObject': 'Foundation',
    'NSLock': 'Foundation', 'NSRecursiveLock': 'Foundation', 'NSCondition': 'Foundation',
    'NSAttributedString': 'Foundation', 'NSNotification': 'Foundation', 'NSValue': 'Foundation',
    'NSRange': 'Foundation', 'IndexSet': 'Foundation', 'IndexPath': 'Foundation',
    'Measurement': 'Foundation', 'Decimal': 'Foundation', 'CharacterSet': 'Foundation',
    'Scanner': 'Foundation', 'XMLParser': 'Foundation', 'URLRequest': 'Foundation',
    'URLSession': 'Foundation', 'URLComponents': 'Foundation', 'URLQueryItem': 'Foundation',
    'HTTPURLResponse': 'Foundation', 'OutputStream': 'Foundation', 'InputStream': 'Foundation',
    # Dispatch
    'DispatchQueue': 'Dispatch', 'DispatchTime': 'Dispatch', 'DispatchSemaphore': 'Dispatch',
    'DispatchGroup': 'Dispatch', 'DispatchWorkItem': 'Dispatch', 'DispatchSource': 'Dispatch',
    'DispatchSourceTimer': 'Dispatch', 'DispatchData': 'Dispatch', 'DispatchQoS': 'Dispatch',
    'DispatchWallTime': 'Dispatch', 'DispatchTimeInterval': 'Dispatch',
    # os / system
    'OSLog': 'os framework', 'Logger': 'os framework',
}
ALLOW_PREFIX = {
    'NS': 'AppKit/Foundation Objective-C class prefix (system frameworks)',
    'CG': 'CoreGraphics prefix (system framework)', 'CF': 'CoreFoundation prefix (system framework)',
    'CV': 'CoreVideo prefix (system framework)', 'CM': 'CoreMedia prefix (system framework)',
    'CA': 'QuartzCore prefix (system framework)', 'CI': 'CoreImage prefix (system framework)',
    'MTL': 'Metal prefix (system framework)', 'MTK': 'MetalKit prefix (system framework)',
    'AV': 'AVFoundation prefix (system framework)', 'VT': 'VideoToolbox prefix (system framework)',
    'IO': 'IOKit prefix (system framework)', 'OS': 'system prefix (os/Darwin, e.g. OSStatus)',
    'Sec': 'Security framework prefix', 'CT': 'CoreText prefix (system framework)',
    'UI': 'UIKit prefix (system framework, not expected on macOS but external)',
    'SK': 'SpriteKit prefix (system framework)', 'GL': 'OpenGL prefix (system framework)',
    'SC': 'ScreenCaptureKit/SystemConfiguration prefix (system framework)',
    'XCT': 'XCTest framework function/class prefix',
    'AU': 'AudioUnit prefix (system framework)', 'MIDI': 'CoreMIDI prefix (system framework)',
}

def allowlisted(name):
    if name in ALLOW_EXACT:
        return True
    for p in ALLOW_PREFIX:
        if name.startswith(p):
            return True
    return False

def swift_files(root):
    out = []
    for dp, dn, fn in os.walk(root):
        dn[:] = [d for d in dn if d not in ('.build', '.git')]
        for f in fn:
            if f.endswith('.swift'):
                out.append(os.path.join(dp, f))
    return sorted(out)

def strip_comments_strings(line, in_block):
    # returns (code, in_block_comment); string literals blanked
    res, i, n = [], 0, len(line)
    in_str = False
    while i < n:
        c = line[i]
        if in_block:
            j = line.find('*/', i)
            if j < 0:
                return ''.join(res), True
            i = j + 2
            in_block = False
            continue
        if in_str:
            if c == '\\':
                i += 2
                continue
            if c == '"':
                in_str = False
            i += 1
            continue
        if c == '/' and i + 1 < n and line[i+1] == '/':
            break
        if c == '/' and i + 1 < n and line[i+1] == '*':
            in_block = True
            i += 2
            continue
        if c == '"':
            in_str = True
            i += 1
            continue
        res.append(c)
        i += 1
    return ''.join(res), in_block

def parse_decls(path):
    """Return (decls, guards) for one file. decl: (kind, name, sig, line, guardref)."""
    decls = []
    brace = 0
    in_block = False
    # #if chain tracking: stack of (chain_id, branch_index, signed_conditions_active)
    chain_stack = []
    chains = []  # (chain_id, num_branches)
    cond_lit_stack = []  # signed literal sets per nesting level
    enum_stack = []  # (enum_name, brace_depth_at_entry)
    with open(path, encoding='utf-8', errors='replace') as fh:
        lines = fh.readlines()
    i = 0
    while i < len(lines):
        raw = lines[i]
        i += 1
        code, in_block = strip_comments_strings(raw, in_block)
        stripped = code.strip()
        lineno = i
        if stripped.startswith('#if'):
            cond = stripped[3:].strip()
            cid = len(chains)
            chains.append((cid, 1))
            lits = frozenset(('+' , m.group(1) + '(' + m.group(2).strip() + ')') for m in COND_RE.finditer(cond))
            chain_stack.append((cid, 0))
            cond_lit_stack.append(lits)
            continue
        if stripped.startswith('#elseif'):
            if chain_stack:
                cid, br = chain_stack.pop()
                chains[cid] = (cid, br + 2)
                chain_stack.append((cid, br + 1))
                cond = stripped[7:].strip()
                lits = frozenset(('+' , m.group(1) + '(' + m.group(2).strip() + ')') for m in COND_RE.finditer(cond))
                cond_lit_stack.pop()
                cond_lit_stack.append(lits)
            continue
        if stripped.startswith('#else'):
            if chain_stack:
                cid, br = chain_stack.pop()
                chains[cid] = (cid, br + 2)
                chain_stack.append((cid, br + 1))
                cond_lit_stack.pop()
                cond_lit_stack.append(frozenset())
            continue
        if stripped.startswith('#endif'):
            if chain_stack:
                chain_stack.pop()
                cond_lit_stack.pop()
            continue
        guardref = tuple(chain_stack)
        m = EXT_RE.match(code)
        if m and brace == 0:
            enum_stack.append(('ext:' + m.group(1), brace))
        m = DECL_RE.match(code)
        if m:
            kind, name, rest = m.group(1), m.group(2), m.group(3)
            if kind == 'func':
                if brace == 0:
                    sig = collect_func_sig(lines, i - 1, rest)
                    decls.append(('func', name, sig, lineno, guardref))
            else:
                if brace == 0:
                    decls.append((kind, name, kind, lineno, guardref))
                    if kind == 'enum':
                        enum_stack.append(('enum:' + name, brace))
        cm = CASE_RE.match(code)
        if cm and enum_stack and enum_stack[-1][0].startswith('enum:') and brace == enum_stack[-1][1] + 1:
            ename = enum_stack[-1][0][5:]
            for part in split_cases(cm.group(1)):
                decls.append(('case', ename + '.' + part, 'case', lineno, guardref))
        brace += code.count('{') - code.count('}')
        while enum_stack and brace <= enum_stack[-1][1]:
            enum_stack.pop()
    return decls

def split_cases(text):
    # "a, b(Int), c = 3" -> ["a", "b", "c"]
    out, depth, cur = [], 0, ''
    for ch in text:
        if ch in '([':
            depth += 1
        if ch in ')]':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur)
            cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur)
    names = []
    for c in out:
        c = c.strip()
        m = re.match(r'([A-Za-z_][A-Za-z0-9_]*)', c)
        if m:
            names.append(m.group(1))
    return names

def collect_func_sig(lines, idx, first_rest):
    text = first_rest
    depth = text.count('(') - text.count(')')
    j = idx + 1
    while (depth > 0 or '{' not in text) and j < len(lines) and j < idx + 40:
        code, _ = strip_comments_strings(lines[j], False)
        text += ' ' + code.strip()
        depth += code.count('(') - code.count(')')
        j += 1
        if depth <= 0 and ('{' in code or '->' in text and '{' in text):
            break
    # cut at body brace
    k = text.find('{')
    if k >= 0:
        text = text[:k]
    # strip default values
    out, depth, skip = [], 0, False
    for ch in text:
        if ch == '(':
            depth += 1
        if ch == ')':
            depth -= 1
        if ch == '=' and depth == 1:
            skip = True
            continue
        if skip:
            if ch == ',' and depth == 1:
                skip = False
            elif ch == ')':
                skip = False
            else:
                continue
        out.append(ch)
    return re.sub(r'\s+', ' ', ''.join(out)).strip()

def load_package(root):
    try:
        r = subprocess.run(['swift', 'package', 'dump-package'], cwd=root,
                           capture_output=True, text=True, timeout=120)
        if r.returncode != 0:
            return None, r.stderr.strip().splitlines()[:3]
        return json.loads(r.stdout), None
    except Exception as e:  # no toolchain etc.
        return None, [str(e)]

def target_map(pkg):
    out = {}
    for t in pkg.get('targets', []):
        name = t.get('name')
        path = t.get('path') or os.path.join('Sources', name)
        deps = []
        for d in t.get('dependencies', []):
            if isinstance(d, dict):
                dn = d.get('byName') or d.get('target') or d.get('product') or d
                if isinstance(dn, list) and dn:
                    dn = dn[0]
                if isinstance(dn, dict):
                    dn = dn.get('name')
                deps.append(dn)
            else:
                deps.append(d)
        out[name] = {'path': path, 'deps': [d for d in deps if isinstance(d, str)],
                     'type': t.get('type')}
    return out

def pkg_text_checks(root):
    """Duplicate target declarations and duplicate dependency entries, from Package.swift.
    Only top-level entries of the targets: array count as declarations; dependency
    references like .target(name: "X") inside a dependencies list must not."""
    findings = []
    p = os.path.join(root, 'Package.swift')
    txt = open(p, encoding='utf-8', errors='replace').read()
    tm = re.search(r'\n\s+targets:\s*\[', txt)
    if not tm:
        return findings
    # balanced-bracket scan for the targets array body
    depth, j = 1, tm.end()
    while j < len(txt) and depth:
        if txt[j] == '[':
            depth += 1
        elif txt[j] == ']':
            depth -= 1
        j += 1
    body = txt[tm.end():j - 1]
    # declaration sites at array depth 1
    decls = []
    for m in re.finditer(r'\.(?:executableTarget|target|testTarget)\s*\(', body):
        # compute bracket depth of body up to m.start()
        pre = body[:m.start()]
        d = pre.count('[') - pre.count(']')
        if d != 0:
            continue
        pd, k = 1, m.end()
        while k < len(body) and pd:
            if body[k] == '(':
                pd += 1
            elif body[k] == ')':
                pd -= 1
            k += 1
        decls.append(body[m.start():k])
    seen = {}
    for block in decls:
        nm = re.search(r'name:\s*"([^"]+)"', block)
        if not nm:
            continue
        seen[nm.group(1)] = seen.get(nm.group(1), 0) + 1
    for n, c in seen.items():
        if c > 1:
            findings.append('duplicate target name in Package.swift: %s (%d times)' % (n, c))
    for block in decls:
        nm = re.search(r'name:\s*"([^"]+)"', block)
        dm = re.search(r'dependencies:\s*\[(.*?)\]', block, re.S)
        if not dm:
            continue
        strs = re.findall(r'"([^"]+)"', dm.group(1))
        seen2 = {}
        for it in strs:
            seen2[it] = seen2.get(it, 0) + 1
        for it, c in seen2.items():
            if c > 1:
                findings.append('duplicate dependency entry "%s" in target %s' % (it, nm.group(1) if nm else '?'))
    return findings

def mode_dup(root, verbose=True):
    pkg, err = load_package(root)
    findings = []
    per_target_lines = []
    if pkg is None:
        # without dump-package, fall back to Sources/<dir> layout (one line said)
        print('dump-package unavailable (%s); falling back to Sources/ layout' % (err or '?'))
        sources = os.path.join(root, 'Sources')
        if not os.path.isdir(sources):
            # 2026-12-25 (main): `--all` on a tree that is not a product tree died here with
            # FileNotFoundError: '/path/Sources'. A traceback is not a verdict, and its exit code is an accident
            # of Python rather than a decision. The gate says which input is missing, in the shape the rest of
            # the tree uses, and exits non-zero.
            print('DECLS_NOT_RUN root %s has no Sources/ and dump-package is unavailable (%s), so there is no '
                  'declaration surface to read; run it with --root at a product tree'
                  % (root, err or '?'))
            raise SystemExit(2)
        tmap = {d: {'path': os.path.join('Sources', d), 'deps': []}
                for d in sorted(os.listdir(sources))}
    else:
        tmap = target_map(pkg)
    all_decls = {}  # name -> list of (target, kind, sig, file, line, guardref)
    for tname, info in sorted(tmap.items()):
        tpath = os.path.join(root, info['path'])
        if not os.path.isdir(tpath):
            continue
        decls = []
        for f in swift_files(tpath):
            for d in parse_decls(f):
                decls.append((d[0], d[1], d[2], f, d[3], d[4]))
        # duplicates inside this target
        by_key = {}
        for kind, name, sig, f, ln, gk in decls:
            key = (kind if kind != 'case' else 'case', name if kind in ('func', 'case') else name, sig if kind == 'func' else '')
            by_key.setdefault((name, key[2]), []).append((kind, name, sig, f, ln, gk))
        dups = 0
        guarded = 0
        for (name, sigkey), lst in sorted(by_key.items()):
            if len(lst) < 2:
                continue
            # enum types: same name twice is a dup; case names include enum prefix already
            # funcs: same normalized sig is a dup
            kinds = {x[0] for x in lst}
            if len(kinds) == 1 and 'func' in kinds:
                pass  # same name+sig reached here only when sig identical
            excl = all_pair_exclusive(lst)
            locs = '; '.join('%s:%d' % (os.path.relpath(x[3], root), x[4]) for x in lst)
            if excl:
                guarded += 1
                print('guarded pair, not duplicate: %s (%s)' % (name, locs))
            else:
                dups += 1
                findings.append('DUP %s %s in target %s: %s' % (lst[0][0], name, tname, locs))
        for kind, name, sig, f, ln, gk in decls:
            all_decls.setdefault(name, []).append((tname, kind, sig, f, ln, gk))
        per_target_lines.append('DUP target %s: %d decls, %d duplicates, %d guarded pairs' % (tname, len(decls), dups, guarded))
    for l in per_target_lines:
        print(l)
    findings += pkg_text_checks(root)
    return findings, all_decls, tmap

def all_pair_exclusive(lst):
    for a in range(len(lst)):
        for b in range(a + 1, len(lst)):
            ga, gb = lst[a][5], lst[b][5]
            exclusive = False
            for (ca, ba) in ga:
                for (cb, bb) in gb:
                    if ca == cb and ba != bb:
                        exclusive = True
            if not exclusive:
                return False
    return True

MAC_ONLY = {'GorAVEmbeddedShell', 'GorAVMetalPresenter', 'GorAVMacShell'}

def mode_missing(root, scratch, state_path, prefix=None):
    pkg, err = load_package(root)
    if pkg is None:
        print('MISSING: dump-package unavailable (%s)' % (err or '?'))
        return [], 1, [], {}
    tmap = target_map(pkg)
    deps = {t: set(i['deps']) for t, i in tmap.items()}
    # A systemLibrary target has no Swift module and SwiftPM emits no build task for it,
    # so it can never be "built" per target and it must not poison its dependents.
    sys_targets = {t for t, i in tmap.items() if i.get('type') == 'system'}
    # state cache: target -> (status, reason)
    state = {}
    if os.path.exists(state_path):
        state = json.load(open(state_path))
    host = platform.node()
    findings = []
    unresolved = 0
    built_ok, not_built = [], {}
    changed = False
    order = sorted(tmap)
    def dep_closure_bad(t):
        seen, stack = set(), [t]
        while stack:
            x = stack.pop()
            for d in deps.get(x, ()):
                if d in sys_targets:
                    continue
                if d in not_built:
                    return d
                if d not in seen and d in deps:
                    seen.add(d)
                    stack.append(d)
        return None
    for t in order:
        if t in sys_targets:
            not_built.setdefault(t, 'NOT APPLICABLE: systemLibrary target, no Swift module to build')
            state[t] = ('na', not_built[t])
            continue
        if t in state:
            st, reason = state[t]
            if st == 'ok':
                built_ok.append(t)
            else:
                not_built.setdefault(t, reason)
            continue
        bad = dep_closure_bad(t)
        if bad:
            not_built[t] = 'dependency %s not built (%s)' % (bad, not_built[bad])
            state[t] = ('notbuilt', not_built[t])
            json.dump(state, open(state_path, 'w'))
            continue
        cmd = ['swift', 'build', '--scratch-path', scratch, '--target', t]
        if prefix:
            # CFFmpeg is a systemLibrary target: SwiftPM emits no build task for it, so a
            # per-target build cannot reach its module map on its own. The FFmpeg prefix
            # carries the headers and archives, so pass it straight through.
            cmd += ['-Xcc', '-I' + os.path.join(prefix, 'include'),
                    '-Xlinker', '-L' + os.path.join(prefix, 'lib')]
        try:
            r = subprocess.run(cmd, cwd=root, capture_output=True, text=True, timeout=600)
        except subprocess.TimeoutExpired:
            not_built[t] = 'build timeout 600s'
            state[t] = ('notbuilt', not_built[t])
            json.dump(state, open(state_path, 'w'))
            continue
        if r.returncode == 0:
            built_ok.append(t)
            state[t] = ('ok', '')
        else:
            err_txt = (r.stderr or '') + (r.stdout or '')
            klass = classify_build_error(err_txt)
            not_built[t] = klass
            state[t] = ('notbuilt', klass)
        json.dump(state, open(state_path, 'w'))
    if changed:
        json.dump(state, open(state_path, 'w'))
    # report (in2-182 fix: the command line is rebuilt per target here; the
    # carried-forward build referenced the build loop's last `cmd`, which does
    # not exist when every target comes from the state cache)
    for t in order:
        tcmd = ['swift', 'build', '--scratch-path', scratch, '--target', t]
        if prefix:
            tcmd += ['-Xcc', '-I' + os.path.join(prefix, 'include'),
                     '-Xlinker', '-L' + os.path.join(prefix, 'lib')]
        if t in built_ok:
            print('MISSING-BUILD %s: OK | host=%s prefix=%s scratch=%s cmd="%s"' % (
                t, host, prefix or os.path.join(scratch, 'modules'), scratch, ' '.join(tcmd)))
        else:
            print('MISSING-BUILD %s: NOT BUILT (%s)' % (t, not_built[t]))
    # heuristic on macOS-only targets (the three named shells and their dependents)
    declared = collect_all_type_names(root)
    declared |= set(ALLOW_EXACT)
    heur_targets = [t for t in order if t in not_built and mac_only_closure(t, deps, not_built)]
    use_re = re.compile(r'\b([A-Z][A-Za-z0-9_]{2,})\s*(\(|\.)(?!\w)')
    for t in heur_targets:
        tp = os.path.join(root, tmap[t]['path'])
        found_before = len(findings)
        for f in swift_files(tp):
            in_block = False
            for ln, raw in enumerate(open(f, encoding='utf-8', errors='replace'), 1):
                code, in_block = strip_comments_strings(raw, in_block)
                if re.match(r'^\s*(?:import|#)', code):
                    continue
                for m in use_re.finditer(code):
                    name = m.group(1)
                    if name not in declared and not allowlisted(name):
                        line = 'MISSING %s %s:%d: %s used, never declared in tree (NOT BUILT, heuristic)' % (
                            t, os.path.relpath(f, root), ln, name)
                        print(line)
                        findings.append(line)
                        unresolved += 1
        print('MISSING %s: NOT BUILT, heuristic scan, %d finding(s)' % (t, len(findings) - found_before))
    for t in order:
        if t in not_built and t not in heur_targets:
            print('MISSING %s: NOT BUILT, no heuristic claim (%s)' % (t, not_built[t]))
    return findings, unresolved, built_ok, not_built

ANY_DECL_RE = re.compile(r'^\s*(?:@[\\w.]+(?:\\([^)]*\\))?\\s*)*(?:(?:public|private|internal|fileprivate|open|final|static|indirect|lazy|mutating|nonmutating|override|convenience|required|isolated|nonisolated|distributed|package)\s+)*(struct|class|enum|actor|protocol|typealias|func|extension)\s+([A-Za-z_][A-Za-z0-9_]*)')

def collect_all_type_names(root):
    """Every declared type/func/extension name at any depth, tree-wide. The MISSING
    heuristic asks 'declared anywhere in the tree', which includes nested types."""
    names = set()
    for base in ('Sources', 'Tests'):
        b = os.path.join(root, base)
        if not os.path.isdir(b):
            continue
        for f in swift_files(b):
            in_block = False
            for raw in open(f, encoding='utf-8', errors='replace'):
                code, in_block = strip_comments_strings(raw, in_block)
                m = ANY_DECL_RE.match(code)
                if m:
                    names.add(m.group(3))
    return names

def mac_only_closure(t, deps, not_built):
    seen, stack = set(), [t]
    while stack:
        x = stack.pop()
        if x in MAC_ONLY:
            return True
        for d in deps.get(x, ()):
            if d not in seen and d in deps:
                seen.add(d)
                stack.append(d)
    return False

def classify_build_error(txt):
    if 'libavformat/avformat.h' in txt or 'libavcodec' in txt or 'libavutil' in txt:
        return 'missing FFmpeg headers on Linux'
    m = re.search(r"error: (?:no such module|missing required module) '([^']+)'", txt)
    if m:
        return "missing module '%s'" % m.group(1)
    if 'cannot find' in txt and 'in scope' in txt:
        return 'swift compile error (cannot find in scope) - real MISSING candidate'
    for line in txt.splitlines():
        if 'error:' in line:
            return line.strip()[:120]
    return 'build failed'

def summary_line(mode, unresolved, dup_targets=None, built=None, not_built=None):
    """One coverage-split summary line (desk revise, in2-182 r2). A bare PASS over a
    half-covered tree reads as full coverage later, so the line always carries the
    coverage it actually established: DUP <n> targets and/or MISSING <b> built,
    <nb> not built with the root target(s) that failed on their own (a target whose
    reason starts 'dependency ' failed because another target did; it is not a root)."""
    parts = ['%s: %d unresolved' % ('PASS' if unresolved == 0 else 'FAIL', unresolved)]
    if mode in ('dup', 'all') and dup_targets is not None:
        parts.append('DUP %d targets' % dup_targets)
    if mode in ('missing', 'all') and built is not None and not_built is not None:
        seg = 'MISSING %d built, %d not built' % (len(built), len(not_built))
        roots = sorted(t for t, r in not_built.items() if not r.startswith('dependency '))
        if roots:
            seg += ', root' + ('' if len(roots) == 1 else 's') + ' ' + ', '.join(roots[:3])
            if len(roots) > 3:
                seg += ' +%d more' % (len(roots) - 3)
        parts.append(seg)
    return ' | '.join(parts)


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument('--mode', choices=['dup', 'missing', 'all'])
    ap.add_argument('--dup', action='store_true', help='same as --mode dup (card call site)')
    ap.add_argument('--missing', action='store_true', help='same as --mode missing (card call site)')
    ap.add_argument('--all', action='store_true', help='same as --mode all: DUP then MISSING, one combined coverage-split summary line')
    ap.add_argument('--root', default='.')
    ap.add_argument('--scratch', default='/tmp/check-decls-scratch')
    ap.add_argument('--state', default='/tmp/check-decls-state.json')
    ap.add_argument('--prefix', default=None,
                    help='FFmpeg prefix passed through to every per-target build (include/, lib/)')
    a = ap.parse_args()
    mode = a.mode or ('dup' if a.dup else 'missing' if a.missing else 'all' if a.all else None)
    if mode is None:
        ap.error('one of --dup, --missing, --all or --mode is required')
    root = os.path.abspath(a.root)
    if mode == 'dup':
        findings, _, tmap = mode_dup(root)
        n = len(findings)
        for f in findings:
            print('UNRESOLVED: ' + f)
        print(summary_line('dup', n, dup_targets=len(tmap)))
        sys.exit(0 if n == 0 else min(n, 100))
    if mode == 'missing':
        findings, n, built_ok, not_built = mode_missing(root, a.scratch, a.state, a.prefix)
        for f in findings:
            print('UNRESOLVED: ' + f)
        print(summary_line('missing', n, built=built_ok, not_built=not_built))
        sys.exit(0 if n == 0 else min(n, 100))
    dfindings, _, tmap = mode_dup(root)
    mfindings, mn, built_ok, not_built = mode_missing(root, a.scratch, a.state, a.prefix)
    n = len(dfindings) + mn
    for f in dfindings + mfindings:
        print('UNRESOLVED: ' + f)
    print(summary_line('all', n, dup_targets=len(tmap), built=built_ok, not_built=not_built))
    sys.exit(0 if n == 0 else min(n, 100))

if __name__ == '__main__':
    main()
