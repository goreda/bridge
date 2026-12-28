#!/usr/bin/env python3
"""The proof for tools/check-accepted-has-a-writer.py: it must go red on both facts and green only on a whole row.

Three cases, each one a row the gate has to judge:
  1. the patch state with no patch in the packet          -> ACCEPTED_NO_PATCH
  2. a new accepted row with no writer                    -> ACCEPTED_NO_WRITER
  3. a new accepted row naming a writer and a landing seat -> ACCEPTED_WRITER_OK
and a fourth that is not a case but a guard: an old row (dispatched before the dating) is left alone and counted, not
passed.
"""
import importlib.util
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("gate", ROOT / "tools" / "check-accepted-has-a-writer.py")
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)

HEADER = ["card", "lab", "dispatched_at", "status", "acceptance", "integrator", "writer"]
NEW = "2026-12-28T09:00:00+0300"
OLD = "2026-12-20T18:24:00+0300"


def row(card, acceptance, integrator, writer, when=NEW):
    return [card, "in2", when, "unlanded", acceptance, integrator, writer]


def main():
    ok = True

    f, judged, older = gate.judge([HEADER, row("no-patch", "accepted-patch-pending-landing", "the middots seat", "desk")],
                                  HEADER, packets_root="/nonexistent")
    good = any(x.startswith("ACCEPTED_NO_PATCH no-patch") for x in f) and judged == 1 and older == 0
    print(("OK  " if good else "FAIL") + " case 1: the patch state with no patch in the packet -> %s" % (f[:1] or "nothing"))
    ok &= good

    f, judged, _ = gate.judge([HEADER, row("no-writer", "accepted-verdict-no-writer", "the middots seat", "-")],
                              HEADER, packets_root="/nonexistent")
    good = any(x.startswith("ACCEPTED_NO_WRITER no-writer") for x in f)
    print(("OK  " if good else "FAIL") + " case 2: a new accepted row with no writer -> %s" % (f[:1] or "nothing"))
    ok &= good

    f, judged, _ = gate.judge([HEADER, row("whole", "accepted-verdict-no-writer", "the middots seat", "the middots seat")],
                              HEADER, packets_root="/nonexistent")
    good = f == [] and judged == 1
    print(("OK  " if good else "FAIL") + " case 3: a new accepted row with both seats named -> %s" % (f[:1] or "no findings"))
    ok &= good

    f, judged, older = gate.judge([HEADER, row("old-row", "accepted-pending-landing", "-", "-", when=OLD)],
                                  HEADER, packets_root="/nonexistent")
    good = f == [] and judged == 0 and older == 1
    print(("OK  " if good else "FAIL") + " case 4: an old row is left alone and counted (judged=%d older=%d)" % (judged, older))
    ok &= good

    # case 5: the older cell carries the word and the newer one does not - the row is still accepted, and a gate
    # that reads only `acceptance` would wave it through.
    old_cell = [["card", "lab", "dispatched_at", "status", "acceptance", "integrator", "writer"],
                ["status-only", "in2", NEW, "accepted-pending-landing", "unrecorded", "the middots seat", "-"]]
    f, judged, _ = gate.judge(old_cell, old_cell[0], packets_root="/nonexistent")
    good = any(x.startswith("ACCEPTED_NO_WRITER status-only") for x in f) and judged == 1
    print(("OK  " if good else "FAIL") + " case 5: the word in the older cell alone is still accepted -> %s" % (f[:1] or "nothing"))
    ok &= good

    print("TEST_ACCEPTED_WRITER_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
