#!/usr/bin/env python3
"""The witness: the control cannot reach the case it asserts, and here is the measurement.

Builds nothing and fakes nothing. It runs the real control on this tree and reads the two numbers that disagree: the
fixture packets the control writes (`packets/cut/<name>`) and the packet directories the sweep counts
(`packets/dia-*/*`).
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]


def run(args):
    return subprocess.run([sys.executable] + args, cwd=str(ROOT), capture_output=True, text=True)


def main():
    out = run(["tools/test-check-packet-manifest.py"])
    text = out.stdout + out.stderr
    print("control exit=%d" % out.returncode)
    for line in text.splitlines():
        if line.startswith(("FAIL", "PASS", "TEST_CHECK_PACKET_MANIFEST")):
            print("  " + line[:200])

    m = re.search(r"PACKET_MANIFEST_OK scope=tree packets=(\d+) rows=(\d+)", text)
    packets, rows = (int(m.group(1)), int(m.group(2))) if m else (-1, -1)
    print("sweep packets=%d rows=%d" % (packets, rows))

    fixture = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "packets" / "cut").glob("*/MANIFEST.tsv"))
    counted = sorted(p.name for p in (ROOT / "packets").glob("dia-*/*") if p.is_dir() and (p / "MANIFEST.tsv").is_file())
    print("fixture manifests the control writes: %d %s" % (len(fixture), fixture))
    print("packet directories the sweep counts: %d (e.g. %s)" % (len(counted), ", ".join(counted[:3])))

    red_control = out.returncode != 0
    zero_scope = packets == 0
    print("CONTROL_FAILS_HERE=%d SWEEP_SCOPE_ZERO=%d" % (red_control, zero_scope))
    if red_control and zero_scope:
        print("REPRODUCED the control fails and the sweep it drives counted no packet: its fixtures are not where the "
              "sweep looks")
        return 0
    print("NOT_REPRODUCED the control passes or the sweep counted packets, so this card's premise no longer holds")
    return 1


if __name__ == "__main__":
    sys.exit(main())
