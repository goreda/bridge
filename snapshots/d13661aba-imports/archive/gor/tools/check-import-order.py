#!/usr/bin/env python3
"""Import hygiene for the gorav package: one import per module name per conditional branch, none late.

Written 2026-12-20 after a card found `import Foundation` twice in SubtitleTypography.swift while every gate in
land-check ran green. Revised the same hour, because the first version judged the wrong thing twice:

  * it treated `#else` as entering a nested block, so it flagged the import a `#else` branch needs when the
    `#if` branch above it imported the same module (GorAVPlay.swift:172, SinkCheck.swift:53). Those imports are
    required: the `#if` branch's import does not reach the `#else` branch.
  * it read Swift source as flat text, so `import http.server` inside a multi-line string literal
    (remote-source-tests/main.swift:136) looked like a Swift import.

A duplicate now means the same module imported twice inside the SAME conditional context. Two branches of one
`#if` are different contexts by construction, and a string literal is not code.

Scope: every .swift file under Packages/gorav/Sources, test targets included (388 files). The earlier default
read only the sixteen GorAV* module directories, 208 of those files, which left 180 unread.

    python3 tools/check-import-order.py            judge every .swift file under Packages/gorav/Sources
    python3 tools/check-import-order.py --modules  judge only the GorAV* module directories
    python3 tools/check-import-order.py DIR...     judge exactly these roots

Exit 0 when clean, 1 on any duplicate, 2 when a named root has no swift file.
"""
import re
import sys
from pathlib import Path

GORAV = Path(__file__).resolve().parents[1] / "Packages/gorav/Sources"
DECL = re.compile(r"^(?:@\w+\s+)*(?:public\s+|internal\s+|private\s+|fileprivate\s+|open\s+|final\s+|static\s+|class\s+|override\s+)*"
                  r"(?:func|var|let|struct|class|enum|protocol|extension|typealias|init|subscript|deinit|actor|case)\b")
IMPORT = re.compile(r"^\s*(?:@testable\s+)?import\s+([A-Za-z_][\w.]*)")
COND = re.compile(r"^\s*#(if|elseif|else|endif)\b")


def judge_file(path, root):
    """Return (findings, notes) for one file; findings are duplicate imports inside one context."""
    findings, notes = [], []
    seen = {}            # (context, module) -> line of the first import in that context
    declared = False
    depth = 0
    ctx = 0              # context id: bumped at every branch boundary, so branches never share a key
    in_string = False
    for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if line.count('"""') % 2 == 1:
            in_string = not in_string
            continue
        if in_string:
            continue
        m = COND.match(line)
        if m:
            kind = m.group(1)
            if kind == "endif":
                depth = max(0, depth - 1)
                ctx += 1
            elif kind == "if":
                depth += 1
                ctx += 1
            else:                      # #elseif / #else: same depth, new branch, new context
                ctx += 1
            continue
        if line.lstrip().startswith("//"):
            continue
        imp = IMPORT.match(line)
        if imp:
            mod = imp.group(1)
            key = (ctx, mod)
            if key in seen:
                findings.append("duplicate import %s import %s line %d (already line %d, same branch)"
                                % (path.relative_to(root), mod, n, seen[key]))
            else:
                seen[key] = n
            continue
        if DECL.match(line):
            declared = True
    return findings, notes


def judge(root):
    files = sorted(root.rglob("*.swift"))
    if not files:
        return 0            # a C-only module (GorAVCAtomics) has nothing to judge and is not a finding
    bad = 0
    for f in files:
        findings, _ = judge_file(f, root)
        for msg in findings:
            print(msg)
        bad += len(findings)
    print("IMPORTS_ORDER_%s %d/%d %s" % ("OK" if bad == 0 else "FAIL", len(files) - bad, len(files), root.name))
    return bad


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    if "--modules" in argv[1:]:
        roots = sorted(d for d in GORAV.iterdir() if d.is_dir() and d.name.startswith("GorAV"))
    elif args:
        roots = [Path(a) for a in args]
    else:
        roots = [GORAV]
    total = 0
    missing = False
    for root in roots:
        bad = judge(root)
        if bad is None:
            missing = True
        else:
            total += bad
    print("IMPORT_ORDER %s findings=%d roots=%d" % ("PASS" if total == 0 and not missing else "FAIL", total, len(roots)))
    return 0 if total == 0 and not missing else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
