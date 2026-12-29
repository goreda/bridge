#!/usr/bin/env python3
"""The proof for tools/check-card-measured-at.py, in five cases.

A gate that refuses a missing label must also prove it stays quiet on the right card and on the old one: the whole
failure mode this rule answers is a seat treating an old measurement as current, and a gate that fires on everything
teaches a reader to skip it.
"""
import importlib.util
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("gate", ROOT / "tools" / "check-card-measured-at.py")
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


def card(root, stamp, spec_text, measured=None):
    d = pathlib.Path(root) / "packets" / stamp / "a-card"
    (d / "files").mkdir(parents=True, exist_ok=True)
    (d / "SPEC.md").write_text(spec_text)
    if measured is not None:
        (d / "files" / "measured-at.txt").write_text(measured)
    return str(d)


def main():
    ok = True
    tmp = tempfile.mkdtemp()
    try:
        new = card(tmp, "dia-20261228-0900", "The read is unguarded at the file the private assignment names, :266.\n")
        f, judged, older = gate.judge([new])
        good = any(x.startswith("CARD_NO_MEASURED_AT") for x in f) and judged == 1
        print(("OK  " if good else "FAIL") + " case 1: a new card citing a line with no measured-at -> %s" % (f[:1] or "nothing"))
        ok &= good

        same = card(tmp, "dia-20261228-0910", "Unguarded parse at :266.\n", measured="2026-12-28 09:10 +0300\n")
        f, judged, _ = gate.judge([same])
        good = f == [] and judged == 1
        print(("OK  " if good else "FAIL") + " case 2: the same card with a stamp -> %s" % (f[:1] or "no findings"))
        ok &= good

        bad = card(tmp, "dia-20261228-0920", "Unguarded parse at :266.\n", measured="yesterday\n")
        f, _, _ = gate.judge([bad])
        good = any(x.startswith("CARD_BAD_MEASURED_AT") for x in f)
        print(("OK  " if good else "FAIL") + " case 3: an unparseable stamp -> %s" % (f[:1] or "nothing"))
        ok &= good

        old = card(tmp, "dia-20261226-2053", "Unguarded parse at :266.\n")
        f, judged, older = gate.judge([old])
        good = f == [] and judged == 0 and older == 1
        print(("OK  " if good else "FAIL") + " case 4: an older card is left alone and counted (judged=%d older=%d)" % (judged, older))
        ok &= good

        prose = card(tmp, "dia-20261228-0940", "Unguarded parse at :266.\n",
                     measured="Measured 2026-12-29T13:00+03:00, in the desk's clone.\n")
        f, judged, _ = gate.judge([prose])
        good = f == [] and judged == 1
        print(("OK  " if good else "FAIL") + " case 6: a leading word before the moment is allowed -> %s" % (f[:1] or "no findings"))
        ok &= good

        short_zone = card(tmp, "dia-20261228-0945", "Unguarded parse at :266.\n", measured="2026-12-29 13:13 +03\n")
        f, judged, _ = gate.judge([short_zone])
        good = f == [] and judged == 1
        print(("OK  " if good else "FAIL") + " case 6b: an hours-only offset is a zone -> %s" % (f[:1] or "no findings"))
        ok &= good

        heading = card(tmp, "dia-20261228-0946", "Unguarded parse at :266.\n",
                       measured="# measured-at\n\nThis packet was cut 2026-12-29 18:45 +03.\n")
        f, judged, _ = gate.judge([heading])
        good = f == [] and judged == 1
        print(("OK  " if good else "FAIL") + " case 6c: a heading over the moment is allowed -> %s" % (f[:1] or "no findings"))
        ok &= good

        buried = card(tmp, "dia-20261228-0947", "Unguarded parse at :266.\n",
                      measured="one\ntwo\nthree\nfour\nfive\n2026-12-29 18:45 +03\n")
        f, _, _ = gate.judge([buried])
        good = any(x.startswith("CARD_BAD_MEASURED_AT") for x in f)
        print(("OK  " if good else "FAIL") + " case 6d: a moment past the fifth line is still red -> %s" % (f[:1] or "nothing"))
        ok &= good

        nozone = card(tmp, "dia-20261228-0950", "Unguarded parse at :266.\n", measured="2026-12-29 13:00\n")
        f, _, _ = gate.judge([nozone])
        good = any(x.startswith("CARD_BAD_MEASURED_AT") for x in f)
        print(("OK  " if good else "FAIL") + " case 7: a moment with no zone is still red -> %s" % (f[:1] or "nothing"))
        ok &= good

        quiet = card(tmp, "dia-20261228-0930", "The cleanup hands back what it could not remove.\n")
        f, judged, _ = gate.judge([quiet])
        good = f == [] and judged == 0
        print(("OK  " if good else "FAIL") + " case 5: a new card citing no line -> %s" % (f[:1] or "no findings"))
        ok &= good
        # Case 8 is the hole measured on 2026-12-29: --changed read the working tree, prepush runs after the commit, so
        # a committed card was never in scope. The proof needs a real repository with two commits, because the defect
        # is a property of git and not of this file.
        repo = tempfile.mkdtemp()

        def run(*a):
            return subprocess.run(["git", "-C", repo, "-c", "user.email=desk@example.invalid",
                                   "-c", "user.name=desk"] + list(a), capture_output=True, text=True)

        run("init", "-q")
        pathlib.Path(repo, "README.md").write_text("base\n")
        run("add", "-A")
        run("commit", "-qm", "base")
        base_sha = run("rev-parse", "HEAD").stdout.strip()
        card(repo, "dia-20261228-0950", "Unguarded parse at :266.\n")
        run("add", "-A")
        run("commit", "-qm", "a card, committed")
        clean = run("status", "--porcelain").stdout.strip() == ""
        here, had = os.getcwd(), os.environ.get("GATE_BASE_SHA")
        os.environ["GATE_BASE_SHA"] = base_sha
        os.chdir(repo)
        try:
            found = gate.changed_packets()
        finally:
            os.chdir(here)
        good = clean and any("dia-20261228-0950" in d for d in found)
        print(("OK  " if good else "FAIL")
              + " case 8: a card already committed is in the scope of --changed (clean tree=%s, found=%d)"
              % (clean, len(found)))
        ok &= good

        # Case 9: a base that does not resolve is refused, not read as an empty scope - the old read printed the same
        # line for an empty diff and for one it never made.
        os.environ["GATE_BASE_SHA"] = "0" * 40
        os.chdir(repo)
        try:
            gate.changed_packets()
            refused = False
        except gate.gatebase.BaseUnresolved:
            refused = True
        finally:
            os.chdir(here)
            if had is None:
                os.environ.pop("GATE_BASE_SHA", None)
            else:
                os.environ["GATE_BASE_SHA"] = had
            shutil.rmtree(repo, ignore_errors=True)
        print(("OK  " if refused else "FAIL") + " case 9: an unresolvable base refuses instead of measuring nothing")
        ok &= refused
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print("TEST_CARD_MEASURED_AT_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
