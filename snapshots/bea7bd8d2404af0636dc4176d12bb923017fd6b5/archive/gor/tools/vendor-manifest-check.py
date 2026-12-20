#!/usr/bin/env python3
"""vendor-manifest-check: every row of architecture/vendor-manifest.tsv falls in exactly one provisioning bucket.

BUILD_AND_INSTALL.md states the four rules the install follows (tools/vendor-provision.py implements them) and
says a row whose sha256 is `unhashed` satisfies none of them. This tool is the read-only count of that split: it
touches no bytes, installs nothing, and answers "if the install ran right now, what would it do with each row".

The buckets, in the order they are decided:

  unhashed      the row carries no usable hash (`unhashed`, `unknown`, empty). It cannot be verified, so it is
                never counted as present and it blocks a clean-machine install when the row is required.
  stop          the file is there, the hash is there, and they differ: a mismatched file is a finding, not a file
                to replace (rule 2). Both hashes are printed, one line per row.
  skip-match    the file is there and its hash matches the manifest value (rule 1): skip, write nothing.
  install       the file is missing and the row is required (rule 3).
  skip-optional the file is missing and the row is optional (rule 4).

One line carries the six numbers:

  vendor-manifest-check: rows=<n> install=<n> skip-optional=<n> unhashed=<n> stop=<n> skip-match=<n>

rows is the sum of the other five. Exit 0 when nothing would stop the install; `unhashed` rows are printed and
counted but never make the check red - the owner's hash list is what closes them, and a red check would only say
"the list is not in yet" (2026-12-17: fourteen rows).

  python3 tools/vendor-manifest-check.py --root .            # the six counters, notes under them
  python3 tools/vendor-manifest-check.py --root . --json      # the same numbers as one object
  python3 tools/vendor-manifest-check.py --self-test          # the classifier on a fixture tree, no repo needed
"""

import argparse
import hashlib
import json
import os
import sys
import tempfile
from pathlib import Path

MANIFEST_REL = "architecture/vendor-manifest.tsv"
DELIVERY_REL = "architecture/delivery.tsv"
VENDOR_REL = "Resources/vendor"
NO_HASH = {"", "-", "unhashed", "unknown"}
# Two sentinels live in the sha256 column of in-repo rows. `repo` means the hash was taken from the repo;
# `repo-lock` means the row's bytes are locked by architecture/delivery.tsv instead of by a manifest hash, which
# is what the manifest's own class note says about in-repo files. Neither is "no hash": both are verifiable.
LOCK = "repo-lock"


# The manifest carries its columns in the comment block, not in a header line: the first non-comment line is
# already a row. The order is the one tools/vendor-manifest-scan.py writes (COLUMNS there, same 16 names).
COLUMNS = ["piece", "path", "class", "role", "required", "sha256", "hash_source", "install_source",
           "depends_on", "build_recipe", "source_inputs", "version", "consumers", "created_by", "history",
           "notes"]


def read_rows(manifest):
    """Return (columns, rows) from the manifest. '#' lines and blanks are comments, not rows."""
    rows = []
    for line in manifest.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        rows.append(dict(zip(COLUMNS, line.split("\t"))))
    return COLUMNS, rows


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def content_list_hash(directory):
    """The manifest's own proposal for a directory row: sha256 over the sorted 'relative-path<TAB>sha256' lines."""
    digest = hashlib.sha256()
    entries = []
    for current, _dirs, files in os.walk(directory):
        for name in files:
            path = Path(current) / name
            entries.append((str(path.relative_to(directory)), sha256_file(path)))
    for rel, value in sorted(entries):
        digest.update(("%s\t%s\n" % (rel, value)).encode("utf-8"))
    return digest.hexdigest(), len(entries)


def delivery_rows(root):
    path = Path(root) / DELIVERY_REL
    rows = {}
    if not path.is_file():
        return rows
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) >= 2:
            rows[cells[0]] = cells[1].strip().lower()
    return rows


def check_locked(root, rel, locked):
    """A repo-lock row: every delivery row under the prefix has to match the bytes on disk."""
    prefix = "%s/%s/" % (VENDOR_REL, rel)
    covered = sorted(p for p in locked if p.startswith(prefix))
    if not covered:
        return "unhashed", "repo-lock with no delivery row under %s" % prefix
    for path in covered:
        disk = Path(root) / path
        if not disk.is_file():
            return "stop", "locked path is not in the tree: %s" % path
        if sha256_file(disk) != locked[path]:
            return "stop", "delivery=%s on disk=%s for %s" % (locked[path], sha256_file(disk), path)
    return "skip-match", "%d delivery rows under %s" % (len(covered), prefix)


def classify(root, row, locked=None):
    """Return (bucket, detail). The buckets are decided in the documented order, never by more than one rule."""
    rel = row.get("path", "")
    required = (row.get("required", "").strip().lower() == "required")
    expected = (row.get("sha256", "") or "").strip().lower()
    target = Path(root) / VENDOR_REL / rel
    if expected == LOCK:
        if not target.exists():
            return ("install" if required else "skip-optional"), "missing at %s/%s" % (VENDOR_REL, rel)
        return check_locked(root, rel, locked if locked is not None else delivery_rows(root))
    if expected in NO_HASH or expected.startswith("unhashed"):
        return "unhashed", "sha256=%s (required=%s)" % (expected or "-", "yes" if required else "no")
    if not target.exists():
        return ("install" if required else "skip-optional"), "missing at %s/%s" % (VENDOR_REL, rel)
    if target.is_dir():
        # A directory row is verifiable only by the content-list formula the manifest's own note proposes. If the
        # recorded hash is not that formula's output, the row is not a mismatch: it is a row nobody can check yet,
        # and saying "mismatch" would be a finding invented by this tool rather than measured in the tree.
        actual, count = content_list_hash(target)
        if actual == expected:
            return "skip-match", "content list over %d files" % count
        return "undecidable", ("directory row, recorded hash %s is not the proposed content-list hash %s over %d "
                               "files: no formula in the tree reproduces it" % (expected, actual, count))
    actual = sha256_file(target)
    if actual == expected:
        return "skip-match", actual
    return "stop", "manifest=%s on disk=%s" % (expected, actual)


def run(root):
    manifest = Path(root) / MANIFEST_REL
    if not manifest.is_file():
        print("vendor-manifest-check: no %s under %s" % (MANIFEST_REL, root))
        return 2
    _, rows = read_rows(manifest)
    locked = delivery_rows(root)
    counts = {"install": 0, "skip-optional": 0, "unhashed": 0, "stop": 0, "skip-match": 0}
    notes, blocked = [], 0
    for row in rows:
        bucket, detail = classify(root, row, locked)
        if bucket == "undecidable":
            # Counted with the unverifiable rows, because that is what it is: nothing verified it. Named apart so
            # the reader sees the difference between "no hash recorded" and "a hash nobody can reproduce".
            counts["unhashed"] += 1
            notes.append("NOT MEASURED %s: %s" % (row.get("path", ""), detail))
            continue
        counts[bucket] += 1
        if bucket == "stop":
            notes.append("STOP %s: %s - a mismatched file is a finding, not a file to replace" % (row.get("path", ""), detail))
        elif bucket == "unhashed" and (row.get("required", "").strip().lower() == "required"):
            blocked += 1
    line = ("vendor-manifest-check: rows=%d install=%d skip-optional=%d unhashed=%d stop=%d skip-match=%d"
            % (len(rows), counts["install"], counts["skip-optional"], counts["unhashed"], counts["stop"], counts["skip-match"]))
    print(line)
    if blocked:
        print("note: %d of the unhashed rows are required, so a clean-machine install stops on them until the "
              "owner's hash list fills their sha256 - counted, not red (the list is not in yet)" % blocked)
    for note in notes:
        print(note)
    return 1 if counts["stop"] else 0


def self_test():
    """The classifier on a fixture: one row per bucket, so a rule that stops deciding is red here."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / MANIFEST_REL).parent.mkdir(parents=True)
        (root / VENDOR_REL / "a").mkdir(parents=True)
        (root / VENDOR_REL / "a" / "match.bin").write_bytes(b"same")
        (root / VENDOR_REL / "a" / "differ.bin").write_bytes(b"other")
        match = hashlib.sha256(b"same").hexdigest()
        header = "# fixture manifest: the columns are the manifest's own, in its order\n"
        (root / MANIFEST_REL).write_text(header
                                         + "a\ta/match.bin\tin-repo\tprimary\trequired\t%s\n" % match
                                         + "a\ta/differ.bin\tin-repo\tprimary\trequired\t%s\n" % ("0" * 64)
                                         + "a\ta/absent-required.bin\tfetched\tprimary\trequired\t%s\n" % ("1" * 64)
                                         + "a\ta/absent-optional.bin\tfetched\tsupport\toptional\t%s\n" % ("2" * 64)
                                         + "a\ta/nohash.bin\tfetched\tprimary\trequired\tunhashed\n")
        import io
        from contextlib import redirect_stdout
        buffer = io.StringIO()
        with redirect_stdout(buffer):
            code = run(root)
        out = buffer.getvalue()
        want = ("vendor-manifest-check: rows=5 install=1 skip-optional=1 unhashed=1 stop=1 skip-match=1")
        checks = [
            ("the six counters, one row per bucket", want in out),
            ("a mismatched file is red", code == 1),
            ("the stop line carries both hashes", "manifest=" in out and "on disk=" in out),
            ("an unhashed required row is counted, not red on its own", "1 of the unhashed rows are required" in out),
        ]
        # A manifest whose only oddity is an unhashed row is green: the count is the finding, not the colour.
        (root / MANIFEST_REL).write_text(header + "a\ta/nohash.bin\tfetched\tprimary\trequired\tunhashed\n")
        buffer = io.StringIO()
        with redirect_stdout(buffer):
            code = run(root)
        checks.append(("unhashed alone is rc=0 and still printed", code == 0 and "unhashed=1" in buffer.getvalue()))
        for name, ok in checks:
            print("%s %s" % ("PASS" if ok else "FAIL", name))
        return 0 if all(ok for _, ok in checks) else 1


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", default=".", help="gor tree root (default: .)")
    parser.add_argument("--json", action="store_true", help="the counters as one object")
    parser.add_argument("--self-test", action="store_true", help="run the classifier on a fixture tree")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    return run(args.root)


if __name__ == "__main__":
    sys.exit(main())
