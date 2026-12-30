#!/usr/bin/env python3
"""Rule 193's negative test: base bytes green, the change applied red, and each mode reads the file set it names.

  base bytes          the shipped file is the base the packet names            -> green
  change applied      the same packet ships the base plus the fix              -> red, PACKET_CARRIES_CHANGE
  base unnamed        the packet names no base blob at all                     -> red, PACKET_BASE_UNNAMED
  no cut pending      a bare run with nothing added by this tree               -> PACKET_BASE_NO_CUT, green
  --all baselined     an unnamed old packet listed in the baseline             -> green, counted
  --all new           an unnamed packet that is not in the baseline            -> red
  --all carries       a baselined packet that ships the change applied         -> red anyway
  no payload          a card that ships only metadata under its top level      -> NOTHING, never OK, in both modes
  metadata is not payload  a card that ships a payload AND a SPEC.json beside it -> the SPEC.json is not judged
  source outside files/  a card that keeps a product source file beside files/  -> red, named, never NOTHING
  files/ is mandatory    a card cut from 2026-12-30 with its code at its own root -> red, named
  residue                the same shape cut before that date                      -> counted, printed, green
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

# The gate is loaded as a module too, for the one rule that is a property of the printer and not of a run: the residue
# line refuses to print without the scope it was counted in.
import importlib.util

_spec = importlib.util.spec_from_file_location("gate", CHECK)
gate = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gate)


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

    # The two modes answer the same way about the same packet, and a packet with no payload is NOTHING, not OK.
    with tempfile.TemporaryDirectory() as d3:
        root3 = pathlib.Path(d3)
        pkt = root3 / "packets" / "dia-20261230-1200" / "metadata-only"
        (pkt / "files").mkdir(parents=True)
        (pkt / "SPEC.json").write_text('{"integrator": "goreda", "kind": "cut"}\n', encoding="utf-8")
        (pkt / "files" / "pins.tsv").write_text("source\tshipped_file\n", encoding="utf-8")
        single = run(root3, "packets/dia-20261230-1200/metadata-only")
        every = run(root3, "--all")
        same = ("PACKET_BASE_NOTHING_TO_MEASURE" in single.stdout
                and "PACKET_BASE_NOTHING_TO_MEASURE" in every.stdout
                and "PACKET_BASE_OK" not in single.stdout
                and "PACKET_BASE_OK" not in every.stdout
                and single.returncode == 0 and every.returncode == 0)
        print(("OK  " if same else "FAIL")
              + " no payload: a metadata-only card is NOTHING in both modes (single rc=%d, --all rc=%d)"
              % (single.returncode, every.returncode))
        ok &= same

    with tempfile.TemporaryDirectory() as d4:
        root4 = pathlib.Path(d4)
        pkt = packet(root4, "dia-20261230-1210", "payload-and-metadata", BASE, True)
        (pkt / "SPEC.json").write_text('{"integrator": "goreda"}\n', encoding="utf-8")
        (pkt / "check-card-shape.py").write_text("print('a check script is not payload')\n", encoding="utf-8")
        judged = run(root4, "packets/dia-20261230-1210/payload-and-metadata")
        clean_meta = (judged.returncode == 0 and "files=1" in judged.stdout
                      and "PACKET_BASE_UNNAMED" not in judged.stdout
                      and "PACKET_CARRIES_CHANGE" not in judged.stdout)
        print(("OK  " if clean_meta else "FAIL")
              + " metadata is not payload: SPEC.json and a check script are not judged -> %s"
              % (judged.stdout.strip().split("\n")[-1][:80]))
        ok &= clean_meta

    # A product source file outside files/ is named, not counted as "no payload": the payload root moved, and "not
    # where I looked" is not "nowhere". The two lines below are the control: red with the pattern, NOTHING without it.
    with tempfile.TemporaryDirectory() as d5:
        root5 = pathlib.Path(d5)
        stray = root5 / "packets" / "dia-20261230-1230" / "source-beside-files"
        (stray / "files").mkdir(parents=True)
        (stray / "SPEC.json").write_text('{"integrator": "goreda"}\n', encoding="utf-8")
        (stray / "AutoLoad.swift").write_bytes(BASE)
        red = run(root5, "packets/dia-20261230-1230/source-beside-files")
        named = (red.returncode == 1 and "PACKET_SOURCE_OUTSIDE_FILES" in red.stdout
                 and "AutoLoad.swift" in red.stdout and "NOTHING_TO_MEASURE" not in red.stdout)
        print(("OK  " if named else "FAIL")
              + " source outside files/: a product file beside files/ is red and named -> %s"
              % (red.stdout.strip().split("\n")[-1][:80]))
        ok &= named

        clean_pkt = root5 / "packets" / "dia-20261230-1240" / "clean-no-payload"
        (clean_pkt / "files").mkdir(parents=True)
        (clean_pkt / "SPEC.json").write_text('{"integrator": "goreda"}\n', encoding="utf-8")
        green = run(root5, "packets/dia-20261230-1240/clean-no-payload")
        nothing = (green.returncode == 0 and "PACKET_BASE_NOTHING_TO_MEASURE" in green.stdout
                   and "PACKET_BASE_OK" not in green.stdout)
        print(("OK  " if nothing else "FAIL")
              + " source outside files/: the same card without one is NOTHING -> %s"
              % (green.stdout.strip().split("\n")[-1][:80]))
        ok &= nothing

    # A files/ tree is mandatory from 2026-12-30: the same shape is a violation when the cut carries that date and
    # residue when it does not. Both runs print the residue line, so its absence never means anything.
    with tempfile.TemporaryDirectory() as d6:
        root6 = pathlib.Path(d6)
        old_pkt = root6 / "packets" / "dia-20261220-0900" / "old-root-code"
        old_pkt.mkdir(parents=True)
        (old_pkt / "lib").mkdir()
        (old_pkt / "lib" / "step.js").write_bytes(BASE)
        (old_pkt / "TASK.md").write_text("the card\n", encoding="utf-8")
        old_run = run(root6, "--all")
        residue_ok = (old_run.returncode == 0 and "SOURCE_OUTSIDE_FILES_RESIDUE packets=1 files=1" in old_run.stdout
                      and "PACKET_SOURCE_OUTSIDE_FILES" not in old_run.stdout)
        print(("OK  " if residue_ok else "FAIL")
              + " residue: code at the root of a packet cut before the boundary is counted, not refused -> %s"
              % [l for l in old_run.stdout.split("\n") if "RESIDUE" in l][:1])
        ok &= residue_ok

        new_pkt = root6 / "packets" / "dia-20261230-1200" / "new-root-code"
        new_pkt.mkdir(parents=True)
        (new_pkt / "lib").mkdir()
        (new_pkt / "lib" / "step.js").write_bytes(BASE)
        (new_pkt / "TASK.md").write_text("the card\n", encoding="utf-8")
        new_run = run(root6, "--all")
        named = (new_run.returncode == 1 and "PACKET_SOURCE_OUTSIDE_FILES new-root-code" in new_run.stdout
                 and "SOURCE_OUTSIDE_FILES_RESIDUE packets=1 files=1" in new_run.stdout)
        print(("OK  " if named else "FAIL")
              + " files/ is mandatory: the same shape cut on the boundary is a named violation -> rc=%d"
              % new_run.returncode)
        ok &= named

    # The scope is mandatory: a caller with none gets an exception, so no path can print the line bare, and every
    # mode that prints it prints it once with its scope.
    try:
        gate.residue_line((1, 1), "")
        no_scope_raises = False
    except ValueError:
        no_scope_raises = True
    print(("OK  " if no_scope_raises else "FAIL")
          + " scope: a residue line with no scope raises instead of printing")
    ok &= no_scope_raises

    with tempfile.TemporaryDirectory() as d7:
        root7 = pathlib.Path(d7)
        packet(root7, "dia-20261223-0345", "one-card", BASE, True)
        counts = []
        for label, args in (("--all", ("--all",)), ("a path", ("packets/dia-20261223-0345/one-card",))):
            out = run(root7, *args)
            counts.append((label, out.stdout.count("SOURCE_OUTSIDE_FILES_RESIDUE")))
        once = all(n == 1 for _, n in counts)
        print(("OK  " if once else "FAIL")
              + " scope: every mode prints the residue line once -> %s" % counts)
        ok &= once

    print(("PASS" if ok else "FAIL")
          + f" base-ok={clean.returncode} no-cut={bare.returncode} carries-change={changed.returncode}"
          + f" baselined={baselined.returncode} new-unnamed={new.returncode} baselined-carries={carries.returncode}")
    print("TEST_PACKET_CARRIES_BASE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
