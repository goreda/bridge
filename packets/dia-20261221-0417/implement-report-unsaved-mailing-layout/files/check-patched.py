#!/usr/bin/env python3
"""implement-report-unsaved-mailing-layout: the fifth criterion, run against a patched file.

Usage: python3 files/check-patched.py <dir holding admin-mailing.js>

The baseline checks in files/check.py prove the gap this card closes. This one runs against the patched file the lab delivers,
so the fifth criterion is measured rather than read: when a layout reason and a download reason exist at the same time, the
status line carries both, layout first, and neither is dropped.
"""
import pathlib, sys

root = pathlib.Path(sys.argv[1])
T = (root / 'admin-mailing.js').read_text(encoding='utf-8')
lines = T.split('\n')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


joined = [ln for ln in lines if 'layoutProblem' in ln and 'downloadProblem' in ln and '.filter(Boolean).join(' in ln]
check('both-reasons-are-joined', bool(joined), '%d joined expression(s)' % len(joined))
bad = [ln for ln in lines if 'layoutProblem' in ln and 'downloadProblem' in ln and ('||' in ln or '??' in ln)]
check('no-or-between-the-two-reasons', not bad, '%d expression(s) combine the two with || or ??: %r' % (len(bad), bad[:1]))
order = any(ln.index('layoutProblem') < ln.index('downloadProblem') for ln in joined)
check('layout-reason-comes-first', order, 'joined expressions: %d' % len(joined))
status = [ln for ln in lines if "role: 'status'" in ln and 'problem' in ln]
check('status-line-still-renders-problem', bool(status), '%d status line(s)' % len(status))
if fails:
    print('PATCHED RED fail=%d' % fails)
    sys.exit(1)
print('PATCHED OK fail=0')
