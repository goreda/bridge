#!/usr/bin/env python3
"""Gate one return directory: no evidence, no lane (arch-2400 item 2).

Two shapes of evidence reach this bridge, and this gate reads both through
`tools/return_evidence.py` - one reader, so the gate and the feed's `claimed`
counter cannot disagree about what a return carries.

  1. `EVIDENCE.md`, the five key lines the lane automation understands:

        toolchain: <name and dotted version, e.g. 6.0.3>
        command: <the command that produced the run>
        result: ALL_CHECKS_PASS n=<int>
        file: <sha256> <path in return> -> <path in product tree> [base=<sha256>]
        basefile: <sha256> <path in return>

     `file:` means "this return file is the new content of that product path";
     `base=` is optional and, when given, must match the return file it names or
     the `basefile:` line for it. `basefile:` means "this file is a base export
     only and is not copied into the product". Every sha256 is verified here.

  2. Plain text: a line in the lab's own return that carries a toolchain with a
     dotted version, the run (a clock, a command, `run.sh`, `swift run`,
     `launcher`...) and a result (`exit <int>`, `rc=<int>`, `ALL_CHECKS_PASS
     n=<int>`, `CHECKS_FAILED n=<int>`). This is the shape the 1ns lane actually
     writes: `RETURN.md` in prose. A desk note quoting a toolchain, a line that
     says `inherited`, and a bare `NOT_RUN` are refused.

What fails, and why the wording matters: `result:` must be this return's own run,
written exactly `ALL_CHECKS_PASS n=<int>`. A line that says "inherited ops green
n=8" is not this lab's run and is refused - no evidence, no number.

A plain-text record is evidence of a run and NOT evidence of files: it carries no
`file:` lines and no sha256 this gate can verify, so it never opens a lane. That
is the one asymmetry here, and it is stated rather than papered over: pass
`--plain` to accept a plain-text record as evidence (exit 0), and `--lane` still
refuses to open a lane for it.

Usage:
    python3 tools/check-return-evidence.py returns/<id> [returns/<id> ...]
    python3 tools/check-return-evidence.py --plain returns/<id>   # prose counts as evidence
    python3 tools/check-return-evidence.py --lane returns/<id>    # create lane/<id> on key-line OK

Prints one verdict line per directory and exits non-zero if any fails:

    RETURN_EVIDENCE_OK <id> files=<n> result=n=<int>
    RETURN_EVIDENCE_PLAIN <id> toolchain=<t> run=<c> result=<verdict> source=<file>
    RETURN_EVIDENCE_FAIL <id> <reason>
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import return_evidence  # noqa: E402


def check(d):
    """(kind, detail) where kind is 'key-lines', 'plain-text' or None."""
    rec = return_evidence.read(d)
    if rec["form"] == "key-lines":
        if rec["why"]:
            return None, rec["why"]
        bad = return_evidence.check_files(d, rec)
        if bad:
            return None, bad
        return "key-lines", (len(rec["files"]) + len(rec["basefiles"]), rec["n"])
    if rec["form"] == "plain-text":
        return "plain-text", (rec["toolchain"], rec["command"] or "-", rec["verdict"], rec["source"])
    return None, "no EVIDENCE.md and no run record in the return's own files"


def main(argv):
    open_lane = "--lane" in argv
    accept_plain = "--plain" in argv
    # An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
    # directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
    # would run the whole-tree mode in silence. A gate that reports success about an argument it never
    # understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
    _known = {'--plain', '--lane'}
    _unknown = [a for a in argv if a.startswith("--") and a.split("=")[0] not in _known]
    if _unknown:
        print("BAD_ARG %s: this gate does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
        sys.exit(2)
    args = [a for a in argv if not a.startswith("--")]
    if not args:
        print("usage: check-return-evidence.py [--lane] [--plain] returns/<id> [...]")
        return 2
    bad = 0
    for a in args:
        ident = os.path.basename(os.path.normpath(a))
        if not os.path.isdir(a):
            print(f"RETURN_EVIDENCE_FAIL {ident} not a directory")
            bad += 1
            continue
        kind, detail = check(a)
        if kind is None:
            print(f"RETURN_EVIDENCE_FAIL {ident} {detail}")
            bad += 1
            continue
        if kind == "plain-text":
            toolchain, run, verdict, source = detail
            print(f"RETURN_EVIDENCE_PLAIN {ident} toolchain={toolchain} run={run} "
                  f"result={verdict} source={source}")
            if open_lane:
                print(f"LANE_REFUSED {ident} plain-text evidence carries no file: lines to verify")
            if not accept_plain:
                bad += 1
            continue
        nfiles, npass = detail
        print(f"RETURN_EVIDENCE_OK {ident} files={nfiles} result=n={npass}")
        if open_lane:
            lane = f"lane/{ident}"
            r = subprocess.run(["git", "rev-parse", "--verify", "--quiet", lane],
                               capture_output=True, text=True)
            if r.returncode == 0:
                print(f"LANE_EXISTS {lane}")
            else:
                r = subprocess.run(["git", "branch", lane], capture_output=True, text=True)
                print(f"LANE_OPENED {lane}" if r.returncode == 0
                      else f"LANE_FAIL {lane} {r.stderr.strip()[:80]}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
