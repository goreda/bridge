#!/usr/bin/env python3
"""Read a return's own evidence, in either of the two shapes a lab actually uses.

The bridge has two readers of the same fact and they disagreed:

  * `tools/check-return-evidence.py` (the gate, arch-2400 item 2) reads
    `returns/<id>/EVIDENCE.md` and its five key lines - `toolchain:`, `command:`,
    `result: ALL_CHECKS_PASS n=<int>`, `file:`, `basefile:`.
  * `docs/feed/feed.py` counts `claimed` from a `^toolchain:` line in the return's
    text. The 1ns lane writes `RETURN.md` as prose - toolchain, command and result
    inside one sentence - so `claimed` stayed 0 for 255 real returns while the
    lane was in fact returning work every round.

This module is the one reader both use. It returns the same record from either
shape, and it never invents a number:

  form        "key-lines" (EVIDENCE.md), "plain-text" (a run record in prose), or None
  toolchain   the name and dotted version the return states, or None
  command     the command (or the named runner) the return says it ran, or None
  verdict     "pass" | "fail" | "not-run" | None
  n           the check count when the return states one, else None
  source      the file the record was read from
  has_run     True only when toolchain, command and a pass/fail verdict are all present

What a plain-text record must carry, all on one line, or it is not a record:

  * a toolchain with a dotted version - `Swift 6.0.3`, `swiftc 6.0.3`, `Xcode 16.2`;
  * a result - `ALL_CHECKS_PASS n=<int>`, `CHECKS_FAILED n=<int>`, `exit <int>`, `rc=<int>`;
  * the run itself - a clock time, a backticked command, `run.sh`, `swift run`,
    `swift build`, `swift test`, `swiftc`, `xcodebuild`, `launcher` or `runner`.

Three exclusions, each measured rather than guessed:

  * a line that says `inherited` is another seat's run, and the gate already
    refuses it ("no evidence, no number") - kept refused here;
  * the desk's own files (`DESK-*`, `FILING-NOTE*`, `ANSWER-*`) are commentary
    about a return, not the return - a desk note quoting a toolchain is not a run;
  * a bare `NOT_RUN` with no exit code is not a run at all.

Usage:
    python3 tools/return_evidence.py returns/<id> [returns/<id> ...]
    python3 tools/return_evidence.py --json returns/<id>
"""
import hashlib
import json
import os
import re
import sys
from pathlib import Path

SHA64 = re.compile(r"^[0-9a-f]{64}$")
TOOLCHAIN = re.compile(r"^toolchain:\s*(.+?)\s*$")
COMMAND = re.compile(r"^command:\s*(\S.*?)\s*$")
RESULT = re.compile(r"^result:\s*ALL_CHECKS_PASS n=(\d+)\s*$")
FILE = re.compile(r"^file:\s*([0-9a-f]{64})\s+(\S+)\s*->\s+(\S+?)(?:\s+base=([0-9a-f]{64}))?\s*$")
BASEFILE = re.compile(r"^basefile:\s*([0-9a-f]{64})\s+(\S+)\s*$")

PROSE_TOOLCHAIN = re.compile(r"\b(Swift|swiftc|Xcode|clang)\s+v?(\d+\.\d+(?:\.\d+)?)")
PROSE_EXIT = re.compile(r"\bexit(?:ed)?\s*(?:code\s*)?[=:]?\s*(\d+)\b", re.I)
PROSE_RC = re.compile(r"\brc\s*[=:]\s*(\d+)\b", re.I)
PROSE_PASS = re.compile(r"ALL_CHECKS_PASS\s+n=(\d+)")
PROSE_FAILED = re.compile(r"(?:ALL_)?CHECKS_FAILED\s+n=(\d+)")
PROSE_CLOCK = re.compile(r"\b\d{2}:\d{2}(?::\d{2})?\b")
PROSE_COMMAND = re.compile(
    r"\b(run\.sh|swift\s+run|swift\s+build|swift\s+test|swiftc|xcodebuild)\b", re.I)
PROSE_INHERITED = re.compile(r"\binherited\b", re.I)
PROSE_EXPECTED = re.compile(r"\bexpected\b|the test prints|the card says", re.I)
# A line that reports the desk's own run is not the lab's run: `1ns-219`'s README carries
# "REVISION 2 (desk run 2026-12-11 00:45, 30 PASS 3 FAIL rc=1)" and counting it would claim a card
# on the desk's measurement. Same rule the gate already applies to `inherited`.
PROSE_DESK_RUN = re.compile(r"\bdesk run\b|\bdesk-measured\b|\bthe desk measured\b|desk's run", re.I)
PROSE_BACKTICK = re.compile(r"`([^`]{1,140})`")

DESK_FILES = re.compile(r"^(DESK-|FILING-NOTE|ANSWER-)")
COMBINED = re.compile(r"^(1ns|in2)-(\d+(?:-\d+)+)$")
PROSE_SUFFIXES = (".md", ".txt", ".log")


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def _empty():
    return {"form": None, "toolchain": None, "command": None, "verdict": None, "n": None,
            "source": None, "has_run": False, "files": [], "basefiles": [], "why": "", "line": None}


def read_key_lines(d):
    """EVIDENCE.md, the shape the gate has always read. Unchanged rules."""
    ev = Path(d) / "EVIDENCE.md"
    if not ev.is_file():
        return None
    rec = _empty()
    rec["form"], rec["source"] = "key-lines", "EVIDENCE.md"
    toolchain = command = result = None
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
                rec["why"] = f"result line is not this run's own pass: {line[7:].strip()[:60]!r}"
                return rec
            result = int(m.group(1))
        elif line.startswith("file:"):
            m = FILE.match(line)
            if not m:
                rec["why"] = f"malformed file line: {line[:70]!r}"
                return rec
            rec["files"].append((m.group(1), m.group(2), m.group(3), m.group(4)))
        elif line.startswith("basefile:"):
            m = BASEFILE.match(line)
            if not m:
                rec["why"] = f"malformed basefile line: {line[:70]!r}"
                return rec
            rec["basefiles"].append((m.group(1), m.group(2)))
    rec["toolchain"], rec["command"] = toolchain, command
    if not toolchain:
        rec["why"] = "no toolchain line"
    elif not re.search(r"\d+\.\d+", toolchain):
        rec["why"] = f"toolchain line carries no dotted version: {toolchain[:50]!r}"
    elif not command:
        rec["why"] = "no command line"
    elif result is None:
        rec["why"] = "no 'result: ALL_CHECKS_PASS n=<int>' line"
    elif not rec["files"] and not rec["basefiles"]:
        rec["why"] = "no file: or basefile: line"
    else:
        rec["verdict"], rec["n"] = "pass", result
        rec["has_run"] = True
    return rec


def member_cards(rid):
    """`1ns-330-331-332` is three cards' return filed under one directory name.

    A return that covers several cards names each one at the start of its own line, so the
    members are read from the id and each member's evidence from the line that names it.
    """
    m = COMBINED.match(rid or "")
    if not m:
        return []
    series = m.group(1)
    nums = [n for n in m.group(2).split("-") if n]
    if len(nums) < 2:
        return []
    return [f"{series}-{n}" for n in nums]


def line_names(line, card):
    s = line.lstrip()
    if not s.startswith(card):
        return False
    return len(s) == len(card) or not s[len(card)].isdigit()


def prose_lines(d):
    """(file, line, the file's toolchain) for every line a lab wrote, desk commentary excluded.

    The toolchain is read from the whole file, not from the same line: the 1ns lane states it once
    in a return's preamble ("Both exact standalone post cuts EXECUTED ... on Swift 6.0.3, Linux
    x86_64") and then one result line per card. Requiring both on one line missed those returns -
    1ns-403-r2 and 1ns-404 read `-` while carrying their own exit codes.
    """
    for dirpath, _, files in os.walk(d):
        for fn in sorted(files):
            if not fn.endswith(PROSE_SUFFIXES) or DESK_FILES.match(fn):
                continue
            try:
                text = open(os.path.join(dirpath, fn), encoding="utf-8", errors="replace").read()
            except OSError:
                continue
            t = PROSE_TOOLCHAIN.search(text)
            toolchain = f"{t.group(1)} {t.group(2)}" if t else None
            for line in text.splitlines():
                yield fn, line, toolchain


def read_plain(d, card=None):
    """A run record in prose: toolchain, command and result on one line.

    With `card`, only the lines that name that card are read: a combined return's evidence
    belongs to the card whose line carries it, not to the directory.
    """
    rec = _empty()
    for fn, line, file_toolchain in prose_lines(d):
        if (PROSE_INHERITED.search(line) or PROSE_EXPECTED.search(line)
                or PROSE_DESK_RUN.search(line)):
            continue
        if card is not None and not line_names(line, card):
            continue
        t = PROSE_TOOLCHAIN.search(line)
        toolchain = f"{t.group(1)} {t.group(2)}" if t else file_toolchain
        if not toolchain:
            continue
        p, f = PROSE_PASS.search(line), PROSE_FAILED.search(line)
        e = PROSE_EXIT.search(line) or PROSE_RC.search(line)
        if not (p or f or e):
            continue
        # A run names what was run or when: a real command (swift build/run/test, swiftc,
        # xcodebuild, run.sh) or a clock. The bare words "runner" and "launcher" are not enough on
        # their own - "a zero-check green exits 1 by the runner's own guard" is a rule about the
        # runner, and counting it would claim a card on a sentence.
        if not (PROSE_CLOCK.search(line) or PROSE_COMMAND.search(line)):
            continue
        if p:
            verdict, n = "pass", int(p.group(1))
        elif f:
            verdict, n = "fail", int(f.group(1))
        else:
            verdict, n = ("pass" if int(e.group(1)) == 0 else "fail"), None
        if rec["form"] is None:
            bt = PROSE_BACKTICK.search(line)
            tok = PROSE_COMMAND.search(line)
            rec["form"], rec["source"] = "plain-text", fn
            rec["toolchain"] = toolchain
            rec["command"] = (bt.group(1).strip() if bt
                              else tok.group(0).strip() if tok else None)
            rec["line"] = line.strip()[:300]
            rec["verdict"], rec["n"] = verdict, n
    if rec["form"] is None:
        rec["why"] = "no line carries a toolchain, a run and a result"
    else:
        rec["has_run"] = True
    return rec


def read(d):
    rec = read_key_lines(d)
    if rec is not None:
        return rec
    return read_plain(d)


def read_card(d, card):
    """One card's record inside a combined return directory."""
    if not os.path.isdir(d):
        rec = _empty()
        rec["why"] = "no return directory"
        return rec
    if (Path(d) / "EVIDENCE.md").is_file():
        rec = _empty()
        rec["why"] = ("combined return carries one EVIDENCE.md for the whole directory; "
                      "it cannot be attributed to one card")
        return rec
    return read_plain(d, card=card)


def check_files(d, rec):
    """The gate's file checks, for the key-line form only."""
    base_by_name = {name: want for want, name in rec["basefiles"]}
    for want, name in rec["basefiles"]:
        p = Path(d) / name
        if not p.is_file():
            return f"basefile missing: {name}"
        if sha(p) != want:
            return f"basefile sha256 mismatch on {name}"
    for want, name, target, base in rec["files"]:
        p = Path(d) / name
        if not p.is_file():
            return f"file missing: {name}"
        if sha(p) != want:
            return f"sha256 mismatch on {name}"
        if target.startswith("/") or ".." in target.split("/"):
            return f"target is not a repo path: {target!r}"
        if base and name in base_by_name and base_by_name[name] != base:
            return f"base= disagrees with the basefile line for {name}"
    return None


def evidence_word(rec):
    """What the feed writes in its `evidence` column. `toolchain*` is what `claimed` counts."""
    if not rec.get("has_run"):
        return "-"
    return "toolchain" if rec.get("form") == "key-lines" else "toolchain-plain"


def main(argv):
    as_json = "--json" in argv
    args = [a for a in argv if not a.startswith("--")]
    if not args:
        print("usage: return_evidence.py [--json] returns/<id> [...]")
        return 2
    bad = 0
    for a in args:
        if not os.path.isdir(a):
            print(f"RETURN_EVIDENCE_NONE {os.path.basename(a)} not a directory")
            bad += 1
            continue
        rec = read(a)
        if as_json:
            print(json.dumps({"id": os.path.basename(a), **rec}, default=str))
        else:
            print(f"RETURN_EVIDENCE {os.path.basename(a)} form={rec['form'] or 'none'} "
                  f"has_run={'yes' if rec['has_run'] else 'no'} "
                  f"toolchain={rec['toolchain'] or '-'} "
                  f"verdict={rec['verdict'] or '-'} n={rec['n'] if rec['n'] is not None else '-'} "
                  f"source={rec['source'] or '-'}"
                  + ("" if rec["has_run"] else f" why={rec['why']!r}"))
        if not rec["has_run"]:
            bad += 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
