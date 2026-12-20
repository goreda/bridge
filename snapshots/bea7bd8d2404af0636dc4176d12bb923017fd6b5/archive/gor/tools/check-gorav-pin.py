#!/usr/bin/env python3
"""check-gorav-pin: the pin's claim has to match the shipped lock and the shipped tree.

The pin (archive/gor/gorav-197d-pin.json) is hand-authored and nothing regenerates it, so a digest
of its bytes proves nothing: it can only catch a hand edit, and hand edits are the file's normal
life. What the pin does is make claims about the vendored engine, and those claims can be checked.
Four rules, each written from a failure that happened:

  R1  pin.engine_commit equals the revision the shipped lock records. The pin said 8786bfe3 while
      the tree's lock said 66cc35c9.
  R2  every path in declared_adaptations has tree bytes that differ from the digest the lock
      records for that path. The pin declared seven adaptations; five of them were byte-identical
      to the engine. An empty list is allowed only when R5 measures no differing lock path, so the
      guard against a vacuous pin still holds.
  R3  every path in adaptation_drops carries a non-empty reason, is not also declared, is a path
      the lock knows, and has tree bytes equal to the lock's digest, so no local variant is left
      unaccounted for.
  R4  adaptation_record names the page that carries the reasons.
  R5  completeness: no path the lock knows may differ from its tree bytes without being declared,
      as an adaptation or as an added file. Written from 2026-12-14, when the pin declared two
      adaptations while the tree carried six and a check that reads only the declared list cannot
      see the four it was never told about.
  R6  declared means these bytes: every declared adaptation has a digest in adaptation_digests, every
      added file carries its own digest, the two lists do not overlap, and each recorded digest equals
      the tree bytes. A path whose bytes move after it is declared is a failure, not a drift nobody sees.

Exit 0 only when every rule holds. One line per rule, then one line per failure.
The lock's files map is the engine record at that revision. That premise holds because the lock is
produced by the vendoring step, which is exactly why the lock and not the pin is digest-checked.
The tool that guards the vendored tree, sync-gorav-vendor.py, reads the same two pin blocks, so a pin
this check passes is a pin that tool can act on.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

PACKAGE = Path("archive/gor/Packages/gorav")
PIN = Path("archive/gor/gorav-197d-pin.json")


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=".", help="tree root (default: current directory)")
    ap.add_argument("--pin", default=str(PIN), help="pin path, relative to the root")
    ap.add_argument("--lock", default=str(PACKAGE / "source-lock.json"), help="lock path, relative to the root")
    args = ap.parse_args(argv)

    root = Path(args.root)
    pin_path = root / args.pin
    lock_path = root / args.lock
    for p in (pin_path, lock_path):
        if not p.is_file():
            print(f"FAIL missing input {p}")
            return 2

    pin = json.loads(pin_path.read_text())
    lock = json.loads(lock_path.read_text())
    engine_files = lock.get("files") or {}
    revision = str(lock.get("revision") or "")
    failures: list[str] = []

    pin_engine = str(pin.get("engine_commit") or "")
    if pin_engine and pin_engine == revision:
        print(f"R1 ok engine_commit {pin_engine[:12]} equals the lock revision")
    else:
        failures.append(
            "R1 pin.engine_commit %s does not equal the lock revision %s"
            % (pin_engine[:12] or "(absent)", revision[:12] or "(absent)")
        )

    declared = list(pin.get("declared_adaptations") or [])
    added = dict(pin.get("added_files") or {})
    drops = pin.get("adaptation_drops") or {}

    for rel in declared:
        engine_sha = engine_files.get(rel)
        tree = root / PACKAGE / rel
        if engine_sha is None:
            failures.append(f"R2 {rel} is declared adapted but the lock has no engine bytes for it; a local file that the engine does not have belongs in added_files")
        elif not tree.is_file():
            failures.append(f"R2 {rel} is declared adapted but missing from the tree")
        elif sha256(tree) == engine_sha:
            failures.append(f"R2 {rel} is declared adapted but its tree bytes equal the engine digest {engine_sha[:12]}")
    for rel in sorted(added):
        engine_sha = engine_files.get(rel)
        tree = root / PACKAGE / rel
        if not tree.is_file():
            failures.append(f"R2 {rel} is declared added but missing from the tree")
        elif engine_sha is not None and sha256(tree) == engine_sha:
            failures.append(f"R2 {rel} is declared added but its tree bytes equal the engine digest {engine_sha[:12]}, so it is not an addition")
    if not any(f.startswith("R2") for f in failures):
        print(f"R2 ok {len(declared)} declared adaptations differ from the engine, {len(added)} added files are not engine bytes")

    declared_digests = pin.get("adaptation_digests") or {}
    overlap = sorted(set(declared) & set(added))
    for rel in overlap:
        failures.append(f"R6 {rel} is declared both adapted and added")
    for rel in declared:
        want = declared_digests.get(rel)
        tree = root / PACKAGE / rel
        if not isinstance(want, str) or not want:
            failures.append(f"R6 {rel} is declared adapted but adaptation_digests records no bytes for it")
        elif tree.is_file() and sha256(tree) != want:
            failures.append(f"R6 {rel} tree bytes {sha256(tree)[:12]} do not equal the declared digest {want[:12]}")
    for rel, want in sorted(added.items()):
        tree = root / PACKAGE / rel
        if not isinstance(want, str) or not want:
            failures.append(f"R6 {rel} is declared added with no digest")
        elif tree.is_file() and sha256(tree) != want:
            failures.append(f"R6 {rel} tree bytes {sha256(tree)[:12]} do not equal the declared digest {want[:12]}")
    for rel in sorted(declared_digests):
        if rel not in declared:
            failures.append(f"R6 {rel} carries a declared digest but is not in declared_adaptations")
    if not any(f.startswith("R6") for f in failures):
        print(f"R6 ok {len(declared) + len(added)} declared paths name their bytes")

    known = set(declared) | set(added)
    present = absent = 0
    undeclared = []
    for rel, engine_sha in engine_files.items():
        tree = root / PACKAGE / rel
        if not tree.is_file():
            absent += 1
            continue
        present += 1
        if sha256(tree) != engine_sha and rel not in known:
            undeclared.append(rel)
    for rel in undeclared:
        failures.append(f"R5 {rel} differs from the engine and is declared nowhere")
    print(f"R5 checked {present} of {len(engine_files)} lock paths present in the tree, {absent} absent")
    if not undeclared:
        print("R5 ok no undeclared local variant among the paths checked")

    if not declared and not added:
        # The anti-vacuity guard, moved here so it can be measured. R2 cannot check an empty
        # declaration list, so an empty list is only legitimate when the completeness rule finds no
        # local variant at all: every lock path the tree carries is byte-equal to the engine. Written
        # 2026-12-16, when the vendor bump to 0348ab2d took the last five declarations upstream and the
        # pin honestly had none left. A pin that declares nothing while a path differs still fails.
        if undeclared:
            failures.append("R2 declared_adaptations is empty while %d lock path(s) differ from the engine, so the pin hides a local variant" % len(undeclared))
        else:
            print("R2 ok nothing is declared adapted or added, and R5 measured no lock path that differs from the engine")

    for rel in sorted(drops):
        reason = drops[rel]
        if rel in declared:
            failures.append(f"R3 {rel} is both declared adapted and dropped")
        if not isinstance(reason, str) or not reason.strip():
            failures.append(f"R3 {rel} is dropped with no reason")
        engine_sha = engine_files.get(rel)
        tree = root / PACKAGE / rel
        if engine_sha is None:
            failures.append(f"R3 {rel} is dropped but the lock does not know that path")
        elif not tree.is_file():
            failures.append(f"R3 {rel} is dropped but missing from the tree")
        elif sha256(tree) != engine_sha:
            failures.append(f"R3 {rel} is dropped but its tree bytes still differ from the engine digest {engine_sha[:12]}")
    if drops and not any(f.startswith("R3") for f in failures):
        print(f"R3 ok {len(drops)} dropped declarations carry a reason and leave no local variant")

    record = pin.get("adaptation_record")
    if isinstance(record, str) and record.strip():
        print(f"R4 ok adaptation_record names {record}")
    else:
        failures.append("R4 adaptation_record does not name the page that carries the reasons")

    for f in failures:
        print(f"FAIL {f}")
    if failures:
        print(f"check-gorav-pin: {len(failures)} failure(s)")
        return 1
    print("check-gorav-pin: all rules hold")
    return 0


if __name__ == "__main__":
    sys.exit(main())
