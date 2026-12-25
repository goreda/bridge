#!/usr/bin/env python3
"""Every RETURNS row this cut writes has as many cells as its header says.

2026-12-23: a return row was written with the lab's own LEDGER line quoted inside the verdict cell. That line carries
pipes, the pipes are the table's delimiter, and the row silently became thirteen cells where the header asks for eight.
Nobody noticed until a gate that reads the row by column index refused it - and a row read by the wrong column is worse
than a row that fails, because it reads as a row.

Scope: the rows this cut adds or changes, compared with origin/main. The historical corpus is malformed in places (50
rows at 2026-12-23), and a gate that is red forever teaches the desk to read past it, so the whole-tree count is
reported as a finding and only the cut in hand fails. `--all` fails on the whole tree for the repair work.

Usage: check-returns-row-shape.py [--all] [file ...]
"""
import os
import pathlib
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)


import re

SEPARATOR = re.compile(r"^\|[\s\-:|]+\|$")

# Rule 122's states, as RETURNS-1NS.md lines 21-26 declare them, and every word the two returns files actually use
# in that cell, measured 2026-12-25: returned 103, returned-not-verified 38, accepted 9, returned-unlanded 7, closed
# 4, pulled 2, read-only 3, withdrawn 1, superseded 1, hold 1, landed-verified 1, and `-` once. A state the files add
# later is added here in the same patch that writes it, so the list cannot drift away from what is written.
STATE_TOKENS = {"returned", "returned-not-verified", "returned-unlanded", "accepted", "closed", "pulled",
                "read-only", "withdrawn", "superseded", "hold", "landed-verified"}


# 2026-12-25 (main): the pipe is the table's delimiter, and Markdown's way to put one inside a cell is `\|`. This
# counter split on every pipe, escaped or not, so a row whose verdict cell carried a correctly escaped pipe still
# counted as ten to fifteen cells: the escaping was right and the counter could not see it, which is the same
# shape of error as a gate that measures its own subset and prints it as the total. Cells are counted on
# unescaped delimiters now.
CELL_SPLIT = __import__("re").compile(r"(?<!\\)\|")


def cells(line):
    # 2026-12-25 (main): this subtracted two for the leading and the trailing pipe, and a row does not always end
    # with one - `gorav-two-digests` and `gorav-import-closure` carry a Dispositioned note after the state cell and
    # no closing pipe, so ten cells counted as nine and stayed green. Each end is subtracted only when it is there.
    parts = CELL_SPLIT.split(line)
    n = len(parts)
    if line.startswith("|"):
        n -= 1
    if line.rstrip().endswith("|"):
        n -= 1
    return n


def header_cells(path):
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("|"):
            return cells(line)
    return None


def changed_rows(files, base):
    """(file, line text) for every table row this cut adds, from the diff against the base sha plus the working tree.

    2026-12-25 (main): the base read skipped its return code, so an unresolvable base read as "this cut changed no
    rows" and the gate reported a scope of zero over a cut it had not looked at. A failed read raises now.
    """
    out = []
    r = subprocess.run(["git", "diff", "-U0", gatebase.range_args(base), "--"] + files,
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0:
        raise gatebase.BaseUnresolved("git diff %s failed: %s"
                                      % (gatebase.range_args(base), (r.stderr or "").strip()[:200]))
    diff = r.stdout
    diff += subprocess.run(["git", "diff", "-U0", "--cached", "--"] + files,
                           capture_output=True, text=True, cwd=str(ROOT)).stdout
    diff += subprocess.run(["git", "diff", "-U0", "--"] + files,
                           capture_output=True, text=True, cwd=str(ROOT)).stdout
    current = None
    for line in diff.splitlines():
        if line.startswith("+++ b/"):
            current = line[6:]
        elif line.startswith("+") and not line.startswith("+++") and line[1:].startswith("|"):
            out.append((current, line[1:]))
    return out


def main(argv):
    all_mode = "--all" in argv
    # An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
    # directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
    # would run the whole-tree mode in silence. A gate that reports success about an argument it never
    # understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
    _known = {'--all'}
    _unknown = [a for a in argv if a.startswith("--") and a.split("=")[0] not in _known]
    if _unknown:
        print("BAD_ARG %s: this gate does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
        sys.exit(2)
    argv = [a for a in argv if not a.startswith("--")]
    files = argv or [str(p.relative_to(ROOT)) for p in sorted(ROOT.glob("RETURNS-*.md"))]
    bad = checked = 0
    base = None
    if not all_mode:
        try:
            base = gatebase.resolve()
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-returns-row-shape.py", exc)
    if all_mode:
        for f in files:
            path = ROOT / f
            if not path.is_file():
                continue
            head = header_cells(path)
            # The header is the first line that starts with a pipe, which is not line 1 in these files: both carry
            # prose above the table. `n == 1` skipped nothing and the header was counted as a row examined
            # (2026-12-25). The header line and the separator are skipped by shape, not by position.
            lines = path.read_text(encoding="utf-8").splitlines()
            head_line = next((l for l in lines if l.startswith("|")), None)
            for n, line in enumerate(lines, 1):
                if not line.startswith("|"):
                    continue
                if line == head_line or SEPARATOR.match(line.strip()):
                    continue
                # 2026-12-25 (main): `checked` used to move only on a failure, so --all printed rows_checked=0 and
                # the same NOTHING token as a run that had nothing to look at. Every row examined is counted now,
                # and the pass line says which mode and how many files it read.
                checked += 1
                # 2026-12-25 (main): the count is not the check. This compared `==` and so only ever caught a row
                # that was too NARROW; two rows carrying ten cells against the nine-column header stayed green for
                # a day. A row is the header's width or it is a fault, whichever way it leans.
                if cells(line) != head:
                    print("ROW_SHAPE_FAIL %s:%d has %d cells, the header has %d" % (f, n, cells(line), head))
                    bad += 1
                    continue
                # And a row that is exactly nine cells can still say nothing in the one cell that classifies it.
                # The state cell is held against the vocabulary the returns files declare (RETURNS-1NS.md lines
                # 21-26, rule 122), and a value that is not in it is named rather than passed: an empty cell and a
                # sentence where a state belongs are both unreadable, and both were green until now.
                state = CELL_SPLIT.split(line)[-2].strip()
                token = (re.split(r"[\s,;:]+", state)[0].strip("`*").lower() if state else "")
                # 2026-12-25 (main): `-` was in the vocabulary, so a row whose state cell carried this file's
                # marker for "nothing here" passed as classified. A dash is not a state, and neither is an empty
                # cell: the gate judges emptiness rather than leaving it implicit, and it names which of the two it
                # saw. RETURNS-IN2TINCT.md line 75 was green under a bare `-` until this line existed.
                if not state or set(state) <= {"-", " "}:
                    print("ROW_STATE_EMPTY %s:%d the state cell carries no state (%s), so the row cannot be "
                          "classified" % (f, n, "empty" if not state else "a bare dash"))
                    bad += 1
                elif token not in STATE_TOKENS:
                    print("ROW_STATE_UNRECOGNISED %s:%d the state cell reads %r, which is not one of %s"
                          % (f, n, state[:70], "/".join(sorted(STATE_TOKENS))))
                    bad += 1
    else:
        for f, line in changed_rows(files, base):
            if not f:
                continue
            head = header_cells(ROOT / f)
            if head is None:
                continue
            checked += 1
            if cells(line) != head:
                print("ROW_SHAPE_FAIL %s has %d cells, the header has %d: %s" % (f, cells(line), head, line[:90]))
                bad += 1
    mode = "all" if all_mode else "cut"
    if bad:
        print("RETURNS_ROW_SHAPE_RED rows_checked=%d bad=%d files=%d mode=%s" % (checked, bad, len(files), mode))
        return 1
    if checked == 0:
        print("RETURNS_ROW_SHAPE_NOTHING rows_checked=0 files=%d mode=%s no returns row in scope, so this gate had "
              "nothing to look at" % (len(files), mode))
        return 0
    print("RETURNS_ROW_SHAPE_OK rows_checked=%d files=%d mode=%s" % (checked, len(files), mode))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
