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
packet whose payload is missing. So it refuses a packet whose own card text names a file the packet does not hold,
and names the packet and the file instead of regenerating it. A missing payload is a fact about the packet; a
regenerated manifest that omits it would turn that fact into a lie that passes the gate.

Roles are kept from the existing manifest where the path is already there, so a regeneration does not relabel a
payload as a card. A path the old manifest did not have gets a role by where it lives: TASK.md and SPEC.md are
`card`, run.sh is `check`, anything under files/ is `payload`, and any other .tsv/.json/.csv is `data`.

Exit 0 when nothing needs writing (or everything written), 1 when a packet was refused, 2 on a usage error.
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
    out = subprocess.run(["git", "log", "--diff-filter=D", "--format=%h\t%s", "--", str(rel)],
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
    return sorted(str(f.relative_to(packet)) for f in packet.rglob("*")
                  if f.is_file() and f.name != "MANIFEST.tsv")


def main(argv):
    write = "--write" in argv
    args = [a for a in argv if not a.startswith("--")]
    unknown = [a for a in argv if a.startswith("--") and a != "--write"]
    if unknown:
        print("BAD_ARG %s: this tool does not understand %s, so it did not run" % (pathlib.Path(__file__).name, ", ".join(unknown)))
        return 2
    packets = [pathlib.Path(a) for a in args] if args else sorted(
        p for p in (ROOT / "packets").glob("dia-*/*") if p.is_dir())
    changed = unchanged = refused = no_manifest = 0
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
        # the old manifest lists the path and the card text names its file. Both are refusals - dropping the row
        # would turn a missing payload into a manifest that passes. A missing row the card text never mentions is
        # not a promise, and that row is dropped rather than kept as a claim about a file nobody named.
        # 2026-12-25 (main): three states per row. A path the packet does not hold is `removed` when history shows
        # the commit that deleted it - the row keeps the last known bytes and names the commit and the rule - and
        # `absent` when history shows no deletion at all. Only `absent` is refused, and the refusal says which of the
        # two it decided, so a reader never has to guess whether a name was a removal or a name that never existed.
        removed_rows, absent = [], []
        for rel in sorted(known):
            if (packet / rel).exists():
                continue
            if rel.rsplit("/", 1)[-1] not in text:
                continue
            commit, rule = removal_of(ROOT, (packet / rel).relative_to(ROOT))
            if not commit:
                absent.append(rel)
            else:
                removed_rows.append((rel, (known[rel][0], known[rel][1]), commit, rule))
        for rel in referenced(text):
            if (packet / rel).exists():
                continue
            commit, rule = removal_of(ROOT, (packet / rel).relative_to(ROOT))
            if not commit:
                if rel not in absent:
                    absent.append(rel)
            elif rel not in [r[0] for r in removed_rows]:
                removed_rows.append((rel, ("", ""), commit, rule))
        if absent:
            print("REGEN_ABSENT %s the card text names %d file(s) the packet never carried, and history shows no "
                  "deletion: %s" % (packet, len(absent), ", ".join(sorted(absent)[:4])
                                    + (" ..." if len(absent) > 4 else "")))
            refused += 1
            continue
        rows = ["path\tbytes\tsha256\trole\tstate\tremoved_by"]
        for rel in files_of(packet):
            b = (packet / rel).read_bytes()
            rows.append("%s\t%d\t%s\t%s\tpresent\t"
                        % (rel, len(b), hashlib.sha256(b).hexdigest(), role_for(rel, known)))
        for rel, last, commit, rule in sorted(removed_rows):
            rows.append("%s\t%s\t%s\t%s\tremoved\t%s %s"
                        % (rel, last[0], last[1], role_for(rel, known), commit, rule))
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
    print("regen packets=%d changed=%d unchanged=%d no_manifest=%d refused=%d%s"
          % (len(packets), changed, unchanged, no_manifest, refused, "" if write else " dry_run=1"))
    print("REGEN_REFUSED_TOTAL %d" % refused)
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
