#!/usr/bin/env python3
"""check-queue-row-agrees.py's four judgements, including the cut_private word (main, 2026-12-31).

The word exists because a card can be cut in the product tree and travel as a card file in goreda/instinct, with no
packet here by design. A word nobody judges would be an invisibility cloak, so every arm below is a real refusal or a
real pass produced by the real gate in a temp fixture - never an assertion about prose.

Arms:
  1. cut, no packet                                   -> QUEUE_ROW_NO_PACKET, RED (rc 1)
  2. cut, packet present, ledger says cut             -> OK (rc 0)
  3. cut_private, evidence names docs/cards/...md in goreda/instinct, no packet -> counted, not red
  4. cut_private, evidence names no card              -> QUEUE_ROW_PRIVATE_UNPROVEN, RED
  5. cut_private, but the card HAS a packet           -> QUEUE_ROW_PRIVATE_HAS_PACKET, RED
  6. cut_private, ledger status is not cut            -> QUEUE_ROW_LEDGER_DISAGREES, RED
  7. no cut and no cut_private row                    -> QUEUE_AGREES_NOTHING_TO_MEASURE, rc 0

Every arm runs --changed against a real base commit, so the scope is the row the push adds - the same path prepush
takes. Exit 0 only when all seven hold; prints SELFTEST_OK last.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
GATE = HERE / 'check-queue-row-agrees.py'
CLASS = HERE / 'verdict-class.sh'
HEADER = '| Card | state | evidence |\n| --- | --- | --- |\n'
BASE_ROW = '| some-card | landed | packet landed |\n'
ENV = dict(os.environ, GIT_CONFIG_GLOBAL='/dev/null', GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@t',
           GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@t')

fails = []


def verdict_class(line):
    p = subprocess.run(['sh', str(CLASS), line], capture_output=True, text=True, timeout=60)
    return p.stdout.strip()


def arm(name, ok, detail):
    print(('ARM_OK   ' if ok else 'ARM_FAIL ') + name + ' - ' + detail)
    if not ok:
        fails.append(name)


def build(root, dispatch_rows, new_row, packet=None):
    d = Path(root)
    (d / 'docs').mkdir(parents=True, exist_ok=True)
    (d / 'docs' / 'DISPATCH.tsv').write_text('card\tstatus\n' + dispatch_rows, encoding='utf-8')
    (d / 'QUEUE-1NS.md').write_text(HEADER + BASE_ROW, encoding='utf-8')
    subprocess.run(['git', 'init', '-q', '-b', 'main'], cwd=str(d), env=ENV, check=True)
    subprocess.run(['git', 'add', '-A'], cwd=str(d), env=ENV, check=True)
    subprocess.run(['git', 'commit', '-q', '-m', 'base'], cwd=str(d), env=ENV, check=True)
    if packet:
        (d / 'packets' / 'dia-20261231-0000' / packet).mkdir(parents=True, exist_ok=True)
    (d / 'QUEUE-1NS.md').write_text(HEADER + BASE_ROW + new_row + '\n', encoding='utf-8')
    return d


def run(d):
    p = subprocess.run([sys.executable, str(GATE), '--changed', '--against', 'HEAD'], cwd=str(d),
                       capture_output=True, text=True, timeout=120)
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    return p.returncode, (lines[-1] if lines else ''), p.stdout


def main():
    tmp = tempfile.mkdtemp(prefix='qra-')
    try:
        # 1. cut with no packet: the fault the gate exists for.
        d = build(tmp + '/1', 'ghost\tcut\n', '| ghost | cut | nothing |')
        rc, last, out = run(d)
        arm('cut/no-packet-red', rc == 1 and 'QUEUE_AGREES_RED' in last and 'QUEUE_ROW_NO_PACKET' in out,
            'rc=%d %s' % (rc, last[:70]))

        # 2. cut with a packet and a ledger that says cut: a real pass.
        d = build(tmp + '/2', 'okcard\tcut\n', '| okcard | cut | packet dia-20261231-0000/okcard |', packet='okcard')
        rc, last, _ = run(d)
        arm('cut/packet-and-ledger-ok', rc == 0 and 'QUEUE_AGREES_OK' in last and 'judged=1' in last,
            'rc=%d %s' % (rc, last[:70]))

        # 3. cut_private proven by a card path in the private repo: counted, not red.
        ev = 'cut as `docs/cards/gorav/CARD-G-063.md` in goreda/instinct; no bridge packet by design'
        d = build(tmp + '/3', 'G-063\tcut\n', '| G-063 | cut_private | %s |' % ev)
        rc, last, out = run(d)
        arm('cut_private/proven', rc == 0 and 'cut_private_rows=1' in out and 'cut_private=1' in last,
            'rc=%d %s' % (rc, last[:80]))

        # 4. cut_private with no card path in its evidence: the cloak case.
        d = build(tmp + '/4', 'G-064\tcut\n', '| G-064 | cut_private | the card is private, trust me |')
        rc, last, out = run(d)
        arm('cut_private/unproven-red', rc == 1 and 'QUEUE_ROW_PRIVATE_UNPROVEN' in out and 'QUEUE_AGREES_RED' in last,
            'rc=%d %s' % (rc, last[:70]))

        # 5. cut_private over a card that HAS a packet: the word is not true.
        ev5 = 'see `docs/cards/gorav/CARD-G-065.md` in goreda/instinct'
        d = build(tmp + '/5', 'G-065\tcut\n', '| G-065 | cut_private | %s |' % ev5, packet='G-065')
        rc, last, out = run(d)
        arm('cut_private/has-packet-red', rc == 1 and 'QUEUE_ROW_PRIVATE_HAS_PACKET' in out,
            'rc=%d %s' % (rc, last[:70]))

        # 6. cut_private whose ledger row does not say cut.
        ev6 = 'see `docs/cards/gorav/CARD-G-066.md` in goreda/instinct'
        d = build(tmp + '/6', 'G-066\tlanded\n', '| G-066 | cut_private | %s |' % ev6)
        rc, last, out = run(d)
        arm('cut_private/ledger-disagrees-red', rc == 1 and 'QUEUE_ROW_LEDGER_DISAGREES' in out,
            'rc=%d %s' % (rc, last[:70]))

        # 6b. a row that CARRIES a private card path but says another word: the class is read from the row.
        ev7 = 'see `docs/cards/gorav/CARD-G-067.md` in goreda/instinct'
        d = build(tmp + '/6b', 'G-067\tnot-landed\n', '| G-067 | not-landed | %s |' % ev7)
        rc, last, out = run(d)
        arm('private-evidence/misworded-red', rc == 1 and 'QUEUE_ROW_PRIVATE_MISWORDED' in out,
            'rc=%d %s' % (rc, last[:70]))

        # 6c. tree mode over findings carries no pass word: the defect main named at 11:49.
        d = build(tmp + '/6c', 'ghost2\tcut\n', '| ghost2 | cut | nothing |')
        p2 = subprocess.run([sys.executable, str(GATE)], cwd=str(d), capture_output=True, text=True, timeout=120)
        last2 = [l for l in p2.stdout.splitlines() if l.strip()][-1]
        arm('tree-mode/no-pass-word', p2.returncode == 0 and 'QUEUE_AGREES_STANDING' in last2
            and verdict_class(last2) != 'ok', 'rc=%d class=%s' % (p2.returncode, verdict_class(last2)))

        # 7. neither word present: nothing judged, and it says so.
        d = build(tmp + '/7', 'x\tlanded\n', '| x | landed | packet landed |')
        rc, last, _ = run(d)
        arm('empty-scope', rc == 0 and 'QUEUE_AGREES_NOTHING_TO_MEASURE' in last
            and verdict_class(last) == 'not-measured', 'rc=%d class=%s' % (rc, verdict_class(last)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if fails:
        print('SELFTEST_FAILED %d arm(s): %s' % (len(fails), ','.join(fails)))
        return 1
    print('SELFTEST_OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
