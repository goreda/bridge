#!/usr/bin/env python3
"""Prove place-row.py refuses an input that would break the table, instead of writing it.

The case that produced this test: on 2026-12-23 12:23 the desk built a row's source with
`git rev-parse HEAD -- <path>`, which prints the commit, then `--`, then the path. The newlines went
into the ledger, it gained two lines, and the next re-point of that path read two rows for a path that
had one - STAMP_TWO_ROWS - and then accepted the identical command a minute later once the file had
been restored. The refusal counted the file correctly and the tool had taken a broken value without
looking at it, so these cases hold the input to the table's own shape:

  1. the exact 2026-12-23 source (commit, `--`, path, with the line breaks in it) is refused with
     STAMP_BAD_VALUE and the ledger is byte-identical afterwards;
  2. after that refusal the path it named still has exactly one row, so the next re-point is not
     refused for a row this tool wrote;
  3. a path carrying a tab is refused, and a card carrying a newline is refused;
  4. the control: a clean re-point of the same row still works, leaves placed_at alone and writes
     repointed_at, so the guard does not refuse the work it is there to allow;
  5. a ledger row with more cells than the header is refused with STAMP_BAD_LEDGER and nothing is
     written, because a table that already holds a broken field is not one to write into;
  6. a ledger carrying a DECLARATION block above its header - which is what docs/CROUPIER.tsv is, since
     2026-12-28 - is read, the block survives byte for byte, and a row is placed under it. Before this arm
     the tool refused its own ledger with "has no path, source repo@sha, ... column", and the writer would
     have dropped the block.
"""
import os
import shutil
import subprocess
import sys
import tempfile

TOOL = os.path.abspath(__file__).replace("test-place-row.py", "place-row.py")
HEAD = "path\tsource repo@sha\tcard\tplaced_at\tpulled_at\tdeleted_at\tplacement\trepointed_at\n"
CARD = "implement-a-tests-job-prints-its-own-totals"
SPEC = "packets/dia-20261223-0853/%s/SPEC.md" % CARD
MANIFEST = "packets/dia-20261223-0853/%s/MANIFEST.tsv" % CARD
SHA = "4c4b91d53fdf1f9860e3fb15dd1133c3e8e15c45"
NEW_SHA = "74f9b7a463e2da9ec2f89366f278bc23f9dd34d1"


def ledger(tmp):
    path = os.path.join(tmp, "CROUPIER.tsv")
    with open(path, "w", encoding="utf-8") as f:
        f.write(HEAD)
        f.write("%s\tgoreda/bridge@%s\t%s\t2026-12-23T09:03:32+03:00\t\t\t\t\n" % (MANIFEST, SHA, CARD))
        f.write("%s\tgoreda/bridge@%s\t%s\t2026-12-23T09:03:32+03:00\t\t\t\t\n" % (SPEC, SHA, CARD))
    return path


def run(args):
    p = subprocess.run([sys.executable, TOOL] + args, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr)


def rows_for(path, want):
    with open(path, encoding="utf-8") as f:
        return [ln for ln in f.read().splitlines()[1:] if ln.split("\t")[0] == want]


def main():
    tmp = tempfile.mkdtemp(prefix="place-row-")
    bad = 0
    try:
        # 1 and 2: the source the desk actually passed on 2026-12-23.
        path = ledger(tmp)
        before = open(path, "rb").read()
        source = "goreda/bridge@%s\n--\n%s" % ("3b930bdc1386612d520462bbe7cc52ef7a34935a", SPEC)
        rc, out = run(["--action", "repoint", "--path", MANIFEST, "--source", source, "--ledger", path])
        ok1 = rc == 1 and "STAMP_BAD_VALUE" in out and "newline" in out
        ok2 = open(path, "rb").read() == before
        print("a source carrying the line breaks git rev-parse prints   rc=%d refused=%s untouched=%s %s"
              % (rc, "STAMP_BAD_VALUE" in out, ok2, "ok" if ok1 and ok2 else "FAIL"))
        bad += 0 if ok1 and ok2 else 1

        rc, out = run(["--action", "repoint", "--path", SPEC, "--source", "goreda/bridge@" + NEW_SHA,
                       "--ledger", path])
        ok = rc == 0 and len(rows_for(path, SPEC)) == 1 and "STAMP_REPOINTED" in out
        print("the path it named still has one row to re-point          rc=%d rows=%d %s"
              % (rc, len(rows_for(path, SPEC)), "ok" if ok else "FAIL"))
        bad += 0 if ok else 1

        # 3: a tab in the path, a newline in the card.
        path = ledger(tmp)
        before = open(path, "rb").read()
        rc, out = run(["--action", "place", "--path", "packets/x\ty.md", "--source", "goreda/bridge@" + NEW_SHA,
                       "--card", CARD, "--ledger", path])
        ok1 = rc == 1 and "STAMP_BAD_VALUE --path" in out
        rc2, out2 = run(["--action", "place", "--path", "packets/x/y.md", "--source", "goreda/bridge@" + NEW_SHA,
                         "--card", CARD + "\nsecond line", "--ledger", path])
        ok2 = rc2 == 1 and "STAMP_BAD_VALUE --card" in out2
        ok3 = open(path, "rb").read() == before
        print("a tab in the path and a newline in the card are refused rc=%d/%d untouched=%s %s"
              % (rc, rc2, ok3, "ok" if ok1 and ok2 and ok3 else "FAIL"))
        bad += 0 if ok1 and ok2 and ok3 else 1

        # 4: the control - a clean re-point still writes, and placed_at never moves.
        path = ledger(tmp)
        rc, out = run(["--action", "repoint", "--path", MANIFEST, "--source", "goreda/bridge@" + NEW_SHA,
                       "--ledger", path, "--now", "2026-12-24T12:00:00+03:00"])
        row = rows_for(path, MANIFEST)[0].split("\t")
        ok = (rc == 0 and row[1] == "goreda/bridge@" + NEW_SHA
              and row[3] == "2026-12-23T09:03:32+03:00" and row[7] == "2026-12-24T12:00:00+03:00")
        print("a clean re-point writes and leaves placed_at alone     rc=%d %s"
              % (rc, "ok" if ok else "FAIL"))
        bad += 0 if ok else 1

        # 5: a row with more cells than the header is a broken field, not a row.
        path = os.path.join(tmp, "broken.tsv")
        with open(path, "w", encoding="utf-8") as f:
            f.write(HEAD)
            f.write("%s\tgoreda/bridge@%s\t%s\t2026-12-23T09:03:32+03:00\t\t\t\t\textra\n" % (MANIFEST, SHA, CARD))
        before = open(path, "rb").read()
        rc, out = run(["--action", "repoint", "--path", MANIFEST, "--source", "goreda/bridge@" + NEW_SHA,
                       "--ledger", path])
        ok = rc == 1 and "STAMP_BAD_LEDGER" in out and "line 2 has 9 fields" in out \
            and open(path, "rb").read() == before
        print("a ledger row with more cells than the header is refused rc=%d untouched=%s %s"
              % (rc, open(path, "rb").read() == before, "ok" if ok else "FAIL"))
        bad += 0 if ok else 1

        # 6: the ledger as it actually is - a DECLARATION block above the header, added 2026-12-28.
        path = os.path.join(tmp, "declared.tsv")
        block = ("# DECLARATION, 2026-12-28, at the head of the ledger because it is a fact about the ledger.\n"
                 "#\n"
                 "# 6463 of this file's data rows carry a pin that resolves in no ref of a fresh clone.\n"
                 "\n")
        with open(path, "w", encoding="utf-8") as f:
            f.write(block)
            f.write(HEAD)
            f.write("%s\tgoreda/bridge@%s\t%s\t2026-12-23T09:03:32+03:00\t\t\t\t\n" % (MANIFEST, SHA, CARD))
        rc, out = run(["--action", "place", "--path", SPEC, "--source", "goreda/bridge@" + NEW_SHA,
                       "--card", CARD, "--ledger", path])
        after = open(path, encoding="utf-8").read()
        ok = rc == 0 and "STAMP_PLACED" in out and after.startswith(block) and len(rows_for(path, SPEC)) == 1
        print("a DECLARATION block above the header is kept and a row is placed under it rc=%d kept=%s rows=%d %s"
              % (rc, after.startswith(block), len(rows_for(path, SPEC)), "ok" if ok else "FAIL"))
        bad += 0 if ok else 1
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print("FAILURES: %d" % bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
