#!/usr/bin/env python3
"""The ownership gate's own proof that it reads all three queue dialects.

Four fixed rows and one prose mention, in a throwaway tree:
  |kart-a|desk|2026-12-30|        QUEUE-DESK dialect   -> first-cell
  | kart-b | `cut` | ...          QUEUE-1NS dialect    -> first-cell
  | `kart-c` | ...                QUEUE-IN2TINCT       -> first-cell
  kart-d, in no file              absent               -> unowned, printed by name
  kart-e, in a file but not a row prose                -> named, NOT counted as unowned

The last arm is the negative one: the parser the gate replaced - a regex that
expects the QUEUE-DESK dialect - must MISS kart-b and kart-c. A test that stays
green when the parser is put back is not a test of the parser.
"""
import importlib.util, pathlib, re, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, str(HERE / filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def main():
    gate = load('owner_gate', 'check-a-cut-has-an-owner.py')
    tmp = pathlib.Path(tempfile.mkdtemp())
    (tmp / 'docs').mkdir()
    (tmp / 'QUEUE-DESK.md').write_text('# desk\n\n|kart-a|desk|2026-12-30|\n', encoding='utf-8')
    (tmp / 'QUEUE-1NS.md').write_text('# 1ns\n\n| kart-b | `cut` | 2026-12-30 |\n\nkart-e is mentioned here in prose, not on a row\n', encoding='utf-8')
    (tmp / 'QUEUE-IN2TINCT.md').write_text('# in2\n\n| `kart-c` | 2026-12-30 |\n', encoding='utf-8')
    gate.ROOT = tmp
    ids = gate.queue_ids()
    fail = []
    for want in ('kart-a', 'kart-b', 'kart-c'):
        if want not in ids:
            fail.append('%s is on a table row and the gate did not read it' % want)
    if 'kart-d' in ids:
        fail.append('kart-d is on no row and the gate invented it')
    if 'kart-e' in ids:
        fail.append('kart-e is prose and the gate counted it as a queue row')

    # negative arm: the replaced parser must miss the two non-desk dialects
    old = set()
    for name in ('QUEUE-DESK.md', 'QUEUE-1NS.md', 'QUEUE-IN2TINCT.md'):
        old |= {m.group(1) for m in re.finditer(r'^\|([A-Za-z0-9._-]+)\|', (tmp / name).read_text(encoding='utf-8'), re.M)}
    if 'kart-b' in old or 'kart-c' in old:
        fail.append('the negative arm does not fail: the old parser found the 1ns and in2 dialects, so this test proves nothing')

    if fail:
        for f in fail:
            print('OWNER_DIALECTS_RED %s' % f)
        print('OWNER_DIALECTS_RED arms=6 failed=%d' % len(fail))
        return 1
    print('OWNER_DIALECTS_OK arms=6 desk=first-cell 1ns=first-cell in2=first-cell absent=unowned prose=named-not-unowned negative=old-parser-misses')
    return 0


if __name__ == '__main__':
    sys.exit(main())
