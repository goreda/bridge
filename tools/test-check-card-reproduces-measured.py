#!/usr/bin/env python3
"""test-check-card-reproduces-measured.py - the third accepted form, and its two refusals.

`check-card-reproduces.py` accepts three spellings of one requirement: the base and the bytes. The third,
`files/measured-at.txt`, is for a card cut BEFORE the work whose claim is an absence at its base. It was added on
2026-12-29 after `implement-a-privacy-certificate-issued-at-intake` was cut in exactly that shape and the gate redded it
for not using one of the two older spellings.

The form is narrow on purpose, so this checks the four answers that keep it narrow:

  base + sha256 + an absence recorded        -> NOT_RUN, exit 0
  base + an absence, no sha256 pin           -> RED, exit 1
  a sha256 pin and an absence at ANOTHER base-> RED, exit 1
  a sha256 pin at the card's base, no absence-> RED, exit 1 (this is `implement-expire-is-idempotent`: it pins line
                                                references and claims a behaviour, and reading its measurement as a
                                                reproduction would move a declined card to not_run)

Usage: test-check-card-reproduces-measured.py
"""
import os
import shutil
import subprocess
import sys
import tempfile

GATE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check-card-reproduces.py")
CARD = "implement-a-privacy-certificate-issued-at-intake"
BASE = "03dba5ceea33ec0cd07a5a44d5aa93caac5386b3"
OTHER = "0123456789abcdef0123456789abcdef01234567"
PIN = "eb79e83fb9348b5875857306d9ad6597291ff89d9d2cfae95aa621fe3d1cbaac"
HEAD = "card\tlab\tstatus\n"


def build(root, measured):
    card = os.path.join(root, "packets", "dia-20261229-1300", CARD)
    os.makedirs(os.path.join(card, "files"))
    open(os.path.join(card, "SPEC.md"), "w").write(
        "Card: %s\n\nBase: bridge main at `%s`\n\nThis packet is cut before the work: the certificate file is absent "
        "at the base, and the absence is the card.\n" % (CARD, BASE[:9]))
    open(os.path.join(card, "files", "measured-at.txt"), "w").write(measured)
    os.makedirs(os.path.join(root, "docs"))
    open(os.path.join(root, "docs", "DISPATCH.tsv"), "w").write(HEAD + "%s\trig seat\tready\n" % CARD)
    return root


def run(root):
    p = subprocess.run([sys.executable, GATE], cwd=root, capture_output=True, text=True)
    return p.returncode, p.stdout


def main():
    at_base = "2026-12-29 13:00 +03\n\nbridge %s\n\nWhat is absent at that commit:\n\n  a.tsv  absent from the tree\n  a.swift 12 B  sha256 %s\n"
    cases = [
        ("base, pin and a recorded absence is NOT_RUN, never a pass",
         at_base % (BASE, PIN), 0, "CARD_REPRODUCES_OK cards=1 red=0 not_run=1"),
        ("the same measurement with no sha256 pin reds",
         "2026-12-29 13:00 +03\n\nbridge %s\n\nthe file is absent from the tree\n" % BASE, 1, "carries no sha256 pin"),
        ("the same measurement at another base reds",
         at_base % (OTHER, PIN), 1, "is measured at"),
        ("a pinned reading with no absence is not a reproduction",
         "2026-12-29 13:00 +03\n\nbridge %s\n\nfile a.swift\nsha256 %s\n" % (BASE, PIN), 1,
         "CARD_REPRODUCES_RED cards=1 red=1"),
    ]
    fails = 0
    for label, measured, want_rc, want_text in cases:
        root = tempfile.mkdtemp(prefix="ccrm-")
        try:
            build(root, measured)
            rc, out = run(root)
            ok = rc == want_rc and want_text in out
            print("%s %s%s" % ("OK  " if ok else "FAIL", label,
                               "" if ok else "\n     want rc=%d and %r\n     got  rc=%d\n%s"
                               % (want_rc, want_text, rc, out)))
            if not ok:
                fails += 1
        finally:
            shutil.rmtree(root)
    print("checks=%d fails=%d" % (len(cases), fails))
    if fails:
        print("SELFTEST_FAILED")
        return 1
    print("SELFTEST_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
