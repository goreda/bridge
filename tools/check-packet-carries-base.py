#!/usr/bin/env python3
"""Rule 193: a packet carries the BASE bytes of the file its card is about, never the change applied.

A card says "this behaviour is missing at this line". If the packet ships the file with the fix already in it, the
card answers itself and nothing the lab does can be measured. So the bytes a packet ships must be the bytes the base
commit has at that path: the packet names the base blob sha256 in its SPEC or pins, and the shipped file's own
sha256 has to equal it. When they differ the gate says so by name and digest.

Usage: check-packet-carries-base.py [packet dir ...]
       check-packet-carries-base.py --all [--baseline PATH]
       check-packet-carries-base.py --emit-baseline

A gate is only as good as the file set it reads, so each mode says which one it read:
  (no argument)  the cut directories this tree adds or changes, against origin/main and against the working tree.
                 Nothing pending is PACKET_BASE_NO_CUT and green: a tools-only round cuts nothing.
  --all          the whole packets/ corpus. This is the only mode that reads old packets. A packet that predates
                 rule 193 and names no base blob is listed in tools/packet-base-baseline.txt, one packet directory
                 per line, and the corpus scan counts it as baselined so the list can shrink while it is green.
                 Two findings are never baselined: a shipped file whose bytes are not the base the packet names
                 (PACKET_CARRIES_CHANGE) is red in every mode, in an old packet as much as in a new one.
  --emit-baseline  print what --all would count as baselined, then exit 0: the packet directories whose unnamed
                   findings are baselined, and the exact finding lines that are.

THE PAYLOAD SET, in one place (main, 2026-12-30): a packet's payload is what it ships under `files/`. `SPEC.md`,
`SPEC.json`, `TASK.md`, `LANDING.txt`, `MANIFEST.tsv`, `run.sh` and the packet's own check script are card metadata and
the tooling around the card, never the bytes a lab measures - so they are not judged here and cannot make a packet
red. Before this line the scan walked the whole packet, which made a card's own `SPEC.json` a shipped payload that
named no base and turned 15 byte-free cards into 15 violations overnight.

A SOURCE FILE OUTSIDE `files/` IS NOT NOTHING EITHER (main, 2026-12-30): narrowing the payload root to `files/` means
a product file kept beside it is no longer looked at, and "not where I looked" is not "nowhere". A packet that keeps a
product source file outside `files/` is a named finding (PACKET_SOURCE_OUTSIDE_FILES), whatever else it ships - the
file is neither judged as payload nor accounted for, and a card whose change sits there would answer itself.

A `files/` TREE IS MANDATORY FROM 2026-12-30 (main, 2026-12-30): a packet cut on or after that date that keeps its code
at its own root instead of under `files/` is a violation, named. A packet cut before it is residue: counted on every run
in one line that never refuses a push, so the population is visible and so is its growth. The past is not rewritten and
it is not made invisible either.

NO PAYLOAD IS NOTHING, NEVER OK (main, 2026-12-30): a packet that ships no payload has nothing for rule 193 to judge,
and the run says so with the population it read. `files=0 -> OK` was the green-about-nothing shape this gate exists to
refuse, printed by the gate itself. A card directory given as an argument is judged as the packet it is, so `--all` and
a single path answer the same way about the same packet.
"""
import argparse
import hashlib
import os
import pathlib
import re
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import gate_line

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SHA = re.compile(r"\b([0-9a-f]{64})\b")
HARNESS = re.compile(r"^(check\.py|check\.mjs|mutate\.py|arm-gate\.py|check_[a-z0-9_]+\.py|weak\.py|probe_fail\.py|witness-[a-z0-9_-]+\.swift|run\.sh|README\.md|SPEC\.md|SECRET-SCAN\.txt|dependencies\.txt|receipt\.txt|claim-fields\.txt|arms\.tsv|pins\.tsv|MANIFEST\.tsv)$")
# an arm's payload sits beside the base file: files/fixture/, files/fixtures/, files/slices/, files/arms/
ARM_DIRS = {"fixture", "fixtures", "slices", "arms"}
TEXT_EXT = {".md", ".tsv", ".txt"}

CUT_GIT_DIFFS = (
    ("diff", "--name-only", "origin/main...HEAD", "--", "packets/"),
    ("diff", "--name-only", "--", "packets/"),
    ("diff", "--name-only", "--cached", "--", "packets/"),
    ("ls-files", "--others", "--exclude-standard", "--", "packets/"),
)


def declared_base(packet):
    """Every sha256 the packet's SPEC and pins name beside a base claim."""
    out = set()
    for name in ("SPEC.md", "files/pins.tsv"):
        p = packet / name
        if not p.is_file():
            continue
        for line in p.read_text(encoding="utf-8", errors="replace").split("\n"):
            if re.search(r"base|blob", line, re.I):
                out.update(SHA.findall(line))
    return out


def shipped(packet):
    """The files a packet ships as the bytes under test: the `files/` tree, and nothing beside it.

    2026-12-30 (main): this walked the whole packet, so a card's `SPEC.json` and its `check-card-shape.py` were judged
    as payload and a byte-free card came out PACKET_BASE_UNNAMED for naming no base for its own metadata. The payload is
    what a lab measures, and it lives under `files/`. An arm's own fixture is the change applied by design and is
    excluded, as is anything the harness ships.
    """
    root = packet / "files"
    if not root.is_dir():
        return
    for f in sorted(root.rglob("*")):
        if not f.is_file() or f.suffix.lower() in TEXT_EXT or HARNESS.match(f.name):
            continue
        if ARM_DIRS & set(f.parts):
            continue
        yield f


PRODUCT_SOURCE = re.compile(r"\.(swift|mjs|cjs|js|jsx|ts|tsx|rs|c|h|m|mm|cc|cpp|hpp|metal)$", re.I)


FILES_ROOT_FROM = "2026-12-30"


def residue_line(residue, scope):
    """The residue line, with the scope it was counted in. The scope is not optional (main, 2026-12-30): a residue
    count without one reads as a fact about the whole tree, and that is the class this night's errors are made of. A
    caller with no scope gets an exception, so no code path can print the line bare."""
    if not scope or not scope.strip():
        raise ValueError("SOURCE_OUTSIDE_FILES_RESIDUE needs the scope it was counted in: a residue count without a "
                         "scope reads as a fact about a tree it did not read")
    return ("SOURCE_OUTSIDE_FILES_RESIDUE packets=%d files=%d boundary=%s scope=%s"
            % (residue[0], residue[1], FILES_ROOT_FROM, scope))


def root_source(packet):
    """Product source files a packet keeps outside a `files/` tree it does not have: the older packet convention."""
    if (packet / "files").is_dir():
        return []
    return [f for f in sorted(packet.rglob("*")) if f.is_file() and PRODUCT_SOURCE.search(f.name)]


def source_outside_files(packet):
    """Files a packet keeps outside `files/` whose name is a product source file.

    The payload root is `files/`, so a product file beside it is in neither population: not judged as payload, and not
    covered by the NOTHING that says this packet ships nothing. It is named instead. The pattern is the product
    languages this tree carries; a `.py` here is the packet's own tooling and a `.json` is card metadata, which is why
    neither is in it.
    """
    out = []
    if not (packet / "files").is_dir():
        return out
    for f in sorted(packet.rglob("*")):
        if not f.is_file():
            continue
        rel = f.relative_to(packet)
        if rel.parts and rel.parts[0] == "files":
            continue
        if PRODUCT_SOURCE.search(f.name):
            out.append(rel)
    return out


def packets_under(d):
    """The packets a directory names: a cut directory holds packets, and a packet directory is one.

    2026-12-30 (main): `--all` read cut directories and a path argument read whatever was under it, so the two modes
    disagreed about the same packet - `--all` judged its `SPEC.json`, a single path judged nothing and said OK. One
    resolver, so both modes answer the same way.
    """
    p = ROOT / d
    marker = ("files", "SPEC.md", "SPEC.json", "TASK.md", "LANDING.txt", "MANIFEST.tsv", "run.sh")
    if any((p / n).exists() for n in marker):
        return [p]
    cards = [x for x in sorted(p.glob("*")) if x.is_dir()
             and any((x / n).exists() for n in ("files", "SPEC.md", "SPEC.json", "TASK.md"))]
    # a cut directory that is itself a packet (the older naming, where the card's code sits at its top level) is one
    # packet; a cut directory that holds packets is read as its cards. Nothing else is a packet.
    return cards or [p]


def cut_dirs_this_tree(base):
    """The cut directories this tree adds or changes: committed against the base sha, plus the working tree.

    2026-12-25 (main): this used to `continue` past a failed git read under a note calling the tolerance deliberate,
    and that one line turned PACKET_BASE_RED files=11 violations=11 into PACKET_BASE_OK files=0 violations=0 the
    moment the base did not resolve. A gate that passes because it could not look is not a gate, so a failed read
    now raises with the command and its stderr, and the packet set it was reading is named in the run.
    """
    names = set()
    for args in CUT_GIT_DIFFS:
        args = tuple(gatebase.range_args(base) if a == "origin/main...HEAD" else a for a in args)
        r = subprocess.run(["git", *args], capture_output=True, text=True, cwd=str(ROOT))
        if r.returncode != 0:
            raise gatebase.BaseUnresolved("git %s failed in %s: %s"
                                          % (" ".join(args), ROOT, (r.stderr or "").strip()[:200]))
        for line in r.stdout.split("\n"):
            parts = line.strip().split("/")
            if len(parts) >= 2 and parts[0] == "packets":
                names.add("/".join(parts[:2]))
    return sorted(names)


def all_cut_dirs():
    """Every cut directory under packets/, so --all reads packet directories and not cut directories as packets."""
    root = ROOT / "packets"
    return [pathlib.Path("packets") / d.name for d in sorted(root.iterdir()) if d.is_dir()]


def findings(dirs):
    """([(kind, packet_dir, line)], files, packets, packets_with_no_payload).

    A packet that ships no payload is counted and not judged: rule 193 asks whether the bytes a packet ships are the
    base it names, and a packet that ships none answers that question by not being in the population.
    """
    out = []
    checked = judged = 0
    no_payload = []
    residue = [0, 0]
    for d in dirs:
        for packet in packets_under(d):
            judged += 1
            rel_packet = str(packet.relative_to(ROOT))
            base = declared_base(packet)
            loose = root_source(packet)
            if loose:
                if gatebase.cut_date(packet) >= FILES_ROOT_FROM:
                    out.append(("PACKET_SOURCE_OUTSIDE_FILES", rel_packet,
                                f"PACKET_SOURCE_OUTSIDE_FILES {packet.name}: cut {gatebase.cut_date(packet)}, and it keeps "
                                f"{len(loose)} product source file(s) at its own root instead of under files/ - a "
                                f"files/ tree is required from {FILES_ROOT_FROM}"))
                else:
                    residue[0] += 1
                    residue[1] += len(loose)
            stray = source_outside_files(packet)
            for rel in stray:
                out.append(("PACKET_SOURCE_OUTSIDE_FILES", rel_packet,
                            f"PACKET_SOURCE_OUTSIDE_FILES {packet.name}/{rel}: a product source file outside files/, "
                            f"where rule 193 does not look - the payload root is files/, so this file is neither "
                            f"judged as payload nor accounted for"))
            payload = list(shipped(packet))
            if not payload:
                if not stray:
                    no_payload.append(rel_packet)
                continue
            for f in payload:
                checked += 1
                digest = hashlib.sha256(f.read_bytes()).hexdigest()
                rel = str(f.relative_to(packet))
                if base and digest not in base:
                    out.append(("PACKET_CARRIES_CHANGE", rel_packet,
                                f"PACKET_CARRIES_CHANGE {packet.name}/{rel} sha256={digest[:12]} "
                                f"base_named={','.join(sorted(x[:12] for x in base))}"))
                elif not base:
                    out.append(("PACKET_BASE_UNNAMED", rel_packet,
                                f"PACKET_BASE_UNNAMED {packet.name}/{rel}: the packet names no base blob sha256 "
                                f"to check against"))
    return out, checked, judged, no_payload, tuple(residue)


def read_baseline(path):
    """(packet dirs whose unnamed findings are baselined, exact finding lines that are baselined)."""
    p = ROOT / path
    dirs, lines = set(), set()
    if not p.is_file():
        return dirs, lines
    for l in p.read_text(encoding="utf-8").split("\n"):
        l = l.strip()
        if not l or l.startswith("#"):
            continue
        (dirs if l.startswith("packets/") else lines).add(l)
    return dirs, lines


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("dirs", nargs="*")
    ap.add_argument("--all", action="store_true", help="scan the whole packets/ corpus, with the baseline")
    ap.add_argument("--baseline", default="tools/packet-base-baseline.txt")
    ap.add_argument("--emit-baseline", action="store_true", help="print the packet dirs --all counts as baselined")
    a = ap.parse_args(argv)

    if a.dirs and (a.all or a.emit_baseline):
        ap.error("give dirs, --all or --emit-baseline, not two of them")

    if a.emit_baseline:
        found, checked, judged, no_payload, residue = findings(all_cut_dirs())
        dirs = sorted({p for kind, p, _ in found if kind == "PACKET_BASE_UNNAMED"})
        lines = sorted(line for kind, _, line in found if kind == "PACKET_CARRIES_CHANGE")
        print("# packet directories whose unnamed findings are baselined")
        for d in dirs:
            print(d)
        print("# exact finding lines that are baselined: an old packet that ships bytes other than the base it names")
        for line in lines:
            print(line)
        # 2026-12-25 (main): the pass token below carried no count; the baseline mode says what it read instead.
        print(f"packet_carries_base files={checked} packets={judged} no_payload={len(no_payload)} "
              f"baseline_dirs={len(dirs)} baseline_lines={len(lines)}")
        print(residue_line(residue, "the corpus (--all)"))
        if not checked and not found:
            print(gate_line.nothing("PACKET_BASE", "no packet in the corpus ships payload under files/, so rule 193 "
                                                  "has nothing to judge", packets=judged,
                                    no_payload=len(no_payload)))
            return 0
        print(f"PACKET_BASE_OK files={checked} violations=0 (baseline mode)")
        return 0

    if a.all:
        found, checked, judged, no_payload, residue = findings(all_cut_dirs())
        frozen_dirs, frozen_lines = read_baseline(a.baseline)
        bad = [(kind, p, line) for kind, p, line in found
               if not ((kind == "PACKET_BASE_UNNAMED" and p in frozen_dirs) or line in frozen_lines)]
        for _, _, line in bad:
            print(line)
        print(f"packet_carries_base files={checked} packets={judged} no_payload={len(no_payload)} "
              f"baselined={len(found) - len(bad)} violations={len(bad)}")
        print(residue_line(residue, "the corpus (--all)"))
        if not checked and not found:
            print(gate_line.nothing("PACKET_BASE", "no packet in the corpus ships payload under files/, so rule 193 "
                                                  "has nothing to judge", packets=judged,
                                    no_payload=len(no_payload)))
            return 0
        print(("PACKET_BASE_RED files=%d packets=%d no_payload=%d violations=%d"
               % (checked, judged, len(no_payload), len(bad))) if bad
              else ("PACKET_BASE_OK files=%d packets=%d no_payload=%d violations=0 (all cuts)"
                    % (checked, judged, len(no_payload))))
        return 1 if bad else 0

    if a.dirs:
        dirs = [pathlib.Path(d) for d in a.dirs]
    else:
        try:
            base = gatebase.resolve()
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-packet-carries-base.py", exc)
        try:
            dirs = cut_dirs_this_tree(base)
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-packet-carries-base.py", exc)
    if not dirs:
        # 2026-12-25 (main): this printed NO_CUT and then a bare OK, which is the green-about-nothing shape the
        # gate exists to refuse. The pass line now says the scope was empty and why.
        # 2026-12-25 (main): the parenthetical said the scope was empty and the verdict word still said OK, so the
        # comment above claimed a fix the line did not make. An empty scope is not a pass and not a failure: the
        # word is NOTHING and it carries the scope, so no reader can take a green from a run that looked at nothing.
        print(residue_line((0, 0), "no cut in this tree"))
        print(gate_line.nothing("PACKET_BASE", "no cut directory this tree adds or changes"))
        return 0
    found, checked, judged, no_payload, residue = findings(dirs)
    for _, _, line in found:
        print(line)
    print(f"packet_carries_base files={checked} packets={judged} no_payload={len(no_payload)} "
          f"violations={len(found)}")
    print(residue_line(residue, "the paths given" if a.dirs else "this push"))
    if not checked and not found:
        print(gate_line.nothing("PACKET_BASE", "no packet in scope ships payload under files/, so rule 193 has "
                                              "nothing to judge", packets=judged, no_payload=len(no_payload)))
        return 0
    print(("PACKET_BASE_RED files=%d packets=%d no_payload=%d violations=%d"
           % (checked, judged, len(no_payload), len(found))) if found
          else ("PACKET_BASE_OK files=%d packets=%d no_payload=%d violations=0"
                % (checked, judged, len(no_payload))))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

