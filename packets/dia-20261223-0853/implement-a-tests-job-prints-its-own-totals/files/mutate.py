#!/usr/bin/env python3
"""The mutations each arm uses: one per check, so an arm can only turn its own check red."""
import sys

WHICH = sys.argv[1]
base = {
    "standdown-without-marker": "files/fixtures/log-standdown.txt",
    "standdown-with-counts": "files/fixtures/log-standdown.txt",
    "two-totals": "files/fixtures/log-tests.txt",
}.get(WHICH, "files/fixtures/log-tests.txt")
text = open(base, encoding="utf-8").read().splitlines()
if WHICH == "no-line":
    text = [l for l in text if not l.startswith("TOTALS ")]
elif WHICH == "bare-numbers":
    text = ["TOTALS 146 146 0" if l.startswith("TOTALS ") else l for l in text]
elif WHICH == "named-twice":
    text = [("TOTALS executed=146 executed=146 passed=146 failed=0" if l.startswith("TOTALS ") else l) for l in text]
elif WHICH == "disagree":
    text = ["TOTALS executed=150 passed=150 failed=0" if l.startswith("TOTALS ") else l for l in text]
elif WHICH == "standdown-without-marker":
    text = [l for l in text if not l.startswith("STAND_DOWN ")]
elif WHICH == "standdown-with-counts":
    text = ["TOTALS executed=4 passed=4 failed=0" if l.startswith("TOTALS ") else l for l in text]
elif WHICH == "two-totals":
    text = text + ["TOTALS executed=146 passed=146 failed=0"]
print("\n".join(text))
