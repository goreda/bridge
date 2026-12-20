"""The [ui-move] trace the owner asked for on 2026-12-17 01:47 is wired, not just defined.

Measured: a commit removed `UIMoveTrace.shared.start()` from AppDelegate.swift and left the class
and its start() in place, so the trace compiled, looked delivered, and produced nothing. Nothing
ran a check, so nothing went red - the same shape as the ledger and the structure suites.

Rule: the start call is present in Sources/gor, and the class it names exists with a start method.
"""
import re
import sys
from pathlib import Path

CALL = 'UIMoveTrace.shared.start()'


def find_root(start):
    for d in [start] + list(start.parents):
        if (d / 'archive/gor/Sources/gor').is_dir():
            return d
    raise SystemExit('NOT_RUN: no tree above %s holds archive/gor/Sources/gor' % start)


ROOT = find_root(Path(__file__).resolve().parent)


def check(root):
    src = root / 'archive/gor/Sources/gor'
    callers = []
    for f in src.rglob('*.swift'):
        text = f.read_text(errors='replace')
        if CALL in text:
            for n, line in enumerate(text.splitlines(), 1):
                if CALL in line and not line.lstrip().startswith('//'):
                    callers.append('%s:%d' % (f.relative_to(root), n))
    bad = []
    if not callers:
        bad.append('%s is not called anywhere under Sources/gor: the trace is defined and dead' % CALL)
    trace = root / 'archive/gor/Sources/gor/Diag/UIMoveTrace.swift'
    if not trace.is_file():
        bad.append('UIMoveTrace.swift is gone')
    else:
        body = trace.read_text()
        if not re.search(r'func\s+start\s*\(', body):
            bad.append('UIMoveTrace has no start() for the call to reach')
    return bad, callers


def main(argv):
    bad, callers = check(ROOT)
    for b in bad:
        print('FAIL %s' % b)
    print('ui-move-trace %s (callers: %s)' % ('PASS' if not bad else 'FAIL', ', '.join(callers) or 'none'))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
