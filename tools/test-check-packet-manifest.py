#!/usr/bin/env python3
"""The manifest check refuses a packet that is not what its manifest says, and the audit counts it.

Two things are tested together because the second is worthless if the first is wrong: a packet whose
directory holds a file the manifest does not list must fail `check-packet-manifest.py`, and
`audit-packet-manifests.py` must count that packet as stale and still exit 0 - it prints a number, it
does not fail a push.
"""
import hashlib
import os
import subprocess
import sys
import tempfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
CHECK = TOOLS / "check-packet-manifest.py"
AUDIT = TOOLS / "audit-packet-manifests.py"


def packet(root, name, files, listed):
    d = root / "packets" / name
    d.mkdir(parents=True)
    for f, body in files.items():
        p = d / f
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(body)
    rows = ["path\tbytes\tsha256\trole"]
    for f in listed:
        b = (d / f).read_bytes()
        rows.append("%s\t%d\t%s\t%s" % (f, len(b), hashlib.sha256(b).hexdigest(), "card"))
    (d / "MANIFEST.tsv").write_text("\n".join(rows) + "\n", encoding="utf-8")
    return d


def main():
    fail = 0
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        good = packet(root, "cut/good", {"SPEC.md": b"card\n"}, ["SPEC.md"])
        bad = packet(root, "cut/bad", {"SPEC.md": b"card\n", "EXTRA.md": b"unlisted\n"}, ["SPEC.md"])

        ok = subprocess.run([sys.executable, str(CHECK), str(good)], capture_output=True, text=True)
        if ok.returncode != 0 or "PACKET_MANIFEST_OK" not in ok.stdout:
            print("FAIL a packet whose manifest lists every file was refused: %r" % ok.stdout)
            fail = 1

        refused = subprocess.run([sys.executable, str(CHECK), str(bad)], capture_output=True, text=True)
        if refused.returncode == 0 or "UNLISTED EXTRA.md" not in refused.stdout:
            print("FAIL an unlisted file did not fail the check: %r" % refused.stdout)
            fail = 1

        audit = subprocess.run([sys.executable, str(AUDIT), "--root", str(root)],
                               capture_output=True, text=True)
        if audit.returncode != 0:
            print("FAIL the audit exited %d; it prints a number and does not fail a push" % audit.returncode)
            fail = 1
        if "AUDIT_PACKET_MANIFESTS packets=2 ok=1 stale=1" not in audit.stdout:
            print("FAIL the audit did not count one stale packet: %r" % audit.stdout)
            fail = 1
        if "STALE packets/cut/bad" not in audit.stdout:
            print("FAIL the audit did not name the stale packet: %r" % audit.stdout)
            fail = 1

    if not fail:
        print("AUDIT_AND_MANIFEST_OK 2 packets, 1 stale, check refuses an unlisted file")
    return fail


if __name__ == "__main__":
    sys.exit(main())
