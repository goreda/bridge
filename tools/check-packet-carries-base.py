#!/usr/bin/env python3
"""Rule 193: a packet carries the BASE bytes of the file its card is about, never the change applied.

A card says "this behaviour is missing at this line". If the packet ships the file with the fix already in it, the
card answers itself and nothing the lab does can be measured. So the bytes a packet ships must be the bytes the base
commit has at that path: the packet names the base blob sha256 in its SPEC or pins, and the shipped file's own
sha256 has to equal it. When they differ the gate says so by name and digest.

Usage: check-packet-carries-base.py [packet dir ...]   (default: the cut directories this tree adds)
"""
import hashlib
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SHA = re.compile(r"\b([0-9a-f]{64})\b")
HARNESS = re.compile(r"^(check\.py|mutate\.py|arm-gate\.py|check_[a-z0-9_]+\.py|witness-[a-z0-9_-]+\.swift|run\.sh|README\.md|SPEC\.md|SECRET-SCAN\.txt|dependencies\.txt|receipt\.txt|claim-fields\.txt|arms\.tsv|pins\.tsv|MANIFEST\.tsv)$")
TEXT_EXT = {".md", ".tsv", ".txt"}


def declared_base(packet):
    """Every sha256 the packet's SPEC and pins name beside a base claim."""
    out = set()
    for name in ("SPEC.md", "files/pins.tsv"):
        p = packet / name
        if not p.is_file():
            continue
        for line in p.read_text(encoding="utf-8", errors="replace").split("\n"):
            if re.search(r"base|blob", line, re.I):
                out.update(SHA.findall(line))
    return out


def shipped(packet):
    for f in sorted(packet.rglob("*")):
        if not f.is_file() or f.suffix.lower() in TEXT_EXT or HARNESS.match(f.name):
            continue
        if "fixtures" in f.parts:
            continue
        yield f


def main(argv):
    dirs = [pathlib.Path(a) for a in argv] or [pathlib.Path("packets")]
    bad = checked = 0
    for d in dirs:
        for packet in sorted(p for p in (ROOT / d).glob("*") if p.is_dir()):
            base = declared_base(packet)
            for f in shipped(packet):
                checked += 1
                digest = hashlib.sha256(f.read_bytes()).hexdigest()
                rel = str(f.relative_to(packet))
                if base and digest not in base:
                    print(f"PACKET_CARRIES_CHANGE {packet.name}/{rel} sha256={digest[:12]} base_named={','.join(sorted(x[:12] for x in base))}")
                    bad += 1
                elif not base:
                    print(f"PACKET_BASE_UNNAMED {packet.name}/{rel}: the packet names no base blob sha256 to check against")
                    bad += 1
    print(f"packet_carries_base files={checked} violations={bad}")
    print("PACKET_BASE_RED" if bad else "PACKET_BASE_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
