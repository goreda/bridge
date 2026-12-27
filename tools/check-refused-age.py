#!/usr/bin/env python3
"""check-refused-age.py - a refusal nobody answers becomes a finding when it is old enough.

    check-refused-age.py [--limit-hours N] [--ledger PATH] [--now ISO] [--full-run]

Reads refusals from stdin, one per line, tab separated:

    surface <TAB> packet <TAB> codes <TAB> reason

One row per packet, not one per missing piece: the question is how long a packet has been refused, not how many pieces
it lacks. `codes` is the set this run found, comma separated, and the row keeps the set it first saw so a finding can
say the missing pieces changed while the packet stayed refused.

A refusal is not an event, it is a state. The first time a packet is refused the clock starts, and it runs until the
packet is admitted or stops being judged. The age is kept outside the repository, in ~/.cache/bridge-refused.tsv, for
the reason the admission counter is: a file written inside the tree dirties the push that wrote it.

    age >= limit-hours   REFUSED_FINDING surface=.. packet=.. code=.. age_h=.. limit_h=.. synthetic=.. reason=..
    not in this run      REFUSED_CLEARED surface=.. packet=.. last_seen=.. refusals=..     (only with --full-run)

The limit is 12 hours, set by main on 2026-12-27 18:46. Exit 0 always: a finding is a status-line fact, not a red. The
refusal already reds its own gate, and a second red for being old would teach the reader that age is a different fault
instead of the same one left unanswered.

`synthetic` exists so a row written to prove the clock works can never pass for a real refusal. This tool prints the
column and never sets it; only a hand does.
"""
import os
import re
import sys
import time

LIMIT_HOURS = 12
LEDGER = os.path.join(os.path.expanduser("~"), ".cache", "bridge-refused.tsv")
COLS = ["surface", "packet", "codes", "first_codes", "first_seen", "last_seen", "refusals", "synthetic"]
STAMP = "%Y-%m-%dT%H:%M:%S"


def epoch(stamp):
    try:
        return time.mktime(time.strptime(stamp, STAMP))
    except (TypeError, ValueError):
        return None


def read_ledger(path):
    rows = {}
    try:
        text = open(path, encoding="utf-8").read()
    except OSError:
        return rows
    for line in text.splitlines():
        if not line.strip() or line.startswith("surface\t"):
            continue
        parts = line.split("\t")
        parts += [""] * (len(COLS) - len(parts))
        row = dict(zip(COLS, parts))
        if row["surface"] and row["packet"]:
            rows[(row["surface"], row["packet"])] = row
    return rows


def write_ledger(path, rows):
    d = os.path.dirname(path)
    if d and not os.path.isdir(d):
        os.makedirs(d, exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\t".join(COLS) + "\n")
        for key in sorted(rows):
            fh.write("\t".join(rows[key][c] for c in COLS) + "\n")


def main(argv):
    limit_hours = LIMIT_HOURS
    path = LEDGER
    now = time.strftime(STAMP, time.localtime())
    full_run = False
    i = 1
    while i < len(argv):
        a = argv[i]
        if a in ("--limit-hours", "--ledger", "--now") and i + 1 < len(argv):
            if a == "--limit-hours":
                limit_hours = float(argv[i + 1])
            elif a == "--ledger":
                path = argv[i + 1]
            else:
                now = argv[i + 1]
            i += 2
        elif a == "--full-run":
            full_run = True
            i += 1
        else:
            print("REFUSED_AGE_UNMEASURED argument this tool does not understand: %r" % a)
            return 2
    now_epoch = epoch(now)
    if now_epoch is None:
        print("REFUSED_AGE_UNMEASURED --now is not %s: %r" % (STAMP, now))
        return 2
    rows = read_ledger(path)
    seen = set()
    findings = []
    oldest = 0.0
    for line in sys.stdin.read().splitlines():
        if not line.strip():
            continue
        parts = line.split("\t") + ["", "", "", ""]
        surface, packet, code, reason = (p.strip() for p in parts[:4])
        if not surface or not packet:
            continue
        key = (surface, packet)
        seen.add(key)
        row = rows.get(key)
        if row is None:
            row = {"surface": surface, "packet": packet, "codes": code, "first_codes": code,
                   "first_seen": now, "last_seen": now, "refusals": "1", "synthetic": "0"}
            rows[key] = row
        else:
            row["last_seen"] = now
            row["codes"] = code or row["codes"]
            try:
                row["refusals"] = str(int(row["refusals"] or 0) + 1)
            except ValueError:
                row["refusals"] = "1"
        started = epoch(row["first_seen"])
        if started is None:
            print("REFUSED_AGE_UNMEASURED surface=%s packet=%s first_seen=%r" % (surface, packet, row["first_seen"]))
            continue
        age_h = (now_epoch - started) / 3600.0
        oldest = max(oldest, age_h)
        if age_h >= limit_hours:
            findings.append((age_h, surface, packet, row, reason))
    for age_h, surface, packet, row, reason in sorted(findings, reverse=True):
        was = ""
        if row["first_codes"] and row["first_codes"] != row["codes"]:
            was = " first_codes=%s" % row["first_codes"]
        print("REFUSED_FINDING surface=%s packet=%s codes=%s age_h=%.1f limit_h=%g refusals=%s synthetic=%s%s reason=%s"
              % (surface, packet, row["codes"], age_h, limit_hours, row["refusals"], row["synthetic"], was, reason))
    cleared = []
    if full_run:
        for key in sorted(rows):
            if key not in seen:
                cleared.append((key, rows.pop(key)))
        for (surface, packet), row in cleared:
            print("REFUSED_CLEARED surface=%s packet=%s last_seen=%s refusals=%s"
                  % (surface, packet, row["last_seen"], row["refusals"]))
    write_ledger(path, rows)
    print("REFUSED_AGE limit_h=%g refused=%d findings=%d cleared=%d oldest_h=%.1f ledger=%s"
          % (limit_hours, len(seen), len(findings), len(cleared), oldest, path))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
