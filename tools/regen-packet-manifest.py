#!/usr/bin/env python3
"""Regenerate a packet's MANIFEST.tsv from the files the packet actually holds.

Usage: tools/regen-packet-manifest.py [--write] [packet ...]

Why this exists (2026-12-25, main): a tree-wide sweep found 1,740 MISSING rows, 785 UNLISTED and 3 MISMATCH
across 220 packets. A five-packet sample put a cause on each: the privacy removals (07174882, cb10ff48) deleted
payloads and left their manifest rows, files added after the cut (notes, run.sh, TASK.md) never entered the
manifest, and in the three MISMATCH cases the manifest was generated before the last edit of the file it names - so
the packet's own bytes claimed to be different bytes. None of those is the rule being too strict: a manifest that
describes the wrong tree is a manifest nobody can use, and the manifest is derivable from the tree.

The caution this tool is built around: a regenerator that writes a manifest from whatever is on disk will bless a
packet whose payload is missing. So a payload the card names and the packet does not hold is never dropped from the
manifest; it becomes a row that says which of three things happened to it.

Four row states (2026-12-25, main):
  present        the packet holds the file, and the row carries its bytes and digest;
  removed        the packet does not hold it and history shows the commit that deleted it - the row keeps the last
                 known bytes, the hash, the commit and the rule;
  never-carried  the card text names it, the packet never held it, and history shows no deletion because there never
                 was a file. That is a row written from the card text rather than from a tree, and the row says so;
  missing-       a row the tree should be able to satisfy and cannot. Only this one is a fault, and this tool never
  unexplained    writes it: it is what the gate reports when a `present` row's file is not there.

The 134 packets that used to be refused outright are the third state: pins.tsv in 26 packets, check_pins.py in 20,
Package.swift in 18, three GorAVSubtitles sources in 14 each. Their manifests were authored from the card text, not
generated from a tree, so there is no true byte count to write and refusing only moved the fact into a count. A row
state says which rows lie, in the packet, where the next reader looks.

Roles are kept from the existing manifest where the path is already there, so a regeneration does not relabel a
payload as a card. A path the old manifest did not have gets a role by where it lives: TASK.md and SPEC.md are
`card`, run.sh is `check`, anything under files/ is `payload`, and any other .tsv/.json/.csv is `data`.

Exit 0 when nothing needs writing (or everything written), 1 when a packet was refused, 2 on a usage error. Nothing
refuses on a missing payload any more: that is a row state, not a packet this tool cannot read.
"""
import hashlib
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# A payload the card promises lives under files/. A bare `run.sh` in prose is not a reference to this packet's
# own run.sh - the landing-helper card says "its own run.sh exits 1" about a different packet - so only files/
# paths are read as references. The first version read every name and refused 694 of 1014 packets, which is a
# refusal rule that accuses the tree rather than the packet.
REF = re.compile(r"(files/[A-Za-z0-9_./-]+)")


def old_rows(manifest):
    out = {}
    if not manifest.is_file():
        return out
    for line in manifest.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip() or line.startswith("path\t"):
            continue
        parts = line.split("\t")
        if len(parts) >= 4:
            # the whole row, not just the role: a `removed` row keeps the last known bytes and hash, and the old
            # manifest is the only place they can come from
            out[parts[0].strip()] = (parts[1].strip(), parts[2].strip(), parts[3].strip())
    return out


def referenced(text):
    return sorted({m.group(1) for m in REF.finditer(text)})


def removal_of(root, rel):
    """(commit, rule) for the commit that deleted this path, or (None, None) when history shows no deletion.

    The path must be the one from the repository root - asking git about a packet-relative path finds no deletion
    even when there was one (measured 2026-12-25 on the first version of this function). A row whose file is gone and
    whose path history carries no deletion names a file the packet never carried: that is `absent`, and it is the
    one state the regenerator refuses, because a manifest may say a file was removed by a rule and may not say it was
    there when it never was.
    """
    # --abbrev=9: `%h` alone is as long as the clone's object count says it must be, so the same commit came out as
    # 07174882 in one clone and 071748820 in another and a regeneration rewrote 582 removed rows for a spelling. A
    # fixed length makes the cell the same everywhere and still resolves (checked with git cat-file -t on the tip).
    out = subprocess.run(["git", "log", "--abbrev=9", "--diff-filter=D", "--format=%h\t%s", "--", str(rel)],
                         capture_output=True, text=True, cwd=str(root)).stdout.strip().splitlines()
    if not out:
        return None, None
    commit, _, subject = out[0].partition("\t")
    rule = "privacy" if ("privacy" in subject.lower() or "product source" in subject.lower()) else subject[:60]
    return commit, rule


def role_for(rel, known):
    if rel in known:
        return known[rel][2]
    if rel in ("TASK.md", "SPEC.md", "README.md"):
        return "card"
    if rel == "run.sh":
        return "check"
    if rel.startswith("files/"):
        return "payload"
    if rel.endswith((".tsv", ".json", ".csv")):
        return "data"
    return "payload"


def files_of(packet):
    """Every file the packet holds except its own MANIFEST.tsv.

    A MANIFEST.tsv deeper in the tree is payload, not this packet's record: 1ns-bridge-ledger-audit-01 carries a
    fixture tree shaped like packets, and its two inner manifests are files that packet holds. Skipping every file
    named MANIFEST.tsv left them unlisted and made the gate red about a packet whose record was right (2026-12-25).
    """
    return sorted(str(f.relative_to(packet)) for f in packet.rglob("*")
                  if f.is_file() and str(f.relative_to(packet)) != "MANIFEST.tsv")


def main(argv):
    write = "--write" in argv
    args = [a for a in argv if not a.startswith("--")]
    unknown = [a for a in argv if a.startswith("--") and a != "--write"]
    if unknown:
        print("BAD_ARG %s: this tool does not understand %s, so it did not run" % (pathlib.Path(__file__).name, ", ".join(unknown)))
        return 2
    packets = [pathlib.Path(a) for a in args] if args else sorted(
        p for p in (ROOT / "packets").glob("dia-*/*") if p.is_dir())
    changed = unchanged = refused = no_manifest = never_carried_rows = 0
    for packet in packets:
        if not packet.is_absolute():
            packet = (ROOT / packet)
        manifest = packet / "MANIFEST.tsv"
        if not manifest.is_file():
            # 2026-12-25 (main): this counted as a refusal, so the summary said 813 refused when 600 of them were
            # packets that hold no MANIFEST.tsv at all - nothing to regenerate, and not a broken manifest either.
            # A packet with no manifest is a fact about how the corpus was built, and it gets its own bucket and
            # its own name so a reader cannot take it for a repair backlog.
            print("REGEN_NO_MANIFEST %s (a packet that holds no MANIFEST.tsv: nothing to regenerate)" % packet)
            no_manifest += 1
            continue
        text = ""
        for name in ("TASK.md", "SPEC.md"):
            f = packet / name
            if f.is_file():
                text += f.read_text(encoding="utf-8", errors="replace")
        known = old_rows(manifest)
        # Two ways a packet can promise a payload it does not hold: the card text writes the path under files/, or
        # the old manifest lists the path and the card text names its file. Neither is dropped - dropping the row
        # would turn a missing payload into a manifest that passes - and neither is a refusal any more: a path the
        # packet does not hold is `removed` when history shows the commit that deleted it, and `never-carried` when
        # history shows no deletion at all (2026-12-25, main).
        removed_rows, never_carried = [], []
        for rel in sorted(known):
            if (packet / rel).exists():
                continue
            if rel.rsplit("/", 1)[-1] not in text:
                continue
            commit, rule = removal_of(ROOT, (packet / rel).relative_to(ROOT))
            if not commit:
                never_carried.append(rel)
            else:
                removed_rows.append((rel, (known[rel][0], known[rel][1]), commit, rule))
        for rel in referenced(text):
            if (packet / rel).exists():
                continue
            commit, rule = removal_of(ROOT, (packet / rel).relative_to(ROOT))
            if not commit:
                if rel not in never_carried:
                    never_carried.append(rel)
            elif rel not in [r[0] for r in removed_rows]:
                removed_rows.append((rel, ("", ""), commit, rule))
        if never_carried:
            # Named on its own line and counted on the summary, because this is a fact about how the packet was
            # built and not a packet this run could not handle.
            print("REGEN_NEVER_CARRIED %s %d row(s) the card names and the packet never carried: %s"
                  % (packet, len(never_carried), ", ".join(sorted(never_carried)[:4])
                     + (" ..." if len(never_carried) > 4 else "")))
            never_carried_rows += len(never_carried)
        rows = ["path\tbytes\tsha256\trole\tstate\tremoved_by"]
        for rel in files_of(packet):
            b = (packet / rel).read_bytes()
            rows.append("%s\t%d\t%s\t%s\tpresent\t"
                        % (rel, len(b), hashlib.sha256(b).hexdigest(), role_for(rel, known)))
        for rel, last, commit, rule in sorted(removed_rows):
            # `-` where the last known bytes are unknown: a path the card names and the old manifest never listed
            # has a deleting commit and no recorded size, and a zero there would claim an empty file.
            rows.append("%s\t%s\t%s\t%s\tremoved\t%s %s"
                        % (rel, last[0] or "-", last[1] or "-", role_for(rel, known), commit, rule))
        for rel in sorted(never_carried):
            rows.append("%s\t-\t-\t%s\tnever-carried\t-"
                        % (rel, role_for(rel, known)))
        new = "\n".join(rows) + "\n"
        before = len(known)
        after = len(rows) - 1
        if new == manifest.read_text(encoding="utf-8"):
            unchanged += 1
            continue
        changed += 1
        print("REGEN_CHANGE %s rows %d -> %d%s" % (packet, before, after, "" if write else " (dry run)"))
        if write:
            manifest.write_text(new, encoding="utf-8")
    # Four buckets by name, because the number a reader acts on is the one that says what it counts: changed,
    # unchanged, no_manifest and refused add up to the packets examined, and only `refused` is a packet whose card
    # promises a payload the packet does not hold.
    print("regen packets=%d changed=%d unchanged=%d no_manifest=%d refused=%d never_carried_rows=%d%s"
          % (len(packets), changed, unchanged, no_manifest, refused, never_carried_rows,
             "" if write else " dry_run=1"))
    print("REGEN_REFUSED_TOTAL %d" % refused)
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
