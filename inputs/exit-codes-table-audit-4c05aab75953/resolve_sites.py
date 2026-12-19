#!/usr/bin/env python3
"""Resolve docs/EXIT-CODES.md rows to the lines they occupy now.

The table carries file + symbol + code + meaning, and no line numbers: a line number would go stale the
next time a patch moved a line. This program does the finding, so the audit can print it.

    python3 resolve_sites.py --repo <instinct worktree> [--table <path>] [--tsv]

For every row of the "Direct exit sites" table it resolves the symbol (optionally `Type.symbol`) to its
declaration, takes the declaration's brace-matched range, and lists every `exit(` call inside it with its
line number and the expression it passes. Then it counts what no row claims.

Exit status: 0 when every row resolves and every code site in the app tree is claimed, 1 otherwise.
"""
import argparse
import os
import re
import sys

APP = "archive/gor/Sources/gor/"
DECL = re.compile(r"^\s*(?:@\w+\s+)*(?:(?:public|private|fileprivate|internal|static|final|class|mutating|"
                  r"override|nonisolated|convenience|required)\s+)*(?:func\s+([A-Za-z_]\w*)|(init)[?!]?\s*\()")
TYPE = re.compile(r"^\s*(?:(?:public|private|fileprivate|internal|final|open)\s+)*"
                  r"(?:class|struct|enum|actor|extension)\s+([A-Za-z_]\w*)")
ROW = re.compile(r"^\|\s*`([^`]+)`\s*\|\s*(.+?)\s*\|")


def read(path):
    with open(path, encoding="utf-8", errors="surrogateescape") as fh:
        return fh.read().splitlines()


def brace_end(src, start):
    depth, seen = 0, False
    for i in range(start, len(src)):
        for ch in src[i]:
            if ch == "{":
                depth += 1
                seen = True
            elif ch == "}":
                depth -= 1
                if seen and depth == 0:
                    return i + 1
    return len(src)


def decl_ranges(src, name, want_type=None):
    """Every declaration of `name` in this file, as 1-based inclusive ranges.

    Every one, not the first: a name is not unique in a file - `run` and `cli` are declared more than
    once in the app tree, and resolving only the first match silently reported a row as having no call
    in it while the call sat in the second declaration.
    """
    out = []
    for i, line in enumerate(src):
        m = DECL.match(line)
        if not m:
            continue
        if (m.group(1) or "init") != name:
            continue
        if want_type:
            owner = None
            for j in range(i, -1, -1):
                t = TYPE.match(src[j])
                if t:
                    owner = t.group(1)
                    break
            if owner != want_type:
                continue
        out.append((i + 1, brace_end(src, i)))
    return out


def call_expr(text):
    i = text.index("exit(") + len("exit(")
    depth, j = 1, i
    while j < len(text) and depth:
        if text[j] == "(":
            depth += 1
        elif text[j] == ")":
            depth -= 1
        j += 1
    return text[i:j - 1]


def is_comment(text):
    s = text.strip()
    if s.startswith("//") or s.startswith("/*") or s.startswith("*"):
        return True
    # inside a string literal?  a code path that says "exit(0)" in a message is not a call
    idx, in_str, k = text.find("exit("), False, 0
    while k < idx:
        if text[k] == "\\":
            k += 2
            continue
        if text[k] == '"':
            in_str = not in_str
        k += 1
    return in_str


def rows_of(table_lines):
    out, in_table = [], False
    for line in table_lines:
        if line.startswith("## "):
            in_table = line.strip().lower().startswith("## direct exit sites")
            continue
        if not in_table:
            continue
        m = ROW.match(line)
        if not m or m.group(1) == "file":
            continue
        symbol_cell = m.group(2).strip()
        syms = re.findall(r"`([^`]+)`", symbol_cell)
        symbol = syms[0] if syms else symbol_cell
        top_level = symbol_cell.lower().startswith("top-level")
        out.append((m.group(1), symbol, top_level))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--table", default="docs/EXIT-CODES.md")
    ap.add_argument("--tsv", action="store_true")
    a = ap.parse_args()

    table = read(os.path.join(a.repo, a.table))
    rows = rows_of(table)
    claimed = set()
    bad = 0
    if a.tsv:
        print("table_row\tfile\tsymbol\tresolved_lines\tcodes_found\tstatus")
    for idx, (rel, symbol, top_level) in enumerate(rows, 1):
        path = APP + rel
        full = os.path.join(a.repo, path)
        if not os.path.exists(full):
            print("%s\t%s\t%s\t\t\tFILE-NOT-AT-PIN" % (idx, rel, symbol))
            bad += 1
            continue
        src = read(full)
        if top_level:
            # calls that no func/init declaration encloses
            spans = []
            for m in (DECL.match(l) for l in src):
                if m:
                    spans.extend(decl_ranges(src, m.group(1) or "init"))
            lines = [(i + 1, l) for i, l in enumerate(src) if "exit(" in l and not is_comment(l)
                     and not any(s[0] <= i + 1 <= s[1] for s in spans)]
            status = "OK" if lines else "NO-CALL-FOUND"
        else:
            want_type, _, name = symbol.rpartition(".")
            ranges = decl_ranges(src, name, want_type or None)
            if not ranges:
                print("%s\t%s\t%s\t\t\tSYMBOL-NOT-FOUND" % (idx, rel, symbol))
                bad += 1
                continue
            lines = [(i + 1, l) for i, l in enumerate(src, 0)
                     if "exit(" in l and not is_comment(l)
                     and any(r[0] <= i + 1 <= r[1] for r in ranges)]
            status = "OK" if lines else "NO-CALL-FOUND"
        for ln, text in lines:
            claimed.add((path, ln))
        if status != "OK":
            bad += 1
        exprs = "; ".join(call_expr(t) for _n, t in lines)
        where = ",".join(str(n) for n, _t in lines) or "-"
        if a.tsv:
            print("%s\t%s\t%s\t%s\t%s\t%s" % (idx, rel, symbol, where, exprs, status))
        else:
            print("%-34s %-28s %-12s %s" % (rel, symbol, where, status))

    # every code site in the app tree, claimed or not
    total = set()
    for root, _dirs, files in os.walk(os.path.join(a.repo, APP)):
        for f in files:
            if not f.endswith(".swift"):
                continue
            p = os.path.join(root, f)
            rel = os.path.relpath(p, a.repo)
            for i, line in enumerate(read(p), 1):
                if "exit(" in line and not is_comment(line):
                    total.add((rel, i))
    unclaimed = sorted(total - claimed)
    extra = sorted(claimed - total)
    print("# rows=%d unresolved=%d claimed=%d app_code_sites=%d unclaimed=%d extra=%d"
          % (len(rows), bad, len(claimed), len(total), len(unclaimed), len(extra)))
    for p, n in unclaimed:
        print("# UNCLAIMED %s:%d" % (p, n))
    for p, n in extra:
        print("# EXTRA %s:%d" % (p, n))
    return 0 if bad == 0 and not unclaimed and not extra else 1


if __name__ == "__main__":
    sys.exit(main())
