#!/usr/bin/env python3
"""A push that carries a conflict marker carries a silent corruption.

Measured 2026-12-29: a commit went in with `<<<<<<<` at the top of a row in `delivery.tsv`. It was caught by the seat
that wrote it, the two sides turned out byte-identical, and the commit never left the machine - so nothing was lost.
That is luck, not a rule. A record file with a marker in it is not a row with a marker in it: it is a file whose bytes
no longer mean what the reader thinks, and every gate that parses it reads the marker as data.

`=======` alone is not a marker: it is also the underline of a markdown H1. So a file is judged a conflict only when it
carries an opening or a closing marker, and then every marker line in it is named.

Usage: tools/check-conflict-markers.py [--changed] [file ...]
Exit 0 green, 1 red, 2 could not measure.
"""
import os
import pathlib
import subprocess
import sys

import gate_line

OPEN = "<<<<<<<"
CLOSE = ">>>>>>>"
MID = "======="


def base():
    for name in ("GATE_BASE_SHA", "CUT_REF_RANGE"):
        v = os.environ.get(name, "").strip()
        if name == "CUT_REF_RANGE" and "..." in v:
            v = v.split("...", 1)[0]
        if v:
            return v
    for ref in ("origin/main", "HEAD~1"):
        r = subprocess.run(["git", "rev-parse", "--verify", "--quiet", ref + "^{commit}"],
                           capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            return r.stdout.strip()
    return ""


def changed_files(sha):
    r = subprocess.run(["git", "diff", "--name-only", "--diff-filter=ACMR", sha, "HEAD"],
                       capture_output=True, text=True)
    if r.returncode != 0:
        return None
    return [p for p in r.stdout.split("\n") if p.strip()]


def text_lines(path):
    """(lines, is_text). A file with a NUL byte in its first 8 KiB is not read as text."""
    try:
        raw = pathlib.Path(path).read_bytes()
    except OSError:
        return None, False
    if b"\0" in raw[:8192]:
        return None, False
    return raw.decode("utf-8", errors="replace").split("\n"), True


def main(argv):
    if "--changed" in argv:
        sha = base()
        if not sha:
            print(gate_line.nothing("CONFLICT_MARKERS", "base_unresolved: no GATE_BASE_SHA, CUT_REF_RANGE, origin/main or HEAD~1"))
            return 2
        files = changed_files(sha)
        if files is None:
            print(gate_line.nothing("CONFLICT_MARKERS", "diff_failed against %s" % sha[:9]))
            return 2
    else:
        named = [a for a in argv if not a.startswith("--")]
        files = named or [p for p in subprocess.run(["git", "ls-files"], capture_output=True, text=True).stdout.split("\n") if p.strip()]

    checked = 0
    red = []
    for f in files:
        p = pathlib.Path(f)
        if not p.is_file():
            continue
        lines, is_text = text_lines(f)
        if not is_text:
            continue
        checked += 1
        opens = [n for n, l in enumerate(lines, 1) if l.startswith(OPEN)]
        closes = [n for n, l in enumerate(lines, 1) if l.startswith(CLOSE)]
        if not opens and not closes:
            continue
        mids = [n for n, l in enumerate(lines, 1) if l.strip() == MID]
        for n in sorted(opens + mids + closes):
            red.append((f, n, lines[n - 1].strip()[:60]))
    if red:
        for f, n, txt in red:
            print("CONFLICT_MARKER %s:%d %s" % (f, n, txt))
        print("CONFLICT_MARKERS_RED files=%d markers=%d - a conflict marker in a file is a file whose bytes no longer "
              "mean what a reader thinks" % (len({f for f, _, _ in red}), len(red)))
        return 1
    if not checked:
        print(gate_line.nothing("CONFLICT_MARKERS", "no text file in scope"))
        return 0
    print(gate_line.ok("CONFLICT_MARKERS", checked, unit="files"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
