#!/usr/bin/env python3
"""Coherent incremental capture of the gor code/build/deps/config inputs.

Owner priority 2026-11-01 21:13:28 (queue card 20261101-520, outcome 2):
"bize kod yapisinin yedegi lazim" - the owner wants a backup of the code
structure. The card is explicit that this is NOT a copy of the built .app
(the gor.app.previous mechanism overwrote the last working app on rebuild and
is not a backup strategy) but a coherent capture of the source inputs that
produce the app.

What is captured: source (Swift and the vendor mpv Lua scripts), build inputs
(build.sh, Package.swift, Makefiles), dependency pins (Package.resolved, lock
files) and configuration (plists, script-opts). Build products, .app bundles,
object files, archives and VCS internals are never captured.

How it stays incremental: every snapshot writes a full manifest of the inputs
with their sha256, and the tarball holds only the files that are new or
changed since the previous snapshot. The chain is described in index.json, so
restoring snapshot N is "extract snapshot 1, then 2 ... N" - each step adds
bytes, nothing is rewritten in place, and a snapshot never deletes anything.

Usage:
    python3 tools/structure_backup.py --out <dir> [--root <gor root>] [--label TEXT]
    python3 tools/structure_backup.py --out <dir> --list

Exit: 0 ok, 1 error.
"""

import argparse
import fnmatch
import hashlib
import json
import os
import sys
import tarfile
import time

SOURCE_PATTERNS = [
    "Sources/**/*.swift",
    "Packages/**/Sources/**/*.swift",
    "Resources/vendor/mpv/scripts/*.lua",
    "Tests/**/*.py",
    "Tests/**/*.lua",
]
BUILD_PATTERNS = [
    "build.sh",
    "Makefile",
    "Package.swift",
    "Packages/**/Package.swift",
    "tools/*.sh",
    "tools/*.py",
]
DEP_PATTERNS = [
    "Package.resolved",
    "**/Package.resolved",
    "**/*.lock",
    "deps/**/*",
]
CONFIG_PATTERNS = [
    "**/*.plist",
    "config/*.json",
    "config/**/*.json",
    "**/script-opts*.conf",
]
SKIP_DIRS = {".git", ".build", "build", "DerivedData", "node_modules", "__pycache__"}
SKIP_SUFFIXES = (
    ".app", ".o", ".a", ".dylib", ".so", ".zip", ".tar", ".gz", ".tgz",
    ".png", ".jpg", ".jpeg", ".mp4", ".mov", ".wav",
)
SKIP_NAMES = {".gor-check-structure-last.txt", ".DS_Store"}

GROUPS = {
    "code": SOURCE_PATTERNS,
    "build": BUILD_PATTERNS,
    "deps": DEP_PATTERNS,
    "config": CONFIG_PATTERNS,
}


def sha256_file(path, chunk=1 << 20):
    digest = hashlib.sha256()
    with open(path, "rb") as fh:
        while True:
            block = fh.read(chunk)
            if not block:
                break
            digest.update(block)
    return digest.hexdigest()


def matches(rel, patterns):
    for pattern in patterns:
        if pattern.startswith("**/"):
            if fnmatch.fnmatch(rel, pattern[3:]) or fnmatch.fnmatch(rel, pattern):
                return True
        elif fnmatch.fnmatch(rel, pattern):
            return True
    return False


def skipped(rel, name):
    if name in SKIP_NAMES or name.endswith(SKIP_SUFFIXES):
        return True
    for part in rel.split("/")[:-1]:
        if part in SKIP_DIRS or part.endswith(".app"):
            return True
    return False


def collect(root):
    """Return {relative path: {"sha256", "bytes", "group"}} for every input."""
    found = {}
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        for name in sorted(filenames):
            absolute = os.path.join(dirpath, name)
            rel = os.path.relpath(absolute, root).replace(os.sep, "/")
            if skipped(rel, name):
                continue
            group = None
            for group_name, patterns in GROUPS.items():
                if matches(rel, patterns):
                    group = group_name
                    break
            if group is None:
                continue
            found[rel] = {
                "sha256": sha256_file(absolute),
                "bytes": os.path.getsize(absolute),
                "group": group,
            }
    return found


def load_index(out_dir):
    path = os.path.join(out_dir, "index.json")
    if not os.path.isfile(path):
        return {"snapshots": []}
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def previous_manifest(out_dir, index):
    if not index["snapshots"]:
        return {}
    last = index["snapshots"][-1]["dir"]
    path = os.path.join(out_dir, last, "manifest.json")
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)["files"]


def snapshot(root, out_dir, label):
    os.makedirs(out_dir, exist_ok=True)
    index = load_index(out_dir)
    before = previous_manifest(out_dir, index)
    now = collect(root)

    added = sorted(p for p in now if p not in before)
    changed = sorted(p for p in now if p in before and before[p]["sha256"] != now[p]["sha256"])
    unchanged = sorted(p for p in now if p in before and before[p]["sha256"] == now[p]["sha256"])
    removed = sorted(p for p in before if p not in now)

    stamp = time.strftime("%Y%m%d-%H%M%S")
    name = "%s-%s" % (stamp, label) if label else stamp
    # Two snapshots in the same second must never share a directory: the chain
    # compares against the previous manifest, so an overwritten snapshot would
    # hide removals and re-copy unchanged inputs.
    suffix = 1
    while os.path.exists(os.path.join(out_dir, name)):
        suffix += 1
        name = "%s-%s-%d" % (stamp, label, suffix) if label else "%s-%d" % (stamp, suffix)
    snapshot_dir = os.path.join(out_dir, name)
    os.makedirs(snapshot_dir, exist_ok=True)

    manifest = {
        "created": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        "root": os.path.abspath(root),
        "files": now,
        "counts": {"total": len(now), "added": len(added), "changed": len(changed),
                   "unchanged": len(unchanged), "removed": len(removed)},
        "removed": removed,
        "base": index["snapshots"][-1]["dir"] if index["snapshots"] else None,
    }
    with open(os.path.join(snapshot_dir, "manifest.json"), "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=1, sort_keys=True)

    delta = sorted(added + changed)
    archive_path = os.path.join(snapshot_dir, "delta.tar.gz")
    with tarfile.open(archive_path, "w:gz") as tar:
        for rel in delta:
            tar.add(os.path.join(root, rel), arcname=rel)
    archive_sha = sha256_file(archive_path)

    with open(os.path.join(snapshot_dir, "RESTORE.txt"), "w", encoding="utf-8") as fh:
        fh.write("Restore to snapshot %s: extract every delta.tar.gz from the first\n" % name)
        fh.write("snapshot through this one, in index.json order, into an empty directory.\n")
        fh.write("Each snapshot adds only new or changed files; nothing is rewritten in place.\n")
        fh.write("A path listed under \"removed\" in a snapshot's manifest.json must be deleted to\n")
        fh.write("reach that snapshot exactly - extraction alone leaves it in place.\n\n")
        fh.write("base snapshot: %s\n" % (manifest["base"] or "(first snapshot)"))
        fh.write("delta files: %d\n" % len(delta))
        fh.write("delta.tar.gz sha256: %s\n" % archive_sha)

    index["snapshots"].append({
        "dir": name,
        "created": manifest["created"],
        "counts": manifest["counts"],
        "delta_files": len(delta),
        "delta_sha256": archive_sha,
        "base": manifest["base"],
    })
    with open(os.path.join(out_dir, "index.json"), "w", encoding="utf-8") as fh:
        json.dump(index, fh, indent=1)

    print("snapshot %s" % name)
    print("  inputs: %d total (%d added, %d changed, %d unchanged, %d removed)"
          % (len(now), len(added), len(changed), len(unchanged), len(removed)))
    by_group = {}
    for meta in now.values():
        by_group[meta["group"]] = by_group.get(meta["group"], 0) + 1
    print("  by group: %s" % ", ".join("%s=%d" % (k, by_group[k]) for k in sorted(by_group)))
    print("  delta: %d file(s), %d B, sha256 %s"
          % (len(delta), os.path.getsize(archive_path), archive_sha[:16]))
    return 0


def list_snapshots(out_dir):
    index = load_index(out_dir)
    if not index["snapshots"]:
        print("no snapshots in %s" % out_dir)
        return 0
    for entry in index["snapshots"]:
        counts = entry["counts"]
        print("%-24s base=%-24s inputs=%d delta=%d" % (
            entry["dir"], entry["base"] or "-", counts["total"], entry["delta_files"]))
    return 0


def main():
    parser = argparse.ArgumentParser(description="incremental code-structure backup")
    parser.add_argument("--out", required=True, help="snapshot store directory")
    parser.add_argument("--root", default=None, help="gor tree root (default: parent of tools/)")
    parser.add_argument("--label", default="", help="optional label in the snapshot name")
    parser.add_argument("--list", action="store_true", help="list existing snapshots")
    args = parser.parse_args()

    if args.list:
        return list_snapshots(args.out)
    root = args.root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if not os.path.isdir(root):
        print("FAIL root not found: %s" % root)
        return 1
    return snapshot(root, args.out, args.label)


if __name__ == "__main__":
    sys.exit(main())
