#!/usr/bin/env python3
"""Prove check-placed.py: a withdrawn row is skipped, a live row without a packet still fails.

Three cases in a throwaway repository, because the tool reads its ledger from the repository it sits
in and a test against the real ledger would change it:

  1. a placed row whose packet exists passes, and a placed row whose packet is missing fails with
     PLACED_NO_PACKET;
  2. the same missing row, marked withdrawn in docs/DISPATCH.tsv, is skipped and counted, and the
     run exits 0;
  3. a withdrawn row never prints PLACED_NO_PACKET, so a real missing packet cannot hide behind it;
  4. a packet whose card text is SPEC.md stands, and one carrying both names is found by SPEC.md, so
     the two card-text names do not produce a false "without a packet".
"""
import os
import shutil
import subprocess
import sys
import tempfile

TOOL = os.path.abspath(__file__).replace("test-check-placed.py", "check-placed.py")
PLACED_HEAD = "card\tlab\tpacket\tcut_ts\tpost_sha256\n"
DISPATCH_HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tlanded_at\tstatus\n"


def build(root, dispatch_rows):
    os.makedirs(os.path.join(root, "tools"))
    os.makedirs(os.path.join(root, "docs", "feed"))
    os.makedirs(os.path.join(root, "packets", "dia-1", "card-a"))
    shutil.copy(TOOL, os.path.join(root, "tools", "check-placed.py"))
    open(os.path.join(root, "packets", "dia-1", "card-a", "TASK.md"), "w").write("# a\n")
    open(os.path.join(root, "docs", "feed", "placed.tsv"), "w").write(
        PLACED_HEAD
        + "card-a\t1ns\tpackets/dia-1/card-a\t2026-12-19T00:00:00+03\t\n"
        + "card-b\t1ns\tpackets/dia-1/card-b\t2026-12-19T00:00:00+03\t\n")
    open(os.path.join(root, "docs", "DISPATCH.tsv"), "w").write(DISPATCH_HEAD + "".join(dispatch_rows))
    for cmd in (["git", "init", "-q"], ["git", "add", "-A"],
                ["git", "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"]):
        subprocess.run(cmd, cwd=root, check=True)


def run(root):
    r = subprocess.run([sys.executable, os.path.join(root, "tools", "check-placed.py"), "--ref", "HEAD"],
                       capture_output=True, text=True)
    return r.returncode, r.stdout


def main():
    fails = 0
    with tempfile.TemporaryDirectory() as root:
        build(root, [])
        rc, out = run(root)
        if rc == 1 and "PLACED_NO_PACKET card-b" in out and "PLACED_NO_PACKET card-a" not in out:
            print("OK case 1: a live row without a packet fails, the row with one passes")
        else:
            print("FAIL case 1"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as root:
        build(root, ["card-b\t1ns\t2026-12-19T00:00:00+03\t\t\t\twithdrawn\n"])
        rc, out = run(root)
        if rc == 0 and "PLACED_WITHDRAWN 1 row(s)" in out:
            print("OK case 2: a withdrawn row is skipped and counted, and the run exits 0")
        else:
            print("FAIL case 2"); print(out); fails += 1
        if "PLACED_NO_PACKET" not in out:
            print("OK case 3: a withdrawn row never prints PLACED_NO_PACKET")
        else:
            print("FAIL case 3"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as root:
        build(root, [])
        os.rename(os.path.join(root, "packets", "dia-1", "card-a", "TASK.md"),
                  os.path.join(root, "packets", "dia-1", "card-a", "SPEC.md"))
        os.makedirs(os.path.join(root, "packets", "dia-1", "card-b"))
        open(os.path.join(root, "packets", "dia-1", "card-b", "SPEC.md"), "w").write("# b\n")
        open(os.path.join(root, "packets", "dia-1", "card-b", "TASK.md"), "w").write("# b\n")
        for cmd in (["git", "add", "-A"],
                    ["git", "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "spec"]):
            subprocess.run(cmd, cwd=root, check=True)
        rc, out = run(root)
        if rc == 0 and "PLACED_OK 2 row(s), 0 without a packet" in out and "PLACED_NAMES spec=2" in out:
            print("OK case 4: a SPEC.md packet stands, and a packet with both names is found by SPEC.md")
        else:
            print("FAIL case 4"); print(out); fails += 1

    print("checks=4 fails=%d" % fails)
    print("SELFTEST_OK" if fails == 0 else "SELFTEST_FAIL")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
