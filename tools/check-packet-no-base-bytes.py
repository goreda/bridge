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
import subprocess
import re
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SOURCE_EXT = {".swift", ".js", ".mjs", ".ts", ".py"}
HARNESS = re.compile(r"^((check|mutate|gate|arm|run|gen|verify)[-_a-z0-9]*\.py|witness-[a-z0-9_-]+\.swift)$")


def changed_dirs():
    """Only the cut directories this tree adds or changes: the historical corpus does not block a new cut."""
    out = subprocess.run(["git", "diff", "--name-only", "origin/main...HEAD", "--", "packets/"], capture_output=True, text=True).stdout
    dirty = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True).stdout
    dirs = {"/".join(l.split("/")[:2]) for l in out.split("\n") if l.strip()}
    dirs |= {"/".join(l.split()[-1].split("/")[:2]) for l in dirty.split("\n") if l.strip()}
    return [pathlib.Path(d) for d in sorted(dirs)]


def main(argv):
    all_mode = "--all" in argv
    argv = [a for a in argv if not a.startswith("--")]
    dirs = [pathlib.Path(a) for a in argv] or ([pathlib.Path("packets")] if all_mode else changed_dirs())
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
    if all_mode:
        print("PACKET_NO_BASE_BYTES_ALL_REPORT (historical corpus: reported, not blocking)")
        return 0
    print("PACKET_NO_BASE_BYTES_RED" if bad else "PACKET_NO_BASE_BYTES_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
