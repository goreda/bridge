#!/usr/bin/env python3
"""row_width.py - one test for a row that is not the header's width.

2026-12-31 (main): the width test is a STRUCTURAL INVARIANT, not a fact, so it lives in one function and every reader
calls it. A fact written in two places goes stale twice; an invariant checked in two places is only caught earlier.
Two callers, one implementation.

Why it exists, measured 2026-12-31 02:44: a `returned` row with `landing_verified` absent - 24 cells against a 25-cell
header - passed check-dispatch-verdict.py and check-landed-claims.py in silence, and tools/dispatch-status.py reddened
on the wrong column. A missing cell shifts every later one, so the row's `acceptance` cell was read as `0`, the value
of `not_run`. "Field absent", "field empty" and "field shifted one to the left" all looked like one silent state.

Both directions are the same finding: a missing cell shifts the rest left, a cell carrying a tab shifts the rest right.
A row that is not the header's width is not read at all - the alternative is a gate reporting a finding about a column
the row does not carry, which is how the shift stayed invisible.

The caller decides what to do with the message; this module does not print, does not exit and does not read a file.
See docs/bridge/GATE-MEASUREMENT-RULES.md rule 3 for the arm this has to be shown red by.
"""


def check(path, line_no, header, cells):
    """None when the row is the header's width, else the finding text.

    path and line_no are only used to place the finding; header and cells are the two lists being compared.
    """
    if len(cells) == len(header):
        return None
    return ('%s:%d ROW_SHORT cells=%d of %d the row is not the header\'s width, so it is not read: a missing cell '
            'shifts every later one' % (path, line_no, len(cells), len(header)))
