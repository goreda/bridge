#!/usr/bin/env python3
"""Standalone ownership inventory: evidence-bound record of files that are in no root
graph target (separate SwiftPM packages and standalone runners).

This inventory does not change policy.tsv, does not silence any gate finding and does
not add anything to root graph membership. A record here is a tooling/ownership record,
not compiler coverage evidence: coverage stays NOT_RUN until a receipt schema exists.
Completeness is measured from the tree (package discovery) and from the exact expected
standalone inventory below, never from the registry itself.
Usage (cwd or --root = archive/gor): standalone_ownership.py --emit | --verify
"""
import hashlib, json, os, re, subprocess, sys
from pathlib import Path

REGISTRY = 'architecture/standalone-ownership.json'
SOURCES_SH = 'architecture/standalone-sources.sh'
SCHEMA = 1
PKG_STATUS = {'DECLARED_NOT_RUN', 'DUMP_TARGET_LIST_MATCH'}
SA_STATUS = {'RUNNER_VERIFIED', 'EXCLUDED_SOURCE', 'DUPLICATE_NONMEMBER',
             'UNPACKAGED_TEST_SOURCE', 'MISSING_RUNNER', 'BROKEN_RUNNER'}
PKG_CONFIG = {'swiftpm:unverified', 'swiftpm:path-dependency'}
SA_PLATFORM = {'portable', 'linux', 'macos', 'unknown'}
SRC_EXT = ('.swift', '.c', '.h', '.m', '.mm', '.cpp', '.metal')
H64 = re.compile(r'^[0-9a-f]{64}$')

DUMP_DIR = 'architecture/standalone-dumps'
RECEIPT = DUMP_DIR + '/RECEIPT-8975a00c.tsv'
RECEIPT_SHA256 = 'fe9d7d8e34ad7dba0e05f5a979e83c58bb21c34b37a083d2293391f90cfeedb3'
ROOT_DUMP = DUMP_DIR + '/root-gorav-71d62ae0.json'
ROOT_DUMP_SHA256 = '88fd5896f460f97ca86a9208bd33a96cbf949867ec880284983bd6536c1dc3cf'
ROOT_MANIFEST = 'Packages/gorav/Package.swift'
ROOT_MANIFEST_SHA256 = 'f7bd2a08a4c0c137e3517abc52c400359d4d625b40b2b03e1ae1fd98ad31cad6'
ROOT_PREFIX = 'Packages/gorav/'
DUMP_KIND = {'regular': 'target', 'executable': 'executableTarget', 'test': 'testTarget'}
# provenance of the recorded dumps (relay: produced on ENCODE by the owner side, bound to carrier bytes)
DUMP_META = dict(swift_version='5.10.1', platform='x86_64-unknown-linux-gnu', carrier_commit='8975a00c332a538ede028f76d49dff30e349c8bd',
                 carrier_tar_sha256='f599ba960b548a883f2796338846fe352104cadbffd05ca8600961bef5f7974d', extract_path='/tmp/cr', dump_path_bound=True)
PKG_ROOTS = ['Packages/gorav/Tests/labs', 'Packages/gorav/Tests/facade']

STANDALONE_SPEC = [
 dict(id='dovi-selftest-swift', source_files=['Packages/gorav/Sources/dovi-selftest/swift/main.swift'],
      status='EXCLUDED_SOURCE', platform='linux',
      excluded_by=dict(manifest='Packages/gorav/Package.swift', directive='exclude: ["swift"]'),
      command_evidence_path='Packages/gorav/Sources/dovi-selftest/swift/main.swift',
      reason='root gorav target dovi-selftest (C executable) excludes the swift dir; header describes a Linux Swift 6.0.3 live run against GorAVDVRPU, no runner or build command in tree; not added to the C target'),
 dict(id='l3-convert-matrix-tests', source_files=['Packages/gorav/Sources/l3-convert-matrix-tests/main.swift',
      'Packages/gorav/Sources/l3-convert-matrix-tests/ProviderRunner.swift',
      'Packages/gorav/Sources/l3-convert-matrix-tests/ReferenceConverter.swift'],
      status='RUNNER_VERIFIED', platform='unknown',
      runner_path='Packages/gorav/Sources/l3-convert-matrix-tests/run-standalone.sh', runner_root='Packages/gorav',
      reason='golden checker, one program of 3 files; standalone runner (not a SwiftPM target); reference lane is a MODEL of the pinned converter, not the product; provider lane NOT_RUN without L3_PROVIDER and pinned adapter/CFFmpeg flags; golden matrix kits/l3-matrix/matrix.json is not in this tree so the runner exits NOT_RUN (2); COMMAND UNVERIFIED (never compiled); compile and run NOT_RUN'),
 dict(id='renderer-target-size', source_files=['Packages/gorav/Tests/RendererTargetSize/main.swift'],
      compiled_with=['Packages/gorav/Sources/GorAVMetalPresenter/core/RendererTargetSize.swift'],
      status='RUNNER_VERIFIED', platform='portable',
      runner_path='Packages/gorav/Tests/RendererTargetSize/run-portable.sh', runner_root='Packages/gorav',
      reason='runner source list matches the declared sources and every path resolves; compile and run NOT_RUN'),
 dict(id='clock-parity', source_files=['Packages/gorav/Tests/parity/ClockParity.swift'],
      compiled_with=['Packages/gorav/Sources/GorAVPlaybackCore/PlaybackCore.swift'],
      status='RUNNER_VERIFIED', platform='portable',
      runner_path='Packages/gorav/Tests/parity/run-portable.sh', runner_root='Packages/gorav',
      reason='runner builds the existing GorAVPlaybackCore library target (which contains the clock source PlaybackCore.swift) and links a staged copy of the test with one added import line; every path resolves; COMMAND UNVERIFIED (never compiled); the 24 decision + 5 anchor schema-1 corpus fixture is NOT in this tree, so the runner exits NOT_RUN (2) without it; compile and run NOT_RUN'),
 dict(id='embedding-geometry', source_files=['Packages/gorav/Tests/presenter/EmbeddingGeometryTests.swift'],
      status='RUNNER_VERIFIED', platform='macos',
      runner_path='Packages/gorav/Tests/presenter/run-macos.sh', runner_root='Packages/gorav',
      reason='macOS-only runner builds the existing GorAVMetalPresenter library target and links a staged copy of the test with one added import line against the real public MetalPresenterView (no mock NSView); COMMAND UNVERIFIED (never compiled or run); off macOS it exits SKIP/NOT_RUN (2); compile and run NOT_RUN, never run on a Mac here'),
 dict(id='host-window-checks', source_files=['devtools/host-window-checks/main.swift'],
      compiled_with=['Sources/gor/Playback/Gorav.swift'],
      status='RUNNER_VERIFIED', platform='unknown',
      runner_path='devtools/host-window-checks/run.sh', runner_root='.',
      reason='run.sh reads its source list from the emitted standalone-sources.sh, so a station move updates this record once; GorAVHostMotion and GorAVHostWindow moved from Engine/ into Playback/Gorav.swift in d1a4345f4b and this record follows; compile and run NOT_RUN'),
 dict(id='g4-observation-tests', source_files=['g4-observation-tests/main.swift'],
      compiled_with=['Sources/gor/Playback/Engine.swift'],
      status='RUNNER_VERIFIED', platform='linux',
      runner_path='g4-observation-tests/run-standalone.sh', runner_root='.',
      reason='run.sh reads its source list from the emitted standalone-sources.sh; EngineObservation.swift moved into Playback/Engine.swift in d1a4345f4b and this record follows; Foundation only, no cross-file types, statically checked; COMMAND UNVERIFIED (never compiled or run, swiftc absent); compile and run NOT_RUN'),
]

def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()

def safe(root, rel):
    """Resolve rel under root: no absolute, no '..', no symlink component. Returns Path or None."""
    if not isinstance(rel, str) or not rel or rel.startswith('/') or '\\' in rel:
        return None
    parts = Path(rel).parts
    if '..' in parts or '.' in parts:
        return None
    cur = Path(root)
    for p in parts:
        cur = cur / p
        if cur.is_symlink():
            return None
    rp = os.path.realpath(cur)
    if not (rp == os.path.realpath(root) or rp.startswith(os.path.realpath(root) + os.sep)):
        return None
    return cur

def targets_of(manifest_text):
    out = []
    for kind, name, body in re.findall(r'\.(executableTarget|target|testTarget)\(\s*name:\s*"([^"]+)"([^)]*(?:\([^)]*\)[^)]*)*)\)', manifest_text, re.S):
        m = re.search(r'path:\s*"([^"]+)"', body)
        out.append((kind, name, m.group(1) if m else ('Tests/' if kind == 'testTarget' else 'Sources/') + name))
    return out

class TrackedError(Exception):
    pass

def tracked(root, sub):
    """git ls-files under sub. Fail closed: no git, not a repo, non-zero rc, or undecodable output is an error, never an empty list."""
    try:
        r = subprocess.run(['git', 'ls-files', '-z', '--', sub], cwd=root, capture_output=True)
    except OSError as e:
        raise TrackedError(f'git unavailable: {e}')
    if r.returncode != 0:
        raise TrackedError(f'git ls-files rc={r.returncode} for {sub}')
    try:
        return sorted(x for x in r.stdout.decode().split('\0') if x)
    except UnicodeDecodeError as e:
        raise TrackedError(f'git ls-files output not utf-8 for {sub}: {e}')

def discover_packages(root):
    """Every Package.swift under the package roots (nested ones included), from the tree."""
    out = set()
    for pr in PKG_ROOTS:
        for f in tracked(root, pr):
            if f.endswith('/Package.swift'):
                out.add(f[:-len('/Package.swift')])
    return sorted(out)

def dump_file(ppath):
    return DUMP_DIR + '/' + ppath.replace('Packages/gorav/Tests/', '').replace('/', '__') + '.json'

def read_receipt(root):
    p = safe(root, RECEIPT)
    if p is None or not p.is_file() or sha(p) != RECEIPT_SHA256:
        return None
    rows = {}
    lines = p.read_text().splitlines()
    for l in lines[1:]:
        c = l.split('\t')
        if len(c) >= 6:
            rows[c[0]] = dict(manifest_sha256=c[1], dump_sha256=c[2], rc=c[3], stderr_bytes=c[4])
    return rows

def root_targets(root):
    """Root gorav dump targets with repo-relative path and optional sources, from the pinned dump only."""
    p = safe(root, ROOT_DUMP)
    if p is None or not p.is_file() or sha(p) != ROOT_DUMP_SHA256:
        return None
    mp = safe(root, ROOT_MANIFEST)
    if mp is None or not mp.is_file() or sha(mp) != ROOT_MANIFEST_SHA256:
        return None
    out = []
    for t in json.loads(p.read_text())['targets']:
        if 'path' in t:
            res = [(r.get('path') if isinstance(r, dict) else r) for r in (t.get('resources') or [])]
            out.append(dict(name=t['name'], path=ROOT_PREFIX + t['path'], sources=t.get('sources'),
                            exclude=list(t.get('exclude') or []), resources=[r for r in res if isinstance(r, str)]))
    return out

def _under(rel, entries):
    return any(rel == e.rstrip('/') or rel.startswith(e.rstrip('/') + '/') for e in entries)

def root_owners(rt, f):
    """All root dump targets that own repo file f. Membership (same rule as architecture.py TargetGraph.owners): under the target path, not excluded and not a declared
    resource, and (sources list absent or the file is in it). A .swift under a resource is not a compiled source. Callers need exactly one."""
    out = []
    for t in rt or []:
        if not f.startswith(t['path'] + '/'):
            continue
        rel = f[len(t['path']) + 1:]
        if _under(rel, (t.get('exclude') or []) + (t.get('resources') or [])):
            continue
        if t['sources'] is None or _under(rel, t['sources']):
            out.append(t)
    return out

def root_owner(rt, f):
    """The sole owner of f in the root dump, else None (none or overlapping owners)."""
    o = root_owners(rt, f)
    return o[0] if len(o) == 1 else None

def build_record(root, pid, ppath, rt, config):
    mt = (Path(root) / ppath / 'Package.swift').read_text()
    tg = targets_of(mt)
    files = [f for f in tracked(root, ppath) if f.endswith(SRC_EXT) and not f.endswith('/Package.swift')]
    nested = sorted({f.rsplit('/Package.swift', 1)[0] for f in tracked(root, ppath) if f.endswith('/Package.swift') and f != ppath + '/Package.swift'})
    cand, root_owned, unmapped = [], [], []
    for f in files:
        if any(f.startswith(n + '/') for n in nested):
            continue
        h = sha(Path(root) / f)
        ow = root_owners(rt, f)
        if len(ow) > 1:
            unmapped.append(dict(path=f, sha256=h, reason='root dump: overlapping owners ' + ','.join(sorted(x['name'] for x in ow))))
            continue
        t = ow[0] if ow else None
        if t is not None:
            root_owned.append(dict(path=f, sha256=h, root_target=t['name'], root_target_path=t['path'],
                                   root_dump_sha256=ROOT_DUMP_SHA256, root_manifest_sha256=ROOT_MANIFEST_SHA256))
            continue
        rel = f[len(ppath) + 1:]
        tname = next((n for k, n, d in tg if rel.startswith(d + '/')), None)
        if tname is None:
            unmapped.append(dict(path=f, sha256=h, reason='not under any declared target directory of this package manifest'))
        else:
            cand.append(dict(path=f, sha256=h, target=f'{pid}:{tname}'))
    rec = dict(id=pid, package_path=ppath, manifest_sha256=sha(Path(root) / ppath / 'Package.swift'),
               configuration=config, declared_targets=[f'{pid}:{n}' for k, n, d in tg],
               declared_source_candidates=cand, unmapped_files=unmapped, root_owned_files=root_owned,
               nested_packages=[nid(pid, n) for n in nested],
               evidence=dict(declaration_only=True), status='DECLARED_NOT_RUN',
               coverage=dict(state='NOT_RUN', receipt=None))
    return rec, nested

def nid(pid, n):
    return pid + '--vendor-' + n.rsplit('/', 1)[1]

def bind_dump(root, rec, receipt):
    p = Path(root) / dump_file(rec['package_path'])
    row = (receipt or {}).get(rec['package_path'])
    if row is None or not p.is_file():
        return
    mt = (Path(root) / rec['package_path'] / 'Package.swift').read_text()
    dt = sorted((DUMP_KIND.get(t['type'], t['type']), t['name']) for t in json.loads(p.read_text())['targets'])
    if (sha(p) == row['dump_sha256'] and row['manifest_sha256'] == rec['manifest_sha256'] and row['rc'] == '0' and row['stderr_bytes'] == '0'
            and dt == sorted((k, n) for k, n, d in targets_of(mt))):
        rec['status'] = 'DUMP_TARGET_LIST_MATCH'
        rec['evidence'] = dict(dump_sha256=row['dump_sha256'], dump_path=dump_file(rec['package_path']), manifest_sha256=row['manifest_sha256'],
                               receipt_path=RECEIPT, receipt_sha256=RECEIPT_SHA256,
                               scope='declared target kind/name list equals the dump target list; path, sources, exclude, resources and dependency semantics are NOT verified; members are declared candidates only', **DUMP_META)

def emit(root):
    rt = root_targets(root)
    receipt = read_receipt(root)
    pk = []
    for ppath in discover_packages(root):
        if '/Vendor/' in ppath:
            continue
        pid = ppath.rsplit('/', 1)[1]
        cfg = 'swiftpm:path-dependency' if '.package(path:' in (Path(root) / ppath / 'Package.swift').read_text() else 'swiftpm:unverified'
        rec, nested = build_record(root, pid, ppath, rt, cfg)
        bind_dump(root, rec, receipt)
        pk.append(rec)
        for n in nested:
            r2, _ = build_record(root, nid(pid, n), n, rt, 'swiftpm:unverified')
            r2['nested_in'] = pid
            bind_dump(root, r2, receipt)
            pk.append(r2)
    sa = []
    for s in STANDALONE_SPEC:
        e = dict(id=s['id'], source_files=[dict(path=p, sha256=sha(Path(root) / p)) for p in s['source_files']],
                 platform=s['platform'], status=s['status'], reason=s['reason'],
                 coverage=dict(state='NOT_RUN', receipt=None))
        if s.get('compiled_with'):
            e['compiled_with'] = [dict(path=p, sha256=sha(Path(root) / p)) for p in s['compiled_with']]
        if s.get('runner_path'):
            e['runner_path'] = s['runner_path']; e['runner_sha256'] = sha(Path(root) / s['runner_path']); e['runner_root'] = s['runner_root']
            e['runner_sources'] = sorted([f['path'] for f in e['source_files']] + [f['path'] for f in e.get('compiled_with', [])])
        if s.get('command_evidence_path'):
            e['command_evidence_path'] = s['command_evidence_path']
        if s.get('duplicate_of'):
            e['duplicate_of'] = dict(path=s['duplicate_of'], sha256=sha(Path(root) / s['duplicate_of']))
        if s.get('excluded_by'):
            m = s['excluded_by']['manifest']
            e['excluded_by'] = dict(manifest=m, manifest_sha256=sha(Path(root) / m), directive=s['excluded_by']['directive'])
        sa.append(e)
    return dict(schema=1, note='tooling/ownership inventory; not compiler coverage evidence; does not alter policy.tsv or root membership',
                packages=pk, standalone=sa)

def runner_refs(root, rec):
    """Every .swift token in the runner. Returns (resolved set, unresolved list, unknown-ref list).
    Only a plain relative path or an anchored $root/ (or ${root}/) prefix is understood; any other
    variable-bearing token is an unknown ref (never skipped)."""
    rp = safe(root, rec.get('runner_path'))
    txt = rp.read_text()
    ok, bad, unknown = set(), [], []
    for t in sorted(set(re.findall(r'[A-Za-z0-9_$\{\}"./-]*\.swift', txt))):
        t = t.strip('"')
        m = re.match(r'^\$\{?root\}?/([A-Za-z0-9_./-]+\.swift)$', t)
        if m:
            t = m.group(1)
        elif '$' in t or '{' in t or '}' in t:
            unknown.append(t); continue
        rel = os.path.normpath(os.path.join(rec['runner_root'], t))
        p = safe(root, rel)
        if p is not None and p.is_file():
            ok.add(rel)
        else:
            bad.append(rel)
    return ok, sorted(bad), unknown

def registry_sources(root, rec):
    """The paths a runner takes from the emitted standalone-sources.sh, or None when that file or
    the record's variable is absent. A runner that sources this file carries no path of its own, so
    a station move updates one record instead of two scripts and a record."""
    p = Path(root) / SOURCES_SH
    if not p.is_file():
        return None
    var = 'STANDALONE_' + re.sub(r'[^A-Za-z0-9]', '_', rec['id']) + '_SOURCES'
    for line in p.read_text().splitlines():
        if line.startswith(var + '='):
            val = line.split('=', 1)[1].strip().strip('"')
            return val.split() if val else []
    return None

def verify(root, doc):
    try:
        return _verify(root, doc)
    except TrackedError as e:
        return [f'tracked-index-error: {e}'], 0

def _verify(root, doc):
    """Returns (errors, root_closure_member_count). root_closure_member_count is always 0:
    nothing in this inventory is a root graph member."""
    E = []
    def err(m): E.append(m)
    if not isinstance(doc, dict) or doc.get('schema') != SCHEMA:
        return ['schema: must be 1'], 0
    ids, paths = set(), {}
    def claim(path, who):
        if path in paths:
            err(f'duplicate-path: {path} claimed by {paths[path]} and {who}')
        paths[path] = who
    def chk_file(path, h, who):
        p = safe(root, path)
        if p is None:
            err(f'path-containment: {who}: {path!r}'); return False
        if not p.is_file():
            err(f'missing-file: {who}: {path}'); return False
        if not isinstance(h, str) or not H64.match(h):
            err(f'bad-hash-format: {who}: {path}'); return False
        if sha(p) != h:
            err(f'hash-mismatch: {who}: {path}'); return False
        return True
    pkgs = doc.get('packages') if isinstance(doc.get('packages'), list) else []
    sas = doc.get('standalone') if isinstance(doc.get('standalone'), list) else []
    # completeness, measured from the tree and the exact expected inventory (not from the registry)
    recorded = {p.get('package_path') for p in pkgs}
    for ppath in discover_packages(root):
        if ppath not in recorded:
            err(f'package-without-record: {ppath}')
    discovered = set(discover_packages(root))
    for p in pkgs:
        if p.get('package_path') not in discovered:
            err(f'record-for-unknown-package: {p.get("package_path")}')
    exp = {s['id']: sorted(s['source_files']) for s in STANDALONE_SPEC}
    got = {s.get('id'): sorted(f.get('path') for f in s.get('source_files', [])) for s in sas}
    for k in exp:
        if k not in got: err(f'standalone-missing: {k}')
        elif got[k] != exp[k]: err(f'standalone-source-set-differs: {k}')
    for k in got:
        if k not in exp: err(f'standalone-unexpected: {k}')
    rt = root_targets(root)
    receipt = read_receipt(root)
    qual_targets = {}
    for pk in pkgs:
        pid = pk.get('id'); who = f'package {pid}'
        if pid in ids: err(f'duplicate-id: {pid}')
        ids.add(pid)
        if pk.get('status') not in PKG_STATUS: err(f'unknown-status: {who}: {pk.get("status")}')
        if pk.get('configuration') not in PKG_CONFIG: err(f'unknown-config: {who}: {pk.get("configuration")}')
        cov = pk.get('coverage') or {}
        if cov != {'state': 'NOT_RUN', 'receipt': None}: err(f'coverage-not-permitted: {who}: only NOT_RUN with no receipt is accepted until a receipt schema exists')
        ev = pk.get('evidence') or {}
        pp = pk.get('package_path')
        if pk.get('status') == 'DUMP_TARGET_LIST_MATCH':
            if ev.get('declaration_only'): err(f'declaration-only-cannot-match-dump: {who}')
            if not H64.match(str(ev.get('dump_sha256', ''))): err(f'dump-match-without-dump: {who}')
            elif not ev.get('swift_version') or not ev.get('platform'): err(f'dump-match-without-toolchain: {who}')
            else:
                dp = safe(root, ev.get('dump_path'))
                row = (receipt or {}).get(pp)
                if receipt is None: err(f'receipt-missing-or-altered: {who}')
                elif row is None: err(f'receipt-row-missing: {who}')
                else:
                    if ev.get('receipt_path') != RECEIPT or ev.get('receipt_sha256') != RECEIPT_SHA256: err(f'receipt-binding-differs: {who}')
                    if row['dump_sha256'] != ev['dump_sha256']: err(f'receipt-dump-hash-differs: {who}')
                    if row['manifest_sha256'] != ev.get('manifest_sha256') or row['manifest_sha256'] != pk.get('manifest_sha256'):
                        err(f'receipt-manifest-hash-differs: {who}')
                    if row['rc'] != '0' or row['stderr_bytes'] != '0': err(f'receipt-dump-not-clean: {who}')
                if dp is None or not dp.is_file(): err(f'missing-file: {who} dump')
                elif sha(dp) != ev['dump_sha256']: err(f'hash-mismatch: {who} dump')
                else:
                    mf = safe(root, f'{pp}/Package.swift')
                    try:
                        dt = sorted((DUMP_KIND.get(t['type'], t['type']), t['name']) for t in json.loads(dp.read_text())['targets'])
                    except Exception:
                        dt = None; err(f'dump-unreadable: {who}')
                    if dt is not None and mf is not None and mf.is_file() and dt != sorted((k, n) for k, n, d in targets_of(mf.read_text())):
                        err(f'dump-target-list-mismatch: {who}')
        elif not ev.get('declaration_only'): err(f'declared-without-declaration_only: {who}')
        mp = safe(root, f'{pp}/Package.swift') if isinstance(pp, str) else None
        if not chk_file(f'{pp}/Package.swift', pk.get('manifest_sha256'), who + ' manifest'):
            continue
        claim(f'{pp}/Package.swift', who)
        declared = {f'{pid}:{n}': d for k, n, d in targets_of(mp.read_text())}
        if set(pk.get('declared_targets', [])) != set(declared):
            err(f'declared-targets-mismatch: {who}')
        for t in pk.get('declared_targets', []):
            if not t.startswith(pid + ':'): err(f'target-not-package-qualified: {who}: {t}')
            if t in qual_targets: err(f'target-ownership-overlap: {t} in {qual_targets[t]} and {pid}')
            qual_targets[t] = pid
        listed = set()
        for m in pk.get('declared_source_candidates', []):
            if chk_file(m.get('path'), m.get('sha256'), who):
                claim(m['path'], who); listed.add(m['path'])
                rel = m['path'][len(pp) + 1:]
                if not m['path'].startswith(pp + '/'): err(f'member-outside-package: {who}: {m["path"]}')
                t = m.get('target')
                if t is None: err(f'candidate-without-target: {who}: {m["path"]}')
                elif t not in declared: err(f'unknown-target: {who}: {t}')
                elif not rel.startswith(declared[t] + '/'): err(f'target-dir-mismatch: {who}: {m["path"]}')
                if rt is not None and root_owners(rt, m['path']): err(f'double-ownership-with-root: {who}: {m["path"]}')
        for m in pk.get('unmapped_files', []):
            if chk_file(m.get('path'), m.get('sha256'), who + ' unmapped'):
                claim(m['path'], who + ' (unmapped)'); listed.add(m['path'])
                if not m.get('reason'): err(f'unmapped-without-reason: {who}: {m["path"]}')
        for m in pk.get('root_owned_files', []):
            if not chk_file(m.get('path'), m.get('sha256'), who + ' root-owned'):
                continue
            claim(m['path'], who + ' (root-owned)'); listed.add(m['path'])
            if rt is None:
                err(f'root-owned-without-root-proof: {who}: {m["path"]} (pinned root dump or root manifest missing or altered)')
            else:
                ow = root_owners(rt, m['path'])
                if len(ow) > 1: err(f'root-owner-overlap: {who}: {m["path"]}: ' + ','.join(sorted(x['name'] for x in ow)))
                t = ow[0] if len(ow) == 1 else None
                if t is None or t['name'] != m.get('root_target') or t['path'] != m.get('root_target_path'):
                    err(f'root-owned-not-proven-by-root-dump: {who}: {m["path"]}')
                if m.get('root_dump_sha256') != ROOT_DUMP_SHA256 or m.get('root_manifest_sha256') != ROOT_MANIFEST_SHA256:
                    err(f'root-owned-proof-binding-differs: {who}: {m["path"]}')
        base = safe(root, pp)
        sub_pkgs = []
        for dp, dn, fn in os.walk(base):
            dn[:] = [d for d in dn if d != '.build']
            if dp != str(base) and 'Package.swift' in fn:
                sub_pkgs.append(dp); dn[:] = []
                continue
            for f in fn:
                if f.endswith(SRC_EXT) and f != 'Package.swift':
                    rel = os.path.relpath(os.path.join(dp, f), root)
                    if rel not in listed:
                        err(f'undeclared-source: {who}: {rel}')
        for sp in sub_pkgs:
            rel = os.path.relpath(sp, root)
            if not any(x.get('package_path') == rel for x in pkgs):
                err(f'nested-package-without-record: {who}: {rel}')
    for pk in pkgs:
        for n in pk.get('nested_packages', []):
            if n not in ids: err(f'nested-ref-unknown: {pk.get("id")}: {n}')
    for sa in sas:
        sid = sa.get('id'); who = f'standalone {sid}'
        if sid in ids: err(f'duplicate-id: {sid}')
        ids.add(sid)
        st = sa.get('status')
        if st not in SA_STATUS: err(f'unknown-status: {who}: {st}')
        if sa.get('platform') not in SA_PLATFORM: err(f'unknown-config: {who}: platform {sa.get("platform")}')
        if sa.get('coverage') != {'state': 'NOT_RUN', 'receipt': None}: err(f'coverage-not-permitted: {who}')
        src = []
        for f in sa.get('source_files', []):
            if chk_file(f.get('path'), f.get('sha256'), who): claim(f['path'], who); src.append(f['path'])
        comp = []
        for f in sa.get('compiled_with', []):
            chk_file(f.get('path'), f.get('sha256'), who + ' compiled_with'); comp.append(f['path'])
        has_runner = bool(sa.get('runner_path'))
        if has_runner:
            if chk_file(sa['runner_path'], sa.get('runner_sha256'), who + ' runner'):
                ok, bad, unknown = runner_refs(root, sa)
                var = 'STANDALONE_' + re.sub(r'[^A-Za-z0-9]', '_', sa['id']) + '_SOURCES'
                if var in safe(root, sa['runner_path']).read_text():
                    fromreg = registry_sources(root, sa)
                    if fromreg is None:
                        err(f'runner-sources-file-missing: {who}')
                    else:
                        want = sorted(comp) if comp else sorted(src)
                        if sorted(fromreg) != want:
                            err(f'runner-sources-differ-from-declared: {who}')
                        ok = ok | set(fromreg)
                if unknown: err(f'runner-unknown-ref: {who}: {unknown}')
                if st == 'RUNNER_VERIFIED':
                    if bad: err(f'runner-unresolved-path: {who}: {bad}')
                    known = sorted(sa.get('runner_sources', []))
                    if known != sorted(set(src) | set(comp)): err(f'runner-sources-differ-from-declared: {who}')
                    if ok != set(known) or unknown: err(f'runner-source-list-mismatch: {who}')
                elif st == 'BROKEN_RUNNER' and not bad and not unknown:
                    err(f'broken-runner-claim-unfounded: {who}')
        else:
            if st in ('RUNNER_VERIFIED', 'BROKEN_RUNNER'): err(f'status-needs-runner: {who}')
        if st == 'RUNNER_VERIFIED' and not has_runner: err(f'runner-verified-without-runner: {who}')
        if st == 'MISSING_RUNNER' and (has_runner or sa.get('command_evidence_path')): err(f'missing-runner-has-runner: {who}')
        if sa.get('command_evidence_path'):
            ce = safe(root, sa['command_evidence_path'])
            if ce is None or not ce.is_file(): err(f'missing-file: {who} command evidence')
        if st == 'DUPLICATE_NONMEMBER':
            d = sa.get('duplicate_of') or {}
            if chk_file(d.get('path'), d.get('sha256'), who + ' owned twin'):
                if d['sha256'] not in [f.get('sha256') for f in sa.get('source_files', [])]:
                    err(f'duplicate-hash-differs: {who}')
        if st == 'EXCLUDED_SOURCE':
            x = sa.get('excluded_by') or {}
            if chk_file(x.get('manifest'), x.get('manifest_sha256'), who + ' excluding manifest'):
                if x.get('directive') not in safe(root, x['manifest']).read_text():
                    err(f'exclusion-directive-absent: {who}')
        if not sa.get('reason'): err(f'missing-reason: {who}')
    return E, 0

def main(argv):
    root = os.getcwd()
    if '--root' in argv: root = argv[argv.index('--root') + 1]
    if '--emit' in argv:
        try:
            d = emit(root)
        except TrackedError as e:
            print(f'FAIL tracked-index-error: {e}'); return 1
        except FileNotFoundError as e:
            print(f'FAIL missing-file: {e.filename}'); return 1
        path = Path(root) / REGISTRY
        text = json.dumps(d, indent=1, sort_keys=True) + '\n'
        # Refuse to reformat. If the recorded bytes do not round-trip through this writer, then
        # writing would reflow the whole file and bury the change it carries: a 1335-line diff
        # for a two-hash edit reads as work and hides what happened. Same rule as reach.py's
        # refusal on an unresolved ref: stop rather than print something that reads as fact.
        if path.exists():
            recorded = path.read_text()
            if json.dumps(json.loads(recorded), indent=1, sort_keys=True) + '\n' != recorded:
                print(f'FAIL registry-format-drift: {REGISTRY} does not round-trip through this '
                      'writer, so emit would reflow it and bury the actual change. Restore the '
                      'recorded formatting, or re-record it deliberately, then emit again.')
                return 1
        path.write_text(text)
        # The runners do not carry their own copy of the paths they compile: they source this
        # file and take the list from the record. d1a4345f4b moved the Engine station into
        # Playback and two scripts plus a registry entry kept the old paths, which is the whole
        # reason this file exists. Generated, never hand-edited, rewritten on every emit.
        sh = ['# generated by tools/standalone_ownership.py --emit; do not edit.',
              '# Per standalone record: the files that record compiles or owns, space separated.',
              '# A runner sources this file and fails if its variable is missing.']
        for rec in d['standalone']:
            files = [f['path'] for f in (rec.get('compiled_with') or rec.get('source_files') or [])]
            var = 'STANDALONE_' + re.sub(r'[^A-Za-z0-9]', '_', rec['id']) + '_SOURCES'
            sh.append('%s="%s"' % (var, ' '.join(files)))
        (Path(root) / SOURCES_SH).write_text('\n'.join(sh) + '\n')
        print(f'emit: {len(d["packages"])} packages, {len(d["standalone"])} standalone records -> {REGISTRY} (+ {SOURCES_SH})'); return 0
    doc = json.loads((Path(root) / REGISTRY).read_text())
    E, rc = verify(root, doc)
    for e in E: print('FAIL', e)
    print(f'standalone-ownership: errors={len(E)} root_closure_members_added={rc} (tooling record, not compiler coverage)')
    return 1 if E else 0

if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
