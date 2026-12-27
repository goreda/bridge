#!/usr/bin/env python3
"""Block 2536 decides what may not cross the bridge, and this test holds the gate to that decision (main, 2026-12-27).

The owner's block refuses CONTENT: the whole source file, the product diff, the 20+ line code block. It names file
paths among what may stay public, because a card that cannot say which file it is about is not a card. The gate used
to refuse a product path inside a record as well, which is stricter than the block, and on 2026-12-27 that held 25
card cells red for naming files the owner had said they may name.

Four arms, each named, and the three red ones are what keeps this from being a gate that accepts everything.
"""
import pathlib
import subprocess
import sys
import tempfile

GATE = pathlib.Path(__file__).resolve().parent / "check-bridge-no-source.py"


def run(files):
    """files: {relative path: text}. Returns the gate's stdout for those files as an incoming change."""
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        for rel, text in files.items():
            p = root / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
        return subprocess.run([sys.executable, str(GATE), "--incoming", str(root)],
                              capture_output=True, text=True).stdout


def main():
    ok = True

    whole = run({"Sources/GorAVCore/Boundary.swift": "import Foundation\nstruct Boundary { let a = 1 }\n"})
    a = "WHOLE_SOURCE_FILE" in whole
    print(("PASS" if a else "FAIL") + " whole-source-file-is-refused=%d" % (0 if a else 1))
    ok = ok and a

    diff = run({"fix.patch": "--- a/Sources/GorAVCore/Boundary.swift\n+++ b/Sources/GorAVCore/Boundary.swift\n"
                             "@@ -1 +1 @@\n-a\n+b\n"})
    b = "PRODUCT_DIFF" in diff
    print(("PASS" if b else "FAIL") + " product-diff-is-refused=%d" % (0 if b else 1))
    ok = ok and b

    block = "\n".join(["# a note", "", "```"] + ["let v%d = compute(%d)" % (i, i) for i in range(25)] + ["```"])
    longblock = run({"note.md": block + "\n"})
    c = "LONG_CODE_BLOCK" in longblock
    print(("PASS" if c else "FAIL") + " long-code-block-is-refused=%d" % (0 if c else 1))
    ok = ok and c

    # Desk revision 38 (2026-12-25 04:02): a public row may name the packet pin, the lab, the target tree and the
    # state; a product path belongs to the private assignment. The cell is dated today, so it is refused - and the
    # arm went back to RED when the rule was re-tightened, which is the whole point of keeping it.
    cell = run({"cells.tsv": "card\tstatus_note\nx-card\twitnessed by the lane, 2026-12-27 05:33: "
                             "Sources/GorAVCore/Boundary.swift:2 is the mechanism\n"})
    d = "PRODUCT_PATH_IN_RECORD" in cell and "revision 38" in cell
    print(("PASS" if d else "FAIL") + " card-cell-naming-a-path-is-refused=%d" % (0 if d else 1))
    ok = ok and d

    # The arm this gate needed and did not have (main, 2026-12-27): a rule that refuses must carry, as a test, the
    # legitimate work it must not refuse. Here that is a row written before the rule took effect: it names a path,
    # it is residue, and it passes. Without this arm a future tightening that swept history would go green.
    old_row = run({"old-cells.tsv": "card\tstatus_note\ny-card\t2026-12-20 05:00: the mechanism is in "
                                    "Sources/GorAVCore/Boundary.swift line 2\n"})
    e = ("PRODUCT_PATH_IN_RECORD" not in old_row) and ("RESIDUE" in old_row or "RECORD_PATHS" in old_row)
    print(("PASS" if e else "FAIL") + " a-row-before-the-rule-is-not-refused=%d" % (0 if e else 1))
    ok = ok and e

    print("TEST_NO_SOURCE_RECORD_PATHS_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
