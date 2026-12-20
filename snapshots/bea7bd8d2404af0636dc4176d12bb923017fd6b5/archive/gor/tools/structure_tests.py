"""Run every source-level Structure suite and keep the known reds as named debt.

Why this exists: 37 test files sat in Tests/Structure and no workflow ran them, so they could
not be red and could not be green. The first real run showed 12 pass, 1 deferred, 24 fail -
none of it visible before. This script runs them all, one decision point, three outcomes:
rc=0 pass, rc=1 fail, rc=3 deferred and only with the file's own NOT_RUN line (rc=3 without
one is a fail, and so is any other rc).

Known reds live in architecture/structure-tests-known-red.tsv and the file can only shrink:
  - a row's key is (path, error signature), so the same file failing differently is red;
  - a file that passes while its row still exists is red (delete the row);
  - a failing file with no row is red;
  - a row with no card in the todo column is red: debt without an owner is a graveyard.

Summary line: STRUCTURE_TESTS ok=<n> deferred=<k> failed=<m> known_red=<r> files=<f>
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

BASELINE_HEADER = ('path\terror_signature\ttodo\tclass\tnote\n')
TIMEOUT = 120


def discover(root):
    d = root / 'Tests/Structure'
    if not d.is_dir():
        return []
    out = []
    for p in sorted(d.rglob('*')):
        if not p.is_file():
            continue
        n = p.name
        if n.endswith('_test.py') or (n.startswith('test_') and n.endswith('.py')) \
           or n.endswith('_test.swift') or n.endswith('Tests.swift'):
            out.append(p)
    return out


def signature(text):
    """A failure signature that is the same on every machine.

    A traceback carries the absolute path of whoever ran it ('/home/sandbox/wt-aa20/archive/gor/Tests/...' on one box,
    something else on the next), so a signature kept verbatim pins the row to one directory: the gate then reads green
    there and red everywhere else. A path inside the tree is repo-relative here, and the temp roots are already named.
    """
    lines = [l.strip() for l in text.splitlines() if l.strip()]
    if not lines:
        return '<no output>'
    return canonical(lines[-1])


def canonical(line):
    s = re.sub(r'/[^\s\'")]*?/(archive/gor/)', r'\1', line)      # any absolute prefix before the tree
    s = re.sub(r'/tmp/[^\s\'")]+', '<tmp>', s)
    s = re.sub(r'/var/folders/[^\s\'")]+', '<tmp>', s)
    return s[:200]


def variants(text):
    """Both canonicalisations, because the window and the prefix fight each other.

    Truncating to 200 characters and stripping a 21-character prefix are not commutative, so a row recorded before this
    change and a row recorded after it can differ by exactly the prefix length. A stored row matches when either
    reading of the live text matches it, which lets the existing rows keep their debt instead of all being re-recorded
    on the day the normaliser changed.
    """
    lines = [l.strip() for l in text.splitlines() if l.strip()]
    if not lines:
        return {'<no output>'}
    last = lines[-1]
    return {canonical(last), canonical(last[:200])}


def run_one(path, root, timeout):
    try:
        r = subprocess.run([sys.executable, str(path)], capture_output=True, text=True,
                           timeout=timeout, cwd=str(root))
    except subprocess.TimeoutExpired:
        return 'timeout', 'over %ds' % timeout, ''
    out = (r.stdout or '') + (r.stderr or '')
    rc = r.returncode
    if rc == 0:
        return 'pass', '', out
    if rc == 3 and 'NOT_RUN' in out:
        nr = [l.strip() for l in out.splitlines() if 'NOT_RUN' in l]
        return 'deferred', nr[-1] if nr else 'NOT_RUN', out
    return 'fail', signature(out), out


def read_baseline(path):
    rows = []
    if not path.exists():
        return rows
    for line in path.read_text().splitlines():
        if not line.strip() or line.startswith('#') or line.startswith('path\t'):
            continue
        f = line.split('\t')
        while len(f) < 5:
            f.append('')
        rows.append({'path': f[0], 'signature': f[1], 'todo': f[2], 'class': f[3], 'note': f[4]})
    return rows


def registered_count(root):
    tg = root / 'architecture/test-gate.tsv'
    if not tg.exists():
        return None
    for line in tg.read_text().splitlines():
        f = line.split('\t')
        if f and f[0] == 'Structure' and len(f) > 2 and f[2].isdigit():
            return int(f[2])
    return None


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default='.')
    ap.add_argument('--baseline', default='architecture/structure-tests-known-red.tsv')
    ap.add_argument('--timeout', type=int, default=TIMEOUT)
    ap.add_argument('--write-baseline', action='store_true',
                    help='rewrite the baseline from this run (todo column becomes UNFILED)')
    args = ap.parse_args(argv)
    root = Path(args.root).resolve()
    baseline_path = root / args.baseline

    files = discover(root)
    if not files:
        print('STRUCTURE_TESTS ok=0 deferred=0 failed=1 known_red=0 files=0 (no test files under Tests/Structure)')
        return 1

    want = registered_count(root)
    if want is not None and want != len(files):
        print('STRUCTURE_TESTS ok=0 deferred=0 failed=1 known_red=0 files=%d '
              '(test-gate.tsv says Structure test_files=%d: a listed file is not being run, or an unlisted one is)'
              % (len(files), want))
        return 1

    rows = read_baseline(baseline_path)
    bypath = {r['path']: r for r in rows}
    results = []
    for f in files:
        rel = f.relative_to(root).as_posix()
        state, sig, out = run_one(f, root, args.timeout)
        results.append((rel, state, sig, out))

    if args.write_baseline:
        lines = [BASELINE_HEADER]
        for rel, state, sig, out in results:
            if state == 'fail':
                old = bypath.get(rel)
                lines.append('%s\t%s\t%s\t%s\t%s\n' % (rel, sig, (old or {}).get('todo') or 'UNFILED',
                                                       (old or {}).get('class') or '',
                                                       (old or {}).get('note') or ''))
        baseline_path.write_text(''.join(lines))
        print('wrote %s (%d rows)' % (args.baseline, len(lines) - 1))
        return 0

    ok = deferred = known_red = 0
    reds = []
    seen = set()
    for rel, state, sig, out in results:
        seen.add(rel)
        if state == 'pass':
            ok += 1
            print('PASS %s' % rel)          # a suite that runs silently cannot show it ran
            if rel in bypath:
                reds.append('%s: passes now but still listed in the baseline (delete the row)' % rel)
        elif state == 'deferred':
            deferred += 1
            print('DEFERRED %s: %s' % (rel, sig))
            if rel in bypath:
                reds.append('%s: now deferred, but the baseline row says it fails (%s)' % (rel, sig))
        elif state == 'timeout':
            reds.append('%s: %s, reported separately rather than silently cut' % (rel, sig))
        else:
            row = bypath.get(rel)
            if row is None:
                reds.append('%s: failing with no baseline row: %s' % (rel, sig))
            elif row['signature'] not in variants(out):
                reds.append('%s: failing differently than its baseline row\n'
                            '    baseline: %s\n    now:      %s' % (rel, row['signature'], sig))
            elif not row['todo'] or row['todo'] == 'UNFILED':
                reds.append('%s: known red with no card (todo column is %r)' % (rel, row['todo'] or 'empty'))
            else:
                known_red += 1
                print('KNOWN_RED %s [%s]: %s' % (rel, row['todo'], sig))
    for rel in bypath:
        if rel not in seen:
            reds.append('%s: baseline row but the file is not in the tree' % rel)

    for r in reds:
        print('FAIL %s' % r)
    print('STRUCTURE_TESTS ok=%d deferred=%d failed=%d known_red=%d files=%d'
          % (ok, deferred, len(reds), known_red, len(files)))
    return 1 if reds else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
