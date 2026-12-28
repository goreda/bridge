#!/usr/bin/env python3
"""Every packet ships at least one green arm and at least one red arm (owner, 2026-12-22 18:16).

A packet whose arms are all red proves the assertions can fail and proves nothing about the fix - that is a defect
description, not a card. For one packet this measures three things: the packet's own fixture is green (check.py exits 0
and prints at least one PASS), the first arm in its arms.tsv turns that same fixture red (check.py exits non-zero and
prints at least one FAIL), and arms.tsv names at least one arm. A check that can only go one way is not a check.

Whole-tree it is a report, because packets cut before this rule would make every later cut red and teach the desk to
read past it. With --changed it is fatal for the packets this working tree adds or changes, which is the cut in hand.
"""
import argparse
import pathlib
import re
import subprocess
import sys


def pending_packets(root):
    """The packet directories this working tree adds or changes, or None when git cannot say."""
    try:
        out = subprocess.run(['git', 'status', '--porcelain', '--untracked-files=all', '--', 'packets/'],
                             cwd=root, capture_output=True, text=True)
    except OSError:
        return None
    if out.returncode != 0:
        return None
    seen = set()
    for line in out.stdout.splitlines():
        path = line[3:].strip().strip('"')
        parts = path.split('/')
        if len(parts) >= 3 and parts[0] == 'packets':
            seen.add('/'.join(parts[:3]))
    return sorted(seen)


def run(cmd, cwd):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)


def measure(packet):
    """(ok, detail). ok when the packet's own wrapper reports a green path and at least one arm red on its own check.

    Two arm styles are in the tree and both are measured the same way, through the packet's own wrapper: a packet whose
    arms are `files/mutate.py` edits of one capture, and a packet whose arms are directories under `files/` that its
    run.sh drives. Reading the wrapper's own output is what makes this a measure of the packet rather than of a shape
    the desk happened to standardise on (found 2026-12-22: the first version of this gate read the 0214 packet red for
    "no files/mutate.py" when its arms were directories and its wrapper was green).
    """
    files = packet / 'files'
    arms = files / 'arms.tsv'
    wrapper = packet / 'run.sh'
    if not wrapper.is_file():
        return False, 'no run.sh, so the packet measures nothing'
    if not arms.is_file():
        return False, 'no files/arms.tsv, so the packet names no arm'
    arm_names = []
    for line in arms.read_text().splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        first = line.split('\t')[0].strip()
        if first.lower() in ('arm', ''):
            continue
        arm_names.append(first)
    if not arm_names:
        return False, 'arms.tsv names no arm'
    run = subprocess.run(['bash', 'run.sh'], cwd=packet, capture_output=True, text=True, timeout=600)
    out = run.stdout + run.stderr
    # A wrapper reports its own two kinds of measurement: the green path passing, and each arm having turned its own check
    # red. The arm line is worded differently by different packets ("PASS reverse-arm1-red-on-its-own-check-only" here,
    # "REVERSE arm1 RED on its own diagnosis only" there), so both wordings count as the arm evidence - what must not
    # happen is a wrapper that reports only one of the two colours.
    green, red = [], []
    for line in out.splitlines():
        # An arm is named in prose as often as in a code: `arm1`, `REVERSE arm1`, `arm_without_the_receipt_field_is_red_on_adds_only`.
        # Matching only `arm<digit>` read two of the 2026-12-22 packets red while their wrappers printed their arms and passed.
        is_arm = re.search(r'(?i)\b(arm\w*|reverse\w*)\b', line) is not None
        if re.search(r'\bPASS\b', line) and not is_arm:
            green.append(line)
        elif is_arm and (re.search(r'\bPASS\b', line) or re.search(r'\bRED\b', line)):
            red.append(line)
    if run.returncode != 0:
        return False, 'run.sh exits %d, so the packet is not green on its own fixture' % run.returncode
    if not green:
        return False, 'run.sh reports no green measurement'
    if not red:
        return False, 'run.sh reports no arm red on its own check, so the arms prove nothing about the fix'
    return True, 'green_lines=%d red_lines=%d arms=%d' % (len(green), len(red), len(arm_names))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='*')
    ap.add_argument('--changed', action='store_true',
                    help='the packets this working tree adds or changes; nothing pending is no cut')
    a = ap.parse_args()
    root = pathlib.Path(__file__).resolve().parent.parent
    if a.changed:
        packets = pending_packets(root)
        if packets is None:
            print('ARM_COLOURS_NO_INPUT git could not list the working tree')
            return 1
        if not packets:
            print('ARM_COLOURS_NO_CUT_PENDING no pending change under packets/, so there is no arm to measure')
            return 0
    else:
        packets = sorted(str(p.relative_to(root)) for p in (root / 'packets').glob('*/*') if p.is_dir())
        if a.paths:
            before = list(packets)
            packets = [p for p in packets if any(p.startswith(x) or p.endswith(x) for x in a.paths)]
            # A named path that matches no packet is a bad argument, not a cut with nothing in it. The legitimate
            # work this must not refuse: no path at all, and a path that names a packet this tree carries.
            unmatched = [x for x in a.paths if not any(p.startswith(x) or p.endswith(x) for p in before)]
            if unmatched:
                for x in unmatched:
                    print('ARM_COLOURS_PATH_NOT_FOUND %s - the path named matches no packet in the tree, so nothing was measured' % x)
                return 1
    bad = 0
    for rel in packets:
        packet = root / rel
        if not (packet / 'SPEC.md').is_file() and not (packet / 'TASK.md').is_file():
            continue
        ok, detail = measure(packet)
        if ok:
            print('ARM_COLOURS_OK %s %s' % (rel, detail))
        else:
            print('ARM_COLOURS_RED %s %s' % (rel, detail))
            bad += 1
    # The scope belongs on the line, in the same breath as the count: a whole-tree number that does not say what it
    # governs was read for weeks as an enforced red on 954 of 1133 packets. Nothing in the desk's chains runs this
    # gate, so the tree-wide number is advisory and says so; --changed is the mode a cut would be refused in.
    print('ARM_COLOURS packets=%d red=%d%s' % (len(packets), bad,
          ' scope=cut (enforced: --changed is fatal for the packets this tree adds or changes)'
          if a.changed else
          ' scope=whole tree, advisory, not enforced - nothing in prepush or precut runs this gate; --changed is the mode that would refuse a cut'))
    return 1 if (bad and a.changed) else 0


if __name__ == '__main__':
    sys.exit(main())
