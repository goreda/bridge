#!/usr/bin/env python3
"""implement-overlay-trace-real-rows-from-the-owner-diag: the checker reads the rects, not the trace's prose."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
checker = (root / 'files' / 'checker' / 'overlay-trace.py').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('keeps-the-checker-reads-the-rects',
      'overlay_x' in checker and 'window_w' in checker,
      'the checker takes the rects from the trace, not from its "what" column')

check('keeps-the-checker-has-no-special-case-for-a-row',
      'real-' not in checker and 'fullscreen' not in checker and '3D' not in checker,
      'no row and no mode is named in the checker: every row is measured the same way')
sys.exit(1 if fails else 0)
