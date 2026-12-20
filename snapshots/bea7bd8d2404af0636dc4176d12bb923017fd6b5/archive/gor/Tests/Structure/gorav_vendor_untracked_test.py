#!/usr/bin/env python3
"""Gate: the vendored gorav tree is compared in both directions, and every class is named.

The owner's update refused with "the vendored gorav tree and its source-lock.json disagree". The check
behind that line compares the tree against the lock plus the pin's declared adaptations, and it used to
print one phrase for three different facts: a file added to the tree and recorded nowhere, a file a record
names but the tree does not have, and a file whose bytes moved. A reader could not tell them apart, and a
tree that grows an unrecorded file is the same defect as one whose file quietly changed.

This runs the real tool against a copy of the real tree and requires all four states:

    clean            -> exit 0, nothing printed
    added, unrecorded-> exit 1, "untracked in tree: <path>"
    deleted          -> exit 1, "missing from tree: <path>"
    changed          -> exit 1, "vendor lock drift: <path>"

Exit 0 = every state behaved; exit 1 = at least one violation, printed by name.
"""
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / "tools" / "sync-gorav-vendor.py"
VENDOR = ROOT / "Packages" / "gorav"
PIN = ROOT / "gorav-197d-pin.json"

failures = []


def check(name, ok, detail=""):
    if not ok:
        failures.append(name + ((": " + detail) if detail else ""))


def run_check(dest):
    proc = subprocess.run([sys.executable, str(TOOL), "--check", "--dest", str(dest)],
                          capture_output=True, text=True, cwd=str(ROOT))
    return proc.returncode, proc.stdout.strip()


def main():
    if not (TOOL.is_file() and VENDOR.is_dir() and PIN.is_file()):
        print("VIOLATION missing input: tool=%s vendor=%s pin=%s"
              % (TOOL.is_file(), VENDOR.is_dir(), PIN.is_file()))
        return 1

    lock = json.loads((VENDOR / "source-lock.json").read_text())
    swift = [p for p in lock["files"] if p.startswith("Sources/") and p.endswith(".swift")]
    if len(swift) < 2:
        print("VIOLATION the lock names fewer than two Sources/*.swift files; nothing to test")
        return 1
    victim_delete, victim_change = swift[0], swift[-1]
    declared_adapted = set(json.loads(PIN.read_text()).get("declared_adaptations") or [])
    undeclared_swift = [p for p in swift if p not in declared_adapted] or swift
    victim_pin = undeclared_swift[0]

    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        shutil.copytree(VENDOR, tmp / "Packages" / "gorav")
        shutil.copy2(PIN, tmp / "gorav-197d-pin.json")
        dest = tmp / "Packages" / "gorav"

        rc, out = run_check(dest)
        check("A: a tree that matches its records is clean", rc == 0 and out == "",
              "rc=%d out=%r" % (rc, out))

        probe = dest / "Sources" / "zz-untracked-probe.swift"
        probe.write_text("// an unrecorded file in the vendored tree\n")
        rc, out = run_check(dest)
        check("B: a file the tree carries and no record names is caught, by name",
              rc == 1 and out == "untracked in tree: Sources/zz-untracked-probe.swift",
              "rc=%d out=%r" % (rc, out))
        probe.unlink()

        kept = dest / victim_delete
        moved = tmp / "moved.swift"
        shutil.move(str(kept), str(moved))
        rc, out = run_check(dest)
        check("C: a file a record names and the tree lacks is caught, by name",
              rc == 1 and out == "missing from tree: " + victim_delete,
              "rc=%d out=%r" % (rc, out))
        shutil.move(str(moved), str(kept))

        target = dest / victim_change
        target.write_text(target.read_text() + "\n// one byte of drift\n")
        rc, out = run_check(dest)
        check("D: a file whose bytes moved is caught, by name",
              rc == 1 and out == "vendor lock drift: " + victim_change,
              "rc=%d out=%r" % (rc, out))
        shutil.copy2(VENDOR / victim_change, target)

        rc, out = run_check(dest)
        check("E: with the tree back, the check is clean again", rc == 0 and out == "",
              "rc=%d out=%r" % (rc, out))

        # F and G: the pin is part of the manifest, not a note beside it. Both arms APPEND to
        # the real pin so its existing records keep standing: a replaced pin would make every
        # file the pin declares look missing or drifted, and the arm would go red for a reason
        # that is not the one under test.
        pin_file = tmp / "gorav-197d-pin.json"
        pin_original = pin_file.read_text()

        declared_absent = "Sources/zz-pin-declared.swift"
        pin_data = json.loads(pin_original)
        pin_data.setdefault("added_files", {})[declared_absent] = "0" * 64
        pin_file.write_text(json.dumps(pin_data, indent=1) + "\n")
        rc, out = run_check(dest)
        check("F: a file the pin declares and the tree lacks is caught, by name",
              rc == 1 and out == "missing from tree: " + declared_absent,
              "rc=%d out=%r" % (rc, out))

        pin_data = json.loads(pin_original)
        adapted = list(pin_data.get("declared_adaptations") or [])
        if victim_pin not in adapted:
            adapted.append(victim_pin)
        pin_data["declared_adaptations"] = sorted(adapted)
        digests = dict(pin_data.get("adaptation_digests") or {})
        digests[victim_pin] = "1" * 64
        pin_data["adaptation_digests"] = digests
        pin_file.write_text(json.dumps(pin_data, indent=1) + "\n")
        rc, out = run_check(dest)
        check("G: a file the pin declares as adapted and whose bytes drifted is caught, by name",
              rc == 1 and out == "vendor lock drift: " + victim_pin,
              "rc=%d out=%r" % (rc, out))

        pin_file.write_text(pin_original)
        rc, out = run_check(dest)
        check("H: with the pin restored exactly, the tree is clean again", rc == 0 and out == "",
              "rc=%d out=%r" % (rc, out))

    if failures:
        for f in failures:
            print("VIOLATION " + f)
        return 1
    print("GORAV VENDOR GATE ok: clean, untracked, missing, changed, pin-declared absent and "
          "pin-declared drift each named; pin and tree restored clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
