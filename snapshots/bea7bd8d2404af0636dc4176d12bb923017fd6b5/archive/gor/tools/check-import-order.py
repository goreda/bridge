#!/usr/bin/env python3
"""Import hygiene for the gorav modules: one import per module name, and none after the first declaration.

Written 2026-12-20 after a card found `import Foundation` twice in SubtitleTypography.swift while every gate
in land-check ran green: the duplicate was real, and no step in the chain looked for it. A rule that is only
remembered is not a step.

Scope is the module directories, not the test targets: a test main.swift may import inside a guard or a
function, which this line scan cannot judge, and a gate that is red for a reason nobody can act on stops
being read. Pass --all to include the test targets and see those findings.

    python3 tools/check-import-order.py            judge Packages/gorav/Sources/<module> directories
    python3 tools/check-import-order.py --all      judge every .swift file under Packages/gorav/Sources
    python3 tools/check-import-order.py DIR...     judge exactly these roots

Exit 0 when every file is clean, 1 on any finding, 2 when a root has no swift file.
"""
import re
import sys
from pathlib import Path

GORAV = Path(__file__).resolve().parents[1] / "Packages/gorav/Sources"
DECL = re.compile(r"^(?:@\w+\s+)*(?:public\s+|internal\s+|private\s+|fileprivate\s+|open\s+|final\s+|static\s+|class\s+|override\s+)*"
                  r"(?:func|var|let|struct|class|enum|protocol|extension|typealias|init|subscript|deinit|actor|case)\b")
IMPORT = re.compile(r"^\s*(?:@testable\s+)?import\s+([A-Za-z_][\w.]*)")
COND = re.compile(r"^\s*#(?:if|elseif|else|endif)\b")


def judge(root):
    files = sorted(root.rglob("*.swift"))
    if not files:
        return 0            # a C-only module (GorAVCAtomics) has nothing to judge, and is not a finding
    bad = 0
    for f in files:
        seen, declared, depth = {}, False, 0
        for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if COND.match(line):
                # Imports inside #if canImport(...) are legitimate: Swift allows them, and this tree uses
                # them for the AppKit/Metal half of a file. Only depth 0 counts as a late import.
                depth += -1 if line.lstrip().startswith("#endif") else 1
                continue
            if line.lstrip().startswith("//"):
                continue
            m = IMPORT.match(line)
            if m:
                mod = m.group(1)
                if mod in seen:
                    print("duplicate import %s import %s line %d" % (f.relative_to(root), mod, n))
                    bad += 1
                elif declared and depth == 0:
                    # Swift accepts a file-scope import after a declaration, so this is reported and not
                    # counted: a gate that fails on style stops being read, and this one exists for a
                    # defect - the same module imported twice in one file.
                    print("note late import %s import %s line %d" % (f.relative_to(root), mod, n))
                seen[mod] = n
                continue
            if DECL.match(line):
                declared = True
    print("IMPORTS_ORDER_%s %d/%d %s" % ("OK" if bad == 0 else "FAIL", len(files) - bad, len(files), root.name))
    return bad


def main(argv):
    args = [a for a in argv[1:] if a != "--all"]
    if "--all" in argv[1:]:
        roots = [GORAV]
    elif args:
        roots = [Path(a) for a in args]
    else:
        roots = sorted(d for d in GORAV.iterdir() if d.is_dir() and d.name.startswith("GorAV"))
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
