#!/usr/bin/env python3
"""A cut packet must be runnable: a new packet directory with no run.sh measures nothing.

A packet that carries a task and no way to run it looks like work and is not: today one such packet was cut, named for a
gate that proves it can fail, with no run of its own. This refuses that at the push, naming the packet, rather than
leaving it for the lab to discover.

Usage: check-cut-packet-runnable.py [--changed]
"""
import os
import subprocess
import sys
import pathlib
import gate_line
import gatebase


def changed_packet_dirs():
    base = subprocess.run(["git", "merge-base", "HEAD", "origin/main"], capture_output=True, text=True).stdout.strip()
    if not base:
        base = "HEAD~1"
    r = subprocess.run(["git", "diff", "--name-only", "--diff-filter=A", base, "HEAD"],
                       capture_output=True, text=True)
    dirs = set()
    for line in r.stdout.split("\n"):
        p = line.strip()
        if p.startswith("packets/dia-") and p.count("/") >= 2:
            dirs.add("/".join(p.split("/")[:3]))
    return sorted(dirs)


BASELINE = pathlib.Path(__file__).with_name("cut-packet-runnable-baseline.txt")


BASELINE_FROZEN_AT = 8  # the eight older task packets; the list may shrink, never grow


def baseline():
    if not BASELINE.exists():
        return set()
    out = set()
    for line in BASELINE.read_text(encoding="utf-8").split("\n"):
        line = line.strip()
        if not line or line.startswith("#") or line.startswith("dir\t"):
            continue
        out.add(line.split("\t")[0])
    return out


def main(argv):
    # A gate that cannot be shown to fail is not a gate. The test injects the directories it wants measured.
    injected = os.environ.get("CUT_PACKET_RUNNABLE_DIRS")
    dirs = [d for d in injected.split(":") if d] if injected else changed_packet_dirs()
    if len(baseline()) > BASELINE_FROZEN_AT:
        print("CUT_PACKET_RUNNABLE_RED the baseline holds %d entries, frozen at %d: a new packet must carry "
              "runnable=no reason= rather than a line here, or the list becomes a second exception book"
              % (len(baseline()), BASELINE_FROZEN_AT))
        return 1
    bad = []
    excused = []
    for d in dirs:
        root = pathlib.Path(d)
        if not root.is_dir():
            continue
        # A packet cut before the rule is not a new cut, and today's touch is not today's birth (main, 2026-12-29):
        # adding a MANIFEST.tsv to a card cut on 10 December made this gate ask it for a run.sh it never had to carry.
        # The card's own batch date decides, the excuse is printed BY NAME, and the helper is shared with every other
        # gate that asks the same "was this newly cut" question (gatebase.cut_date).
        if not gatebase.is_new_cut(d):
            excused.append(d)
            continue
        if (root / "run.sh").exists():
            continue
        # A task packet is a legitimate shape: the desk cuts the task and the lab writes the build. It is not a packet
        # that pretends to be runnable, and the queue already names that state. What it may not do is stay silent about
        # which of the two it is.
        declared = ""
        for name in ("LANDING.txt", "MANIFEST.tsv", "TASK.md"):
            f = root / name
            if f.exists():
                declared += f.read_text(encoding="utf-8", errors="replace")
        if "runnable=no reason=" not in declared and d not in baseline():
            bad.append(d)
    for d in excused:
        print("CUT_PACKET_RUNNABLE_BASELINED_BY_DATE %s: cut %s, before %s when the rule came in, so this gate did not "
              "ask it for a run.sh" % (d, gatebase.cut_date(d), gatebase.CUT_RULE_FROM))
    if bad:
        for d in bad:
            print("CUT_PACKET_RUNNABLE_RED %s has no run.sh, so the packet measures nothing" % d)
        return 1
    if not dirs:
        print(gate_line.nothing("CUT_PACKET_RUNNABLE", "no new packet directory in this run's diff",
                                packets=0, judged=0))
        return 0
    print(gate_line.ok("CUT_PACKET_RUNNABLE", len(dirs), unit="packets"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
