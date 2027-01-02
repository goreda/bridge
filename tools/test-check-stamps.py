#!/usr/bin/env python3
"""Two-way test for the stamps: a place and a re-point stay apart, and a writer that merges them goes red.

The mutant is built here, from this repository's own writer: two anchored replacements turn
tools/place-row.py into the regression it must never be again - a re-point that writes repointed_at into
placed_at, with the guard that would have refused it removed. tools/check-stamps.py has to catch the
ledger that writer produces. Without that direction the gate would only prove that a correct ledger reads
correct.

checks: a place stamps placed_at once; a re-point leaves placed_at alone and stamps repointed_at; the
mutant's ledger is refused with STAMP_SAME_INSTANT; a re-point before its placement is refused with
STAMP_ORDER; a second place and a second re-point are refused; an empty ledger is refused.
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
WRITER = os.path.join(HERE, "place-row.py")
CHECK = os.path.join(HERE, "check-stamps.py")
HEAD = "path\tsource repo@sha\tcard\tplaced_at\tpulled_at\tdeleted_at\tplacement\trepointed_at"
T1, T2, T0 = "2026-12-20T10:00:00+03:00", "2026-12-20T11:00:00+03:00", "2026-12-20T09:00:00+03:00"
fails = 0


def check(name, ok, out):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, (out or "").strip().splitlines()[-1:])))
    if not ok:
        fails += 1


def ledger(tmp, name="CROUPIER.tsv"):
    path = os.path.join(tmp, name)
    if not os.path.exists(path):
        open(path, "w", encoding="utf-8").write(HEAD + "\n")
    return path


def run(script, *args):
    p = subprocess.run([sys.executable, script] + list(args), capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def row(path, key="placed_at"):
    lines = open(path, encoding="utf-8").read().splitlines()
    head = lines[0].split("\t")
    cells = lines[1].split("\t")
    return cells[head.index(key)]


tmp = tempfile.mkdtemp()
try:
    # 1. a place writes placed_at once, and nothing else
    led = ledger(tmp)
    rc, out = run(WRITER, "--action", "place", "--path", "packets/x/c/SPEC.md",
                  "--source", "goreda/bridge@a", "--card", "c", "--now", T1, "--ledger", led)
    check("a place writes placed_at and leaves repointed_at empty",
          rc == 0 and row(led) == T1 and row(led, "repointed_at") == "", out)

    # 2. a re-point leaves placed_at alone and stamps repointed_at
    rc, out = run(WRITER, "--action", "repoint", "--path", "packets/x/c/SPEC.md",
                  "--source", "goreda/bridge@b", "--now", T2, "--ledger", led)
    check("a re-point keeps placed_at and writes repointed_at",
          rc == 0 and row(led) == T1 and row(led, "repointed_at") == T2, out)
    rc, out = run(CHECK, "--ledger", led)
    check("a placed then re-pointed row passes the stamp gate",
          rc == 0 and "STAMP_OK 1 row(s), 1 with repointed_at" in out, out)

    # 3. the mutant: a re-point that writes placed_at too, with the guard removed
    src = open(WRITER, encoding="utf-8").read()
    anchors = [
        ('    row[i["repointed_at"]] = when\n',
         '    row[i["repointed_at"]] = when\n    row[i["placed_at"]] = when\n'),
        ('    if row[i["placed_at"]] != placed_before:\n'
         '        print("STAMP_MOVED_PLACED %s: the re-point touched placed_at, which it never may" % a.path)\n'
         '        return 1\n',
         '    placed_before = row[i["placed_at"]]\n'),
    ]
    for old, new in anchors:
        if old not in src:
            check("the mutation anchor is still in tools/place-row.py", False, old)
            raise SystemExit(1)
        src = src.replace(old, new)
    mutant = os.path.join(tmp, "place-row-mutant.py")
    open(mutant, "w", encoding="utf-8").write(src)
    mled = ledger(tmp, "MUTANT.tsv")
    run(mutant, "--action", "place", "--path", "packets/x/c/SPEC.md",
        "--source", "goreda/bridge@a", "--card", "c", "--now", T1, "--ledger", mled)
    rc, out = run(mutant, "--action", "repoint", "--path", "packets/x/c/SPEC.md",
                  "--source", "goreda/bridge@b", "--now", T2, "--ledger", mled)
    check("the mutant really does move placed_at", rc == 0 and row(mled) == T2, out)
    rc, out = run(CHECK, "--ledger", mled)
    check("the stamp gate refuses the mutant's ledger",
          rc != 0 and "STAMP_SAME_INSTANT" in out, out)

    # 4. a re-point stamped before the placement is refused
    oled = ledger(tmp, "ORDER.tsv")
    run(WRITER, "--action", "place", "--path", "p", "--source", "goreda/bridge@a", "--card", "c",
        "--now", T1, "--ledger", oled)
    run(WRITER, "--action", "repoint", "--path", "p", "--source", "goreda/bridge@b", "--now", T0,
        "--ledger", oled)
    rc, out = run(CHECK, "--ledger", oled)
    check("a re-point before its placement is refused", rc != 0 and "STAMP_ORDER" in out, out)

    # 5. one row per file: no second place, and a second re-point has to be named
    rc, out = run(WRITER, "--action", "place", "--path", "packets/x/c/SPEC.md",
                  "--source", "goreda/bridge@c", "--card", "c", "--now", T2, "--ledger", led)
    check("a second place of the same path is refused", rc != 0 and "STAMP_ROW_EXISTS" in out, out)
    rc, out = run(WRITER, "--action", "repoint", "--path", "packets/x/c/SPEC.md",
                  "--source", "goreda/bridge@c", "--now", T2, "--ledger", led)
    check("a second re-point without --again is refused",
          rc != 0 and "STAMP_ALREADY_REPOINTED" in out, out)

    # 6. an empty ledger is a broken measurement, not a clean one
    eled = os.path.join(tmp, "EMPTY.tsv")
    open(eled, "w", encoding="utf-8").write(HEAD + "\n")
    rc, out = run(CHECK, "--ledger", eled)
    check("an empty ledger is refused", rc != 0 and "STAMP_EMPTY" in out, out)
    # 10. the ledger as it actually is: a DECLARATION block above the header. Until 2027-01-02 this gate read lines[0] as
    # the header, so it refused docs/CROUPIER.tsv itself with STAMP_NO_COLUMNS on every column it asked for - and a gate
    # that cannot open its ledger is not a green, it is a silence.
    dled = os.path.join(tmp, "DECLARED.tsv")
    with open(dled, "w", encoding="utf-8") as f:
        f.write("# DECLARATION, 2026-12-28, at the head of the ledger because it is a fact about the ledger.\n"
                "#\n"
                "# 6463 of this file's data rows carry a pin that resolves in no ref of a fresh clone.\n"
                "\n" + HEAD + "\n"
                "packets/x/c/SPEC.md\tgoreda/bridge@a\tc\t%s\t\t\t\t\n" % T1)
    rc, out = run(CHECK, "--ledger", dled)
    check("a DECLARATION block above the header is read, and its own comment lines are not rows",
          rc == 0 and "STAMP_NO_COLUMNS" not in out and "STAMP_UNPARSED" not in out and "STAMP_OK" in out, out)
finally:
    import shutil
    shutil.rmtree(tmp, ignore_errors=True)

print("checks=10 fails=%d" % fails)
if fails:
    print("SELFTEST_FAIL")
    sys.exit(1)
print("SELFTEST_OK")
