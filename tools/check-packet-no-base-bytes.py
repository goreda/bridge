#!/usr/bin/env python3
"""Rule 196: a packet carries the card's text, never the base file.

The base file (FrameCadence.swift, app.js, ...) travels to the lab over its own private channel. On the bridge it
raises two problems at once: the disclosure argument, and the question of whether the lab should build its own clone.
A packet that lists a base source file is red; a packet that carries only the card's text, the wanted behaviour and
the acceptance is green.

Usage: check-packet-no-base-bytes.py [packet dir ...]   (default: packets)
"""
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SOURCE_EXT = {".swift", ".js", ".mjs", ".ts", ".tsx", ".py", ".lua", ".c", ".h", ".rs", ".m", ".mm", ".java", ".go", ".rb"}
HARNESS = re.compile(r"^(check\.py|mutate\.py|arm-gate\.py|check_[a-z0-9_]+\.py|mutate_[a-z0-9_]+\.py|witness-[a-z0-9_-]+\.swift)$")


def main(argv):
    dirs = [pathlib.Path(a) for a in argv] or [pathlib.Path("packets")]
    bad = checked = 0
    for d in dirs:
        for f in sorted((ROOT / d).rglob("*")):
            if not f.is_file():
                continue
            checked += 1
            rel = str(f.relative_to(ROOT))
            if f.suffix.lower() in SOURCE_EXT and not HARNESS.match(f.name):
                print(f"PACKET_BASE_BYTES {rel}")
                bad += 1
    print(f"packet_no_base_bytes files={checked} violations={bad}")
    print("PACKET_NO_BASE_BYTES_RED" if bad else "PACKET_NO_BASE_BYTES_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
