#!/usr/bin/python3
"""report-middots-test-surfaces-and-what-their-green-means: the findings, recomputed from the shipped slices.

Usage: python3 files/check.py files
A finding whose inputs are not in the root it is pointed at says SKIP with the reason, so a reverse arm shows its own
diagnosis instead of a pile of missing-file failures.
"""
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else "files")
SL = ROOT / "slices"
res = []


def rows(p):
    if not p.is_file():
        return None
    t = p.read_text(encoding="utf-8").splitlines()
    head = t[0].split("\t")
    return [dict(zip(head, ln.split("\t"))) for ln in t[1:] if ln.strip()]


def say(name, ok, detail):
    res.append(ok)
    print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))


def skip(name, why):
    print("CHECK %s SKIP %s" % (name, why))


scan = rows(SL / "scan.tsv")
surfaces = rows(SL / "surfaces.tsv")

# 1. every shipped slice is the byte the scan row says it is
if scan is None:
    skip("slices-are-the-scanned-bytes", "no slices/scan.tsv in this root")
else:
    bad = []
    for r in scan:
        p = SL / r["path"]
        if not p.is_file():
            bad.append(r["path"] + " absent")
            continue
        b = p.read_bytes()
        if len(b) != int(r["bytes"]) or hashlib.sha256(b).hexdigest() != r["sha256"]:
            bad.append(r["path"] + " digest")
    say("slices-are-the-scanned-bytes", not bad, "%d rows, %d bad%s" % (len(scan), len(bad), (": " + ", ".join(bad[:4])) if bad else ""))

# 2. the root tests are plain node tests, and their pass line is not the same shape everywhere
t = sorted((SL / "tests").glob("*.test.mjs")) if (SL / "tests").is_dir() else []
if not t:
    skip("root-tests-are-plain-node-tests", "slices/tests is not in this root")
else:
    total = 0
    passline = 0
    for p in t:
        body = p.read_text(encoding="utf-8")
        total += body.count("assert")
        lines = [l for l in body.splitlines() if l.strip()]
        if lines and "PASS" in lines[-1]:
            passline += 1
    say("root-tests-are-plain-node-tests", len(t) == 8 and total == 204 and passline == 5,
        "%d files, %d asserts, %d end with a PASS line (the other %d end on a closing brace)" % (len(t), total, passline, len(t) - passline))

# 3. of every tool file in the repository, exactly one carries a test runner
if surfaces is None:
    skip("one-tool-runs-tests", "no slices/surfaces.tsv in this root")
else:
    yes = [r["surface"] for r in surfaces if r["mentions_test_runner"] == "yes"]
    say("one-tool-runs-tests", len(surfaces) == 27 and len(yes) == 1 and yes[0] == "s_known-red.mjs",
        "%d tool files read, %d carry a test runner: %s" % (len(surfaces), len(yes), ", ".join(yes) or "-"))

# 4. that runner globs one directory only, and passes the list positionally
kr = SL / "known-red.mjs"
if not kr.is_file():
    skip("known-red-runs-service-test-only", "slices/known-red.mjs is not in this root")
else:
    lines = kr.read_text(encoding="utf-8").splitlines()
    glob = next((i for i, l in enumerate(lines, 1) if "readdirSync(testDir)" in l and "test" in l), 0)
    call = next((i for i, l in enumerate(lines, 1) if "'--test'" in l and "...files" in l), 0)
    say("known-red-runs-service-test-only", bool(glob and call),
        "known-red.mjs:%d globs service/test/*.test.mjs, :%d passes that list positionally to node --test" % (glob, call))

# 5. the runner does guard the case where it parsed nothing
if not kr.is_file():
    skip("known-red-guards-an-empty-parse", "slices/known-red.mjs is not in this root")
else:
    body = kr.read_text(encoding="utf-8")
    say("known-red-guards-an-empty-parse", "no TAP results parsed" in body,
        "the runner exits 1 when it parsed neither a red nor a green, so a silent suite is not a green here")

# 6. and the gap that guard does not cover: with no file argument node discovers tests on its own
fx = ROOT / "fixture" / "discovery"
if fx.is_dir() and not (fx / "tests").is_dir():
    say("node-discovers-without-a-file-list", False, "the fixture root is here but holds no tests/ to discover")
elif not fx.is_dir():
    skip("node-discovers-without-a-file-list", "fixture/discovery is not in this root")
elif shutil.which("node") is None:
    skip("node-discovers-without-a-file-list", "node is not on PATH here")
else:
    r = subprocess.run(["node", "--test"], cwd=str(fx), capture_output=True, text=True, timeout=120)
    out = r.stdout + r.stderr
    ran = "# pass 1" in out and "# fail 0" in out
    say("node-discovers-without-a-file-list", ran,
        "node --test with no file argument in a tree that holds tests/a.test.mjs reports '# pass 1' (rc=%d)" % r.returncode)

print("CHECKS %d fail=%d" % (len(res), len(res) - sum(res)))
sys.exit(0 if all(res) else 1)
