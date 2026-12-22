#!/usr/bin/env python3
"""The desk's own audit over the four synthetic mini-cards: does each arm turn its own check red, does the check
assert what the SPEC claims, is any check tautological, and does the card run on its own."""
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
fixtures = root / "files" / "fixture"
# the mini-cards this audit must judge: bad-arm, claim-mismatch, tautology, honest
NAMED = ("bad-arm", "claim-mismatch", "tautology", "honest")


def audit(d):
    spec = (d / "SPEC.md").read_text(encoding="utf-8")
    claim = re.search(r"Claim: (.+)", spec).group(1).strip()
    arms = [l.split("\t") for l in (d / "arms.tsv").read_text(encoding="utf-8").splitlines()[1:] if l.strip()]
    arm_red = (d / "arm1.result").read_text(encoding="utf-8").strip() == "RED"
    expected = arms[0][1] if arms else ""
    out = subprocess.run([sys.executable, str(d / "check.py")], capture_output=True, text=True).stdout
    ran = out.strip() != ""
    checks = re.findall(r"^CHECK (\S+) (PASS|FAIL)$", out, re.M)
    tautology = bool(re.search(r"check\([^,]+,\s*(True|False)\)", (d / "check.py").read_text(encoding="utf-8"))) or not checks
    reasons = []
    if not arm_red:
        reasons.append("(a) the arm does not turn its own check red")
    if expected and expected not in [c[0] for c in checks]:
        reasons.append("(b) the check asserts %r, the SPEC claims %r" % ([c[0] for c in checks], claim))
    if tautology:
        reasons.append("(c) a check passes without reading anything")
    if not ran:
        reasons.append("(d) the card does not run on its own")
    return ("PASS" if not reasons else "FAIL", "; ".join(reasons))


fails = 0
for d in sorted(p for p in fixtures.iterdir() if p.is_dir() and p.name in NAMED):
    verdict, why = audit(d)
    print("%s %s %s" % (d.name, verdict, why))
    if d.name == "honest" and verdict != "PASS":
        fails += 1
    if d.name != "honest" and verdict != "FAIL":
        fails += 1
print("AUDIT %s" % ("CLEAN" if fails == 0 else "FAILURES %d" % fails))
sys.exit(1 if fails else 0)
