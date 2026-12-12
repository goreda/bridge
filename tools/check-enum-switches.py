#!/usr/bin/env python3
"""Every case of a public enum must appear in every `switch self` inside it (rule 54).

The compile-time version of the silent-signal defect: a case added to an enum and not
threaded through a switch is either a compile error (Swift, on an exhaustive switch) or
a silent default (everywhere else). This print catches it before the compiler does, and
names the case and the switch.

Usage:
    python3 tools/check-enum-switches.py <file.swift> [<file.swift> ...]

Scope, stated: the switches checked are the ones inside the enum's own body - the
`switch self` sites. A switch over this enum elsewhere is not measured here.

Prints one verdict per file:

    ENUM_SWITCH_OK <file> enums=<n> cases=<n>
    ENUM_SWITCH_FAIL <file> <enum> missing <case> in a switch at line <n>
"""
import re
import sys

ENUM = re.compile(r"^\s*(?:public\s+)?enum\s+(\w+)[^\{]*\{", re.M)
CASE = re.compile(r"^\s*case\s+(\w+)(?:\s*\(|\s*$|\s*=)", re.M)
SWITCH = re.compile(r"switch\s+[^\{]+\{", re.M)
# A `case` line may name several patterns at once (`.a, .b(let x):`); every one of them
# is an arm. Reading only the first was a false FAIL, not a card defect (2026-12-12, 291).
CASE_LINE = re.compile(r"^\s*case\s+([^:\n]+):", re.M)
PATTERN = re.compile(r"\.(\w+)")
def arms_of(body):
    found = set()
    for line in CASE_LINE.findall(body):
        found.update(PATTERN.findall(line))
    return found


def block(text, start):
    depth = 0
    for i in range(start, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
    return text[start:]


def main(argv):
    bad = 0
    for path in argv:
        src = open(path, encoding="utf-8", errors="replace").read()
        lines = src.splitlines()
        enums = 0
        total_cases = 0
        fails = []
        for m in ENUM.finditer(src):
            name = m.group(1)
            body = block(src, src.index("{", m.start()))
            cases = set(CASE.findall(body))
            if not cases:
                continue
            enums += 1
            total_cases += len(cases)
            # Only switches INSIDE the enum's own body count: those are the
            # `switch self` sites (description, custom comparators) where the case
            # set is known to be this enum's. A switch elsewhere over a value of
            # this type is out of this print's scope, and the doc says so.
            offset = src.index(body)
            for s in SWITCH.finditer(body):
                sbody = block(body, body.index("{", s.start()))
                arms = arms_of(sbody)
                missing = cases - arms
                if missing:
                    line = src[:offset + s.start()].count("\n") + 1
                    for c in sorted(missing):
                        fails.append(f"{name} missing {c} in a switch at line {line}")
        if fails:
            for f in fails:
                print(f"ENUM_SWITCH_FAIL {path} {f}")
            bad += 1
        else:
            print(f"ENUM_SWITCH_OK {path} enums={enums} cases={total_cases}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
