#!/usr/bin/env python3
"""Prove check-placed.py: a withdrawn row is skipped, a returned card is closed, a live row without a
packet still fails.

Three cases in a throwaway repository, because the tool reads its ledger from the repository it sits
in and a test against the real ledger would change it:

  1. a placed row whose packet exists passes, and a placed row whose packet is missing fails with
     PLACED_NO_PACKET;
  2. the same missing row, marked withdrawn in docs/DISPATCH.tsv, is skipped and counted, and the
     run exits 0;
  3. a withdrawn row never prints PLACED_NO_PACKET, so a real missing packet cannot hide behind it;
  4. a packet whose card text is SPEC.md stands, and one carrying both names is found by SPEC.md, so
     the two card-text names do not produce a false "without a packet";
  5. a card with a RETURNS row and pulled_at on its ledger rows is closed: its removed packet is skipped,
     counted as returned, and the run exits 0;
  6. the same card with the pull taken out of the ledger is a placement again and fails, so the RETURNS
     row alone cannot close a card;
  7. the same card with the RETURNS row taken out is a placement again and fails, so a pull alone cannot
     close a card either - the two pieces of evidence are both required, and no status label replaces them.
"""
import os
import shutil
import subprocess
import sys
import tempfile

TOOL = os.path.abspath(__file__).replace("test-check-placed.py", "check-placed.py")
PLACED_HEAD = "card\tlab\tpacket\tcut_ts\tpost_sha256\n"
DISPATCH_HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\n"


CROUPIER_HEAD = "path\tsource repo@sha\tcard\tplaced_at\tpulled_at\tdeleted_at\tplacement\trepointed_at\n"


def build(root, dispatch_rows, croupier_rows=(), returns_rows=()):
    os.makedirs(os.path.join(root, "tools"))
    os.makedirs(os.path.join(root, "docs", "feed"))
    os.makedirs(os.path.join(root, "packets", "dia-1", "card-a"))
    shutil.copy(TOOL, os.path.join(root, "tools", "check-placed.py"))
    # The gate imports the desk's shared modules from its own directory (gatebase, git_depth). A fixture that
    # copies the gate and not its modules tests an ImportError, not the gate, so the module set travels with it.
    src_tools = os.path.dirname(TOOL)
    for m in sorted(os.listdir(src_tools)):
        if m.endswith(".py") and not m.startswith("test-") and m != "check-placed.py":
            shutil.copy(os.path.join(src_tools, m), os.path.join(root, "tools", m))
    open(os.path.join(root, "packets", "dia-1", "card-a", "TASK.md"), "w").write("# a\n")
    open(os.path.join(root, "docs", "feed", "placed.tsv"), "w").write(
        PLACED_HEAD
        + "card-a\t1ns\tpackets/dia-1/card-a\t2026-12-19T00:00:00+03\t\n"
        + "card-b\t1ns\tpackets/dia-1/card-b\t2026-12-19T00:00:00+03\t\n")
    open(os.path.join(root, "docs", "DISPATCH.tsv"), "w").write(DISPATCH_HEAD + "".join(dispatch_rows))
    open(os.path.join(root, "docs", "CROUPIER.tsv"), "w").write(CROUPIER_HEAD + "".join(croupier_rows))
    open(os.path.join(root, "RETURNS-1NS.md"), "w").write("# RETURNS\n\n" + "".join(returns_rows))
    for cmd in (["git", "init", "-q"], ["git", "add", "-A"],
                ["git", "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"]):
        subprocess.run(cmd, cwd=root, check=True)


def run(root):
    # The gate reads its ledger and resolves its ref from the repository it is run in, so the run happens in the
    # fixture. Inheriting this checkout's directory made every case measure the desk's own tree instead.
    r = subprocess.run([sys.executable, os.path.join(root, "tools", "check-placed.py"), "--ref", "HEAD"],
                       capture_output=True, text=True, cwd=root)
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
        build(root, ["card-b\t1ns\t2026-12-19T00:00:00+03\t\t\twithdrawn\n"])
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
        if rc == 0 and "PLACED_OK 2 open + 0 historical, 0 without a packet" in out and "PLACED_NAMES spec=2" in out:
            print("OK case 4: a SPEC.md packet stands, and a packet with both names is found by SPEC.md")
        else:
            print("FAIL case 4"); print(out); fails += 1

    card_b_row = "packets/dia-1/card-b/TASK.md\tgoreda/bridge@abc\tcard-b\t2026-12-19T00:00:00+03\t%s\t%s\t\t\n"
    returns_row = "| `card-b` | 1ns | 2026-12-19 | \"verdict\" | `abc` | - | - | - | returned |\n"

    with tempfile.TemporaryDirectory() as root:
        build(root, [], croupier_rows=[card_b_row % ("2026-12-19T01:00:00+03", "")], returns_rows=[returns_row])
        rc, out = run(root)
        if rc == 0 and "PLACED_RETURNED 1 row(s) skipped" in out and "PLACED_OK 1 open" in out:
            print("OK case 5: a RETURNS row plus pulled_at closes the card, and its removed packet is skipped")
        else:
            print("FAIL case 5"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as root:
        build(root, [], croupier_rows=[card_b_row % ("", "")], returns_rows=[returns_row])
        rc, out = run(root)
        if rc == 1 and "PLACED_NO_PACKET card-b" in out:
            print("OK case 6: a RETURNS row without a pull does not close the card, and the run is red")
        else:
            print("FAIL case 6"); print(out); fails += 1

    with tempfile.TemporaryDirectory() as root:
        build(root, [], croupier_rows=[card_b_row % ("2026-12-19T01:00:00+03", "")], returns_rows=[])
        rc, out = run(root)
        if rc == 1 and "PLACED_NO_PACKET card-b" in out:
            print("OK case 7: a pull without a RETURNS row does not close the card, and the run is red")
        else:
            print("FAIL case 7"); print(out); fails += 1

    # 8. the ledger as it actually is: a DECLARATION block above the header. Until 2027-01-02 this gate read lines[0] as
    # the header and printed "has no placement column" against docs/CROUPIER.tsv itself, so its green was a silence.
    with tempfile.TemporaryDirectory() as root:
        build(root, [], croupier_rows=[], returns_rows=[])
        led = os.path.join(root, "docs", "CROUPIER.tsv")
        body = open(led, encoding="utf-8").read()
        with open(led, "w", encoding="utf-8") as f:
            f.write("# DECLARATION, 2026-12-28, at the head of the ledger because it is a fact about the ledger.\n"
                    "#\n"
                    "# 6463 of this file's data rows carry a pin that resolves in no ref.\n"
                    "\n" + body)
        subprocess.run(["git", "-C", root, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qam", "declared"],
                       check=True)
        rc, out = run(root)
        # The fixture is red on its own account (card-b has no packet), so this arm does not ask for rc=0: it asks
        # whether the ledger was READ. "has no placement column" is what the gate printed before 2027-01-02, and
        # PLACED_NAMES is a line it can only print after reading the header and the rows.
        if "has no placement column" not in out and "PLACED_FAIL" not in out and "PLACED_NAMES" in out:
            print("OK case 8: a DECLARATION block above the header is read, not refused")
        else:
            print("FAIL case 8"); print(out); fails += 1

    print("checks=8 fails=%d" % fails)
    print("SELFTEST_OK" if fails == 0 else "SELFTEST_FAIL")
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
