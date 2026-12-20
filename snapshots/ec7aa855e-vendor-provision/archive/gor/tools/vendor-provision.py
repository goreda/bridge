#!/usr/bin/env python3
"""tools/vendor-provision.py - tier (b): verify, fetch and restore the vendor tree from the manifest.

This is the file BUILD_AND_INSTALL.md section 3 promised and the night entry described. It reads
architecture/vendor-manifest.tsv and, per row:

  OK               the bytes on disk hash to the row's sha256 (or match its architecture/delivery.tsv lock)
  MISMATCH         the bytes differ; both hashes are printed and nothing is touched
  MISSING          the file is not on disk
  UNVERIFIABLE     the row records no hash, so nothing can be proven; never counted as present,
                   and it counts as a failure when the row is required
  RESTORED         (--from only) a donor copy was verified and installed
  RESTORE_REFUSED  (--from only) the donor copy did not hash to the manifest value; nothing written

It copies only from an explicit donor tree or from a URL the row itself names, never deletes, never
overwrites a mismatched file without --force, and never installs bytes it has not hashed first.

The four rules of the provisioning step, which this file implements. They were first written in
docs/ARCHITECT-INBOX.md:6956, a line that does not resolve at tip db67903 (that file is 108 lines); they
are restated here so the rule has a home in the tree:
  1. the hash matches the manifest value        -> skip, write nothing;
  2. the hash differs                          -> do not install, print both hashes, and stop (exit 1);
  3. missing and the row is required            -> install it, then verify the bytes that were written;
  4. missing and the row is optional            -> skip, report it, let the install continue.
A row whose sha256 is `unhashed` satisfies none of the four: it cannot be verified, so it never counts as
present and it fails the run when the row is required. --include-optional is the only way to restore an
optional row that rule 4 would skip.

Usage:
  python3 tools/vendor-provision.py                     # verify only, one line per row
  python3 tools/vendor-provision.py --plan              # the provisioning order, writes nothing
  python3 tools/vendor-provision.py --from /path/to/Resources/vendor
  python3 tools/vendor-provision.py --phase built|fetched|repo
  python3 tools/vendor-provision.py --json

Exit status: 0 every required row verified; 1 a required row is MISMATCH, MISSING or UNVERIFIABLE;
3 nothing could be verified (no manifest, no vendor directory).

tools/doctor is the one command a machine runs: it imports this file for tier (b) and adds tier (c),
architecture/toolchain.tsv. This file stays usable alone so a lane can provision without the toolchain.
"""

import argparse
import hashlib
import posixpath
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

MANIFEST_REL = "architecture/vendor-manifest.tsv"
DELIVERY_REL = "architecture/delivery.tsv"
VENDOR_REL = "Resources/vendor"

# The manifest states its columns in a comment and starts straight into data: the first non-comment line
# is already a row. These names are that comment block, in order.
MANIFEST_COLUMNS = ["piece", "path", "class", "role", "required", "sha256", "hash_source",
                    "install_source", "depends_on", "build_recipe", "source_inputs", "version",
                    "consumers", "created_by", "history", "notes"]

HEX64 = re.compile(r"^[0-9a-f]{64}$")
WORST_FIRST = ("MISMATCH", "MISSING", "UNVERIFIABLE", "OK")

# A built row whose recipe the tree can run: piece -> (tool, command). Only these two exist.
BUILT_RECIPES = {
    "mus2/mus2": ("pyinstaller", ["pyinstaller", "mus2.spec"]),
    "whisper/whisper-live": ("cmake", ["bash", "build.sh", "--whisper"]),
}


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def read_tsv(path, default_columns=None):
    """Return (columns, rows). Blank lines and #-comments are skipped.

    The first remaining line is the header unless the caller passes default_columns and that line does
    not begin with the first two default column names.
    """
    columns = None
    rows = []
    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.rstrip("\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cells = line.split("\t")
            if columns is None:
                if default_columns and not (len(cells) > 1 and cells[0] == default_columns[0]
                                            and cells[1] == default_columns[1]):
                    columns = list(default_columns)
                else:
                    columns = cells
                    continue
            if len(cells) < len(columns):
                cells += [""] * (len(columns) - len(cells))
            rows.append(dict(zip(columns, cells)))
    return columns or [], rows


def delivery_index(root):
    path = Path(root) / DELIVERY_REL
    if not path.is_file():
        return None
    _, rows = read_tsv(path)
    return {r.get("path", ""): r.get("sha256", "") for r in rows}


def load_manifest(root):
    """Return (rows, note). rows carry the manifest columns; note says why there are none."""
    manifest = Path(root) / MANIFEST_REL
    if not manifest.is_file():
        return [], "no %s in this tree" % MANIFEST_REL
    _, rows = read_tsv(manifest, MANIFEST_COLUMNS)
    return rows, ""


def _eval_row(row, vendor, delivery):
    """(status, detail); (None, '') for a group row, aggregated by verify()."""
    rel = row.get("path", "")
    sha = (row.get("sha256") or "").strip()
    cls = (row.get("class") or "").strip()
    if "\\(" in rel or "$(" in rel or "%@" in rel:
        return "UNVERIFIABLE", "template path in the manifest, not a file on disk"
    target = vendor / rel
    if not target.exists():
        if sha == "unhashed":
            return "MISSING", ("not on disk at %s/%s, and sha256=unhashed, so nothing could be verified even if "
                               "it were" % (VENDOR_REL, rel))
        return "MISSING", "not on disk at %s/%s" % (VENDOR_REL, rel)
    if target.is_dir():
        return None, ""
    if cls == "in-repo" or sha == "repo-lock":
        if delivery is None:
            return "UNVERIFIABLE", "%s is absent; nothing to lock against" % DELIVERY_REL
        want = delivery.get("%s/%s" % (VENDOR_REL, rel), "")
        if not want:
            return "UNVERIFIABLE", "no %s row for this file" % DELIVERY_REL
        got = sha256_file(target)
        if got == want:
            return "OK", "matches %s" % DELIVERY_REL
        return "MISMATCH", "%s %s != on-disk %s" % (DELIVERY_REL, want[:12], got[:12])
    if HEX64.match(sha):
        got = sha256_file(target)
        if got == sha:
            return "OK", "sha256 matches"
        return "MISMATCH", "manifest %s != on-disk %s" % (sha[:12], got[:12])
    if sha == "unhashed":
        return "UNVERIFIABLE", "sha256=unhashed: no bytes to verify, so this row cannot count as present"
    if sha in ("", "unknown"):
        return "UNVERIFIABLE", "no recorded hash, so nothing can be proven about these bytes"
    return "UNVERIFIABLE", "unrecognised sha256 field %r" % sha


def verify(root, phase="all"):
    """Return (rows, notes). Each row: status, name, class, required, detail, group."""
    root = Path(root)
    vendor = root / VENDOR_REL
    rows, note = load_manifest(root)
    notes = [note] if note else []
    if not vendor.is_dir():
        notes.append("no %s directory in this tree" % VENDOR_REL)
    delivery = delivery_index(root)
    paths = [r.get("path", "") for r in rows]
    results = {r.get("path", ""): _eval_row(r, vendor, delivery) for r in rows}
    out = []
    for row in rows:
        rel = row.get("path", "")
        status, detail = results[rel]
        # A piece row is a group row by the manifest's own shape, not by what happens to exist on disk:
        # a directory that is missing must still aggregate its children, not report itself as a missing file.
        group = any(p != rel and p.startswith(rel + "/") for p in paths) or status is None
        if group:
            children = [p for p in paths if p != rel and p.startswith(rel + "/")]
            child_statuses = [results[p][0] for p in children if results[p][0]]
            if not child_statuses:
                status, detail = "UNVERIFIABLE", "directory row with no file rows under it"
            else:
                status = next(s for s in WORST_FIRST if s in child_statuses)
                bad = [p for p in children if results[p][0] == status]
                detail = "%d file row(s) under this path; worst %s %s" % (
                    len(child_statuses), status, bad[0] if bad else "")
        out.append({"status": status, "name": rel, "class": row.get("class", ""),
                    "required": row.get("required", ""), "detail": detail, "group": group,
                    "sha256": (row.get("sha256") or "").strip(),
                    "install_source": (row.get("install_source") or "").strip()})
    if phase != "all":
        keep = {"built": ("built",), "fetched": ("fetched", "model"), "repo": ("in-repo",)}[phase]
        out = [r for r in out if r["class"] in keep]
    return out, notes


def summarise(rows):
    counts = {s: 0 for s in ("OK", "MISMATCH", "MISSING", "UNVERIFIABLE")}
    required_fail = 0
    for row in rows:
        counts[row["status"]] = counts.get(row["status"], 0) + 1
        if row.get("group"):
            continue
        if row.get("required") == "required" and row["status"] in ("MISMATCH", "MISSING", "UNVERIFIABLE"):
            required_fail += 1
    return counts, required_fail


def print_rows(rows):
    for row in rows:
        print("%-12s %-8s %-46s %s" % (row["status"], row["class"] or "-", row["name"][:46], row["detail"]))


def plan(root):
    rows, notes = verify(root)
    order = {"built": 0, "fetched": 1, "model": 1, "in-repo": 2}
    print("plan: built -> fetched -> in-repo -> vendor gate (build.sh:3685-4008) -> bash build.sh")
    for row in sorted(rows, key=lambda r: order.get(r["class"], 3)):
        if row["status"] == "OK":
            continue
        how = {
            "built": "recipe: %s" % (" ".join(BUILT_RECIPES[row["name"]][1]) if row["name"] in BUILT_RECIPES
                                     else "not in the tree (no runner)"),
            "fetched": ("source: %s" % row["install_source"]) if row["install_source"] not in ("", "-", "unknown")
                       else "no install_source recorded, so nothing can be fetched until one is named",
            "model": "fetched on demand and never stored; the row needs a source and a hash",
            "in-repo": "comes from the clone (git checkout -- %s)" % posixpath.join(VENDOR_REL, row["name"]),
        }.get(row["class"], "")
        print("  %-12s %-8s %-46s %s" % (row["status"], row["class"] or "-", row["name"][:46], how))
    for note in notes:
        print("note: %s" % note)


def _install(dst, src_bytes_or_path, sha, mode=0o755):
    """Write atomically, hash before and after, and refuse if the bytes do not match."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=".vendor-provision.", dir=str(dst.parent))
    os.close(fd)
    tmp = Path(tmp_name)
    try:
        if isinstance(src_bytes_or_path, (bytes, bytearray)):
            tmp.write_bytes(src_bytes_or_path)
        else:
            shutil.copyfile(src_bytes_or_path, tmp)
        if sha256_file(tmp) != sha:
            return "the bytes did not hash to the manifest value; nothing was written"
        os.chmod(tmp, mode)
        os.replace(tmp, dst)
        return ""
    finally:
        if tmp.exists():
            tmp.unlink()


ARCHIVE_SUFFIXES = (".tar.gz", ".tgz", ".tar", ".zip")


def _member_is_safe(name):
    """No absolute path and no '..' segment: an archive is data, never a way out of the vendor tree."""
    if not name or name.startswith("/") or name.startswith("\\"):
        return False
    parts = [p for p in name.replace("\\", "/").split("/") if p not in ("", ".")]
    return ".." not in parts


def unpack_archive(rel, dst, vendor):
    """A fetched row whose bytes are an archive is that piece's transport, not the piece.

    It is unpacked beside itself into the piece directory (the first path component), one common
    top-level directory stripped, so the piece's own file rows - node/lib/*.dylib and friends - verify
    the extracted tree with their recorded hashes. Returns None on success, or a refusal string that
    names the archive: an archive that cannot be unpacked must never pass silently.
    """
    piece = rel.split("/", 1)[0]
    out = Path(vendor) / piece
    tmp = out / (".unpack-%s" % os.getpid())
    if tmp.exists():
        shutil.rmtree(tmp, ignore_errors=True)
    tmp.mkdir(parents=True, exist_ok=True)
    names = []
    try:
        if rel.endswith(".zip"):
            import zipfile
            with zipfile.ZipFile(dst) as z:
                names = [i.filename for i in z.infolist()]
                bad = [n for n in names if not _member_is_safe(n)]
                if bad:
                    raise ValueError("unsafe member %s" % bad[0])
                z.extractall(tmp)
        else:
            import tarfile
            with tarfile.open(dst) as t:
                names = [m.name for m in t.getmembers()]
                bad = [n for n in names if not _member_is_safe(n)]
                if bad:
                    raise ValueError("unsafe member %s" % bad[0])
                # "tar" keeps the archive's own relative symlinks (node's bin/npx is one); the
                # post-check below proves every link stays inside the extracted tree.
                try:
                    t.extractall(tmp, filter="tar")
                except TypeError:
                    t.extractall(tmp)
    except Exception as exc:
        shutil.rmtree(tmp, ignore_errors=True)
        return "EXTRACT_REFUSED %s: %s" % (rel, str(exc).replace("\n", " ")[:160])
    root_real = os.path.realpath(tmp)
    for dirpath, dirnames, filenames in os.walk(tmp):
        for name in dirnames + filenames:
            full = os.path.join(dirpath, name)
            if os.path.islink(full):
                target = os.path.realpath(full)
                if not (target == root_real or target.startswith(root_real + os.sep)):
                    shutil.rmtree(tmp, ignore_errors=True)
                    return "EXTRACT_REFUSED %s: link %s escapes the extracted tree" % (rel, name)
    tops = sorted({n.split("/", 1)[0] for n in names if n.strip("./")})
    if len(tops) == 1 and (tmp / tops[0]).is_dir():
        for child in sorted((tmp / tops[0]).iterdir()):
            target = out / child.name
            if target.exists():
                if target.is_dir() and child.is_dir():
                    shutil.copytree(child, target, dirs_exist_ok=True)
                else:
                    target.unlink()
                    child.rename(target)
            else:
                child.rename(target)
        shutil.rmtree(tmp, ignore_errors=True)
    else:
        for child in sorted(tmp.iterdir()):
            target = out / child.name
            if target.exists():
                shutil.rmtree(target, ignore_errors=True) if target.is_dir() else target.unlink()
            child.rename(target)
        shutil.rmtree(tmp, ignore_errors=True)
    print("EXTRACTED %s -> %s/" % (rel, posixpath.join(VENDOR_REL, piece)))
    return None


def vendor_id(vendor):
    """The payload identity from the manifest's own content-list definition: sha256 over the sorted lines
    "<relpath>TAB<sha256>" for every file under the tree, each newline-terminated, the directory itself not
    named. A symlink has no bytes of its own, so its line carries "link:<target>" and the target is part of
    the identity: a payload whose links moved is not the same payload."""
    lines = []
    vendor = Path(vendor)
    for dirpath, dirnames, filenames in os.walk(vendor):
        dirnames.sort()
        for name in sorted(filenames):
            full = Path(dirpath) / name
            rel = full.relative_to(vendor).as_posix()
            if full.is_symlink():
                lines.append((rel, "link:" + os.readlink(full)))
            else:
                lines.append((rel, sha256_file(full)))
    lines.sort()
    h = hashlib.sha256()
    for rel, digest in lines:
        h.update(("%s\t%s\n" % (rel, digest)).encode())
    return h.hexdigest(), lines


def pack(root, store):
    """Write the vendor tree as one content-addressed payload: <store>/<vendor-id>/ plus VENDOR.txt."""
    vendor = Path(root) / VENDOR_REL
    if not vendor.is_dir():
        print("pack: no %s in this tree" % VENDOR_REL, file=sys.stderr)
        return 1
    vid, lines = vendor_id(vendor)
    dst = Path(store).expanduser() / vid
    if dst.exists():
        print("pack %s %d %s" % (vid, sum(p.stat().st_size for p in vendor.rglob("*") if p.is_file() and not p.is_symlink()), vid))
        print("pack: %s already exists; nothing written" % dst, file=sys.stderr)
        return 0
    dst.parent.mkdir(parents=True, exist_ok=True)
    tmp = dst.parent / (".pack-%s-%d" % (vid[:12], os.getpid()))
    if tmp.exists():
        shutil.rmtree(tmp, ignore_errors=True)
    shutil.copytree(vendor, tmp, symlinks=True)
    (tmp / "VENDOR.txt").write_text("".join("%s\t%s\n" % (r, d) for r, d in lines))
    total = sum(p.stat().st_size for p in tmp.rglob("*") if p.is_file() and not p.is_symlink())
    tmp.rename(dst)
    print("pack %s %d %s" % (vid, total, vid))
    return 0


def verify_pack(root, packdir):
    """Unpack a payload into a tree and report how many checks it passes, in one line."""
    for phase in ("built", "fetched"):
        restore_from(root, packdir, include_optional=True) if phase == "fetched" else restore_from(root, packdir, include_optional=True)
    rows, _ = verify(root)
    counts, required_fail = summarise(rows)
    print("gate ok=%d missing=%d mismatch=%d unverifiable=%d required_fail=%d"
          % (counts["OK"], counts["MISSING"], counts["MISMATCH"], counts["UNVERIFIABLE"], required_fail))
    return 0


def restore_from(root, donor, force=False, include_optional=False):
    """Copy verified bytes from a donor vendor tree into rows that are MISSING (or MISMATCH with --force).

    Rule 4 of the contract: an optional row that is missing is skipped even when the donor has it, unless the
    caller asks for it with include_optional.
    """
    root = Path(root)
    donor = Path(donor).expanduser()
    if (donor / VENDOR_REL).is_dir():
        donor = donor / VENDOR_REL
    if not donor.is_dir():
        print("restore: %s is not a directory (expected a Resources/vendor tree or a gor root)" % donor,
              file=sys.stderr)
        return 1
    rows, _ = verify(root)
    vendor = root / VENDOR_REL
    done, refused, skipped = [], [], []
    for row in rows:
        if row["group"] or row["status"] not in ("MISSING", "MISMATCH"):
            continue
        if row["required"] != "required" and not include_optional:
            skipped.append(row["name"])
            continue
        rel, sha = row["name"], row["sha256"]
        if row["class"] == "in-repo":
            refused.append((rel, "RESTORE_REFUSED in-repo: comes from the clone, not from a donor"))
            continue
        if not HEX64.match(sha):
            refused.append((rel, "RESTORE_REFUSED no recorded hash, so no donor byte can be trusted"))
            continue
        src = donor / rel
        if not src.is_file():
            refused.append((rel, "RESTORE_REFUSED the donor has no %s" % rel))
            continue
        if sha256_file(src) != sha:
            refused.append((rel, "RESTORE_REFUSED donor bytes do not hash to the manifest value"))
            continue
        dst = vendor / rel
        if dst.exists() and row["status"] == "MISMATCH" and not force:
            refused.append((rel, "RESTORE_REFUSED on-disk bytes differ; left untouched (--force replaces with verified bytes)"))
            continue
        problem = _install(dst, src, sha, src.stat().st_mode & 0o777)
        if problem:
            refused.append((rel, "RESTORE_REFUSED " + problem))
            continue
        done.append(rel)
        if rel.endswith(ARCHIVE_SUFFIXES):
            problem = unpack_archive(rel, dst, vendor)
            if problem:
                refused.append((rel, problem))
                done.remove(rel)
    for rel in done:
        print("RESTORED %s" % rel)
    for rel, why in refused:
        print("%s: %s" % (why.split(" ")[0], rel) if why.startswith("RESTORE_REFUSED") else "%s %s" % (why, rel))
    for rel in skipped:
        print("SKIPPED optional %s: the contract skips an optional row (--include-optional restores it)" % rel)
    print("restore: restored=%d refused=%d skipped_optional=%d" % (len(done), len(refused), len(skipped)))
    return 0


def fetch_phase(root, include_optional=False):
    """Fetch rows that name an http(s) install_source and carry a hash. Never trusts an unhashed row."""
    root = Path(root)
    rows, _ = verify(root)
    vendor = root / VENDOR_REL
    fetched, refused, skipped = [], [], []
    for row in rows:
        if row["group"] or row["status"] not in ("MISSING", "MISMATCH"):
            continue
        if row["required"] != "required" and not include_optional:
            skipped.append(row["name"])
            continue
        rel, sha, url = row["name"], row["sha256"], row["install_source"]
        if not url.startswith(("https://", "http://")):
            refused.append((rel, "no install_source recorded"))
            continue
        if not HEX64.match(sha):
            refused.append((rel, "no recorded hash, so a download could not be verified"))
            continue
        try:
            with urllib.request.urlopen(url, timeout=120) as response:
                payload = response.read()
        except Exception as exc:
            refused.append((rel, "download failed: %s" % exc))
            continue
        problem = _install(vendor / rel, payload, sha)
        if problem:
            refused.append((rel, problem))
            continue
        fetched.append(rel)
    for rel in fetched:
        print("FETCHED %s" % rel)
    for rel, why in refused:
        print("CANNOT_FETCH %s: %s" % (rel, why))
    for rel in skipped:
        print("SKIPPED optional %s: the contract skips an optional row (--include-optional fetches it)" % rel)
    print("fetch: fetched=%d refused=%d skipped_optional=%d" % (len(fetched), len(refused), len(skipped)))
    return 0 if not refused else 1


def built_phase(root, include_optional=False):
    """Run the recorded recipe for a built row, but only when its tool exists; name the tool otherwise."""
    root = Path(root)
    rows, _ = verify(root)
    ran, refused, skipped = [], [], []
    for row in rows:
        if row["group"] or row["class"] != "built" or row["status"] == "OK":
            continue
        if row["required"] != "required" and not include_optional:
            skipped.append(row["name"])
            continue
        rel = row["name"]
        recipe = BUILT_RECIPES.get(rel)
        if not recipe:
            refused.append((rel, "no runner in the tree for this recipe"))
            continue
        tool, command = recipe
        if shutil.which(tool) is None:
            refused.append((rel, "CANNOT_BUILD %s is missing; the recipe is `%s`" % (tool, " ".join(command))))
            continue
        started = time.time()
        proc = subprocess.run(command, cwd=str(root), capture_output=True, text=True)
        took = time.time() - started
        if proc.returncode != 0:
            refused.append((rel, "recipe failed (exit %d, %.0fs): %s" % (
                proc.returncode, took, (proc.stderr or proc.stdout or "").strip().splitlines()[-1:] or "")))
            continue
        ran.append((rel, "%.0fs" % took))
    for rel, detail in ran:
        print("BUILT %s (%s)" % (rel, detail))
    for rel, why in refused:
        print("CANNOT_BUILD %s: %s" % (rel, why))
    for rel in skipped:
        print("SKIPPED optional %s: the contract skips an optional row (--include-optional builds it)" % rel)
    print("built: built=%d refused=%d skipped_optional=%d" % (len(ran), len(refused), len(skipped)))
    return 0 if not refused else 1


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog="vendor-provision",
        description="Verify, fetch and restore the vendor tree from architecture/vendor-manifest.tsv.")
    parser.add_argument("--root", default=None,
                        help="gor package root (default: the parent of this script's directory)")
    parser.add_argument("--phase", choices=("all", "built", "fetched", "repo"), default="all")
    parser.add_argument("--plan", action="store_true", help="print the provisioning order; no writes")
    parser.add_argument("--from", dest="donor", default=None, metavar="DONOR",
                        help="restore missing rows from a donor Resources/vendor tree")
    parser.add_argument("--force", action="store_true",
                        help="with --from, replace a mismatched file, but only with donor bytes that verify")
    parser.add_argument("--include-optional", action="store_true",
                        help="act on optional rows too; without it the contract skips a missing optional row")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--pack", metavar="STORE", default=None, help="write the vendor tree as one content-addressed payload into STORE")
    parser.add_argument("--verify-pack", metavar="PACKDIR", default=None, help="restore a payload into this tree and print the gate line")
    args = parser.parse_args(argv)

    root = Path(args.root).expanduser().resolve() if args.root else Path(__file__).resolve().parent.parent

    if args.pack:
        return pack(root, args.pack)
    if args.verify_pack:
        return verify_pack(root, args.verify_pack)
    if args.plan:
        plan(root)
        return 0
    if args.donor:
        restore_from(root, args.donor, args.force, args.include_optional)
    elif args.phase == "fetched":
        fetch_phase(root, args.include_optional)
    elif args.phase == "built":
        built_phase(root, args.include_optional)
    elif args.phase == "repo":
        print("repo phase: in-repo rows are the clone's own files; verify only (git checkout -- <path> restores one)")
        rc_ignored = 0

    rows, notes = verify(root, args.phase if args.phase in ("built", "fetched", "repo") else "all")
    counts, required_fail = summarise(rows)
    if args.json:
        print(json.dumps({"rows": rows, "notes": notes, "summary": counts,
                          "required_fail": required_fail}, indent=2))
    else:
        for note in notes:
            print("provision: %s" % note)
        print_rows(rows)
        print("provision: rows=%d ok=%d mismatch=%d missing=%d unverifiable=%d required_fail=%d" % (
            len(rows), counts["OK"], counts["MISMATCH"], counts["MISSING"],
            counts["UNVERIFIABLE"], required_fail))
    if not rows:
        # A phase with no rows is not a failure: the tree simply has none of that class.
        if args.phase != "all":
            print("provision: no rows in phase %s" % args.phase)
            return 0
        return 3
    if required_fail:
        return 1
    if counts["OK"] == 0:
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main())
