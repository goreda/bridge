#!/usr/bin/env python3
"""Rule 195: every target a verdict names is in the workflow's exec-target list and printed its own line.

A verdict that names a target the runner never executes is not a verdict about that target: the T9 card named
hdr-presenter-tests while gor-full-tests' exec-target list did not contain it, so the block never ran on that runner
and the card still stood as measured. The gap between the list and the verdict is NOT_RUN, not pass.

Usage: check-verdict-targets.py --verdict FILE --targets FILE --output FILE
  verdict  one line per named target: `target=<name> result=<PASS|FAIL|NOT_RUN>`
  targets  the workflow's exec-target list, one name per line
  output   the run's own log; a target must print `TARGET <name>` on a line of its own
Exit 1 when a verdict names a target that is absent from the list or absent from the output.
"""
import argparse
import pathlib
import re
import sys


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--verdict", required=True)
    ap.add_argument("--targets", required=True)
    ap.add_argument("--output", required=True)
    a = ap.parse_args()
    targets = {l.strip() for l in pathlib.Path(a.targets).read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}
    out = pathlib.Path(a.output).read_text(encoding="utf-8")
    bad = 0
    for line in pathlib.Path(a.verdict).read_text(encoding="utf-8").split("\n"):
        m = re.search(r"target=(\S+)", line)
        if not m:
            continue
        name = m.group(1).strip()
        if name not in targets:
            print(f"VERDICT_TARGET_NOT_IN_WORKFLOW {name}: the exec-target list does not carry it, so the gap is NOT_RUN")
            bad += 1
        elif not re.search(rf"^TARGET {re.escape(name)}$", out, re.M):
            print(f"VERDICT_TARGET_NO_OUTPUT {name}: listed but the run printed no line of its own for it, so the gap is NOT_RUN")
            bad += 1
    print(f"verdict_targets violations={bad}")
    print("VERDICT_TARGETS_RED" if bad else "VERDICT_TARGETS_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
