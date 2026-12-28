#!/usr/bin/env python3
"""Tests for tools/check-return-route.py (rule 208).

Each arm builds a tiny DISPATCH table and, where it needs one, a grandfather file, then runs the
checker against them. The arms are the shapes the rule is about, not the current ledger:

  1 green   a returned row that names its tree and its integrator
  2 red     a returned row that names neither, and is not grandfathered
  3 green   the same row, grandfathered - counted, printed, and not red
  4 red     a grandfathered entry whose row has since been routed: the list must shrink
  5 red     a grandfathered entry whose row has left the ledger
  6 red     a words-only row with no reason tail
  7 green   a words-only row with a reason tail, counted and not routed
  8 green   a private landing is counted and not routed
  9 green   the emitted list, fed back as the grandfather file, is green
"""
import pathlib
import subprocess
import sys
import tempfile

CHECK = pathlib.Path(__file__).resolve().parent / "check-return-route.py"
# The ledger's own header, all 23 columns: the gate reads the acceptance cell (column 21) as well as the status,
# and a fixture that stops at 14 columns measures a KeyError, not the rule.
HEAD = "\t".join(["card", "lab", "dispatched_at", "packet_commit", "superseded_packet_commit", "status",
                  "verdict_source", "return_kind", "integrator", "target_tree", "landing_commit",
                  "landing_verified", "verified_at", "arms_present", "pin_update", "cleared_by", "cleared_at",
                  "clearance", "file_owner", "card_file", "acceptance", "not_run", "baseline"])


def row(card, status, integrator="", target_tree="", when="2026-12-20T10:00:00+0300"):
    cells = [card, "1ns", when, "", "", status, "", "", integrator, target_tree, "", "", "", "", "",
             "", "", "", "", "", "", "", ""]
    return "\t".join(cells)


def run(rows, grand=None, emit=False):
    d = tempfile.mkdtemp()
    disp = pathlib.Path(d) / "DISPATCH.tsv"
    disp.write_text(HEAD + "\n" + "\n".join(rows) + "\n")
    gf = pathlib.Path(d) / "GRAND.tsv"
    if grand is not None:
        gf.write_text("card\tdispatched_at\n" + "\n".join(grand) + "\n")
    args = [sys.executable, str(CHECK), "--dispatch", str(disp), "--grandfathered", str(gf)]
    if emit:
        args.append("--emit")
    r = subprocess.run(args, capture_output=True, text=True)
    return r.returncode, r.stdout


fails = []


def arm(n, name, want_rc, out_has, rc, out):
    ok = rc == want_rc and all(s in out for s in out_has)
    print(("ok   arm %d %s" % (n, name)) if ok else ("FAIL arm %d %s (rc=%d)\n%s" % (n, name, rc, out)))
    if not ok:
        fails.append(n)


rc, out = run([row("a-card", "returned-accepted, landed; ok", "the seat", "gor")])
arm(1, "a routed return is green", 0, ["new=0", "missing=0"], rc, out)

rc, out = run([row("b-card", "returned-unlanded awaiting-tree; nothing")])
arm(2, "an unrouted return is red", 1, ["RETURN_ROUTE_NEW b-card"], rc, out)

rc, out = run([row("b-card", "returned-unlanded awaiting-tree; nothing")],
              grand=["b-card\t2026-12-20T10:00:00+0300"])
arm(3, "a grandfathered row is counted, not red", 0, ["grandfathered=1", "new=0"], rc, out)

rc, out = run([row("c-card", "returned-unlanded awaiting-tree; now routed", "the seat", "gor")],
              grand=["c-card\t2026-12-20T10:00:00+0300"])
arm(4, "a grandfathered row that is now routed is stale", 1, ["RETURN_ROUTE_STALE c-card"], rc, out)

rc, out = run([row("d-card", "dispatched")], grand=["gone-card\t2026-12-20T10:00:00+0300"])
arm(5, "a grandfathered row that left the ledger is stale", 1, ["RETURN_ROUTE_STALE gone-card"], rc, out)

rc, out = run([row("e-card", "words-only")])
arm(6, "words-only with no reason is red", 1, ["WORDS_ONLY_NO_REASON e-card"], rc, out)

rc, out = run([row("f-card", "words-only awaiting-artifact")])
arm(7, "words-only with a reason is counted and green", 0, ["words_only=1", "missing=0"], rc, out)

rc, out = run([row("g-card", "returned-accepted, landed; landing target: private, held by the desk")])
arm(8, "a private landing is counted, not routed", 0, ["private_landing=1", "missing=0"], rc, out)

rows = [row("h-card", "returned-unlanded awaiting-tree; nothing")]
rc, emitted = run(rows, emit=True)
rc2, out2 = run(rows, grand=[l for l in emitted.strip().split("\n") if l.strip()])
arm(9, "the emitted list, fed back, is green", 0, ["grandfathered=1", "new=0"], rc2, out2)

print("RETURN_ROUTE_TEST fails=%d" % len(fails))
sys.exit(1 if fails else 0)
