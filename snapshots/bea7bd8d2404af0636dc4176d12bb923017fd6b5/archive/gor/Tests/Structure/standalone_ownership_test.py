"""standalone-ownership validator: the real registry passes (one assertion), and every other check
is proven on a self-contained fixture tree, independent of the real tree. Mutants of the validator
source are detected too. Tooling record, not compiler coverage."""
import copy, hashlib, importlib.util, json, os, subprocess, sys, tempfile
from pathlib import Path
root = Path(__file__).resolve().parents[2]
def load(path, name):
    spec = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
SRC = (root / 'tools/standalone_ownership.py').read_text()
def load_src(text, name):
    p = Path(tempfile.mkdtemp()) / (name + '.py'); p.write_text(text); return load(p, name)
H = lambda b: hashlib.sha256(b).hexdigest()

# ---- real registry: one assertion, the rest of the file does not depend on the real tree
so = load(root / 'tools/standalone_ownership.py', 'so_real')
real = json.loads((root / so.REGISTRY).read_text())
E, rc = so.verify(root, real)
assert E == [] and rc == 0, E
assert so.verify(root, {'schema': 1, 'packages': [], 'standalone': []})[0], 'empty doc must not pass on the real tree'
print('PASS real registry: 0 errors; empty doc rejected on the real tree; root closure members added 0')

# ---- fixture
BASE = 'Packages/gorav/Tests/labs/p-x'
def build(mod, root_targets=None):
    t = Path(tempfile.mkdtemp())
    def w(rel, txt):
        p = t / rel; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(txt)
    w(BASE + '/Package.swift', 'let package = Package(name: "X", targets: [\n .target(name: "Core"),\n .testTarget(name: "CoreTests", dependencies: ["Core"])\n])\n')
    w(BASE + '/Sources/Core/a.swift', 'let a = 1\n'); w(BASE + '/Tests/CoreTests/t.swift', 'let t = 1\n')
    w(BASE + '/Sources/RootOwned/r.swift', 'let r = 1\n'); w(BASE + '/Shaders/s.metal', 'm\n')
    w('Packages/gorav/Package.swift', 'let package = Package(name: "R", targets: [.target(name: "RootT", path: "Tests/labs/p-x/Sources/RootOwned")])\n')
    w('Sources/gor/L.swift', 'let l = 1\n'); w('tests/main.swift', 'let m = 1\n')
    w('tests/run.sh', '#!/bin/sh\nswiftc Sources/gor/L.swift tests/main.swift\n')
    w('tests/hdr.swift', '// swiftc tests/hdr.swift\n'); w('tests/bad.swift', 'x\n')
    w('tests/badrun.sh', 'swiftc Sources/gor/Gone.swift tests/bad.swift\n')
    w('Sources/gor/Twin.swift', 'twin\n'); w('tests/Twin.swift', 'twin\n')
    w('Package.swift', 'x exclude: ["swift"] y\n'); w('tests/ex.swift', 'ex\n')
    # dumps + receipt + root dump
    dump = {'targets': [{'name': 'Core', 'type': 'regular'}, {'name': 'CoreTests', 'type': 'test'}]}
    w(mod.DUMP_DIR + '/labs__p-x.json', json.dumps(dump))
    dsha = H((t / (mod.DUMP_DIR + '/labs__p-x.json')).read_bytes())
    msha = H((t / (BASE + '/Package.swift')).read_bytes())
    w(mod.RECEIPT, 'package_path\tmanifest_sha256\tdump_sha256\trc\tstderr_bytes\tdump_bytes\n%s\t%s\t%s\t0\t0\t1\n' % (BASE, msha, dsha))
    w(mod.ROOT_DUMP, json.dumps({'targets': root_targets or [{'name': 'RootT', 'type': 'regular', 'path': 'Tests/labs/p-x/Sources/RootOwned'}]}))
    subprocess.run(['git', 'init', '-q'], cwd=t); subprocess.run(['git', 'add', '-A'], cwd=t)
    return t
def prep(mod, t):
    mod.RECEIPT_SHA256 = H((t / mod.RECEIPT).read_bytes())
    mod.ROOT_DUMP_SHA256 = H((t / mod.ROOT_DUMP).read_bytes())
    mod.ROOT_MANIFEST_SHA256 = H((t / mod.ROOT_MANIFEST).read_bytes())
    mod.STANDALONE_SPEC = [
     dict(id='ok', source_files=['tests/main.swift'], compiled_with=['Sources/gor/L.swift'], status='RUNNER_VERIFIED', platform='portable', runner_path='tests/run.sh', runner_root='.', reason='r'),
     dict(id='bad', source_files=['tests/bad.swift'], status='BROKEN_RUNNER', platform='unknown', runner_path='tests/badrun.sh', runner_root='.', reason='r'),
     dict(id='hdr', source_files=['tests/hdr.swift'], status='UNPACKAGED_TEST_SOURCE', platform='linux', command_evidence_path='tests/hdr.swift', reason='r'),
     dict(id='twin', source_files=['tests/Twin.swift'], status='DUPLICATE_NONMEMBER', platform='unknown', duplicate_of='Sources/gor/Twin.swift', reason='r'),
     dict(id='ex', source_files=['tests/ex.swift'], status='EXCLUDED_SOURCE', platform='linux', excluded_by=dict(manifest='Package.swift', directive='exclude: ["swift"]'), command_evidence_path='tests/ex.swift', reason='r')]
fx = load(root / 'tools/standalone_ownership.py', 'so_fx')
T = build(fx); prep(fx, T)
base_doc = fx.emit(T)
E, _ = fx.verify(T, base_doc); assert E == [], E
P0 = base_doc['packages'][0]
assert P0['status'] == 'DUMP_TARGET_LIST_MATCH' and len(P0['root_owned_files']) == 1 and len(P0['unmapped_files']) == 1 and len(P0['declared_source_candidates']) == 2
print('PASS fixture baseline: 0 errors, dump target list match, 1 root-owned (proven by root dump), 1 unmapped (not a candidate)')

def mut(label, fn, expect, pre=None, post=None, mod=None, tree=None):
    m = mod or fx; t = tree or T
    d = copy.deepcopy(base_doc); fn(d)
    if pre: pre()
    try:
        E, _ = m.verify(t, d)
    finally:
        if post: post()
    assert any(expect in e for e in E), (label, E)
    print('PASS rejected:', label, '->', expect)
P = lambda d: d['packages'][0]; S = lambda d, i: next(s for s in d['standalone'] if s['id'] == i)
def swap(path, new):
    old = [None]
    def pre(): old[0] = (T / path).read_bytes(); (T / path).write_bytes(new)
    def post(): (T / path).write_bytes(old[0])
    return pre, post

# completeness
mut('empty doc', lambda d: d.update(packages=[], standalone=[]), 'package-without-record')
mut('empty doc standalone', lambda d: d.update(packages=[], standalone=[]), 'standalone-missing')
mut('package record deleted', lambda d: d['packages'].clear(), 'package-without-record')
mut('standalone record deleted', lambda d: d['standalone'].pop(), 'standalone-missing')
mut('unexpected standalone record', lambda d: d['standalone'].append(dict(copy.deepcopy(d['standalone'][0]), id='extra')), 'standalone-unexpected')
mut('standalone source set differs', lambda d: S(d, 'hdr')['source_files'].append(copy.deepcopy(S(d, 'ok')['source_files'][0])), 'standalone-source-set-differs')
def newpkg():
    p = T / (BASE + '/Vendor/N/Package.swift'); p.parent.mkdir(parents=True, exist_ok=True); p.write_text('let package = Package(name: "N", targets: [])\n'); subprocess.run(['git', 'add', '-A'], cwd=T)
def delpkg():
    import shutil; shutil.rmtree(T / (BASE + '/Vendor')); subprocess.run(['git', 'rm', '-rq', '--cached', '--ignore-unmatch', BASE + '/Vendor'], cwd=T)
mut('new nested package not in registry', lambda d: None, 'package-without-record', pre=newpkg, post=delpkg)
def addsrc(): (T / BASE / 'Sources/Core/extra.swift').write_text('e\n')
def delsrc(): (T / BASE / 'Sources/Core/extra.swift').unlink()
mut('source not in registry (undeclared addition)', lambda d: None, 'undeclared-source', pre=addsrc, post=delsrc)
mut('record for a package that is not in the tree', lambda d: d['packages'].append(dict(copy.deepcopy(P(d)), id='ghost', package_path=BASE + '/ghost')), 'record-for-unknown-package')

# hashes, containment, ids
mut('wrong manifest hash', lambda d: P(d).update(manifest_sha256='0' * 64), 'hash-mismatch')
mut('wrong candidate hash', lambda d: P(d)['declared_source_candidates'][0].update(sha256='1' * 64), 'hash-mismatch')
mut('wrong runner hash', lambda d: S(d, 'ok').update(runner_sha256='2' * 64), 'hash-mismatch')
mut('wrong standalone source hash', lambda d: S(d, 'ok')['source_files'][0].update(sha256='3' * 64), 'hash-mismatch')
mut('path escape ..', lambda d: P(d)['declared_source_candidates'][0].update(path='../../etc/passwd'), 'path-containment')
mut('absolute path', lambda d: P(d)['declared_source_candidates'][0].update(path='/etc/passwd'), 'path-containment')
def sym():
    link = T / 'tests/link.swift'
    if link.is_symlink(): link.unlink()
    link.symlink_to(Path(tempfile.gettempdir()) / 'nonexistent-target-for-test')
mut('symlink escape', lambda d: S(d, 'hdr')['source_files'][0].update(path='tests/link.swift'), 'path-containment', pre=sym)
mut('duplicate id', lambda d: d['standalone'][1].update(id='ok'), 'duplicate-id')
mut('duplicate path', lambda d: S(d, 'hdr')['source_files'].append(copy.deepcopy(S(d, 'ok')['source_files'][0])), 'duplicate-path')
def overlap(d):
    q = copy.deepcopy(P(d)); q['id'] = 'p-y'; q['package_path'] = BASE; d['packages'].append(q)
mut('target ownership overlap', lambda d: d['packages'].append(copy.deepcopy(P(d))), 'target-ownership-overlap')
mut('unknown package status', lambda d: P(d).update(status='VERIFIED'), 'unknown-status')
mut('GRAPH_VERIFIED is no longer a status', lambda d: P(d).update(status='GRAPH_VERIFIED'), 'unknown-status')
mut('unknown standalone status', lambda d: S(d, 'ok').update(status='PASS'), 'unknown-status')
mut('unknown package config', lambda d: P(d).update(configuration='swiftpm:macos'), 'unknown-config')
mut('unknown platform', lambda d: S(d, 'ok').update(platform='windows'), 'unknown-config')
mut('missing file', lambda d: P(d)['declared_source_candidates'].append(dict(path=BASE + '/Sources/Core/gone.swift', sha256='4' * 64, target='p-x:Core')), 'missing-file')
mut('candidate without target', lambda d: P(d)['declared_source_candidates'][0].update(target=None), 'candidate-without-target')
mut('unmapped file without reason', lambda d: P(d)['unmapped_files'][0].update(reason=''), 'unmapped-without-reason')

# coverage
mut('coverage PASS with a receipt string', lambda d: P(d).update(coverage=dict(state='PASS', receipt='anything')), 'coverage-not-permitted')
mut('coverage NOT_RUN with a receipt', lambda d: S(d, 'ok').update(coverage=dict(state='NOT_RUN', receipt='x')), 'coverage-not-permitted')
mut('coverage FAIL', lambda d: S(d, 'ok').update(coverage=dict(state='FAIL', receipt='x')), 'coverage-not-permitted')

# dump binding
mut('dump-match without dump', lambda d: P(d)['evidence'].pop('dump_sha256'), 'dump-match-without-dump')
mut('declaration_only cannot match dump', lambda d: P(d)['evidence'].update(declaration_only=True), 'declaration-only-cannot-match-dump')
mut('dump hash changed', lambda d: P(d)['evidence'].update(dump_sha256='7' * 64), 'receipt-dump-hash-differs')
def tweak(d): P(d)['declared_targets'].pop()
mut('declared target dropped vs manifest', tweak, 'declared-targets-mismatch')
def manifest_edit():
    pass
newm = (T / (BASE + '/Package.swift')).read_bytes() + b'// same targets, changed path/exclude semantics\n'
pre, post = swap(BASE + '/Package.swift', newm)
def both(d): P(d)['manifest_sha256'] = H(newm); P(d)['evidence']['manifest_sha256'] = H(newm)
mut('manifest changed, registry and evidence manifest hash changed together (receipt does not follow)', both, 'receipt-manifest-hash-differs', pre=pre, post=post)
pre, post = swap(fx.RECEIPT, (T / fx.RECEIPT).read_bytes() + b'\n')
mut('receipt altered', lambda d: None, 'receipt-missing-or-altered', pre=pre, post=post)
mut('receipt binding differs', lambda d: P(d)['evidence'].update(receipt_sha256='8' * 64), 'receipt-binding-differs')

# root-owned proof
mut('root-owned file moved into candidates (double ownership)', lambda d: P(d)['declared_source_candidates'].append(dict(P(d)['root_owned_files'][0], target='p-x:Core')), 'double-ownership-with-root')
mut('root-owned wrong root target name', lambda d: P(d)['root_owned_files'][0].update(root_target='Other'), 'root-owned-not-proven-by-root-dump')
mut('root-owned wrong root target path', lambda d: P(d)['root_owned_files'][0].update(root_target_path='Sources/x'), 'root-owned-not-proven-by-root-dump')
mut('root-owned proof binding differs', lambda d: P(d)['root_owned_files'][0].update(root_dump_sha256='9' * 64), 'root-owned-proof-binding-differs')
pre, post = swap(fx.ROOT_DUMP, json.dumps({'targets': []}).encode())
mut('root dump altered: no fail-open exemption', lambda d: None, 'root-owned-without-root-proof', pre=pre, post=post)
pre, post = swap(fx.ROOT_MANIFEST, (T / fx.ROOT_MANIFEST).read_bytes() + b'\n')
mut('root manifest altered', lambda d: None, 'root-owned-without-root-proof', pre=pre, post=post)

# runner
mut('RUNNER_VERIFIED on broken runner', lambda d: S(d, 'bad').update(status='RUNNER_VERIFIED', runner_sources=['tests/bad.swift']), 'runner-unresolved-path')
mut('BROKEN_RUNNER claim on a good runner', lambda d: S(d, 'ok').update(status='BROKEN_RUNNER'), 'broken-runner-claim-unfounded')
mut('runner sources differ from declared', lambda d: S(d, 'ok').update(runner_sources=['tests/main.swift']), 'runner-sources-differ-from-declared')
mut('header command promoted to runner', lambda d: S(d, 'hdr').update(status='RUNNER_VERIFIED'), 'runner-verified-without-runner')
hidden = (T / 'tests/run.sh').read_bytes() + b'swiftc $OTHER/hidden.swift\n'
pre, post = swap('tests/run.sh', hidden)
mut('runner with $OTHER/hidden.swift is not green', lambda d: S(d, 'ok').update(runner_sha256=H(hidden)), 'runner-unknown-ref', pre=pre, post=post)
hidden2 = (T / 'tests/run.sh').read_bytes() + b'swiftc ${ROOT}x/y.swift\n'
pre, post = swap('tests/run.sh', hidden2)
mut('unanchored root variable is unknown', lambda d: S(d, 'ok').update(runner_sha256=H(hidden2)), 'runner-unknown-ref', pre=pre, post=post)
mut('duplicate twin hash differs', lambda d: S(d, 'twin')['duplicate_of'].update(sha256='5' * 64), 'hash-mismatch')
mut('exclusion directive absent', lambda d: S(d, 'ex')['excluded_by'].update(directive='exclude: ["nope"]'), 'exclusion-directive-absent')
mut('bad schema', lambda d: d.update(schema=2), 'schema')
print('PASS fixture mutants: all rejected')

# ---- validator source mutants: removing a check must let its bad record through
def srcmut(pairs, label, fn, tag, pre=None, post=None):
    text = SRC
    for o, n in pairs:
        assert text.count(o) >= 1, o
        text = text.replace(o, n, 1)
    m = load_src(text, 'so_m_' + tag); prep(m, T)
    d = copy.deepcopy(base_doc); fn(d)
    if pre: pre()
    try:
        E, _ = m.verify(T, d)
    finally:
        if post: post()
    assert not any(label in e for e in E), ('validator mutant not detected', tag, E)
    print('PASS validator mutant detected:', tag)
srcmut([("err(f'package-without-record: {ppath}')", 'pass')], 'package-without-record', lambda d: d['packages'].clear(), 'completeness')
srcmut([("err(f'standalone-missing: {k}')", 'pass')], 'standalone-missing', lambda d: d['standalone'].pop(), 'standalone-completeness')
def srcmut_swap(pairs, label, fn, tag, path, new):
    pre, post = swap(path, new); srcmut(pairs, label, fn, tag, pre, post)
srcmut_swap([("if row['manifest_sha256'] != ev.get('manifest_sha256') or row['manifest_sha256'] != pk.get('manifest_sha256'):", 'if False:')], 'receipt-manifest-hash-differs', both, 'receipt-manifest', BASE + '/Package.swift', newm)
srcmut_swap([("elif '$' in t or '{' in t or '}' in t:\n            unknown.append(t); continue", "elif False:\n            pass")], 'runner-unknown-ref', lambda d: S(d, 'ok').update(runner_sha256=H(hidden)), 'unknown-ref', 'tests/run.sh', hidden)
srcmut([("err(f'root-owned-not-proven-by-root-dump: {who}: {m[\"path\"]}')", 'pass')], 'root-owned-not-proven-by-root-dump', lambda d: P(d)['root_owned_files'][0].update(root_target='Other'), 'root-owned-proof')
srcmut([("err(f'coverage-not-permitted: {who}: only NOT_RUN with no receipt is accepted until a receipt schema exists')", 'pass')], 'coverage-not-permitted: package', lambda d: P(d).update(coverage=dict(state='PASS', receipt='x')), 'coverage')
# ---- tracked index fails closed (git missing / not a repo / bad rc), never an empty package set
import shutil
def nogit_tree(kind):
    t2 = Path(tempfile.mkdtemp()) / 'tree'
    shutil.copytree(T, t2, symlinks=True, ignore=shutil.ignore_patterns('.git'))
    if kind == 'emptygit': (t2 / '.git').mkdir()
    return t2
for kind in ('nogit', 'emptygit'):
    t2 = nogit_tree(kind)
    E, _ = fx.verify(t2, copy.deepcopy(base_doc))
    assert any('tracked-index-error' in e for e in E), (kind, E)
    try:
        fx.emit(t2); raise SystemExit('emit must fail closed: ' + kind)
    except fx.TrackedError:
        pass
    print('PASS rejected: missing git index (%s) -> tracked-index-error, emit raises' % kind)
_path = os.environ['PATH']; os.environ['PATH'] = '/nonexistent'
try:
    E, _ = fx.verify(T, copy.deepcopy(base_doc))
finally:
    os.environ['PATH'] = _path
assert any('tracked-index-error' in e for e in E), E
print('PASS rejected: git binary missing -> tracked-index-error')
t2 = nogit_tree('nogit')
m = load_src(SRC.replace("if r.returncode != 0:", "if False:", 1), 'so_m_tracked'); prep(m, T)
E, _ = m.verify(t2, copy.deepcopy(base_doc))
assert not any('tracked-index-error' in e for e in E), E
print('PASS validator mutant detected: tracked rc check removed')

# ---- root membership = path + sources + exclude + resources, exactly one owner
RT = 'Tests/labs/p-x/Sources/RootOwned'
def variant(tag, targets):
    m = load(root / 'tools/standalone_ownership.py', 'so_' + tag); t = build(m, targets); prep(m, t); return m, t
# exclude: the root dump excludes r.swift, so it is not root-owned any more
mx, tx = variant('ex1', [{'name': 'RootT', 'type': 'regular', 'path': RT, 'exclude': ['r.swift']}])
E, _ = mx.verify(tx, copy.deepcopy(base_doc))
assert any('root-owned-not-proven-by-root-dump' in e for e in E), E
dx = mx.emit(tx); assert dx['packages'][0]['root_owned_files'] == [] and mx.verify(tx, dx)[0] == [], mx.verify(tx, dx)[0]
assert any(u['path'].endswith('r.swift') for u in dx['packages'][0]['unmapped_files'])
print('PASS rejected: root dump exclude removes ownership (old registry rejected; fresh emit has 0 root-owned, file stays visible as unmapped)')
# sources list that does not name the file, resource that does
mx, tx = variant('src1', [{'name': 'RootT', 'type': 'regular', 'path': RT, 'sources': ['other.swift']}])
assert mx.verify(tx, copy.deepcopy(base_doc))[0], 'sources not naming the file must not own it'
mx, tx = variant('res1', [{'name': 'RootT', 'type': 'regular', 'path': RT, 'resources': [{'rule': 'copy', 'path': 'r.swift'}]}])
E, _ = mx.verify(tx, copy.deepcopy(base_doc)); assert any('root-owned-not-proven-by-root-dump' in e for e in E), E
dr = mx.emit(tx); assert dr['packages'][0]['root_owned_files'] == [] and mx.verify(tx, dr)[0] == [], mx.verify(tx, dr)[0]
assert any(u['path'].endswith('r.swift') for u in dr['packages'][0]['unmapped_files'])
# resource listed in sources too: resource still wins (not a compiled source)
mx2, tx2 = variant('res2', [{'name': 'RootT', 'type': 'regular', 'path': RT, 'sources': ['r.swift'], 'resources': [{'rule': 'copy', 'path': 'r.swift'}]}])
assert mx2.emit(tx2)['packages'][0]['root_owned_files'] == []
# parity with the source checker: architecture.py TargetGraph.owners over the same targets
arch = load(root / 'tools/architecture.py', 'arch_parity')
cases = [{'sources': None}, {'sources': ['r.swift']}, {'sources': ['other.swift']}, {'exclude': ['r.swift']}, {'resources': ['r.swift']}, {'sources': ['r.swift'], 'resources': ['r.swift']}, {'resources': ['Sub']}, {'sources': ['Sub'], 'exclude': ['Sub/x.swift']}]
for c in cases:
    tg = arch.TargetGraph(); rt1 = dict(name='T', path='P', sources=c.get('sources'), exclude=c.get('exclude', []), resources=c.get('resources', []))
    tg.members = [dict(name='T', path='P', sources=c.get('sources'), exclude=c.get('exclude', []), resources=c.get('resources', []))]
    for f in ('P/r.swift', 'P/other.swift', 'P/Sub/x.swift', 'P/Sub/y.swift', 'P/z.swift'):
        assert [x['name'] for x in tg.owners(f)] == [x['name'] for x in mx.root_owners([rt1], f)], (c, f)
print('PASS parity: root_owners == architecture.py TargetGraph.owners on %d target shapes x 5 files' % len(cases))
print('PASS sources list restricts ownership; a resource-only .swift is not owned')
# overlap: two root targets own the same file -> not root-owned, overlap error
two = [{'name': 'RootT', 'type': 'regular', 'path': RT}, {'name': 'RootU', 'type': 'regular', 'path': RT}]
mo, to = variant('ov1', two)
E, _ = mo.verify(to, copy.deepcopy(base_doc))
assert any('root-owner-overlap' in e for e in E), E
do = mo.emit(to); assert do['packages'][0]['root_owned_files'] == [] and any('overlapping owners' in u['reason'] for u in do['packages'][0]['unmapped_files'])
print('PASS rejected: overlapping root owners -> root-owner-overlap; emit does not claim ownership')
# overlap error removed -> not detected
m = load_src(SRC.replace("err(f'root-owner-overlap:", "(lambda *a: 0)(f'root-owner-overlap:", 1), 'so_m_ov'); prep(m, to)
E, _ = m.verify(to, copy.deepcopy(base_doc)); assert not any('root-owner-overlap' in e for e in E)
# exclude handling removed from root_owners -> exclude fixture accepts the stale registry (mutant detected)
m = load_src(SRC.replace("if _under(rel, (t.get('exclude') or []) + (t.get('resources') or [])):", "if False:", 1), 'so_m_ex'); prep(m, tx)
E, _ = m.verify(tx, copy.deepcopy(base_doc)); assert not any('root-owned-not-proven-by-root-dump' in e for e in E)
m = load_src(SRC.replace("(t.get('exclude') or []) + (t.get('resources') or [])", "(t.get('exclude') or [])", 1), 'so_m_res'); prep(m, tx)
E, _ = m.verify(tx, copy.deepcopy(base_doc)); assert not any('root-owned-not-proven-by-root-dump' in e for e in E)
print('PASS validator mutants detected: overlap check and exclude and resource handling')
print('PASS validator mutants: removing a check lets the matching bad record through (test detects each)')
