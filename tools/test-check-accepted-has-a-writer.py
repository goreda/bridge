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
import os
import pathlib
import subprocess
import sys
import tempfile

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

    # case 6, the exit-state arm (main, 2026-12-28 16:23): an empty ledger is NOT-JUDGED, and it must say so with 77
    # rather than 1, because 1 read as "the rule was broken" when nothing had been judged. Case 7 is the negative arm
    # beside it: a ledger that carries a violating row must still exit 1, so 77 cannot become a quiet way out.
    tmp = tempfile.mkdtemp()
    os.makedirs(os.path.join(tmp, 'docs'), exist_ok=True)
    ledger = os.path.join(tmp, 'docs', 'DISPATCH.tsv')
    open(ledger, 'w').close()
    p = subprocess.run([sys.executable, str(ROOT / 'tools' / 'check-accepted-has-a-writer.py')],
                       capture_output=True, text=True, cwd=tmp)
    good = p.returncode == 77 and 'judged=0' in p.stdout and 'exit=77' in p.stdout
    print(("OK  " if good else "FAIL") + " case 6: an empty ledger is not-judged, exit=77 -> rc=%d %s"
          % (p.returncode, (p.stdout.strip().splitlines() or [''])[-1][:90]))
    ok &= good
    with open(ledger, 'w') as fh:
        fh.write('\t'.join(HEADER) + '\n' + '\t'.join(row('no-writer', 'accepted-verdict-no-writer', 'the middots seat', '-')) + '\n')
    p = subprocess.run([sys.executable, str(ROOT / 'tools' / 'check-accepted-has-a-writer.py')],
                       capture_output=True, text=True, cwd=tmp)
    good = p.returncode == 1 and 'ACCEPTED_NO_WRITER' in p.stdout
    print(("OK  " if good else "FAIL") + " case 7: a violating row still exits 1 -> rc=%d" % p.returncode)
    ok &= good

    print("TEST_ACCEPTED_WRITER_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
