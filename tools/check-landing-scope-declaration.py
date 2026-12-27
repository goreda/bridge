#!/usr/bin/env python3
"""Verify a declared landing-target scope against the diff, so a declaration is a checked input and not a promise.

The problem this answers: `check-landing-target` scopes a row to the private-landing format by the commit that last
touched its line. A commit that rewrites a whole file - restoring its bytes, adding and removing a column - makes every
line look touched, so blame cannot compute the scope at all. On 2026-12-23 that turned 329 historical rows into
violations and, if the gate simply stays red, closes the door: nothing can ever push again.

A declared scope is the way out, but only if the declaration is verified rather than trusted:
  - every declared line must currently differ from the reference ref (a declaration for an unchanged line is stale);
  - the declared line's own text must hash to the sha256 the declaration carries (so an edit invalidates it);
  - a changed line in the file that no declaration covers is a red, because that is the declaration quietly narrowing
    the scope to the rows it likes.

The base is the PUSH BASE, not the format commit: a declaration covers the rows changed in the push being gated,
measured against the ref that push is based on. Scoping from the format commit accumulates every row changed since that
commit and reports the accumulation as violations, which is not a measurement of the push at all.

Contract for callers:
  path     tools/check-landing-scope-declaration.py
  run      python3 tools/check-landing-scope-declaration.py --base origin/main
  exit     0 = SCOPE_DECLARATION_OK, 1 = SCOPE_DECLARATION_RED (any finding), 2 = usage
  prints   SCOPE_DECLARATION_STALE / _UNCHANGED / _UNDECLARED_CHANGE / _UNREADABLE / _LINE_GONE, one per finding,
           then one summary line: SCOPE_DECLARATION rows=<n> declared=<n> bad=<n> base=<ref>, then OK or RED
  input    tools/landing-scope-declarations.tsv, tab separated, header required:
           card, path, line (1-based line number in the file), sha256 (of that line's text, no trailing newline),
           declared_by, declared_at, note, base_ref
"""
import argparse
import csv
import hashlib
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys
import gate_line

DECL = "tools/landing-scope-declarations.tsv"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", "--ref", dest="base", default="origin/main",
                    help="the ref the push being gated is based on (push base, not the format commit)")
    args = ap.parse_args()

    try:
        base = gatebase.resolve(args.base)
    except gatebase.BaseUnresolved as exc:
        return gatebase.refuse("check-landing-scope-declaration.py", exc)

    with open(DECL, encoding="utf-8") as fh:
        rows = [r for r in csv.DictReader((l for l in fh if not l.startswith("#")), delimiter="\t")]

    bad = 0
    declared = set()
    for r in rows:
        path = r["path"]
        try:
            head = open(path, encoding="utf-8").read().split("\n")
            old = subprocess.run(["git", "show", "%s:%s" % (args.base, path)],
                                 capture_output=True, check=True).stdout.decode().split("\n")
        except Exception as e:
            print("SCOPE_UNREADABLE %s at %s (%s)" % (path, args.base, e))
            bad += 1
            continue
        n = int(r["line"])
        if n < 1 or n > len(head):
            print("SCOPE_LINE_GONE %s:%d" % (path, n))
            bad += 1
            continue
        line = head[n - 1]
        declared.add((path, n))
        if hashlib.sha256(line.encode()).hexdigest() != r["sha256"]:
            print("SCOPE_DECLARATION_STALE %s:%d (the line no longer hashes to its declaration)" % (path, n))
            bad += 1
            continue
        if n <= len(old) and old[n - 1] == line:
            print("SCOPE_DECLARATION_UNCHANGED %s:%d (declared, but the line is the same at %s)" % (path, n, args.base))
            bad += 1

    # A changed line outside the declaration is the declaration narrowing the scope to the rows it likes.
    paths = {r["path"] for r in rows}
    for path in sorted(paths):
        diff = subprocess.run(["git", "diff", "-U0", args.base, "--", path], capture_output=True, text=True).stdout
        new_line = None
        for l in diff.split("\n"):
            if l.startswith("@@"):
                try:
                    new_line = int(l.split("+")[1].split(",")[0].split(" ")[0])
                except Exception:
                    new_line = None
            elif l.startswith("+") and not l.startswith("+++") and new_line is not None:
                if (path, new_line) not in declared:
                    print("SCOPE_UNDECLARED_CHANGE %s:%d (changed and not declared)" % (path, new_line))
                    bad += 1
                new_line += 1
            elif not l.startswith("-") and not l.startswith("\\") and new_line is not None and l.startswith(" "):
                new_line += 1

    print("SCOPE_DECLARATION rows=%d declared=%d bad=%d base=%s" % (len(rows), len(declared), bad, base))
    if bad:
        print("SCOPE_DECLARATION_RED")
        return 1
    # 2026-12-25 (main): bare pass token; rows, declared lines and the base go on the verdict line.
    print(gate_line.ok("SCOPE_DECLARATION", len(rows), declared=len(declared), bad=0) if rows else gate_line.nothing("SCOPE_DECLARATION", "no landing row in scope", base=base))
    return 0


if __name__ == "__main__":
    sys.exit(main())
