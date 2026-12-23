#!/usr/bin/env python3
"""The mutations each arm uses: one per check, so an arm can only turn its own check red."""
import sys

WHICH = sys.argv[1]
text = open("files/fixtures/log-shape.txt", encoding="utf-8").read().splitlines()
if WHICH == "no-line":
    text = [l for l in text if not l.startswith("TOTALS ")]
elif WHICH == "bare-numbers":
    text = ["TOTALS 146 146 146 0" if l.startswith("TOTALS ") else l for l in text]
elif WHICH == "named-twice":
    text = [("TOTALS discovered=146 discovered=146 executed=146 passed=146 failed=0"
             if l.startswith("TOTALS ") else l) for l in text]
elif WHICH == "disagree":
    text = ["TOTALS discovered=150 executed=150 passed=150 failed=0" if l.startswith("TOTALS ") else l for l in text]
print("\n".join(text))
