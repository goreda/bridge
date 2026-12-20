#!/usr/bin/env python3
"""An arm is red on its own diagnosis, or it is not evidence.

Usage: arm-gate.py <expected check name> <file holding the arm's output>

The lab's finding of 2026-12-20: the packet wrapper required a failing check for each mutant, but not the intended
one, so a mutant that crashed the checker counted as a red arm. This gate reads the arm's output and passes only when
the named CHECK line itself is the one that failed.
"""
import pathlib
import sys

if len(sys.argv) != 3:
    print('usage: arm-gate.py <expected check name> <output file>')
    sys.exit(2)
name, path = sys.argv[1], pathlib.Path(sys.argv[2])
out = path.read_text(encoding='utf-8', errors='replace')
hit = [l for l in out.splitlines() if l.startswith('CHECK %s FAIL' % name)]
if hit:
    print('ARM_DIAGNOSIS %s %s' % (name, hit[0][len('CHECK %s FAIL' % name):].strip()[:90]))
    sys.exit(0)
print('ARM_NO_DIAGNOSIS %s - the expected check did not fail, and any other failure is not this arm\'s evidence' % name)
sys.exit(1)
