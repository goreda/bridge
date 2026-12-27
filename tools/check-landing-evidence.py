#!/usr/bin/env python3
"""The landing evidence may not shrink without a reason.

Measured 2026-12-26: the published table says `landed=0`, and that zero is not a fact about the product. On
2026-12-25 the product commit ids left the public table on purpose (they are private), and `landing_verified`
took their place with 19, then 27 rows saying yes. Across 2026-12-26 that evidence decayed to none: 27 yes, then
5, then 4, then one `recorded`, then zero - the last step at a commit whose subject says a derived acceptance is
not an acceptance. No check noticed, because no check watched the count.

So: this one watches it. A commit that lowers the number of rows carrying yes/recorded must say why in its
message; otherwise it is refused, and the count is printed with every value named, because a bare `landed=0` reads
as "nothing landed" and meant "the evidence was removed".

Usage: tools/check-landing-evidence.py [--base REV] [--dispatch PATH]
Exit: 0 = the evidence did not shrink, or the commit says why; 1 = it shrank silently; 2 = the base could not be read.
"""
import argparse
import collections
import subprocess
import sys

# The types that carry evidence. `witnessed` was added on 2026-12-27 (main, 05bfe1437): a named lane measured the
# landing at a named time and the row carries that - weaker than `recorded`, and still evidence. The list is what
# matters, not the count: a row moved from `landed` to `witnessed` has not lost its evidence, and a row moved to a type
# that carries none has.
EVIDENCE = ('yes', 'recorded', 'witnessed')
# A reason has to be about this column, in words: a message that merely contains "verified" or "evidence" somewhere
# is not a reason, and the first version of this list waived its own negative control because of exactly that.
REASON = ('landing evidence', 'landing_verified', 'evidence removed', 'evidence reset', 'evidence withdrawn')


def counts(text):
    lines = text.split('\n')
    hdr = lines[0].split('\t')
    if 'landing_verified' not in hdr:
        return None
    i = hdr.index('landing_verified')
    c = collections.Counter()
    for l in lines[1:]:
        f = l.split('\t')
        if len(f) <= i:
            continue
        c[(f[i].strip() or 'empty').lower()] += 1
    return c


def show(rev):
    p = subprocess.run(['git', 'show', '%s:docs/DISPATCH.tsv' % rev], capture_output=True, text=True)
    return counts(p.stdout) if p.returncode == 0 else None


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--base', default='HEAD~1')
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    a = ap.parse_args(argv)
    if a.dispatch != 'docs/DISPATCH.tsv':
        now = counts(open(a.dispatch, encoding='utf-8').read())
        old = now
    else:
        old, now = show(a.base), show('HEAD')
    if now is None or old is None:
        print('LANDING_EVIDENCE_BASE_UNRESOLVED base=%s: no landing_verified column to read' % a.base)
        return 2
    o = sum(old.get(k, 0) for k in EVIDENCE)
    n = sum(now.get(k, 0) for k in EVIDENCE)
    print('LANDING_EVIDENCE yes=%d recorded=%d unmeasured=%d no=%d empty=%d (before %s: %d carrying evidence)'
          % (now.get('yes', 0), now.get('recorded', 0), now.get('unmeasured', 0), now.get('no', 0),
             now.get('empty', 0), a.base, o))
    if n < o:
        msg = subprocess.run(['git', 'log', '-1', '--format=%B'], capture_output=True, text=True).stdout.lower()
        if any(w in msg for w in REASON):
            print('LANDING_EVIDENCE_SHRANK_WITH_REASON %d -> %d: the commit message names why' % (o, n))
            return 0
        print('LANDING_EVIDENCE_LOST %d -> %d: rows lost their landing evidence and the commit message does not say '
              'why - a `landed` count computed from this column is then a fact about the column, not the product'
              % (o, n))
        return 1
    print('LANDING_EVIDENCE_OK evidence=%d not_shrunk' % n)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
