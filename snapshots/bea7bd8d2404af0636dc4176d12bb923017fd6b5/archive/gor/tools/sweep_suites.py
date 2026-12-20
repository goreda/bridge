#!/usr/bin/env python3
"""Sweep every single-test-file suite and classify the result honestly.

Owner's lane rule (2026-12-14): a suite's verdict and its exit code must agree, and a run that was cut off by a
timeout is not a failure of the suite. So each suite lands in exactly one bucket, and the bucket names the reason:

  green            rc=0
  red              rc!=0 and at least one 'FAIL ' row (the suite said so itself)
  crash            rc!=0 with a Python exception (type and message kept)
  nonzero-silent   rc!=0, no FAIL row, no exception: the verdict and the exit code disagree - the defect class
  not_run          rc=3 and the suite printed a NOT_RUN line: it cannot run on this host (missing runtime,
                   missing harness, missing input) and says so. Not red, not silent, and never counted as a pass
  timeout          killed at --timeout seconds: no claim either way

A suite that cannot run here must be able to say so: without the not_run bucket the only honest
answer it could give - exit 3 with a reason - was bucketed as nonzero-silent, which is the same
disease as a gate step that can never be green.

Usage: python3 sweep_suites.py <tree-root> [--timeout 60] [--swiftc PATH]
Scope by default: suites that hold exactly one *_test.py and no run.py (the gate-coverage set)."""
import argparse, json, pathlib, re, subprocess, sys

def suites(root):
    out = []
    for d in sorted((root / 'Tests').iterdir()):
        if not d.is_dir():
            continue
        tests, runners = list(d.glob('*_test.py')), list(d.glob('run.py'))
        if len(tests) == 1 and not runners:
            out.append(tests[0])
    return out

def classify(rc, out, timed_out):
    # A FAIL row at the very start of the output has no newline in front of it, and counting
    # '\nFAIL ' missed it: such a suite landed in nonzero-silent while it had said FAIL itself.
    fails = len(re.findall(r'^FAIL ', out, re.M))
    if timed_out: return 'timeout', ''
    if rc == 0: return 'green', ''
    if rc == 3:
        m = re.search(r'^NOT_RUN\b.*$', out, re.M)
        if m: return 'not_run', ' '.join(m.group(0).split())[:300]
    m = re.findall(r'^([A-Za-z_.]*(?:Error|Exception)): (.*)$', out, re.M)
    # 300 characters, not 80: a compile failure's message is the swiftc stderr tail, whose first line is the
    # temporary source path and whose error text sits past the eightieth character, so a truncated message
    # recorded the crash and hid the reason (run 375, ExportSourcePtsPlan).
    exc = (m[-1][0] + ': ' + ' '.join(m[-1][1].split())[:300]) if m else ''
    if fails: return 'red', '%d FAIL row(s)' % fails
    if exc: return 'crash', exc
    return 'nonzero-silent', 'no FAIL row and no exception'

def dash_form(root):
    """One row for the suites this sweep cannot see: Tests/*/<name>-test.py (dash form).

    They are a separate bucket on purpose. Measured at mac-source-sync-20261103: 75 present,
    75 compile, 2 invoked anywhere (mac-compile.yml and build.sh), 73 uncalled, 42 of them
    pinning a Sources/gor path of which 38 do not exist and 31 of those are ledger-retired.
    Merging them into the sweep would add 73 rows nobody calls and bury the rows it does
    classify, so this row makes them visible without pretending they were run.
    """
    files = [p for d in sorted((root / 'Tests').iterdir()) if d.is_dir()
             for p in sorted(d.glob('*-test.py')) if p.is_file()]
    pinned = set()
    for f in files:
        try:
            pinned |= set(re.findall(r'Sources/gor/[A-Za-z0-9_/]+\.swift', f.read_text(errors='replace')))
        except OSError:
            continue
    absent = [p for p in sorted(pinned) if not (root / p).is_file()]
    retired = set()
    ledger = root / 'Tests/Structure/retirements.json'
    if ledger.is_file():
        try:
            retired = {e['path'] for e in json.loads(ledger.read_text())['entries']}
        except (ValueError, KeyError):
            retired = set()
    return 'sweep-dash: present=%d pinned=%d absent=%d retired=%d' % (
        len(files), len(pinned), len(absent), len([p for p in absent if p in retired]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('root'); ap.add_argument('--timeout', type=int, default=60)
    ap.add_argument('--swiftc', default='')
    a = ap.parse_args()
    root = pathlib.Path(a.root).resolve()
    env = None
    if a.swiftc:
        import os; env = dict(os.environ); env['SWIFTC'] = a.swiftc
    buckets = {}
    rows = []
    for s in suites(root):
        try:
            r = subprocess.run([sys.executable, str(s)], cwd=root, capture_output=True, text=True,
                               timeout=a.timeout, env=env)
            rc, out, to = r.returncode, r.stdout + r.stderr, False
        except subprocess.TimeoutExpired as e:
            rc, out, to = 124, ((e.stdout or b'').decode(errors='replace') if isinstance(e.stdout, bytes) else (e.stdout or '')), True
        kind, why = classify(rc, out, to)
        buckets[kind] = buckets.get(kind, 0) + 1
        rows.append((kind, s.relative_to(root).as_posix(), rc, why))
    for kind, path, rc, why in rows:
        if kind != 'green':
            print('%-15s %-58s rc=%-3s %s' % (kind, path, rc, why))
    print()
    print('sweep: suites=%d %s' % (len(rows), ' '.join('%s=%d' % (k, buckets[k]) for k in
          ('green', 'red', 'crash', 'nonzero-silent', 'not_run', 'timeout') if k in buckets)))
    print(dash_form(root))
    return 1 if (buckets.get('red') or buckets.get('crash') or buckets.get('nonzero-silent')) else 0

if __name__ == '__main__':
    sys.exit(main())
