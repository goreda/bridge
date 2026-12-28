#!/usr/bin/env python3
"""Rule 193's negative test: base bytes green, the change applied red, and each mode reads the file set it names.

  base bytes          the shipped file is the base the packet names            -> green
  change applied      the same packet ships the base plus the fix              -> red, PACKET_CARRIES_CHANGE
  base unnamed        the packet names no base blob at all                     -> red, PACKET_BASE_UNNAMED
  no cut pending      a bare run with nothing added by this tree               -> PACKET_BASE_NO_CUT, green
  --all baselined     an unnamed old packet listed in the baseline             -> green, counted
  --all new           an unnamed packet that is not in the baseline            -> red
  --all carries       a baselined packet that ships the change applied         -> red anyway
"""
import hashlib
import os
import pathlib
import subprocess
import sys
import tempfile

BASE = b"let a = 1\n"
CHANGED = b"let a = 1\nlet b = 2\n"
CHECK = str(pathlib.Path(__file__).resolve().parent / "check-packet-carries-base.py")


def packet(root, cut, card, payload, declare):
    pkt = pathlib.Path(root) / "packets" / cut / card
    (pkt / "files").mkdir(parents=True, exist_ok=True)
    (pkt / "files" / "app.js").write_bytes(payload)
    sha = hashlib.sha256(BASE).hexdigest()
    body = ("Base: middots 9148d1f8\nbase blob sha256 `%s`\n" % sha) if declare else "Base: middots 9148d1f8\n"
    (pkt / "SPEC.md").write_text(body, encoding="utf-8")
    return pkt


def run(root, *args):
    env = dict(os.environ, CUT_ROOT=str(root))
    return subprocess.run([sys.executable, CHECK, *args], capture_output=True, text=True, env=env, cwd=str(root))


def main():
    ok = True
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        packet(root, "dia-20261223-0345", "base-card", BASE, True)
        packet(root, "dia-20261223-0345", "change-card", CHANGED, True)
        packet(root, "dia-20261223-0345", "unnamed-card", BASE, False)

        good = run(root, "packets/dia-20261223-0345")
        changed = run(root, "packets/dia-20261223-0345")
        ok &= good.returncode == 1 and "PACKET_CARRIES_CHANGE" in good.stdout and "PACKET_BASE_UNNAMED" in good.stdout

        # one clean cut directory on its own
        with tempfile.TemporaryDirectory() as d2:
            root2 = pathlib.Path(d2)
            packet(root2, "dia-20261223-0345", "base-card", BASE, True)
            clean = run(root2, "packets/dia-20261223-0345")
            ok &= clean.returncode == 0 and "PACKET_BASE_OK" in clean.stdout

            # bare run: no cut directory added by this tree. The fixture has to be a git checkout with a resolvable
            # origin/main, because the gate refuses a base it cannot resolve (BASE_UNRESOLVED_RED) rather than
            # reading "no cut" out of a tree it cannot see - the fixture used to be a bare directory and measured
            # that refusal as a failure of the case it was meant to test.
            subprocess.run(["git", "init", "-q"], cwd=str(root2), check=True)
            subprocess.run(["git", "-C", str(root2), "add", "-A"], check=True)
            subprocess.run(["git", "-C", str(root2), "-c", "user.name=t", "-c", "user.email=t@t",
                            "commit", "-qm", "fixture"], check=True)
            head = subprocess.run(["git", "-C", str(root2), "rev-parse", "HEAD"],
                                  capture_output=True, text=True, check=True).stdout.strip()
            subprocess.run(["git", "-C", str(root2), "update-ref", "refs/remotes/origin/main", head], check=True)
            bare = run(root2)
            # The gate's word for "no cut in this tree" is the shared NOTHING_TO_MEASURE token now; PACKET_BASE_NO_CUT
            # is the older spelling of the same fact and either is a pass here.
            ok &= bare.returncode == 0 and ("PACKET_BASE_NOTHING_TO_MEASURE" in bare.stdout
                                            or "PACKET_BASE_NO_CUT" in bare.stdout)

            # --all with the one packet baselined is green
            (root2 / "tools").mkdir()
            (root2 / "tools" / "packet-base-baseline.txt").write_text(
                "packets/dia-20261223-0345/base-card\n", encoding="utf-8")
            old = run(root2, "--all")
            ok &= old.returncode == 0

            # an unnamed packet listed in the baseline is counted, not refused
            packet(root2, "dia-20261223-0345", "old-unnamed", BASE, False)
            with open(root2 / "tools" / "packet-base-baseline.txt", "a", encoding="utf-8") as fh:
                fh.write("packets/dia-20261223-0345/old-unnamed\n")
            baselined = run(root2, "--all")
            ok &= baselined.returncode == 0 and "baselined=1" in baselined.stdout

            # a new unnamed packet that is not in the baseline is red
            packet(root2, "dia-20261223-0500", "new-card", BASE, False)
            new = run(root2, "--all")
            ok &= new.returncode == 1 and "new-card" in new.stdout

            # a baselined packet that ships the change applied is red anyway
            packet(root2, "dia-20261223-0345", "base-card", CHANGED, True)
            carries = run(root2, "--all")
            ok &= carries.returncode == 1 and "PACKET_CARRIES_CHANGE" in carries.stdout

    print(("PASS" if ok else "FAIL")
          + f" base-ok={clean.returncode} no-cut={bare.returncode} carries-change={changed.returncode}"
          + f" baselined={baselined.returncode} new-unnamed={new.returncode} baselined-carries={carries.returncode}")
    print("TEST_PACKET_CARRIES_BASE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
