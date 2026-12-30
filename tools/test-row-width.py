#!/usr/bin/env python3
"""test-row-width.py - the width test's own arms.

2026-12-31 (main): the function that names a short row is shared by two gates, and "both gates call it" is not a
measurement. A shared function that is wrong is wrong in two places, and it is wrong quietly, because the thing it
refuses is the thing nobody writes a fixture for. So the three states it has to tell apart are measured here:

  1. a row one cell short of the header  -> a finding, and it names both numbers
  2. the same row at the header's width  -> no finding (the control: without it, a function that refuses everything
                                            passes arm 1)
  3. a cell carrying a tab, so the row is one cell wide -> the same finding, the other direction

Usage: tools/test-row-width.py
Exit: 0 all arms held, 1 an arm failed.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import row_width  # noqa: E402  (tools/ is the script directory)

HDR = ['card', 'status', 'landing_verified', 'acceptance']
fails = 0


def arm(name, ok, detail=""):
    global fails
    print(("OK   %s" % name) if ok else ("FAIL %s: %s" % (name, detail)))
    if not ok:
        fails += 1


# 1. one cell short: landing_verified absent, so acceptance has moved into its place
short = ['c1', 'returned', 'not_run']
got = row_width.check('docs/DISPATCH.tsv', 7, HDR, short)
arm("a row one cell short is named, with both numbers",
    got is not None and 'ROW_SHORT cells=3 of 4' in got and 'docs/DISPATCH.tsv:7' in got, repr(got))

# 2. the control: the same row at the header's width says nothing at all
full = ['c1', 'returned', 'unmeasured', 'not_run']
arm("a row at the header's width says nothing", row_width.check('docs/DISPATCH.tsv', 7, HDR, full) is None,
    repr(row_width.check('docs/DISPATCH.tsv', 7, HDR, full)))

# 3. the other direction: a tab inside a cell makes one cell into two. The function sees what a reader sees, so the
# row is built as text and split the way both gates split it - passing a tab inside a list element would measure
# nothing, because a tab only widens a row when the text is split.
wide = 'c1\treturned\tun\tmeasured\tnot_run'.split('\t')
got = row_width.check('docs/DISPATCH.tsv', 7, HDR, wide)
arm("a cell carrying a tab is the same finding", got is not None and 'ROW_SHORT cells=5 of 4' in got, repr(got))

# 4. the message may not claim a column count it did not read: an empty header is not a row's width
arm("an empty header is a mismatch, not a pass", row_width.check('p', 1, [], []) is None and
    row_width.check('p', 1, [], ['x']) is not None, 'a zero-width header and a one-cell row')

print("checks=%d fails=%d" % (4, fails))
print("ROW_WIDTH_TESTS_OK" if fails == 0 else "ROW_WIDTH_TESTS_FAILED")
sys.exit(1 if fails else 0)
