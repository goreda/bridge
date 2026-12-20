#!/usr/bin/env python3
"""tools/vendor-manifest-scan.py - derive architecture/vendor-manifest.tsv from the tree.

BUILD_AND_INSTALL.md section 3 promised this script. It produces the row set the manifest holds: every
vendor path the code references becomes a row carrying its consuming file:line; anything on disk that
nothing references is kept and flagged "consumer unknown"; a referenced path that is not in the tree
becomes a MISSING row. build.sh's ROOTS list supplies rows but is not the authority.

Usage:
  python3 tools/vendor-manifest-scan.py --root . --report      # what it sees, no writes
  python3 tools/vendor-manifest-scan.py --root . --write       # rewrite architecture/vendor-manifest.tsv
  python3 tools/vendor-manifest-scan.py --root . --root ../old --label old --report
  python3 tools/vendor-manifest-scan.py --root . --branches --report   # also grep every local ref (needs git)

What it cannot see, said here rather than implied: submodules, binary-only archives, anything reachable
only through a git object, and a path a program builds at runtime from strings it composes. A directory
constant that a Swift file assembles is only visible as a piece-level reference, which is why a row can
carry "consumer unknown" for a file whose directory is used.

Columns, in the order architecture/vendor-manifest.tsv states them:
  piece  path  class(fetched|built|in-repo)  role(primary|support|piece)  required(required|optional)
  sha256  hash_source  install_source  depends_on  build_recipe  source_inputs  version
  consumers(file:line)  created_by  history  notes
"""

import argparse
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

VENDOR_REL = "Resources/vendor"
MANIFEST_REL = "architecture/vendor-manifest.tsv"
DELIVERY_REL = "architecture/delivery.tsv"
COLUMNS = ["piece", "path", "class", "role", "required", "sha256", "hash_source", "install_source",
           "depends_on", "build_recipe", "source_inputs", "version", "consumers", "created_by",
           "history", "notes"]
# Documentation is not a consumer: a path named in a .md file is evidence for a human, not a code reference.
SCAN_EXTENSIONS = {".swift", ".lua", ".mjs", ".js", ".sh", ".py", ".yml", ".yaml", ".json"}
SKIP_DIRS = {".git", ".build", "node_modules", ".gor-cache", "history", "dist", "build"}
# These carry vendor path literals by construction, so scanning them would make the scan cite itself.
SKIP_PATH_PARTS = ("/architecture/delivery.tsv", "/architecture/vendor-manifest.tsv",
                   "/architecture/test-gate.tsv", "/architecture/toolchain.tsv",
                   "/tools/vendor-manifest-scan.py", "/tools/vendor-provision.py", "/tools/doctor")
MODEL_RE = re.compile(r"(^|/)models/[^/]+\.(bin|ggml)$")
BUILT_PATHS = {"mus2/mus2": "pyinstaller mus2.spec -> dist/mus2 -> Resources/vendor/mus2/mus2",
               "whisper/whisper-live": "bash build.sh --whisper -> cmake --build build --target whisper-live"}
REF_RE = re.compile(r"Resources/vendor/([A-Za-z0-9_.\-/]+)")


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def read_tsv_rows(path, default_columns=None):
    columns, rows = None, []
    if not Path(path).is_file():
        return []
    for raw in Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        cells = raw.split("\t")
        if columns is None:
            if default_columns and not (len(cells) > 1 and cells[0] == default_columns[0]):
                columns = list(default_columns)
            else:
                columns = cells
                continue
        if len(cells) < len(columns):
            cells += [""] * (len(columns) - len(cells))
        rows.append(dict(zip(columns, cells)))
    return rows


def roots_from_build_sh(root):
    """The ROOTS list build.sh names; a source of rows, not the authority."""
    build = Path(root) / "build.sh"
    if not build.is_file():
        return []
    text = build.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"^ROOTS=\[(.*?)\]", text, re.M)
    if not m:
        return []
    return [p.strip().strip("'\"") for p in m.group(1).split(",") if p.strip()]


def inventory(vendor):
    """Every file and directory under Resources/vendor, relative to it."""
    files, dirs = [], []
    if not vendor.is_dir():
        return files, dirs
    for current, subdirs, names in os.walk(vendor):
        subdirs[:] = sorted(d for d in subdirs if d not in SKIP_DIRS)
        rel_dir = os.path.relpath(current, vendor)
        if rel_dir != ".":
            dirs.append(rel_dir.replace(os.sep, "/"))
        for name in sorted(names):
            if name.startswith("."):
                continue
            files.append(os.path.relpath(os.path.join(current, name), vendor).replace(os.sep, "/"))
    return files, dirs


def source_files(root):
    """Files worth grepping for a vendor reference, with the manifest and lock files left out."""
    for current, subdirs, names in os.walk(root):
        subdirs[:] = sorted(d for d in subdirs if d not in SKIP_DIRS)
        for name in sorted(names):
            path = Path(current) / name
            rel = "/" + str(path.relative_to(root)).replace(os.sep, "/")
            if any(rel.endswith(skip) for skip in SKIP_PATH_PARTS):
                continue
            if path.suffix.lower() not in SCAN_EXTENSIONS:
                continue
            yield path, rel.lstrip("/")


def scan_refs(root, label, pieces):
    """Return {vendor-relative path or piece name: ['label:file:line', ...]}."""
    refs = {}
    piece_names = sorted({p.split("/")[0] for p in pieces})
    for path, rel in source_files(root):
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            for m in REF_RE.finditer(line):
                refs.setdefault(m.group(1).rstrip(".,)\"'/"), []).append("%s:%s:%d" % (label, rel, lineno))
            for piece in piece_names:
                if ('"%s' % piece) in line or ("'%s" % piece) in line or ("%s/" % piece) in line:
                    refs.setdefault(piece, []).append("%s:%s:%d" % (label, rel, lineno))
    return refs


def scan_branches(root, refs, limit=60):
    """git grep every local ref for a vendor path; returns the number of refs read, or None."""
    git_root = None
    probe = Path(root).resolve()
    for _ in range(4):  # the gor package root sits inside the repository; look upward for the git dir
        if (probe / ".git").exists():
            git_root = probe
            break
        probe = probe.parent
    if git_root is None:
        return None
    try:
        out = subprocess.run(["git", "-C", str(git_root), "for-each-ref", "--format=%(refname)"],
                             capture_output=True, text=True, timeout=60)
    except Exception:
        return None
    if out.returncode != 0:
        return None
    refs_list = [r for r in out.stdout.splitlines() if r.strip()][:limit]
    for ref in refs_list:
        try:
            grep = subprocess.run(["git", "-C", str(git_root), "grep", "-n", "-I", "-E",
                                   r"Resources/vendor/[A-Za-z0-9_.\-/]+", ref],
                                  capture_output=True, text=True, timeout=120)
        except Exception:
            continue
        for line in (grep.stdout or "").splitlines():
            parts = line.split(":", 2)
            if len(parts) < 3:
                continue
            _ref, lineno, body = parts
            for m in REF_RE.finditer(body):
                refs.setdefault(m.group(1).rstrip(".,)\"'/"), []).append(
                    "%s:%s" % (ref.replace("refs/heads/", "").replace("refs/remotes/", ""), lineno))
    return len(refs_list)


def build_rows(roots, do_branches=False, today=None):
    today = today or datetime.date.today().isoformat()
    primary_root, primary_label = roots[0]
    vendor = Path(primary_root) / VENDOR_REL
    files, dirs = inventory(vendor)
    delivery = {r.get("path", ""): r.get("sha256", "")
                for r in read_tsv_rows(Path(primary_root) / DELIVERY_REL)}
    roots_list = roots_from_build_sh(primary_root)

    refs = {}
    for root, label in roots:
        for key, hits in scan_refs(root, label, files + dirs).items():
            refs.setdefault(key, []).extend(hits)
    refs_read = None
    if do_branches:
        refs_read = scan_branches(primary_root, refs)

    rows = []
    for rel in files:
        piece = rel.split("/")[0]
        key = "%s/%s" % (VENDOR_REL, rel)
        consumers = sorted(set(refs.get(rel, []) + refs.get(piece, [])))
        in_repo = key in delivery
        built = rel in BUILT_PATHS
        if in_repo:
            cls, sha, source = "in-repo", "repo-lock", "repo:%s (hashes in %s)" % (key, DELIVERY_REL)
        elif MODEL_RE.search(rel):
            # The owner's fourth class (2026-12-15): a model is fetched on demand and never stored.
            cls = "model"
            sha = sha256_file(vendor / rel)
            source = "unknown"
        else:
            cls = "built" if built else "fetched"
            sha = sha256_file(vendor / rel)
            source = "unknown"
        rows.append({
            "piece": piece, "path": rel, "class": cls,
            "role": "primary" if rel in roots_list else "support",
            "required": ("required" if (rel in roots_list or in_repo) else "optional"),
            "sha256": sha, "hash_source": "repo" if in_repo else "scan-%s" % today,
            "install_source": source, "depends_on": "-",
            "build_recipe": BUILT_PATHS.get(rel, "-"), "source_inputs": "-", "version": "unknown",
            "consumers": "; ".join(consumers) if consumers else "-",
            "created_by": "scan %s root=%s" % (today, primary_label),
            "history": ("git grep across %d refs" % refs_read) if refs_read else "unknown",
            "notes": ("consumer unknown: nothing in the scanned roots references this path"
                      if not consumers else ""),
        })
    for rel in dirs:
        if "/" in rel:
            continue
        children = [r for r in rows if r["path"].startswith(rel + "/")]
        rows.append({
            "piece": rel, "path": rel,
            "class": children[0]["class"] if children else "fetched", "role": "piece",
            "required": "required" if any(c["required"] == "required" for c in children) else "optional",
            "sha256": "unknown", "hash_source": "unknown", "install_source": "unknown",
            "depends_on": "-", "build_recipe": "-", "source_inputs": "-", "version": "unknown",
            "consumers": "; ".join(sorted(set(refs.get(rel, [])))) or "-",
            "created_by": "scan %s root=%s" % (today, primary_label),
            "history": ("git grep across %d refs" % refs_read) if refs_read else "unknown",
            "notes": "piece root (%d file rows)" % len(children),
        })
    # A referenced path that is not on disk is a MISSING row: the code needs it and the tree lacks it.
    on_disk = set(files) | set(dirs)
    for ref_path, hits in sorted(refs.items()):
        if ref_path in on_disk or any(p.startswith(ref_path + "/") for p in on_disk):
            continue
        rows.append({
            "piece": ref_path.split("/")[0], "path": ref_path, "class": "fetched", "role": "piece",
            "required": "required" if ref_path in roots_list else "optional",
            "sha256": "unknown", "hash_source": "unknown", "install_source": "unknown",
            "depends_on": "-", "build_recipe": "-", "source_inputs": "-", "version": "unknown",
            "consumers": "; ".join(sorted(set(hits))), "created_by": "scan %s root=%s" % (today, primary_label),
            "history": ("git grep across %d refs" % refs_read) if refs_read else "unknown",
            "notes": "MISSING: referenced at %s but not in the tree" % sorted(set(hits))[0],
        })
    rows.sort(key=lambda r: (r["piece"], r["path"]))
    return rows, files, refs_read


HEADER = """# architecture/vendor-manifest.tsv - the vendor tree as a small dependency graph, generated from the tree.
#
# Generated by tools/vendor-manifest-scan.py on {today} from root {label}. Do not hand-edit a row that the
# scan produces: fix the tree or the scan, then regenerate. Rows the scan cannot see (a directory constant a
# program composes, a path only a git object holds) are the reason this file can still be incomplete.
#
# Three classes:
#   fetched  - a third-party artifact from outside this repo. sha256 is the hash it must arrive with.
#   built    - an output of repo sources: the row carries the recipe and the expected output hash, so a
#              source change that produces different bytes is a MISMATCH instead of a silent replacement.
#   in-repo  - shipped exactly as it is in the tree; locked by architecture/delivery.tsv (sha256=repo-lock).
#   model    - a ggml model: fetched on demand, hash-verified, never carried as a blob (owner, 2026-12-15).
#
# Columns: piece  path  class  role  required  sha256  hash_source  install_source  depends_on
#          build_recipe  source_inputs  version  consumers(file:line)  created_by  history  notes
"""


def write_manifest(root, rows, today, label):
    target = Path(root) / MANIFEST_REL
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        backup = target.with_name(target.name + ".pre-scan-%s" % today)
        backup.write_bytes(target.read_bytes())
        print("write: previous manifest kept at %s" % backup)
    body = [HEADER.format(today=today, label=label), "\t".join(COLUMNS)]
    for row in rows:
        body.append("\t".join(str(row.get(c, "")) for c in COLUMNS))
    target.write_text("\n".join(body) + "\n", encoding="utf-8")
    return target


def report(rows, files, refs_read, roots_list, notes):
    by_class = {}
    for row in rows:
        by_class[row["class"]] = by_class.get(row["class"], 0) + 1
    missing = [r for r in rows if r["notes"].startswith("MISSING")]
    unknown = [r for r in rows if r["notes"].startswith("consumer unknown")]
    absent_roots = [r for r in roots_list if not (Path(roots_list_root) / VENDOR_REL / r).exists()] if roots_list else []
    print("scan: rows=%d files_on_disk=%d refs_from_branches=%s" % (
        len(rows), len(files), refs_read if refs_read else "not run"))
    print("scan: classes " + " ".join("%s=%d" % (k, by_class[k]) for k in sorted(by_class)))
    print("scan: MISSING rows=%d, consumer-unknown rows=%d, ROOTS named=%d" % (
        len(missing), len(unknown), len(roots_list)))
    for row in missing:
        print("  MISSING %s  (%s)" % (row["path"], row["consumers"]))
    for row in unknown[:20]:
        print("  consumer-unknown %s" % row["path"])
    if absent_roots:
        print("scan: ROOTS entries not on disk: %s" % ", ".join(absent_roots))
    for note in notes:
        print("scan: %s" % note)


roots_list_root = "."


def main(argv=None):
    global roots_list_root
    parser = argparse.ArgumentParser(prog="vendor-manifest-scan",
                                     description="Derive architecture/vendor-manifest.tsv from the tree.")
    parser.add_argument("--root", action="append", default=None, metavar="PATH",
                        help="tree to scan; repeatable (the first root is the authority for the on-disk inventory)")
    parser.add_argument("--label", action="append", default=None, metavar="NAME",
                        help="label for the matching --root, used in consumers(file:line); repeatable")
    parser.add_argument("--report", action="store_true", help="print what the scan sees; no writes")
    parser.add_argument("--write", action="store_true", help="rewrite %s" % MANIFEST_REL)
    parser.add_argument("--branches", action="store_true", help="also git grep every local ref")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)

    roots = args.root or ["."]
    labels = args.label or []
    pairs = []
    for i, root in enumerate(roots):
        label = labels[i] if i < len(labels) else Path(root).resolve().name
        pairs.append((str(Path(root).resolve()), label))
    roots_list_root = pairs[0][0]
    today = datetime.date.today().isoformat()
    rows, files, refs_read = build_rows(pairs, args.branches, today)
    notes = []
    if args.branches and refs_read is None:
        notes.append("NOT_RUN --branches: no git repository at %s, so other refs contributed no references" % roots_list_root)
    if not files:
        notes.append("no %s under %s: every row is a MISSING row" % (VENDOR_REL, roots_list_root))
    if args.json:
        print(json.dumps({"rows": rows, "notes": notes, "files_on_disk": len(files),
                          "refs_from_branches": refs_read}, indent=2))
    else:
        if args.report or not args.write:
            report(rows, files, refs_read, roots_from_build_sh(roots_list_root), notes)
    if args.write:
        target = write_manifest(roots_list_root, rows, today, pairs[0][1])
        print("write: %d rows -> %s" % (len(rows), target))
    if args.branches and refs_read is None:
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main())
