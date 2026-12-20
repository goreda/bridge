#!/usr/bin/env python3
# gor-vendor-pack-line: the payload's identity is the content list it prints, and a second pack writes nothing.
import hashlib, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

TOOL_REL = "archive/gor/tools/vendor-provision.py"
MANIFEST_ROWS = 3


def listing(vendor):
    lines = []
    for dirpath, dirnames, filenames in os.walk(vendor):
        dirnames.sort()
        for name in sorted(filenames):
            full = Path(dirpath) / name
            rel = full.relative_to(vendor).as_posix()
            lines.append("%s\t%s" % (rel, hashlib.sha256(full.read_bytes()).hexdigest()))
    lines.sort()
    return lines


def vid_of(lines):
    h = hashlib.sha256()
    for line in lines:
        h.update((line + "\n").encode())
    return h.hexdigest()


def stage(tree, fixture, dst):
    gor = Path(dst) / "gor"
    (gor / "tools").mkdir(parents=True)
    shutil.copy2(Path(tree) / TOOL_REL, gor / "tools/vendor-provision.py")
    (gor / "architecture").mkdir()
    shutil.copy2(Path(fixture) / "vendor-manifest.tsv", gor / "architecture/vendor-manifest.tsv")
    shutil.copy2(Path(fixture) / "delivery.tsv", gor / "architecture/delivery.tsv")
    shutil.copytree(Path(fixture) / "vendor", gor / "Resources/vendor")
    return gor


def run(gor, *args):
    return subprocess.run([sys.executable, "tools/vendor-provision.py"] + list(args),
                          cwd=str(gor), capture_output=True, text=True)


def payload_digest(payload):
    return vid_of(listing(Path(payload)))

LINE = re.compile(r"^pack ([0-9a-f]{64}) (\d+) ([0-9a-f]{64})$")


def main(arm, tree, fixture):
    tmp = tempfile.mkdtemp()
    gor = stage(tree, fixture, tmp)
    store = Path(tmp) / "store"
    if arm == "red":
        green_vid = vid_of(listing(gor / "Resources/vendor"))
        target = gor / "Resources/vendor/mpv/bin/mpv"
        target.write_bytes(target.read_bytes() + b"X")
        p = run(gor, "--pack", str(store))
        lines = [l for l in p.stdout.splitlines() if l.strip()]
        m = LINE.match(lines[0]) if len(lines) == 1 else None
        if not m:
            print("PACK_LINE FAIL red_shape %r" % (lines[:1],))
            return 1
        if m.group(1) == green_vid:
            print("PACK_LINE FAIL red_vid_unchanged %s" % m.group(1)[:12])
            return 1
        if m.group(1) != m.group(3):
            print("PACK_LINE FAIL red_vid_tail")
            return 1
        print("PACK_LINE FAIL vid_drift %s -> %s" % (green_vid[:12], m.group(1)[:12]))
        return 1
    p = run(gor, "--pack", str(store))
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    if len(lines) != 1:
        print("PACK_LINE FAIL lines=%d" % len(lines))
        return 1
    m = LINE.match(lines[0])
    if not m:
        print("PACK_LINE FAIL shape=%r" % lines[0])
        return 1
    vid, total, tail = m.group(1), int(m.group(2)), m.group(3)
    if vid != tail:
        print("PACK_LINE FAIL vid_tail %s != %s" % (vid[:12], tail[:12]))
        return 1
    want = vid_of(listing(gor / "Resources/vendor"))
    if vid != want:
        print("PACK_LINE FAIL vid_drift %s != content-list %s" % (vid[:12], want[:12]))
        return 1
    payload = store / vid
    if not payload.is_dir():
        print("PACK_LINE FAIL payload_missing")
        return 1
    vendor_txt = payload / "VENDOR.txt"
    if not vendor_txt.is_file():
        print("PACK_LINE FAIL vendor_txt_missing")
        return 1
    got = [l for l in vendor_txt.read_text().splitlines() if l.strip()]
    if got != listing(gor / "Resources/vendor"):
        print("PACK_LINE FAIL vendor_txt_differs rows=%d" % len(got))
        return 1
    payload_bytes = sum(f.stat().st_size for f in payload.rglob("*") if f.is_file())
    if total != payload_bytes:
        print("PACK_LINE FAIL bytes %d != payload %d" % (total, payload_bytes))
        return 1
    before = payload_digest(payload)
    p2 = run(gor, "--pack", str(store))
    lines2 = [l for l in p2.stdout.splitlines() if l.strip()]
    m2 = LINE.match(lines2[0]) if len(lines2) == 1 else None
    if not m2 or m2.group(1) != vid:
        print("PACK_LINE FAIL rerun_vid %r" % (lines2[:1],))
        return 1
    if "already exists" not in p2.stderr:
        print("PACK_LINE FAIL rerun_not_refused")
        return 1
    if payload_digest(payload) != before:
        print("PACK_LINE FAIL payload_rewritten")
        return 1
    print("PACK_LINE OK vid=%s payload_bytes=%d files=%d rerun_wrote=0" % (vid, payload_bytes, len(got)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[3]))
