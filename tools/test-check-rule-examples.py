#!/usr/bin/env python3
"""Tests for tools/check-rule-examples.py.

The gate exists because a rule written from the incident in front of the writer inherits that incident's coordinates:
three times on 2026-12-23 a rule that forbids product material was illustrated with a real product name, path or byte
count. Each arm is a shape of that failure or of the two ways it is not a failure:

  1 red     an unmarked `.swift` name with a byte count in an example
  2 red     an unmarked path under Sources/
  3 red     an unmarked revision-like hex string
  4 green   the same coordinate, marked invented on the same line
  5 green   the same coordinate, marked invented on the line above
  6 green   a line that measures the document itself ("this file is 294,427 characters")
  7 green   a bridge document path, which a reader can open - rule 19, not a product coordinate
  8 red     a coordinate inside a fenced block whose opening line carries no marker
"""
import pathlib
import subprocess
import sys
import tempfile

CHECK = pathlib.Path(__file__).resolve().parent / "check-rule-examples.py"


def run(body):
    d = pathlib.Path(tempfile.mkdtemp()) / "RULES.md"
    d.write_text(body, encoding="utf-8")
    return subprocess.run([sys.executable, str(CHECK), str(d)], capture_output=True, text=True)


def main():
    fails = 0

    def arm(name, ok, detail=""):
        nonlocal fails
        print(("ok   " if ok else "FAIL ") + name + (f" - {detail}" if detail and not ok else ""))
        if not ok:
            fails += 1

    r = run("# Rules\n\nA packet carries the card text. For example `PresenterShim.swift` carries 5,112 bytes.\n")
    arm("1 an unmarked symbol and byte count is refused", r.returncode == 1 and "RULE_EXAMPLE_COORDINATE" in r.stdout, r.stdout)

    r = run("# Rules\n\nA packet carries Sources/gor/UI/View.swift and never the bytes.\n")
    arm("2 an unmarked Sources path is refused", r.returncode == 1 and "RULE_EXAMPLE_COORDINATE" in r.stdout, r.stdout)

    r = run("# Rules\n\nA revision is named like 8f537f20b in the ledger.\n")
    arm("3 an unmarked hex string is refused", r.returncode == 1 and "RULE_EXAMPLE_COORDINATE" in r.stdout, r.stdout)

    r = run("# Rules\n\nThe illustration is invented - `PresenterShim.swift`, 5,112 bytes, in none of our trees.\n")
    arm("4 a marked example passes", r.returncode == 0, r.stdout)

    r = run("# Rules\n\nThe illustration is invented on purpose:\n`PresenterShim.swift`, 5,112 bytes.\n")
    arm("5 a marker on the line above passes", r.returncode == 0, r.stdout)

    r = run("# Rules\n\nMeasured on this file: it is 294,427 characters and numbers to 210.\n")
    arm("6 a self-measurement passes", r.returncode == 0, r.stdout)

    r = run("# Rules\n\nThe archive moved to docs/bridge/RULES-ARCHIVE.md and a reader can open it.\n")
    arm("7 a bridge document path passes", r.returncode == 0, r.stdout)

    r = run("# Rules\n\n```\n`PresenterShim.swift` carries 5,112 bytes\n```\n")
    arm("8 an unmarked fenced example is refused", r.returncode == 1 and "RULE_EXAMPLE_COORDINATE" in r.stdout, r.stdout)

    print(("RULE_EXAMPLES_SELFTEST_OK" if fails == 0 else f"RULE_EXAMPLES_SELFTEST_FAILED arms={fails}"))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
