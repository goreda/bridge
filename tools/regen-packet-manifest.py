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

Two counts from 2026-12-25 are written here as derivation, not as counts, because a number whose derivation is
unwritten is what keeps a card open for fourteen hours:

  601            a regenerated row count for one packet in this sweep, taken under a path prefix that packet did not
                 hold - NOT a row count of its MANIFEST.tsv, which has 45 rows. Neither the prefix nor the set is in
                 today's tree (a tree the privacy purge removed), so 601 cannot be re-derived here and must never be
                 read as a current count. The prefix and the derivation are in the private desk record.
  four           tree-level removed rows from the same sweep. Named by kind only; they cannot be tied to rows this
                 tree still carries, so they are a record of a past state, not a set to reconcile against.

A record of a past state is allowed to be unreproducible; it is not allowed to look like a current count. When a
number in this file cannot be re-derived from the tree, it says so in the same sentence that gives it.

A record of a past state is allowed to be unreproducible; it is not allowed to look like a current count. When a
number in this file cannot be re-derived from the tree, it says so in the same sentence that gives it.

The 134 packets that used to be refused outright are the third state: pins.tsv in 26 packets, check_pins.py in 20,
Package.swift in 18, three GorAVSubtitles sources in 14 each. Their manifests were authored from the card text, not
generated from a tree, so there is no true byte count to write and refusing only moved the fact into a count. A row
state says which rows lie, in the packet, where the next reader looks.

Roles are kept from the existing manifest where the path is already there, so a regeneration does not relabel a
payload as a card. A path the old manifest did not have gets a role by where it lives: TASK.md and SPEC.md are
`card`, run.sh is `check`, anything under files/ is `payload`, and any other .tsv/.json/.csv is `data`.

Exit 0 when nothing needs writing (or everything written), 2 on a usage error. Nothing refuses on a missing payload
any more: that is a row state, not a packet this tool cannot read. There is no exit 1: nothing in this tool refuses a
packet, and the counter that used to print a refusal was initialised and never incremented (removed 2026-12-25, main:
an instrument that publishes a number it never measured is worse than no instrument).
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
# A reference is a path, and prose is not a path (2026-12-25). `files/the` came from a sentence and
# `files/fixture/arm1..arm3` from range notation; both were read as payload the packet never carried. A match is kept
# only when it looks like a path: no range notation, no bare English word as the last segment, and a filename with an
# extension or a directory below files/.
STOPWORD = {"the", "a", "an", "its", "this", "that", "and", "or", "is", "are", "was", "were", "not", "to", "of", "in",
            "on", "for", "with", "by", "as", "at", "it", "they", "we", "you", "he", "she", "his", "her", "their"}


def looks_like_a_path(rel):
    if ".." in rel:
        return False
    parts = rel.split("/")
    last = parts[-1]
    if last.lower() in STOPWORD:
        return False
    if len(parts) < 3 and "." not in last:
        return False
    return True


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


def rows_at(rev, relpath):
    """The rows this packet's manifest carried at <rev>, read from git.

    A dropped row is no longer in the manifest, so a regeneration cannot know it was ever there unless it is told
    which revision to read. --restore-from names one and its rows are unioned into the set this run derives states for
    (2026-12-25, main), so there is one writer per run and no overlap to order: a restored row and a derived row are
    the same row to this tool, and the run prints one state for it. Because those rows are inputs to this run's own
    derivation and not a second writer, "which of the two wins where they touch the same row" has no answer to
    compute, and a dry pass (`--restore-from <rev>` with no `--write`) reports what a restore would change before
    anything is written (2026-12-26, main: the question was asked twice in fourteen hours).
    """
    out = subprocess.run(["git", "show", "%s:%s" % (rev, relpath)], capture_output=True, text=True, cwd=str(ROOT))
    rows = {}
    if out.returncode != 0:
        return rows
    for line in out.stdout.splitlines():
        if not line.strip() or line.startswith("path\t"):
            continue
        parts = line.split("\t")
        if len(parts) >= 4:
            rows[parts[0].strip()] = (parts[1].strip(), parts[2].strip(), parts[3].strip())
    return rows


def corrections():
    """(packet, claim) -> id from packets/CORRECTIONS.tsv, the table of claims we have corrected.

    2026-12-25 (main): a corrected claim stops driving row decisions. The card is the record of the question and we do
    not rewrite it; the table says the claim is wrong, and the tooling reads it so a claim that names a sibling
    packet's fixture, a lab's output or a product-source slice is neither a payload promise nor a reason to drop a row.
    """
    p = ROOT / "packets" / "CORRECTIONS.tsv"
    out = {}
    if not p.is_file():
        return out
    lines = p.read_text(encoding="utf-8").splitlines()
    if not lines:
        return out
    head = lines[0].split("\t")
    if "packet" not in head or "claim" not in head or "id" not in head:
        return out
    pi, ci, ii = head.index("packet"), head.index("claim"), head.index("id")
    for line in lines[1:]:
        f = line.split("\t")
        if len(f) > max(pi, ci, ii):
            out[(f[pi].strip(), f[ci].strip())] = f[ii].strip()
    return out


def referenced(text, packet=None, known=None):
    """The `files/` paths a card names, with prose and range notation kept out.

    A match survives if it looks like a path, or if the packet holds it, or if history shows it was deleted: a genuine
    reference that happens to look like prose (a directory named `files/harness`, a fixture called `files/in-a`) is not
    dropped for its shape (2026-12-25).
    """
    out = set()
    for m in REF.finditer(text):
        rel = m.group(1)
        if looks_like_a_path(rel):
            out.add(rel)
            continue
        if packet is not None and (packet / rel).exists():
            out.add(rel)
            continue
        if packet is not None and removal_of(ROOT, (packet / rel).relative_to(ROOT))[0]:
            out.add(rel)
            continue
        # A directory the packet once carried: git logs the files it held, not the directory, so the row set is the
        # evidence that this was a real path (a product tree in in2-5-r4, removed by the privacy purge).
        if known and any(r.startswith(rel + "/") or r == rel for r in known):
            out.add(rel)
    return sorted(out)


_DELETIONS = {}
_LISTING = {}
_BLOBS = {}


def blob_exists(root, size, digest):
    """Whether these bytes are an object in the repository - the check that tells a duplicate row from a phantom.

    2026-12-25: a row whose bytes are not an object cannot have come from a commit. The oids go to `git cat-file
    --batch` on stdin as bytes; passing them as arguments returns nothing on this git, and an empty answer read as a
    finding is how a whole class was misdiagnosed this evening.
    """
    key = (str(root), size)
    if key not in _BLOBS:
        if str(root) not in _LISTING:
            _LISTING[str(root)] = subprocess.run(
                ["git", "cat-file", "--batch-all-objects", "--batch-check=%(objectname) %(objecttype) %(objectsize)"],
                capture_output=True, text=True, cwd=str(root)).stdout.splitlines()
        oids = [l.split()[0] for l in _LISTING[str(root)]
                if len(l.split()) == 3 and l.split()[1] == "blob" and int(l.split()[2]) == size]
        found = set()
        if oids:
            data = subprocess.run(["git", "cat-file", "--batch"], input=("\n".join(oids) + "\n").encode(),
                                  capture_output=True, cwd=str(root)).stdout
            i = 0
            while i < len(data):
                nl = data.index(b"\n", i)
                _, _, osize = data[i:nl].decode().split()
                start = nl + 1
                end = start + int(osize)
                found.add((int(osize), hashlib.sha256(data[start:end]).hexdigest()))
                i = end + 1
        _BLOBS[key] = found
    return (size, digest) in _BLOBS[key]


def deletion_index(root):
    """repo-rooted path -> (abbreviated commit, subject) for the newest commit that deleted it.

    One index for the whole history instead of a `git log` per row: a tree-wide run of 4,588 rows took longer than the
    run that has to report it (2026-12-25). --abbrev=9 keeps the cell the same in every clone, because %h alone is as
    long as the clone's object count says it must be.
    """
    key = str(root)
    if key in _DELETIONS:
        return _DELETIONS[key]
    out = subprocess.run(["git", "log", "--abbrev=9", "--diff-filter=D", "--name-only", "--format=%h\t%s"],
                         capture_output=True, text=True, cwd=str(root)).stdout.splitlines()
    index, cur = {}, None
    for line in out:
        if not line.strip():
            continue
        if "\t" in line:
            cur = line.split("\t", 1)
        elif cur:
            index.setdefault(line.strip(), (cur[0], cur[1]))
    _DELETIONS[key] = index
    return index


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
    hit = deletion_index(root).get(str(rel))
    if not hit:
        return None, None
    commit, subject = hit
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
    restore_from = None
    if "--restore-from" in argv:
        i = argv.index("--restore-from")
        if i + 1 >= len(argv):
            print("BAD_ARG --restore-from needs a revision, so this run did not happen")
            return 2
        restore_from = argv[i + 1]
    skip = {restore_from} if restore_from else set()
    args = [a for a in argv if not a.startswith("--") and a not in skip]
    unknown = [a for a in argv if a.startswith("--") and a not in ("--write", "--restore-from")]
    if unknown:
        print("BAD_ARG %s: this tool does not understand %s, so it did not run" % (pathlib.Path(__file__).name, ", ".join(unknown)))
        return 2
    packets = [pathlib.Path(a) for a in args] if args else sorted(
        p for p in (ROOT / "packets").glob("dia-*/*") if p.is_dir())
    changed = unchanged = no_manifest = never_carried_rows = 0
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
        if restore_from:
            for rel, row in rows_at(restore_from, str(manifest.relative_to(ROOT))).items():
                known.setdefault(rel, row)
        # Two ways a packet can promise a payload it does not hold: the card text writes the path under files/, or
        # the old manifest lists the path and the card text names its file. Neither is dropped - dropping the row
        # would turn a missing payload into a manifest that passes - and neither is a refusal any more: a path the
        # packet does not hold is `removed` when history shows the commit that deleted it, and `never-carried` when
        # history shows no deletion at all (2026-12-25, main).
        removed_rows, never_carried, recorded_not_committed = [], [], []
        state_for_row = {}
        for rel in sorted(known):
            if (packet / rel).exists():
                continue
            commit, rule = removal_of(ROOT, (packet / rel).relative_to(ROOT))
            if commit:
                removed_rows.append((rel, (known[rel][0], known[rel][1]), commit, rule))
                continue
            if rel.rsplit("/", 1)[-1] in text:
                never_carried.append(rel)
                continue
            # 2026-12-25 (main): this row used to be dropped because the card does not mention it, and the write run
            # of the four-state schema dropped 813 rows across 59 packets that way. A row the tool cannot check is
            # kept and its state is derived, not chosen: no deletion in history and no file in the tree, so neither
            # the tree nor the record can say it was carried or removed. If the old manifest recorded bytes and a
            # digest the packet held something at that path, and that gets its own state, `recorded-not-committed`, counted and
            # named - never a tidy label.
            if known[rel][0].isdigit() and len(known[rel][1]) == 64:
                # The state is computed, not chosen: a duplicate of the row the packet already carries under files/,
                # a row whose bytes are in the repository at another path, or bytes nobody committed.
                size, digest = int(known[rel][0]), known[rel][1]
                twin = packet / ("files/" + rel)
                if twin.is_file() and twin.stat().st_size == size and hashlib.sha256(twin.read_bytes()).hexdigest() == digest:
                    state_for_row[rel] = "prefix-duplicate"
                elif blob_exists(ROOT, size, digest):
                    state_for_row[rel] = "bytes-elsewhere"
                else:
                    state_for_row[rel] = "recorded-not-committed"
                recorded_not_committed.append(rel)
            else:
                never_carried.append(rel)
        fixed = corrections()
        for rel in referenced(text, packet, known):
            if (packet / rel).exists():
                continue
            if any(k.startswith(rel + "/") for k in known):
                # A path the packet carries files under - even rows that are now `removed` - is a reference to a tree,
                # not a payload the packet failed to carry. Git does not track directories, so after a privacy removal
                # the directory has no files left on disk and no deletion commit of its own: without this, every
                # directory reference a card makes turns into a phantom never-carried row the moment its files leave
                # (2026-12-25, measured on files/fixture/arm1 after the 142 product-source files left the tree).
                continue
            if (str(packet.relative_to(ROOT)), rel) in fixed:
                # A claim we have corrected is not a payload promise: the table says where the thing actually lives.
                print("REGEN_CORRECTED %s %s (packets/CORRECTIONS.tsv %s)"
                      % (packet, rel, fixed[(str(packet.relative_to(ROOT)), rel)]))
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
        for rel in sorted(recorded_not_committed):
            rows.append("%s\t%s\t%s\t%s\t%s\t-"
                        % (rel, known[rel][0], known[rel][1], role_for(rel, known),
                           state_for_row.get(rel, "recorded-not-committed")))
        kept_unmentioned = [rel for rel in never_carried if rel.rsplit("/", 1)[-1] not in text]
        removed_unmentioned = [r[0] for r in removed_rows if r[0].rsplit("/", 1)[-1] not in text]
        if kept_unmentioned or recorded_not_committed or removed_unmentioned:
            print("REGEN_UNMENTIONED %s %d row(s) the card does not mention, kept: removed=%d never_carried=%d "
                  "recorded_not_committed=%d: %s"
                  % (packet, len(kept_unmentioned) + len(recorded_not_committed) + len(removed_unmentioned),
                     len(removed_unmentioned), len(kept_unmentioned), len(recorded_not_committed),
                     ", ".join((removed_unmentioned + kept_unmentioned + recorded_not_committed)[:4])))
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
    # Three buckets by name, and they partition the packets examined: changed + unchanged + no_manifest == packets.
    # There is no fourth. A `refused` bucket sat here and nothing ever incremented it, so `refused=0` was a number the
    # tool never measured (removed 2026-12-25, main). If a refusal becomes a real event, the counter comes back with
    # something that increments it and a test that proves the increment.
    # The counter is named for what it measures. It used to read never_carried_rows=140, which the person who wrote
    # the tool read as "140 rows created in this state" when the number was rows PASSED THROUGH - on 2026-12-26 a
    # renewal over 60 packets printed 140, and the rows had been there before it (140 before, 140 after, 0 added).
    # A counter whose name is ambiguous is a defect in the tool, not in the reader (main, 2026-12-26).
    print("regen packets=%d changed=%d unchanged=%d no_manifest=%d rows_kept_in_state_never_carried=%d%s"
          % (len(packets), changed, unchanged, no_manifest, never_carried_rows,
             "" if write else " dry_run=1"))
    if changed + unchanged + no_manifest != len(packets):
        print("REGEN_PARTITION_BROKEN changed=%d unchanged=%d no_manifest=%d packets=%d: this run did not account for "
              "every packet it examined" % (changed, unchanged, no_manifest, len(packets)))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
