#!/usr/bin/env python3
# gor-vendor-verify-pack-gate: the payload restores what it can prove, and the verdict is the last line, not the exit code.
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

GATE = re.compile(r"^gate ok=(\d+) missing=(\d+) mismatch=(\d+) unverifiable=(\d+) required_fail=(\d+)$")


def main(arm, tree, fixture):
    tmp = tempfile.mkdtemp()
    gor = stage(tree, fixture, tmp)
    store = Path(tmp) / "store"
    run(gor, "--pack", str(store))
    payload = next(store.iterdir())
    if arm == "red":
        bad = Path(tmp) / "bad"
        shutil.copytree(payload, bad)
        target = bad / "mpv/bin/mpv"
        target.write_bytes(target.read_bytes() + b"X")
        payload = bad
    shutil.rmtree(gor / "Resources/vendor")
    p = run(gor, "--verify-pack", str(payload))
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    line = lines[-1] if lines else None
    m = GATE.match(line or "")
    if not m:
        print("VERIFY_PACK FAIL gate_line=%r" % (line,))
        return 1
    ok, missing, mismatch, unver, req = (int(x) for x in m.groups())
    if ok + missing + mismatch + unver != MANIFEST_ROWS:
        print("VERIFY_PACK FAIL counters_sum %d != rows %d" % (ok + missing + mismatch + unver, MANIFEST_ROWS))
        return 1
    if p.returncode != 0:
        print("VERIFY_PACK FAIL exit=%d (the verdict is the line, not the exit code)" % p.returncode)
        return 1
    if arm == "green":
        if (ok, missing, mismatch, unver, req) != (2, 1, 0, 0, 0):
            print("VERIFY_PACK FAIL green_counts %s" % line)
            return 1
        if not (gor / "Resources/vendor/mpv/bin/mpv").is_file():
            print("VERIFY_PACK FAIL not_restored")
            return 1
        print("VERIFY_PACK OK rows=%d ok=%d missing=%d mismatch=%d unverifiable=%d required_fail=%d exit=0"
              % (MANIFEST_ROWS, ok, missing, mismatch, unver, req))
        return 0
    if (ok, missing, mismatch, unver, req) != (1, 2, 0, 0, 1):
        print("VERIFY_PACK FAIL red_counts %s" % line)
        return 1
    print("VERIFY_PACK FAIL changed_byte ok=1 missing=2 required_fail=1 exit=0")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[3]))
