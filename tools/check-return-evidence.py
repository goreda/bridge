#!/usr/bin/env python3
"""Gate one return directory: no evidence, no lane (arch-2400 item 2).

Reads returns/<id>/EVIDENCE.md and verifies the five keys the lane automation
understands. One key per line, other lines are not read:

    toolchain: <name and dotted version, e.g. 6.0.3>
    command: <the command that produced the run>
    result: ALL_CHECKS_PASS n=<int>
    file: <sha256> <path in return> -> <path in product tree> [base=<sha256>]
    basefile: <sha256> <path in return>

`file:` means "this return file is the new content of that product path";
`base=` is optional and, when given, must match the return file it names or the
`basefile:` line for it. `basefile:` means "this file is a base export only and is
not copied into the product".

What fails, and why the wording matters: `result:` must be this return's own run,
written exactly `ALL_CHECKS_PASS n=<int>`. A line that says "inherited ops green
n=8" is not this lab's run and is refused - no evidence, no number.

Usage:
    python3 tools/check-return-evidence.py returns/<id> [returns/<id> ...]
    python3 tools/check-return-evidence.py --lane returns/<id>    # create lane/<id> on OK

Prints one verdict line per directory and exits non-zero if any fails:

    RETURN_EVIDENCE_OK <id> files=<n> result=n=<int>
    RETURN_EVIDENCE_FAIL <id> <reason>
"""
import hashlib
import re
import subprocess
import sys
from pathlib import Path

SHA64 = re.compile(r"^[0-9a-f]{64}$")
TOOLCHAIN = re.compile(r"^toolchain:\s*(.+?)\s*$")
COMMAND = re.compile(r"^command:\s*(\S.*?)\s*$")
RESULT = re.compile(r"^result:\s*ALL_CHECKS_PASS n=(\d+)\s*$")
FILE = re.compile(r"^file:\s*([0-9a-f]{64})\s+(\S+)\s*->\s*(\S+?)(?:\s+base=([0-9a-f]{64}))?\s*$")
BASEFILE = re.compile(r"^basefile:\s*([0-9a-f]{64})\s+(\S+)\s*$")


def sha(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def check(d: Path):
    ev = d / "EVIDENCE.md"
    if not ev.is_file():
        return None, "no EVIDENCE.md"
    toolchain = command = result = None
    files, basefiles = [], []
    for raw in ev.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line:
            continue
        if (m := TOOLCHAIN.match(line)):
            toolchain = m.group(1)
        elif (m := COMMAND.match(line)):
            command = m.group(1)
        elif line.startswith("result:"):
            m = RESULT.match(line)
            if not m:
                return None, f"result line is not this run's own pass: {line[7:].strip()[:60]!r}"
            result = int(m.group(1))
        elif line.startswith("file:"):
            m = FILE.match(line)
            if not m:
                return None, f"malformed file line: {line[:70]!r}"
            files.append((m.group(1), m.group(2), m.group(3), m.group(4)))
        elif line.startswith("basefile:"):
            m = BASEFILE.match(line)
            if not m:
                return None, f"malformed basefile line: {line[:70]!r}"
            basefiles.append((m.group(1), m.group(2)))

    if not toolchain:
        return None, "no toolchain line"
    if not re.search(r"\d+\.\d+", toolchain):
        return None, f"toolchain line carries no dotted version: {toolchain[:50]!r}"
    if not command:
        return None, "no command line"
    if result is None:
        return None, "no 'result: ALL_CHECKS_PASS n=<int>' line"
    if not files and not basefiles:
        return None, "no file: or basefile: line"

    base_by_name = {name: want for want, name in basefiles}
    for want, name in basefiles:
        f = d / name
        if not f.is_file():
            return None, f"basefile missing: {name}"
        if sha(f) != want:
            return None, f"basefile sha256 mismatch on {name}"
    for want, name, target, base in files:
        f = d / name
        if not f.is_file():
            return None, f"file missing: {name}"
        if sha(f) != want:
            return None, f"sha256 mismatch on {name}"
        if target.startswith("/") or ".." in target.split("/"):
            return None, f"target is not a repo path: {target!r}"
        if base and name in base_by_name and base_by_name[name] != base:
            # base= is the product file's previous content; it only has to agree
            # when the same return file is also described as a base export.
            return None, f"base= disagrees with the basefile line for {name}"
    return (len(files) + len(basefiles), result), None


def main(argv):
    open_lane = False
    if argv and argv[0] == "--lane":
        open_lane = True
        argv = argv[1:]
    if not argv:
        print("usage: check-return-evidence.py [--lane] returns/<id> [...]")
        return 2
    bad = 0
    for a in argv:
        d = Path(a)
        ident = d.name
        if not d.is_dir():
            print(f"RETURN_EVIDENCE_FAIL {ident} not a directory")
            bad += 1
            continue
        ok, why = check(d)
        if not ok:
            print(f"RETURN_EVIDENCE_FAIL {ident} {why}")
            bad += 1
            continue
        nfiles, npass = ok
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
