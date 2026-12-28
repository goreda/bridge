#!/usr/bin/env python3
"""Print the coordinate migration's artefact classes with their own populations, and refuse a rise with no named cause.

Main, 2026-12-28 15:22: an artefact is not pending work, it is a permanent one, and a permanent one still has to be
counted every round - "sayilmayan bir artik, sessizce buyuyen bir artiktir". The two numbers this file guards are the
does-not-resolve class (substituting such a token leaves a coordinate pointing at nothing) and the bare-file class (a
product file name with no path, which resolves ambiguously or belongs to the bridge).

A ceiling is not a target. It may fall for free; it may rise only with a row in the table that names the cause, because a
rise nobody explained is a rise nobody decided. The classifier is imported from the tools that own it, not rewritten
here: a second definition of the same class is how the two counters drifted apart in the first place.

Usage: check-artefact-ceilings.py [--table PATH]
"""
import argparse, importlib.util, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FILES = ['QUEUE-IN2TINCT.md', 'LAB-BOARD.md', 'INBOX-1NS.md', 'QUEUE-1NS.md', 'RETURNS-IN2TINCT.md',
         'docs/DISPATCH.tsv', 'RETURNS-1NS.md', 'INBOX-IN2TINCT.md', 'INBOX-1NSTINCT.md', 'INBOX-GOR.md',
         'INBOX-GORAV.md', 'INBOX-MIDDOTS.md']


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--table', default=os.path.join(HERE, '..', 'docs', 'bridge', 'ARTEFACT-CEILINGS-2026-12-28.tsv'))
    a = ap.parse_args(argv[1:])
    root = os.path.dirname(HERE)

    ct = load('coordinate_transform', os.path.join(HERE, 'coordinate-transform.py'))
    index = ct.Index(ct.tree_paths(), own=ct.bridge_paths())
    does_not_resolve = 0
    for f in FILES:
        p = os.path.join(root, f)
        if not os.path.exists(p):
            print('ARTEFACT_MISSING %s - the class cannot be counted without the file it counts' % f)
            return 1
        t = ct.Transform(index)
        t.transform_text(open(p, encoding='utf-8').read())
        does_not_resolve += sum(1 for d in t.decisions if d[2] == 'does-not-resolve')

    out = subprocess.run([sys.executable, os.path.join(HERE, 'coordinate-count.py')],
                         capture_output=True, text=True, cwd=root).stdout
    # the per-file lines also carry bare-file=, and the first of those is zero: read the run's own total line
    m = re.search(r'^COORDINATES hits=.*bare-file=(\d+)', out, re.M)
    if not m:
        print('ARTEFACT_MISSING bare-file - tools/coordinate-count.py printed no bare-file count; a class this file '
              'cannot read is not a class of zero')
        return 1
    bare_file = int(m.group(1))

    ceilings = {}
    for row in open(a.table, encoding='utf-8').read().split('\n'):
        if not row or row.startswith('#') or row.startswith('class\t'):
            continue
        cls, ceiling, measured_at, population, reason = (row.split('\t') + ['', '', '', '', ''])[:5]
        ceilings[cls] = (int(ceiling), population, reason)

    verdicts, red = [], False
    for cls, value in (('does-not-resolve', does_not_resolve), ('bare-file', bare_file)):
        if cls not in ceilings:
            print('ARTEFACT %s=%d population=unrecorded verdict=no-ceiling - a class with no ceiling is a class nobody decided' % (cls, value))
            red = True
            continue
        ceiling, population, reason = ceilings[cls]
        if value > ceiling and not reason.strip():
            verdict = 'ABOVE-CEILING'
            red = True
        elif value > ceiling:
            verdict = 'above-ceiling-with-cause'
        elif value == ceiling:
            verdict = 'at-ceiling'
        else:
            verdict = 'below-ceiling'
        print('ARTEFACT %s=%d ceiling=%d verdict=%s population=%s' % (cls, value, ceiling, verdict, population))
        verdicts.append(verdict)
    # A GATE ALLOWED TO PASS SOMETHING MUST SAY WHAT IT PASSED (main, 2026-12-28 16:23): a rise with a named cause is
    # allowed, and it printed a bare OK - so a reader could not tell a run at the ceiling from a run above it. The
    # summary carries caused= for that reason, and the exit code on the line, so the line and the process cannot disagree.
    caused = sum(1 for v in verdicts if v == 'above-ceiling-with-cause')
    if red:
        print('ARTEFACT_CEILINGS_REFUSED a class rose without a named cause, or has no ceiling row exit=1')
        return 1
    print('ARTEFACT_CEILINGS_OK classes=%d caused=%d exit=0' % (len(verdicts), caused))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
