#!/usr/bin/env python3
"""Two-way test for rule 184's private provenance: the accepted shape passes, and every way of disagreeing fails.

Rule 184 (main, 2026-12-22 21:45) moved eighteen dispatch rows' evidence into the private ledger: the row keeps the
state change and a reference, and the peer id and the non-public packet digest live outside the public tree. The first
checker accepted any row containing a private-looking string, which is a rule applied to work it was never about - it
stopped asking whether the packet was public. This test holds both checkers to the strict form: the two cells must
agree on the ledger id and the line, and a row that says neither `packet=private` nor the same reference twice is red.

checks: coupled reference accepted (both checkers); private reference with no verdict_source reference refused and the
message names verdict_source; mismatched ledger id refused and names the id; mismatched line refused and names the line;
`packet=private` accepted without the second cell; a row with no private reference still takes the ordinary digest rule.
"""
import importlib.util
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent


def load(name, fn):
    spec = importlib.util.spec_from_file_location(name, HERE / fn)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


G = load('receipts', 'check-receipt-manifests.py')
V = load('croupier', 'verify-croupier.py')
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, out)))
    if not ok:
        fails += 1


CARD = 'implement-srt-missing-end-is-not-a-bad-timestamp'
PACKET = 'packets/dia-20261221-2232/' + CARD
if not (HERE.parent / PACKET / 'MANIFEST.tsv').is_file():
    print('FAIL the test needs a real packet with a MANIFEST.tsv: %s' % PACKET)
    sys.exit(1)
ID = '1ns-returns-20261222'
REF = 'return-evidence=ledger-%s#3' % ID


def dispatch_row(status, src, extra=''):
    cells = [CARD, '1ns', '2026-12-22T21:47:00+0300', 'abc1234', '', status, src,
             'report', 'bytes=present', '', '', '', 'no', '']
    if extra:
        cells[5] = cells[5] + ' ' + extra
    return '\t'.join(cells)


def problems(line):
    got, _ = G.check_line('docs/DISPATCH.tsv', line)
    return got


# 1. the accepted shape: both cells carry the same reference
ok = dispatch_row('returned-source-limited on the exports. ' + REF, 'private ledger %s#3' % ID)
check('accepted: coupled reference', problems(ok) == [], problems(ok))
check('accepted: verify-croupier agrees', V.private_source_problem(ok.split('\t')[5], ok.split('\t')[6]) is None,
      V.private_source_problem(ok.split('\t')[5], ok.split('\t')[6]))

# 2. private reference in status, nothing in verdict_source
bad = dispatch_row('returned-source-limited on the exports. ' + REF, 'RETURNS-1NS.md:134')
got = problems(bad)
check('refused: no reference in verdict_source', bool(got) and 'verdict_source' in got[0], got)

# 3. mismatched ledger id
bad = dispatch_row('returned-source-limited. ' + REF, 'private ledger %s-other#3' % ID)
got = problems(bad)
check('refused: mismatched id (receipt checker)', bool(got) and 'id disagrees' in got[0], got)
prob = V.private_source_problem(bad.split('\t')[5], bad.split('\t')[6])
check('refused: mismatched id (verify-croupier)', prob and prob[0] == 'VERDICT_SOURCE_PRIVATE_ID', prob)

# 4. mismatched line
bad = dispatch_row('returned-source-limited. ' + REF, 'private ledger %s#4' % ID)
got = problems(bad)
check('refused: mismatched line (receipt checker)', bool(got) and 'line disagrees' in got[0], got)
prob = V.private_source_problem(bad.split('\t')[5], bad.split('\t')[6])
check('refused: mismatched line (verify-croupier)', prob and prob[0] == 'VERDICT_SOURCE_PRIVATE_LINE', prob)

# 5. no status reference at all
bad = dispatch_row('returned-source-limited on the exports.', 'private ledger %s#3' % ID)
prob = V.private_source_problem(bad.split('\t')[5], bad.split('\t')[6])
check('refused: uncoupled (verify-croupier)', prob and prob[0] == 'VERDICT_SOURCE_PRIVATE_UNCOUPLED', prob)

# 6. the explicit token is enough on its own
tok = dispatch_row('returned-source-limited on the exports. ' + REF + ' packet=private', 'RETURNS-1NS.md:134')
check('accepted: packet=private token', problems(tok) == [], problems(tok))

# 7. a row with no private reference still takes the ordinary rule, and a plain returns line is not a private one
plain = dispatch_row('returned on the exports.', 'RETURNS-1NS.md:134')
check('ordinary row is not private', V.private_source_problem(plain.split('\t')[5], plain.split('\t')[6]) is None)

print("fails=%d" % fails)
sys.exit(1 if fails else 0)
