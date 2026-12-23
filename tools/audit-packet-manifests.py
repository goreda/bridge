#!/usr/bin/env python3
"""How many packets in the whole tree have a MANIFEST that does not describe their bytes.

Why this exists. `tools/check-packet-manifest.py` runs in the push path, but only on the packet
directories the current cut writes (`docs/bridge/precut.sh` reads `git diff` for `packets/<cut>/<card>`).
A packet cut last week is never read again, so a manifest that stopped describing its bytes is
invisible to every green round. Measured on bridge 5395e7669 (2026-12-23): 394 packets, 248 whose
manifest describes their bytes, 146 whose manifest does not - and none of the 146 was visible to a
round. Seventeen of them are packets that were marked withdrawn with a WITHDRAWN.md their manifest
does not list.

What it is not. It does not fail a push and it is not in the gate chain. Some of the stale 146 are
historical by decision: the desk ruled on 2026-12-23 that the withdrawn packets keep their manifests
as they are, because regenerating them would move seventeen packet identities to say what
docs/DISPATCH.tsv already says. So this prints a number and a list; the number is the point. A number
that appears every week and does not move is either a debt someone owns or a check nobody reads, and
both of those are visible once it is printed.

Usage:
    tools/audit-packet-manifests.py                  # whole tree
    tools/audit-packet-manifests.py --quiet          # the count line only
    tools/audit-packet-manifests.py --root <tree>    # a fixture tree, for the test

Exit status is always 0. A non-zero exit would make this a gate, which is the thing it is not.
"""
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent


def main(argv):
    quiet = "--quiet" in argv
    root = pathlib.Path(argv[argv.index("--root") + 1]) if "--root" in argv else HERE
    check = HERE / "tools" / "check-packet-manifest.py"
    packets = sorted({p.parent for p in (root / "packets").rglob("MANIFEST.tsv")})
    stale = []
    for packet in packets:
        run = subprocess.run([sys.executable, str(check), str(packet)],
                             capture_output=True, text=True)
        if run.returncode:
            lines = [l for l in run.stdout.splitlines() if l.strip()]
            stale.append((packet, lines[-1] if lines else "no output"))
    rel = lambda p: str(p.relative_to(root))
    if not quiet:
        for packet, last in stale:
            print("STALE %s | %s" % (rel(packet), last))
    print("AUDIT_PACKET_MANIFESTS packets=%d ok=%d stale=%d"
          % (len(packets), len(packets) - len(stale), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
