#!/usr/bin/env python3
"""Two arms: a card cut with no acceptance is refused, and the two forms that are accepted pass (main, 2026-12-27).

Rule 52 applies to this gate as much as to any other: the work it must let through is a card whose criterion is
written, and a card whose criterion genuinely cannot be known yet but whose moment is named.
"""
import pathlib
import subprocess
import sys
import tempfile

GATE = pathlib.Path(__file__).resolve().parent / "check-card-acceptance.py"


def run(files):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        for rel, text in files.items():
            p = root / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
        # the gate takes a PACKET (the card's directory), not the file inside it
        dirs = sorted({str((root / r).parent) for r in files})
        return subprocess.run([sys.executable, str(GATE)] + dirs, capture_output=True, text=True).stdout


def main():
    ok = True
    a = run({"packets/dia-20990101-0000/no-acceptance/TASK.md": "# a card\n\nsome prose only\n"})
    passed = "CARD_ACCEPTANCE_MISSING" in a
    print(("PASS" if passed else "FAIL") + " a-card-with-no-acceptance-is-refused=%d" % (0 if passed else 1))
    ok = ok and passed

    b = run({"packets/dia-20990101-0000/with-section/TASK.md": "# a card\n\n## Acceptance\n\n- the file holds the line\n"})
    passed = "CARD_ACCEPTANCE_MISSING" not in b
    print(("PASS" if passed else "FAIL") + " a-card-with-an-acceptance-section-passes=%d" % (0 if passed else 1))
    ok = ok and passed

    c = run({"packets/dia-20990101-0000/with-due/TASK.md": "# a card\n\nacceptance due: when the lab returns the run\n"})
    passed = "CARD_ACCEPTANCE_MISSING" not in c
    print(("PASS" if passed else "FAIL") + " a-card-naming-when-its-acceptance-is-written-passes=%d" % (0 if passed else 1))
    ok = ok and passed

    print("TEST_CARD_ACCEPTANCE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
