#!/usr/bin/env python3
"""Witness for docs/EXIT-CODES.md: every row names the codes it can exit with.

Run: python3 Tests/Structure/test_exit_codes_table.py [REPO_ROOT]

Red arm, which is what makes this a witness rather than a description: the same checks run against a
copy of the table with one code removed from a row, and that copy must FAIL. A checker that passes on a
table with a code deleted is not checking anything.

Base: the table at the pin that first named symbols instead of lines (2026-12-19). No Mac, no run: this
reads text.
"""
import pathlib
import re
import sys

def find_root():
    """The repo root, found by walking up: the gate runs this from archive/gor, a reader may run it from anywhere."""
    if len(sys.argv) > 1:
        return pathlib.Path(sys.argv[1])
    here = pathlib.Path(__file__).resolve()
    for up in here.parents:
        if (up / "docs" / "EXIT-CODES.md").is_file():
            return up
    return here.parents[4]                      # archive/gor/Tests/Structure -> repo root


ROOT = find_root()
TABLE = ROOT / "docs" / "EXIT-CODES.md"
FAIL = []


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (f"  {detail}" if detail else ""))
    if not ok:
        FAIL.append(name)


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def rows(text):
    """Table body rows, headers and separator rows dropped."""
    out = []
    for line in text.splitlines():
        if not line.startswith("|") or line.count("|") < 4:
            continue
        c = cells(line)
        if not c or set("".join(c)) <= set("-: "):
            continue
        if c[0] in ("file", "entry point (`App/main.swift`, top level)"):
            continue
        out.append(c)
    return out


def codes_of(row):
    """The code column: third for a direct row, third for a variable row too."""
    return row[2] if len(row) > 2 else ""


def audit(text):
    """The checks, as (name, ok, detail) triples, so the red arm can run them on a mutated copy."""
    found = rows(text)
    out = []
    unmeasured = [r for r in found if any("olculmedi" in c for c in r)]
    out.append(("no row leaves its codes unmeasured", not unmeasured,
                "" if not unmeasured else f"{len(unmeasured)} row(s): " + ", ".join(r[0] for r in unmeasured)))
    want = {
        ("`Export/UI.swift`", "`runIfRequested`"): "0 / 2 / 3 / 4",
        ("`KitCompiledCache.probeCLI`", "its own `probeCLI`"): "0, 2, 64, 125",
        ("`CameraHelperCLI.cli`", "the same camera runtime file"): "0, 75, 76, 125",
        ("`ThreeDSelfTestCLI.run()`", "`ThreeDSelfTestCLI.run`"): "0, 2, 3, 4",
        ("`Export/UI.swift` `runIfRequested`", "`run()`"): "0, 2, 3, 4",
    }
    for prefix, expect in want.items():
        hit = [r for r in found if tuple(r[:len(prefix)]) == prefix]
        got = codes_of(hit[0]) if hit else "no row"
        name = prefix[0].replace('`', '') + ' ' + prefix[1].replace('`', '')
        out.append((f"{name} lists {expect}", got == expect, f"got {got!r}"))
    return out


text = TABLE.read_text(encoding="utf-8")
print(f"table {TABLE}  {len(text)} chars")
for name, ok, detail in audit(text):
    check(name, ok, detail)

# The red arm: delete one code from the probeCLI row and require a FAIL.
mutated = re.sub(r"(\| `KitCompiledCache\.probeCLI` \| its own `probeCLI` \| )0, 2, 64, 125", r"\g<1>0, 2, 64", text)
arm = audit(mutated)
arm_fails = [n for n, ok, _ in arm if not ok]
check("red arm: a row with a code deleted fails", bool(arm_fails), ", ".join(arm_fails[:2]))

print(f"\nEXIT_TABLE_WITNESS {'FAIL' if FAIL else 'PASS'} checks={len(audit(text)) + 1} fails={len(FAIL)}")
sys.exit(1 if FAIL else 0)
