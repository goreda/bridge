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


class Receipt:
    def __init__(self, card):
        self.card = card
        self.passed = 0
        self.failed = 0

    def check(self, name, ok, detail=""):
        print("CHECK %s %s%s" % (name, "PASS" if ok else "FAIL", (" " + detail) if detail else ""))
        if ok:
            self.passed += 1
        else:
            self.failed += 1

    def close(self):
        print("CHECKS %s checks=%d pass=%d fail=%d"
              % (self.card, self.passed + self.failed, self.passed, self.failed))
        return 0 if self.failed == 0 else 1

LINE = re.compile(r"^pack ([0-9a-f]{64}) (\d+) ([0-9a-f]{64})$")


def main(arm, tree, fixture):
    r = Receipt("gor-vendor-pack-line")
    tool = Path(tree) / TOOL_REL
    r.check("source_present", tool.is_file(), "path=%s" % TOOL_REL)
    if not tool.is_file():
        return r.close()
    tmp = tempfile.mkdtemp()
    gor = stage(tree, fixture, tmp)
    store = Path(tmp) / "store"
    green_vid = vid_of(listing(gor / "Resources/vendor"))
    if arm == "red":
        target = gor / "Resources/vendor/mpv/bin/mpv"
        target.write_bytes(target.read_bytes() + b"X")
        p = run(gor, "--pack", str(store))
        lines = [l for l in p.stdout.splitlines() if l.strip()]
        m = LINE.match(lines[0]) if len(lines) == 1 else None
        r.check("line_shape", m is not None, "lines=%d" % len(lines))
        if m:
            r.check("vid_is_content_list", m.group(1) == green_vid,
                    "green=%s now=%s" % (green_vid[:12], m.group(1)[:12]))
            r.check("vid_tail_equal", m.group(1) == m.group(3), "id=%s" % m.group(1)[:12])
        return r.close()
    p = run(gor, "--pack", str(store))
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    m = LINE.match(lines[0]) if len(lines) == 1 else None
    r.check("line_shape", m is not None, "lines=%d" % len(lines))
    if not m:
        return r.close()
    vid, total, tail = m.group(1), int(m.group(2)), m.group(3)
    r.check("vid_tail_equal", vid == tail, "id=%s" % vid[:12])
    r.check("vid_is_content_list", vid == green_vid, "vid=%s" % vid[:12])
    payload = store / vid
    r.check("payload_written", payload.is_dir(), "path=store/%s" % vid[:12])
    vendor_txt = payload / "VENDOR.txt"
    got = [l for l in vendor_txt.read_text().splitlines() if l.strip()] if vendor_txt.is_file() else []
    r.check("vendor_txt_matches", got == listing(gor / "Resources/vendor"), "rows=%d" % len(got))
    payload_bytes = sum(f.stat().st_size for f in payload.rglob("*") if f.is_file()) if payload.is_dir() else -1
    r.check("payload_bytes", total == payload_bytes, "line=%d payload=%d" % (total, payload_bytes))
    before = vid_of(listing(payload)) if payload.is_dir() else ""
    p2 = run(gor, "--pack", str(store))
    lines2 = [l for l in p2.stdout.splitlines() if l.strip()]
    m2 = LINE.match(lines2[0]) if len(lines2) == 1 else None
    r.check("rerun_same_vid", m2 is not None and m2.group(1) == vid, "id=%s" % vid[:12])
    r.check("rerun_refused", "already exists" in p2.stderr, "stderr=%s" % p2.stderr.strip().splitlines()[:1])
    r.check("rerun_writes_nothing", vid_of(listing(payload)) == before, "digest_unchanged")
    return r.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[3]))
