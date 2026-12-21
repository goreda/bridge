#!/usr/bin/env python3
"""The three claims on one tree.

Cards 1352 and 1353 landed on gorav; card 1355 was written against the pre-landing file, so its "no cutoff clock is
left in the file" sentence and their "the interval walk is unchanged" sentences contradicted each other: on the
landed tree each harness reported exactly one failure. This card is cut on the landed bytes and the three claims are
scoped to their own regions, then run on the same tree:

  interval-walk   baseline on the base (the defect is there) and patched on the candidate
  cadence-window  patched on the candidate (its pts rule holds whatever walk the file carries)
  work-line       patched on the candidate (its two lines keep their own counts)

Three arms show each claim can fail: reverting the walk breaks five of the interval-walk checks, removing the pts
filter breaks two of the cadence-window checks, and reverting the work line breaks two of the work-line checks.
"""
import hashlib
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parent
fails = checks = 0


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


pins = [l.split('\t') for l in (here / 'pins.tsv').read_text(encoding='utf-8').splitlines()[1:] if l.strip()]
bad = [r[1] for r in pins if not (root / r[1]).is_file() or sha(root / r[1]) != r[4] or (root / r[1]).stat().st_size != int(r[3])]
check('every_carried_file_is_the_pinned_bytes', not bad, 'files=%d mismatched=%d %s' % (len(pins), len(bad), bad[:2]))

base = here / 'base' / 'FrameCadence.swift'
cand = here / 'candidate' / 'FrameCadence.swift'


def run(harness, mode, path):
    p = subprocess.run([sys.executable, str(here / 'harness' / harness / 'check.py'), str(path), mode],
                       capture_output=True, text=True)
    out = p.stdout + p.stderr
    n = int(out.split('CHECKS ')[-1].split()[0]) if 'CHECKS ' in out else 0
    f = int(out.split('fail=')[-1].split()[0]) if 'fail=' in out else 99
    names = [l.split()[1] for l in out.splitlines() if l.startswith('CHECK ') and ' FAIL ' in l]
    return n, f, names, out


n, f, names, _ = run('interval-walk', 'baseline', base)
check('the_defect_is_in_the_landed_base', f == 0 and n == 4, 'interval-walk baseline on the base: %d checks, %d fail' % (n, f))
n, f, names, _ = run('interval-walk', 'patched', cand)
check('the_walk_is_measured_back_from_now', f == 0 and n == 7, 'interval-walk patched: %d checks, %d fail %s' % (n, f, names))
n, f, names, _ = run('cadence-window', 'patched', cand)
check('the_pts_rule_holds_on_the_new_walk', f == 0 and n == 6, 'cadence-window patched: %d checks, %d fail %s' % (n, f, names))
n, f, names, _ = run('work-line', 'patched', cand)
check('the_two_lines_keep_their_own_counts', f == 0 and n == 6, 'work-line patched: %d checks, %d fail %s' % (n, f, names))

arms = [l.split('\t') for l in (here / 'arms.tsv').read_text(encoding='utf-8').splitlines()[1:] if l.strip()]
arm_ok = []
for arm, harness, mode, path, breaks, of in arms:
    n, f, names, _ = run(harness, mode, root / path)
    want = sorted(breaks.split(','))
    arm_ok.append(sorted(names) == want)
    check('arm_%s_breaks_its_own_checks' % arm.replace('-', '_'), sorted(names) == want,
          'breaks %d of %d: %s' % (len(names), n, ','.join(names)))
others = []
for arm, harness, mode, path, breaks, of in arms:
    for other in ('cadence-window', 'work-line', 'interval-walk'):
        if other == harness:
            continue
        n2, f2, names2, _ = run(other, 'patched', root / path)
        if f2 != 0:
            others.append('%s/%s: %s' % (arm, other, ','.join(names2)))
check('the_three_arms_leave_the_other_harnesses_green', not others,
      'cross runs that went red: %d %s' % (len(others), others[:2]))

print('CHECKS %s checks=%d pass=%d fail=%d' % (here.parent.name, checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
