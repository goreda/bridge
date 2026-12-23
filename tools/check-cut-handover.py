#!/usr/bin/env python3
"""Rule 159: a cut row carries its handover until a placement row replaces it.

Every queue row whose state cell reads `not sent - cut` and names a packet path must also say
where the patch lands and who places the packet: the row must contain `lands at main` and
`croupier places`. A row that has become `sent ...` or `WITHDRAWN` is past the cut and is not
checked. Cards named in tools/cut-handover-baseline.txt are reported BASELINED with their reason.

Usage: check-cut-handover.py [--ignore-baseline] [queue file ...]
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = ROOT / 'tools/cut-handover-baseline.txt'
# An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
# directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
# would run the whole-tree mode in silence. A gate that reports success about an argument it never
# understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
_known = {'--ignore-baseline'}
_unknown = [a for a in sys.argv[1:] if a.startswith("--") and a.split("=")[0] not in _known]
if _unknown:
    print("BAD_ARG %s: this gate does not understand %s, so it did not run"
          % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
    sys.exit(2)
args = [a for a in sys.argv[1:] if not a.startswith('--')]
ignore = '--ignore-baseline' in sys.argv
FILES = args or ['QUEUE-1NS.md', 'QUEUE-IN2TINCT.md']
CARD = re.compile(r'^\|\s*`([^`]+)`')

baseline = {}
if BASE.exists() and not ignore:
    for line in BASE.read_text(encoding='utf-8').splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        card, _, why = line.partition('\t')
        baseline[card.strip()] = why.strip()

new = known = checked = 0
for name in FILES:
    path = ROOT / name
    if not path.is_file():
        continue
    for n, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        if 'not sent - cut' not in line:
            continue
        m = CARD.match(line)
        if not m or '`packets/' not in line:
            continue
        card = m.group(1).strip()
        checked += 1
        ok = 'lands at main' in line and 'croupier places' in line
        if ok:
            continue
        if card in baseline:
            known += 1
            print('BASELINED %s:%d %s (%s)' % (name, n, card, baseline[card]))
        else:
            new += 1
            print('NO-HANDOVER %s:%d %s (row reads not sent - cut but names no landing and no placer)' % (name, n, card))
print('CUT_HANDOVER_%s rows=%d missing=%d baselined=%d' % ('FAIL' if new else 'OK', checked, new, known))
sys.exit(1 if new else 0)
