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
        good = packet(root, "dia-cut/good", {"SPEC.md": b"card\n"}, ["SPEC.md"])
        bad = packet(root, "dia-cut/bad", {"SPEC.md": b"card\n", "EXTRA.md": b"unlisted\n"}, ["SPEC.md"])

        ok = subprocess.run([sys.executable, str(CHECK), str(good)], capture_output=True, text=True)
        if ok.returncode != 0 or "PACKET_MANIFEST_OK" not in ok.stdout:
            print("FAIL a packet whose manifest lists every file was refused: %r" % ok.stdout)
            fail = 1
        # The pass line must say what it looked at: a bare rows=N read like a tree-wide green and was not one.
        if "scope=dir" not in ok.stdout or "rows=1" not in ok.stdout:
            print("FAIL the pass line does not name its scope and count: %r" % ok.stdout)
            fail = 1

        refused = subprocess.run([sys.executable, str(CHECK), str(bad)], capture_output=True, text=True)
        if refused.returncode == 0 or "UNLISTED scope=dir" not in refused.stdout or "EXTRA.md" not in refused.stdout:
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
        if "STALE packets/dia-cut/bad" not in audit.stdout:
            print("FAIL the audit did not name the stale packet: %r" % audit.stdout)
            fail = 1

        # The sweep, both directions, on the same temp tree: the two packets are counted, and the bad one is named.
        sweep = subprocess.run([sys.executable, str(CHECK), "--all", "--root", str(root)],
                               capture_output=True, text=True)
        if sweep.returncode == 0:
            print("FAIL the tree sweep passed a tree holding a stale packet: %r" % sweep.stdout)
            fail = 1
        if "PACKET_MANIFEST_FAIL scope=tree packets=2 rows=2 bad_packets=1" not in sweep.stdout:
            print("FAIL the sweep did not count two packets and one bad: %r" % sweep.stdout)
            fail = 1
        if "scope=tree dir=" not in sweep.stdout:
            print("FAIL the sweep did not name the failing packet with its scope: %r" % sweep.stdout)
            fail = 1

        # The other direction: a clean tree must print the tree's own numbers, not a silent zero.
        clean_root = Path(tmp) / "clean"
        clean_root.mkdir()
        packet(clean_root, "dia-cut/only", {"SPEC.md": b"card\n"}, ["SPEC.md"])
        clean = subprocess.run([sys.executable, str(CHECK), "--all", "--root", str(clean_root)],
                               capture_output=True, text=True)
        if clean.returncode != 0 or "PACKET_MANIFEST_OK scope=tree packets=1 rows=1" not in clean.stdout:
            print("FAIL a clean tree did not report its own packets and rows: %r" % clean.stdout)
            fail = 1

        # No scope at all is its own token, not an OK line that reads like a pass.
        nothing = subprocess.run([sys.executable, str(CHECK)], capture_output=True, text=True)
        if nothing.returncode != 0 or "PACKET_MANIFEST_NOTHING scope=none packets=0 rows=0" not in nothing.stdout:
            print("FAIL the empty scope is not named with its own token: %r" % nothing.stdout)
            fail = 1

        # A flag this gate does not understand is refused, never interpreted (rule 17).
        badarg = subprocess.run([sys.executable, str(CHECK), "--nope"], capture_output=True, text=True)
        if badarg.returncode != 2 or "BAD_ARG" not in badarg.stdout:
            print("FAIL an unknown flag was not refused with exit 2: rc=%d %r" % (badarg.returncode, badarg.stdout))
            fail = 1

    if not fail:
        print("AUDIT_AND_MANIFEST_OK 2 packets, 1 stale, unlisted file refused, sweep counts both directions, empty scope named")
    return fail


if __name__ == "__main__":
    sys.exit(main())
