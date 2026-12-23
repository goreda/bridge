#!/usr/bin/env python3
"""One mutation per check, so an arm turns its own check red alone."""
import sys

WHICH = sys.argv[1]
text = open("files/fixtures/capture-shape.txt", encoding="utf-8").read().splitlines()
if WHICH == "short-count":
    text = [l.replace("EVIDENCE n=4", "EVIDENCE n=5") if l.startswith("EVIDENCE ") else l for l in text]
elif WHICH == "out-of-order":
    text = [l.replace("q=3", "q=9") if l.startswith("ANSWER q=3") else l for l in text]
elif WHICH == "fourth-verdict":
    text = [l.replace("verdict=cannot-tell", "verdict=probably-the-test") if l.startswith("CLAIM ") else l for l in text]
elif WHICH == "no-route":
    text = [l.replace("ROUTE static", "ROUTE whatever") if l.startswith("ROUTE ") else l for l in text]
print("\n".join(text))
