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
SWITCH = re.compile(r"switch\s+[^\{]+\{", re.M)
# A `case` line may name several cases at once, and a payload may itself contain a comma
# (`case kind(String, String)`), so the line is split only at depth 0. Reading just the
# first name was a false FAIL (291); reading none of them on a multi-case line was a
# silent skip (293).
# A case line is read by scanning for the colon at depth 0, because a payload may itself
# carry colons: `case foo(x: Int, y: Int)` is ONE case, and `case .foo(let x, let y):` is
# one arm. Regexes that stopped at the first colon read neither - the third blind spot in
# two nights (2026-12-12, card 295).
ARM_PATTERN = re.compile(r"\.(\w+)")


def split_top(line):
    parts, depth, cur = [], 0, ""
    for ch in line:
        if ch in "([<":
            depth += 1
        elif ch in ")]>":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def case_body(line):
    """The text between `case ` and the colon at depth 0, or the whole line when the line
    declares cases and has no such colon. None when the line is not a case line."""
    s = line.strip()
    if not s.startswith("case "):
        return None, False
    depth, end = 0, None
    for i, ch in enumerate(s):
        if ch in "([<":
            depth += 1
        elif ch in ")]>":
            depth -= 1
        elif ch == ":" and depth == 0:
            end = i
            break
    if end is None:
        return s[5:], False          # a declaration line, no terminating colon
    return s[5:end], True            # a switch arm


def split_cases(body):
    """One case line per element: a case that follows `{` or `;` starts its own segment,
    which is how a single-line `switch self { case .one: ... }` is read."""
    body = re.sub(r"([{;])\s*case\s+", r"\1\ncase ", body)
    return body.split("\n")


def cases_of(body):
    found = set()
    for line in split_cases(body):
        text, is_arm = case_body(line)
        if text is None or is_arm:
            continue
        for part in split_top(text):
            m = re.match(r"\s*(\w+)", part)
            if m:
                found.add(m.group(1))
    return found


def arms_of(body):
    found = set()
    for line in split_cases(body):
        text, is_arm = case_body(line)
        if text is None or not is_arm:
            continue
        found.update(ARM_PATTERN.findall(text))
    return found


def block(text, start):
    depth = 0
    for i in range(start, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1], i
    return text[start:], len(text)


NESTED = re.compile(r"\b(?:enum|struct|class|actor|protocol|extension)\s+\w+[^\{]*\{")


def nested_ranges(body):
    ranges = []
    for m in NESTED.finditer(body):
        _, end = block(body, body.index("{", m.start()))
        ranges.append((m.start(), end))
    return ranges


def main(argv):
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path crashed here with a
    # FileNotFoundError instead of saying what was wrong.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    bad = 0
    if not argv:
        # 2026-12-25 (main): with no file argument this gate printed nothing and exited 0, which is the same output
        # as a clean pass over a set that had something in it. The empty scope is named with its count.
        print("ENUM_SWITCH_OK files=0 enums=0 cases=0 (no file in scope: this gate takes source files as arguments)")
    for path in argv:
        src = open(path, encoding="utf-8", errors="replace").read()
        enums = 0
        total_cases = 0
        fails = []
        for m in ENUM.finditer(src):
            name = m.group(1)
            body, _ = block(src, src.index("{", m.start()))
            nested = nested_ranges(body)
            outer = "".join(ch if not any(a <= i <= b for a, b in nested) else " "
                            for i, ch in enumerate(body))
            cases = cases_of(outer)
            if not cases:
                # 2026-12-25 (main): a file with no enum switch printed nothing at all, so an empty input set and a
                # clean result were the same output. The empty set now says rows=0 on the line that carries the count.
                print(f"ENUM_SWITCH_OK {path} enums=0 cases=0 (no enum switch in this file)")
                continue
            enums += 1
            total_cases += len(cases)
            for s in SWITCH.finditer(outer):
                sbody, _ = block(outer, outer.index("{", s.start()))
                missing = cases - arms_of(sbody)
                if missing:
                    line = src[:m.start()].count("\n") + outer[:s.start()].count("\n") + 1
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
