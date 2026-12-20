#!/usr/bin/python3
"""Candidate-vs-installed gate (199dn items 1+2). Deterministic, no network.

  baseline-sha PROJECT
  export-baseline REPO SHA DEST          git archive of the FULL archive/gor tree at SHA (bounded, 300 s)
  package-test SRC OUT [--timeout SEC]   swift build, then swift test, in SRC/Packages/gorav
  parse-package-log LOG RC OUT           parse a saved swift test log (used by package-test and tests)
  selftest-parse FILE OUT                parse a .gor-selftest-last.txt style result file
  clone-tree SRC DST [--allow-copy]     disposable clone of the COMPLETE source tree (APFS clone-only; --allow-copy is for tests)
  compare BASE CAND                      exit 0 only when no install-blocking finding
  p30-parse JSON OUT                     validate/normalize P30 metrics (missing = null + NOT_RUN)
  assemble EV POST_RESULTS SHA OUT       build the capture file from gate evidence dir + post-install selftest results + p30.json
  capture OUT SUMMARY_JSON               one capture file, one-line summary on top

Status values: PASS, FAIL, INCOMPLETE (ran 0, partial log, timeout), NOT_RUN.
Only PASS or FAIL with executed > 0 is a usable baseline. Anything else => UNKNOWN, no install.
"""
import hashlib, json, os, re, subprocess, sys, time
from pathlib import Path

UUID = re.compile(r'[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}')
TMP = re.compile(r'(/private)?/(var/folders/[^\s:\'"]+|tmp/[^\s:\'"]+)|/var/tmp/[^\s:\'"]+')
TIME = re.compile(r'\d{4}-\d\d-\d\d[T ]\d\d:\d\d:\d\d(\.\d+)?(Z|[+-]\d\d:?\d\d)?')
DUR = re.compile(r'\(?\b\d+(\.\d+)?\s?(seconds?|secs?|ms|s)\b\)?|after \d+(\.\d+)? seconds')

def norm(text):
    text = UUID.sub('<uuid>', text); text = TMP.sub('<tmp>', text); text = TIME.sub('<time>', text)
    return re.sub(r'\s+', ' ', DUR.sub('<dur>', text)).strip()

XC_CASE = re.compile(r"Test Case '-\[(\S+) (\S+)\]' (passed|failed)")
XC_ERR = re.compile(r"^(\S+?:\d+): error: -\[(\S+) (\S+)\] : (.*)$", re.M)
XC_SUM = re.compile(r"Executed (\d+) tests?, with (\d+) failures?")
XC_ALL = re.compile(r"Test Suite '(?:All tests|\S+\.xctest)' (passed|failed)")
ST_RES = re.compile(r"[✔✘􁁛􀢄] Test (?:\"?)(.+?)(?:\"?) (passed|failed)")
ST_ERR = re.compile(r"[✘􀢄] Test (?:\"?)(.+?)(?:\"?) recorded an issue.*?: (.*)$", re.M)
ST_SUM = re.compile(r"Test run with (\d+) tests?(?: in \d+ suites?)? (passed|failed)")

def parse_package_log(text, test_rc):
    """XCTest and Swift Testing counted separately; executed = sum. A framework that ran 0 never zeroes the other."""
    xc_total = None
    for m in XC_SUM.finditer(text):
        # XCTest prints nested summaries; the last one is the grand total
        xc_total = (int(m.group(1)), int(m.group(2)))
    st_total = None
    for m in ST_SUM.finditer(text):
        st_total = (int(m.group(1)), m.group(2))
    xc_ran = xc_total[0] if xc_total else 0
    st_ran = st_total[0] if st_total else 0
    names, failures = set(), {}
    for m in XC_CASE.finditer(text):
        n = m.group(1) + '.' + m.group(2); names.add(n)
        if m.group(3) == 'failed': failures.setdefault(n, [])
    for m in XC_ERR.finditer(text):
        failures.setdefault(m.group(2) + '.' + m.group(3), []).append(norm(m.group(4)))
    for m in ST_RES.finditer(text):
        if m.group(1).startswith('run with '): continue  # run summary, not a test
        names.add(m.group(1))
        if m.group(2) == 'failed': failures.setdefault(m.group(1), [])
    for m in ST_ERR.finditer(text):
        failures.setdefault(m.group(1), []).append(norm(m.group(2)))
    sigs = sorted(set(n + ' :: ' + (' | '.join(sorted(set(c))) if c else 'no-cause-recorded') for n, c in failures.items()))
    executed = len(names)  # parsed per-test events only; summary totals and synthetic rc failures never count
    out_totals = {'xctest_summary_total': xc_ran, 'swifttesting_summary_total': st_ran}
    declared_fail = (xc_total[1] if xc_total else 0) + (1 if st_total and st_total[1] == 'failed' and not failures else 0)
    out = {**out_totals, 'xctest_events': len([n for n in names if '.' in n and ' ' not in n]), 'executed': executed,
           'test_rc': test_rc, 'test_names': sorted(names), 'failures': sigs}
    if executed == 0:
        out['status'] = 'INCOMPLETE'; out['reason'] = 'parsed test events 0 (exit code %s is not a pass; unverified log format => UNKNOWN)' % test_rc
    elif executed != xc_ran + st_ran:
        out['status'] = 'INCOMPLETE'; out['reason'] = 'parsed events %d != summary total %d: log format unverified' % (executed, xc_ran + st_ran)
    elif (xc_total is None and st_total is None):
        out['status'] = 'INCOMPLETE'; out['reason'] = 'no summary line (partial log)'
    elif sigs or declared_fail or test_rc != 0:
        out['status'] = 'FAIL'
        if not sigs: out['failures'] = ['unattributed-failure rc=%s declared=%s :: no-cause-recorded' % (test_rc, declared_fail)]
    else:
        out['status'] = 'PASS'
    return out

def tree_hash(root):
    h = hashlib.sha256(); n = 0
    root = Path(root)
    for p in sorted(root.rglob('*')):
        if p.is_file() and '.build' not in p.parts:
            h.update(str(p.relative_to(root)).encode() + b'\0' + hashlib.sha256(p.read_bytes()).digest()); n += 1
    return {'sha256': h.hexdigest(), 'files': n}

def run(cmd, timeout):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout + p.stderr, False
    except subprocess.TimeoutExpired as e:
        txt = (e.stdout or b'') + (e.stderr or b'')
        return 124, txt.decode('utf-8', 'replace') if isinstance(txt, bytes) else txt, True

def package_test(src, out, timeout=1500):
    outp = Path(out)
    pkg = Path(src) / 'Packages' / 'gorav'
    res = {'kind': 'package', 'src': str(src), 'calls': [], 'status': 'INCOMPLETE', 'executed': 0, 'failures': [], 'test_names': []}
    if not pkg.is_dir():
        res['reason'] = 'no Packages/gorav at ' + str(pkg)
    else:
        res['input_hash'] = tree_hash(pkg)
        t0 = time.time()
        rc, log, to = run(['swift', 'build', '--package-path', str(pkg)], timeout)
        res['calls'].append({'cmd': 'swift build', 'rc': rc, 'timeout': to, 's': round(time.time() - t0, 1)})
        res['build_rc'] = rc
        Path(str(out) + '.build.log').write_text(log); res['build_log'] = str(out) + '.build.log'
        print(log[-1500:], flush=True)
        if to: res['reason'] = 'swift build timeout'
        elif rc != 0: res['status'] = 'FAIL'; res['failures'] = ['BUILD :: swift build rc=%d' % rc]; res['reason'] = 'build failed'
        else:
            t0 = time.time()
            rc, log, to = run(['swift', 'test', '--package-path', str(pkg)], timeout)
            res['calls'].append({'cmd': 'swift test', 'rc': rc, 'timeout': to, 's': round(time.time() - t0, 1)})
            Path(str(out) + '.test.log').write_text(log); res['test_log'] = str(out) + '.test.log'
            print(log[-3000:], flush=True)
            parsed = parse_package_log(log, rc)
            res.update(parsed)
            if to: res['status'] = 'INCOMPLETE'; res['reason'] = 'swift test timeout'
    Path(out).write_text(json.dumps(res, indent=1, sort_keys=True) + '\n')
    print('package-test status=%s executed=%s failures=%d -> %s' % (res['status'], res['executed'], len(res['failures']), out))
    return 0

SELF_LINE = re.compile(r'^(PASS|FAIL) (\S+)(?::| )?(.*)$')
def selftest_parse(path, out, rc=None):
    p = Path(path); res = {'kind': 'selftest', 'status': 'NOT_RUN', 'deferred': [], 'executed': 0, 'passed': [], 'failures': [], 'reason': ''}
    if not p.is_file():
        res['reason'] = 'result file missing'
    else:
        text = p.read_text(errors='replace'); fresh = []
        for ln in text.splitlines():
            if ln.startswith('HISTORICAL'): continue  # reused historical FAIL is not a rerun
            m = SELF_LINE.match(ln)
            if m: fresh.append((m.group(1), m.group(2), norm(m.group(3))))
        fin = [l for l in text.splitlines() if l.startswith('SELFTEST ')]
        res['passed'] = sorted(n for s, n, c in fresh if s == 'PASS')
        res['failures'] = sorted(n + ' :: ' + (c or 'no-cause-recorded') for s, n, c in fresh if s == 'FAIL')
        res['executed'] = len(fresh)
        guard = re.search(r'recursive invocation refused|not allowed inside the selftest|no fixtures', text)
        res['deferred'] = sorted({m.group(1) for m in re.finditer(r'^DEFERRED (\S+?):?\s', text, re.M)})
        if not fin: res['status'] = 'INCOMPLETE'; res['reason'] = 'no final SELFTEST line (partial)'
        elif fin[-1].startswith('SELFTEST PARTIAL') or guard: res['status'] = 'NOT_RUN'; res['reason'] = fin[-1]
        elif res['executed'] == 0: res['status'] = 'INCOMPLETE'; res['reason'] = 'ran 0'
        elif res['failures'] or fin[-1].startswith('SELFTEST FAIL'): res['status'] = 'FAIL'
        else: res['status'] = 'PASS'
        res['input_hash'] = {'sha256': hashlib.sha256(p.read_bytes()).hexdigest(), 'files': 1}
    if rc is not None:
        res['exit_code'] = rc
        known = {'PASS': 0, 'FAIL': 1}.get(res['status'])  # gor_selftest returns 0 on pass, 1 on known test failure
        if rc in (124, 137, 143): res['status'] = 'INCOMPLETE'; res['reason'] = 'timed out/killed (rc %d)' % rc
        elif res['status'] in ('PASS', 'FAIL') and rc != known:
            res['reason'] = 'unexpected exit code %d after %s verdict (crash or inconsistent run)' % (rc, res['status']); res['status'] = 'INCOMPLETE'
        elif res['status'] == 'NOT_RUN' and rc not in (0, 1): res['reason'] += ' rc=%d' % rc
    Path(out).write_text(json.dumps(res, indent=1, sort_keys=True) + '\n')
    print('selftest-parse status=%s executed=%s failures=%d' % (res['status'], res['executed'], len(res['failures'])))
    return 0

def compare(base, cand):
    def load(p):
        try: return json.loads(Path(p).read_text())
        except Exception as e: return {'status': 'NOT_RUN', 'reason': 'unreadable %s: %s' % (p, e)}
    b, c = load(base), load(cand)
    usable = lambda r: r.get('status') in ('PASS', 'FAIL') and r.get('executed', 0) > 0
    if not usable(b):
        print('GATE UNKNOWN: baseline %s (%s); no comparison, no install' % (b.get('status'), b.get('reason', ''))); return 3
    if not usable(c):
        print('GATE REFUSED: candidate %s (%s); not a pass' % (c.get('status'), c.get('reason', 'executed 0'))); return 1
    bd, cd = set(b.get('deferred', [])), set(c.get('deferred', []))
    if bd or cd:
        print('GATE INCOMPLETE: deferred/not-run legs are unknown, not pass (baseline %s, candidate %s); no install' % (sorted(bd), sorted(cd))); return 3
    new = sorted(set(c['failures']) - set(b['failures']))
    pk = 'test_names' if 'test_names' in b else 'passed'
    dropped = sorted(set(b.get(pk, [])) - set(c.get(pk, [])) - {f.split(' :: ')[0] for f in c['failures']})
    if new or dropped:
        print('GATE REFUSED: ' + '; '.join(['new failure: ' + x for x in new[:15]] + ['missing from candidate: ' + x for x in dropped[:15]])); return 1
    print('GATE PASS: candidate executed=%s baseline executed=%s, candidate failures minus baseline failures empty (inputs base=%s cand=%s)' % (
        c['executed'], b['executed'], b.get('input_hash', {}).get('sha256', '?')[:12], c.get('input_hash', {}).get('sha256', '?')[:12])); return 0

P30_KEYS = ('fixture_sha256', 'backend', 'elapsed_s', 'presented', 'dropped', 'lateness_unit', 'lateness_samples')
P30_MIN_ELAPSED = 59.9  # 1800 frames at 30 fps span ~59.967 s of PTS (first to last frame); never require a naive 60.0
def p30_parse(src, out):
    raw = {}
    try: raw = json.loads(Path(src).read_text())
    except Exception: pass
    res = {k: raw.get(k) for k in P30_KEYS}
    res['host_elapsed_s'] = raw.get('host_elapsed_s'); res['media_pts_field'] = raw.get('media_pts_field'); res['lateness_stats'] = raw.get('lateness_stats'); res['lateness_freshness'] = raw.get('lateness_freshness')  # informational, never gates
    res['missing'] = sorted(k for k in P30_KEYS if res[k] is None or res[k] == [] or res[k] == '')
    if len(res['missing']) == len(P30_KEYS): res['status'] = 'NOT_RUN'
    elif res['missing']: res['status'] = 'INCOMPLETE'
    elif res['backend'] != 'gorav' or res['elapsed_s'] < P30_MIN_ELAPSED: res['status'] = 'INCOMPLETE'; res['reason'] = 'backend %s elapsed %s (need gorav and media PTS span >= 59.9 s)' % (res['backend'], res['elapsed_s'])
    elif res['lateness_freshness'] != 'ticket-bound-verified': res['status'] = 'INCOMPLETE'; res['reason'] = 'timing payload age unknown until the ticket-bound fix/runtime version is verified'
    elif res['presented'] <= 0: res['status'] = 'FAIL'
    else: res['status'] = 'PASS'  # measured and complete; thresholds are not applied here, values are reported raw
    Path(out).write_text(json.dumps(res, indent=1, sort_keys=True) + '\n'); print('p30 status=%s missing=%s' % (res['status'], res['missing'])); return 0

def capture(out, summary_json):
    s = json.loads(Path(summary_json).read_text())
    stages = {k: (s.get(k) or {}).get('status', 'NOT_RUN') for k in ('package_compare', 'selftest_compare', 'selftest', 'p30')}
    def f(v): return 'null' if v is None else v
    p = s.get('p30') or {}; st = s.get('selftest') or {}
    ok = all(stages[k] == 'PASS' for k in stages)
    head = 'FAIL' if 'FAIL' in stages.values() else ('PASS' if ok else 'INCOMPLETE')
    line = '%s sha=%s | %s | selftest-full ran=%s failed=%s | P30 60s backend=%s media_elapsed=%s host_elapsed=%s presented=%s dropped=%s lateness[%s] n=%s fixture=%s' % (
        head, s.get('sha', '?'), ' '.join('%s=%s' % kv for kv in sorted(stages.items())), f(st.get('executed')), len(st.get('failures', [])),
        f(p.get('backend')), f(p.get('elapsed_s')), f(p.get('host_elapsed_s')), f(p.get('presented')), f(p.get('dropped')), f(p.get('lateness_unit')), len(p.get('lateness_samples') or []), str(f(p.get('fixture_sha256')))[:12])
    body = [line, json.dumps(s, indent=1, sort_keys=True)]
    for k, path in sorted((s.get('raw_logs') or {}).items()):
        try: body.append('\n===== RAW %s (%s) =====\n%s' % (k, path, Path(path).read_text(errors='replace')))
        except OSError as e: body.append('\n===== RAW %s MISSING: %s =====' % (k, e))
    Path(out).write_text('\n'.join(body) + '\n'); print(line); return 0

def assemble(ev, post_results, sha, out):
    ev = Path(ev)
    def status(name):
        f = ev / name
        try: v = f.read_text().split()[0]
        except Exception: return {'status': 'NOT_RUN'}
        return {'status': v if v in ('PASS', 'FAIL', 'INCOMPLETE', 'PARTIAL') else ('INCOMPLETE' if v == 'UNKNOWN' else 'NOT_RUN')}
    tmp = ev / 'post-selftest.json'
    try: post_rc = int((ev / 'post-selftest.rc').read_text().split()[0])
    except Exception: post_rc = None  # no rc recorded: parse the file alone
    selftest_parse(post_results, tmp, post_rc)
    p30 = ev / 'p30.json'; p30n = ev / 'p30.norm.json'; p30_parse(p30, p30n)
    raw = {}
    for k in ('base.json.build.log', 'base.json.test.log', 'cand.json.build.log', 'cand.json.test.log', 'compare.txt',
              'base-selftest.txt', 'cand-selftest.txt', 'selftest-compare.txt', 'p30.log'):
        if (ev / k).is_file(): raw[k] = str(ev / k)
    if Path(post_results).is_file(): raw['post-install-selftest-full'] = str(post_results)
    summary = {'sha': sha, 'evidence_dir': str(ev), 'raw_logs': raw,
               'package_compare': status('package_compare.status'), 'selftest_compare': status('selftest_compare.status'),
               'selftest': json.loads(tmp.read_text()), 'p30': json.loads(p30n.read_text())}
    sj = ev / 'capture-summary.json'; sj.write_text(json.dumps(summary, indent=1, sort_keys=True) + '\n')
    return capture(out, sj)

def clone_excluded(name):
    """Top-level names that are generated state (locks, caches, evidence, built apps, VCS), never build inputs."""
    return (name.startswith('.gor-') or name in ('.build', '.git', '.swiftpm', '.DS_Store') or name == 'gor.app' or name.startswith('gor.app.')
            or name.endswith('.tmp'))

def clone_tree(src, dst, allow_copy=False):
    import shutil, ctypes
    src, dst = Path(src), Path(dst)
    if allow_copy: clone_file = lambda a, b: shutil.copy2(a, b)
    else:
        lib = ctypes.CDLL('/usr/lib/libSystem.B.dylib', use_errno=True)
        cf = lib.clonefile; cf.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_int]; cf.restype = ctypes.c_int
        def clone_file(a, b):
            if cf(os.fsencode(a), os.fsencode(b), 0) != 0: raise OSError(ctypes.get_errno(), 'APFS clone refused; no byte-copy fallback')
            return b
    ign = lambda d, names: [n for n in names if n in ('.build', '.gor-build.lock', '.DS_Store')]
    dst.mkdir(parents=True)
    n = 0
    for e in sorted(src.iterdir(), key=lambda x: x.name):
        if clone_excluded(e.name): continue
        t = dst / e.name
        if e.is_symlink(): os.symlink(os.readlink(e), t)
        elif e.is_dir(): shutil.copytree(e, t, symlinks=True, copy_function=clone_file, ignore=ign)
        else: clone_file(e, t)
        n += 1
    v = dst / 'Resources/vendor'   # the baseline export links the project's vendor payload: materialize the resolved tree
    if v.is_symlink():
        tgt = v.resolve(); v.unlink()
        if not tgt.is_dir(): raise OSError('vendor link target missing: %s' % tgt)
        shutil.copytree(tgt, v, symlinks=True, copy_function=clone_file, ignore=ign)
    print('clone-tree ok entries=%d (complete source minus generated state; %s)' % (n, 'copy (test)' if allow_copy else 'APFS clone-only, no byte-copy fallback'))
    return 0

def main(a):
    try:
        if a and a[0] == 'package-test' and len(a) >= 3:
            to = int(a[a.index('--timeout') + 1]) if '--timeout' in a else 1500
            return package_test(a[1], a[2], to)
        if a and a[0] == 'parse-package-log' and len(a) == 4:
            r = parse_package_log(Path(a[1]).read_text(errors='replace'), int(a[2])); Path(a[3]).write_text(json.dumps(r, indent=1) + '\n'); print(r['status']); return 0
        if a and a[0] == 'selftest-parse' and len(a) in (3, 5) and (len(a) == 3 or a[3] == '--rc'):
            try: rcv = int(a[4]) if len(a) == 5 else None
            except ValueError: rcv = 99
            return selftest_parse(a[1], a[2], rcv)
        if a and a[0] == 'compare' and len(a) == 3: return compare(a[1], a[2])
        if a and a[0] == 'p30-parse' and len(a) == 3: return p30_parse(a[1], a[2])
        if a and a[0] == 'assemble' and len(a) == 5: return assemble(a[1], a[2], a[3], a[4])
        if a and a[0] == 'capture' and len(a) == 3: return capture(a[1], a[2])
        if a and a[0] == 'export-baseline' and len(a) == 4:
            Path(a[3]).mkdir(parents=True, exist_ok=True)
            ar = subprocess.Popen(['git', '-C', a[1], 'archive', a[2], 'archive/gor'], stdout=subprocess.PIPE)
            tr = subprocess.run(['tar', '-x', '-C', a[3]], stdin=ar.stdout, timeout=300); ar.stdout.close(); arc = ar.wait(timeout=300)
            ok = arc == 0 and tr.returncode == 0 and (Path(a[3]) / 'archive/gor/Package.swift').is_file()
            print('export-baseline ' + ('ok' if ok else 'FAILED')); return 0 if ok else 1
        if a and a[0] == 'clone-tree' and len(a) in (3, 4): return clone_tree(a[1], a[2], '--allow-copy' in a[3:])
        if a and a[0] == 'baseline-sha' and len(a) == 2:
            print(json.loads((Path(a[1]) / '.gor-delivery.json').read_text())['source_commit']); return 0
    except Exception as e:
        print('GATE ERROR: %s' % e, file=sys.stderr); return 4
    print(__doc__); return 2

if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
