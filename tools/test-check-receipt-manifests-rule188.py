#!/usr/bin/env python3
"""Rule 188: the receipt gate audits image claims, and an image claim is a row with a landing_commit."""
import os
import pathlib
import subprocess
import sys
import tempfile

HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\tintegrator\ttarget_tree\tlanding_commit\tverified_at\tarms_present\tpin_update\n"


def run(root):
    env = dict(os.environ, RECEIPT_ROOT=str(root))
    return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-receipt-manifests.py"), "docs/DISPATCH.tsv"],
                          capture_output=True, text=True, env=env, cwd=str(root))


def case(landing):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "packets" / "dia-20261223-0000" / "a-card").mkdir(parents=True)
        row = f"a-card\t1ns\t2026-12-23\tpackets/dia-20261223-0000/a-card\t\treturned - measured the packet\t\t\t\t\t{landing}\t\t\t\n"
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + row, encoding="utf-8")
        return run(root)


def main():
    loose = case("")
    landed = case("3788b9d7")
    ok = loose.returncode == 0 and landed.returncode == 1
    print(("PASS" if ok else "FAIL") + f" no-landing-commit={loose.returncode} ({loose.stdout.strip().splitlines()[-1] if loose.stdout.strip() else loose.stderr.strip()[-90:]}) landing-commit={landed.returncode} ({landed.stdout.strip().splitlines()[-1] if landed.stdout.strip() else landed.stderr.strip()[-90:]})")
    print("TEST_RECEIPT_RULE188_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
