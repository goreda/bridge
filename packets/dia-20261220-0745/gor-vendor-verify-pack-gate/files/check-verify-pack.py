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

GATE = re.compile(r"^gate ok=(\d+) missing=(\d+) mismatch=(\d+) unverifiable=(\d+) required_fail=(\d+)$")


def main(arm, tree, fixture):
    r = Receipt("gor-vendor-verify-pack-gate")
    tool = Path(tree) / TOOL_REL
    r.check("source_present", tool.is_file(), "path=%s" % TOOL_REL)
    if not tool.is_file():
        return r.close()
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
    r.check("gate_line_last", m is not None, "line=%r" % (line,))
    if not m:
        return r.close()
    ok, missing, mismatch, unver, req = (int(x) for x in m.groups())
    r.check("counters_sum_to_rows", ok + missing + mismatch + unver == MANIFEST_ROWS,
            "sum=%d rows=%d" % (ok + missing + mismatch + unver, MANIFEST_ROWS))
    r.check("exit_code_zero", p.returncode == 0, "exit=%d" % p.returncode)
    want = (2, 1, 0, 0, 0)
    r.check("counts", (ok, missing, mismatch, unver, req) == want,
            "want=%s got=%s" % (",".join(map(str, want)), ",".join(map(str, (ok, missing, mismatch, unver, req)))))
    restored = (gor / "Resources/vendor/mpv/bin/mpv").is_file()
    r.check("restored_what_it_could", restored, "mpv_restored=%s" % str(restored).lower())
    return r.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2], sys.argv[3]))
