#!/usr/bin/env python3
"""Rule 35 is shown refusing before it guards anything.

A gate that has never refused is not a gate. This builds a throwaway base repo and throwaway packets, then asks
check-card-shape.py about each: a compliant card passes; each of the three lines missing is named; a card cut before
2026-12-26 is grandfathered and COUNTED, not failed; a file, a station, a neighbour or a new-file claim the base
contradicts is refused; and a base snapshot that cannot be read is red rather than green.

Run: python3 tools/tests/test-check-card-shape-three-lines.py
"""
import hashlib
import importlib.util
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
_spec = importlib.util.spec_from_file_location("ccs", ROOT / "tools" / "check-card-shape.py")
ccs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ccs)

BASE_FILES = {
    "Package.swift": "// package\n",
    "Sources/GorAVPlaybackCore/Player.swift": "// the player\n",
    "Sources/GorAVSubtitles/Cue.swift": "// the cue\n",
}
PAYLOAD = b"print('check')\n"


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=True).stdout.strip()


def make_base(tmp):
    base = tmp / "base"
    for rel, text in BASE_FILES.items():
        path = base / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    git(base, "init", "-q")
    git(base, "-c", "user.name=t", "-c", "user.email=t@local", "add", "-A")
    git(base, "-c", "user.name=t", "-c", "user.email=t@local", "commit", "-q", "-m", "base")
    return base, git(base, "rev-parse", "HEAD")


def spec_text(sha, file_line, station_line, newfile_line, demand=None):
    demand = demand or ("Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers "
                        "a patch applicable to `goreda/gorav " + sha + "`, the acceptance tests named above, and one LEDGER row.")
    lines = ["# implement-a-card", "", "Project: gorav. Kind: change.", "Base: goreda/gorav " + sha, ""]
    for ln in (file_line, station_line, newfile_line):
        if ln is not None:
            lines.append(ln)
    lines += ["", "The ask, from the return that named it (01:00): do the thing.", "",
              "| what | value |", "| --- | --- |", "| the line that matters | `:12` the call |", "",
              "The scan scope, named: this packet.", "", "## What the change must do", "", "1. do the thing", "",
              "## What it must not break", "", "nothing that is green today", "", demand]
    return "\n".join(lines) + "\n"


def make_packet(tmp, stamp, card, text, sha):
    pdir = tmp / "packets" / stamp / card
    (pdir / "files").mkdir(parents=True)
    (pdir / "SPEC.md").write_text(text)
    (pdir / "files" / "check.py").write_bytes(PAYLOAD)
    header = "base_pin\tshipped\tkind\tbytes\tself_sha256\n"
    row = "goreda/gorav@%s:Sources/GorAVPlaybackCore/Player.swift\tfiles/check.py\tfile\t%d\t%s\n" % (
        sha, len(PAYLOAD), hashlib.sha256(PAYLOAD).hexdigest())
    (pdir / "files" / "pins.tsv").write_text(header + row)
    return pdir


def run(pdir):
    ccs.fails.clear()
    ccs.cards = 0
    ccs.grandfathered = 0
    ccs.check_packet(str(pdir))
    return list(ccs.fails), ccs.grandfathered


CASES = []


def case(name, fn):
    CASES.append((name, fn))


def main():
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="card35-"))
    base, sha = make_base(tmp)
    os.environ["CARD_BASE_REPOS"] = str(base)
    good = ("file: Sources/GorAVPlaybackCore/Player.swift",
            "station: GorAVPlaybackCore",
            "new file: no")
    results = []

    def check(name, pdir, want_fail_substr=None, want_grandfathered=None):
        fails, gf = run(pdir)
        text = " | ".join(reason for _card, reason in fails)
        ok = True
        detail = ""
        if want_fail_substr is None:
            if fails:
                ok, detail = False, "expected green, got: " + text
        else:
            if not any(want_fail_substr in reason for _c, reason in fails):
                ok, detail = False, "expected a fail carrying %r, got: %s" % (want_fail_substr, text or "no fail")
        if want_grandfathered is not None and gf != want_grandfathered:
            ok, detail = False, "grandfathered=%d, wanted %d" % (gf, want_grandfathered)
        results.append((name, ok, detail))
        print(("PASS " if ok else "FAIL ") + name + ("" if ok else ": " + detail))

    check("compliant card cut on the cutoff day is green",
          make_packet(tmp, "dia-20261226-0100", "implement-a-card", spec_text(sha, *good), sha))
    check("a card cut on the cutoff day with no station: is refused by name",
          make_packet(tmp, "dia-20261226-0100", "implement-b-card", spec_text(sha, good[0], None, good[2]), sha),
          want_fail_substr="carries no station:")
    check("a card cut on the cutoff day with none of the three is refused by all three names",
          make_packet(tmp, "dia-20261226-0100", "implement-c-card", spec_text(sha, None, None, None), sha),
          want_fail_substr="carries no file:, station:, new file:")
    check("a card cut the day before is grandfathered and counted, not failed",
          make_packet(tmp, "dia-20261225-2300", "implement-d-card", spec_text(sha, None, None, None), sha),
          want_grandfathered=1)
    check("a file: the base does not carry is refused with the base as the witness",
          make_packet(tmp, "dia-20261226-0100", "implement-e-card",
                      spec_text(sha, "file: Sources/GorAVPlaybackCore/Absent.swift", good[1], good[2]), sha),
          want_fail_substr="the base snapshot does not carry it")
    check("a station: that is not where the base puts the file is refused",
          make_packet(tmp, "dia-20261226-0100", "implement-f-card",
                      spec_text(sha, good[0], "station: GorAVSubtitles", good[2]), sha),
          want_fail_substr="puts Sources/GorAVPlaybackCore/Player.swift in the module GorAVPlaybackCore")
    check("new file: yes for a file the base already carries is refused",
          make_packet(tmp, "dia-20261226-0100", "implement-g-card",
                      spec_text(sha, good[0], good[1],
                                "new file: yes - the neighbour is Sources/GorAVSubtitles/Cue.swift"), sha),
          want_fail_substr="already carries")
    check("new file: yes naming a neighbour the base lacks is refused",
          make_packet(tmp, "dia-20261226-0100", "implement-h-card",
                      spec_text(sha, "file: Sources/GorAVPlaybackCore/Fresh.swift", good[1],
                                "new file: yes - the neighbour is Sources/GorAVPlaybackCore/Gone.swift"), sha),
          want_fail_substr="names neighbour")
    check("new file: that answers neither no nor yes is refused",
          make_packet(tmp, "dia-20261226-0100", "implement-i-card",
                      spec_text(sha, good[0], good[1], "new file: maybe"), sha),
          want_fail_substr="it is no, or yes")
    check("a station: that carries a path instead of the module name is refused",
          make_packet(tmp, "dia-20261226-0100", "implement-k-card",
                      spec_text(sha, good[0], "station: Sources/GorAVPlaybackCore", good[2]), sha),
          want_fail_substr="a path; the card carries the module name")
    bogus = "0" * 40
    empty = tmp / "empty-base"
    empty.mkdir()
    os.environ["CARD_BASE_REPOS"] = str(empty)
    check("a base snapshot that cannot be read is red, never green",
          make_packet(tmp, "dia-20261226-0100", "implement-j-card", spec_text(bogus, *good), bogus),
          want_fail_substr="base snapshot could not be read")
    os.environ["CARD_BASE_REPOS"] = str(base)

    shutil.rmtree(tmp, ignore_errors=True)
    bad = [r for r in results if not r[1]]
    print("THREE_LINES_TEST %s %d/%d" % ("PASS" if not bad else "FAIL", len(results) - len(bad), len(results)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
