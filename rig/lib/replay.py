#!/usr/bin/env python3
"""replay.py - compare a recording against a Linux producer's stream, event by event.

A recording is a stream of schema-v1 records (rig/SCHEMA.md): the ordered observable events one Mac
run emitted. A producer is any command that prints records of the same shape for the same input on
Linux. This compares the two and names the FIRST divergence by event index and by field - never a
score, never a percentage.

  rig replay <recording.jsonl> --producer "cmd ..."
  rig replay <recording.jsonl> --producer "cmd ..." --selfcheck

Alignment: records are paired in stream order, and a pair must agree on `surface` and `input`; the
first pair that does not is itself a divergence (event identity, not value). Values are compared on
`observed.value` and `observed.unit`. Timestamps are recorded and never compared.

Exit: 0 identical, 1 divergence (or producer failure), 2 no producer records for a recorded surface
(GAP - never green).

Boundary: the producer speaks from our code on Linux with stubbed platform surfaces; it is not
Apple's behaviour, and an identical replay proves only that our code reproduces what was recorded.
"""
from __future__ import annotations

import argparse
import json
import shlex
import subprocess
import sys

BOUNDARY = ("the producer speaks from our code on Linux with stubbed platform surfaces; "
            "an identical replay proves only that our code reproduces what was recorded")


def load(path):
    rows = []
    with open(path) as fh:
        for line in fh:
            line = line.strip()
            if line:
                rows.append(json.loads(line))
    return rows


def key(rec):
    return (rec.get("surface"), json.dumps(rec.get("input"), sort_keys=True))


def diff(recorded, replayed):
    """Returns (state, index, detail). state: identical | divergence | gap."""
    if not replayed:
        return "gap", 0, "producer emitted no records"
    n = min(len(recorded), len(replayed))
    for i in range(n):
        r, p = recorded[i], replayed[i]
        if key(r) != key(p):
            return ("divergence", i,
                    "event identity: recorded surface=%r input=%r, replayed surface=%r input=%r"
                    % (r.get("surface"), r.get("input"), p.get("surface"), p.get("input")))
        for field in ("observed.value", "observed.unit"):
            a = (r.get("observed") or {}).get(field.split(".")[1])
            b = (p.get("observed") or {}).get(field.split(".")[1])
            if a != b:
                return ("divergence", i,
                        "field %s: recorded %r, replayed %r (surface %s, source %s)"
                        % (field, a, b, r.get("surface"), r.get("source")))
    if len(recorded) != len(replayed):
        return ("divergence", n,
                "stream length: recorded %d records, replayed %d" % (len(recorded), len(replayed)))
    return "identical", 0, ""


def main(argv=None):
    ap = argparse.ArgumentParser(prog="rig replay", description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("recording")
    ap.add_argument("--producer", required=True, help="command that prints schema-v1 records")
    ap.add_argument("--selfcheck", action="store_true",
                    help="mutate one recorded value and require the differ to catch it")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)

    recorded = load(a.recording)
    if not recorded:
        print("rig replay: recording is empty")
        return 2

    proc = subprocess.run(shlex.split(a.producer), capture_output=True, text=True)
    if proc.returncode != 0:
        print("rig replay: producer failed rc=%d: %s" % (proc.returncode, proc.stderr.strip()[:300]))
        return 1
    replayed = [json.loads(l) for l in proc.stdout.splitlines() if l.strip()]

    state, idx, detail = diff(recorded, replayed)
    out = {"state": state, "events": len(recorded), "replayed": len(replayed),
           "first_divergence_index": idx if state == "divergence" else None,
           "detail": detail, "boundary": BOUNDARY}
    if a.json:
        print(json.dumps(out, indent=2))
    else:
        if state == "identical":
            print("rig replay: identical %d events (0 divergences)" % len(recorded))
        elif state == "gap":
            print("rig replay: GAP - %s (not green)" % detail)
        else:
            print("rig replay: DIVERGENCE at event %d - %s" % (idx, detail))
        print("rig replay: boundary: %s" % BOUNDARY)

    if a.selfcheck:
        # The gate must be able to go red. Mutate one value in the recording and require the same
        # differ to name it; a differ that cannot be made to diverge is not a gate.
        mutated = json.loads(json.dumps(recorded))
        target = None
        for i, rec in enumerate(mutated):
            if isinstance((rec.get("observed") or {}).get("value"), (int, float)):
                rec["observed"]["value"] = rec["observed"]["value"] + 1
                target = i
                break
        if target is None:
            print("rig replay: selfcheck FAILED - no numeric value in the recording to mutate")
            return 1
        s2, i2, d2 = diff(mutated, replayed)
        if s2 == "divergence" and i2 == target:
            print("rig replay: selfcheck ok - mutation of event %d caught by field compare" % target)
            return 0 if state == "identical" else 1
        print("rig replay: selfcheck FAILED - mutation at event %d not caught (state=%s index=%d)"
              % (target, s2, i2))
        return 1
    return {"identical": 0, "divergence": 1, "gap": 2}[state]


if __name__ == "__main__":
    sys.exit(main())
