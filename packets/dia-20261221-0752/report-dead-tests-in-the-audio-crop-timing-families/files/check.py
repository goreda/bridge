#!/usr/bin/python3
"""report-dead-tests-in-the-audio-crop-timing-families: the findings, recomputed from the shipped slices.

Usage: python3 files/check.py files

Every CHECK line is one finding. A finding whose inputs are not in the root it is pointed at says SKIP with the reason,
so a reverse arm shows its own diagnosis instead of a pile of missing-file failures.
"""
import hashlib
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else "files")
SL = ROOT / "slices"
TESTS = SL / "Tests"
res = []


def row(p):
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


scan = row(SL / "scan.tsv")
runners = row(SL / "runners.tsv")
notrun = row(SL / "build.sh-notrun.tsv")

# 1. every shipped slice is the byte the scan row says it is
if scan is None:
    skip("slices-are-the-scanned-bytes", "no slices/scan.tsv in this root")
else:
    bad = []
    for r in scan:
        p = TESTS / r["path"]
        if not p.is_file():
            bad.append(r["path"] + " absent")
            continue
        b = p.read_bytes()
        if len(b) != int(r["bytes"]) or hashlib.sha256(b).hexdigest() != r["sha256"]:
            bad.append(r["path"] + " digest")
    say("slices-are-the-scanned-bytes", not bad, "%d rows, %d bad%s" % (len(scan), len(bad), (": " + ", ".join(bad[:4])) if bad else ""))

# 2. CropDetect ships an aggregate runner that globs every *_test.py and fails on any failure or on none
ra = TESTS / "CropDetect" / "run_all.py"
if not (TESTS / "CropDetect").is_dir():
    skip("cropdetect-has-a-runner", "slices/Tests/CropDetect is not in this root")
elif not ra.is_file():
    say("cropdetect-has-a-runner", False, "slices/Tests/CropDetect/run_all.py is absent, so the build.sh note stands as written")
else:
    lines = ra.read_text(encoding="utf-8").splitlines()
    glob = next((i for i, l in enumerate(lines, 1) if 'glob("*_test.py")' in l), 0)
    exit1 = next((i for i, l in enumerate(lines, 1) if "sys.exit(1 if bad or not tests else 0)" in l), 0)
    say("cropdetect-has-a-runner", bool(glob and exit1), "run_all.py:%d globs *_test.py, :%d fails on any failure or on none" % (glob, exit1))

# 3. the shipped build.sh note for CropDetect says no entry point exists, and the slice carries the test files it counts
cd_tests = sorted(TESTS.glob("CropDetect/*_test.py")) if TESTS.is_dir() else []
if notrun is None or not cd_tests:
    skip("cropdetect-build-note-contradicts-the-tree", "no build.sh-notrun.tsv or no CropDetect test files in this root")
else:
    by = {r["line"]: r["text"] for r in notrun}
    a = "no run.py/run.sh/selftest.sh entry point" in by.get("2522", "")
    b = "a runner for this suite has to be written" in by.get("2523", "")
    say("cropdetect-build-note-contradicts-the-tree", a and b and len(cd_tests) >= 30,
        "build.sh:2522 says no entry point, :2523 says a runner has to be written, and %d *_test.py are shipped beside run_all.py" % len(cd_tests))

# 4-6. the three suites build.sh marks NOT_RUN with no entry point at all
def notrun_pair(lines, prefix, shipped, name):
    if notrun is None:
        skip(name, "no build.sh-notrun.tsv in this root")
        return
    by = {r["line"]: r["text"] for r in notrun}
    ok = all(prefix in by.get(k, "") for k in lines)
    say(name, ok and shipped > 0, "build.sh:%s carry the NOT_RUN note and %d file(s) ship" % (",".join(lines), shipped))

notrun_pair(["2520", "2521"], "CropAcceptPolicy", len(list(TESTS.glob("CropAcceptPolicy/*.py"))) if TESTS.is_dir() else 0, "cropaccept-notrun-with-no-entry-point")
notrun_pair(["2724", "2725"], "PlaybackCost", len(list(TESTS.glob("PlaybackCost/*.py"))) if TESTS.is_dir() else 0, "playbackcost-notrun-with-no-entry-point")
notrun_pair(["2860", "2861"], "VDAWindow", len(list(TESTS.glob("VDAWindow/*.py"))) if TESTS.is_dir() else 0, "vdawindow-notrun-with-no-entry-point")

# 7. no runner surface names Harness/AudioFont, and its own run.sh runs three of its four test files
def named(name):
    if runners is None:
        return None
    hit = []
    for r in runners:
        names = set(x for x in r["names"].split(",") if x)
        if name in names:
            hit.append(r["surface"])
    return hit

af_hit = named("Harness/AudioFont")
if af_hit is None:
    skip("audiofont-named-by-no-runner", "no slices/runners.tsv in this root")
else:
    say("audiofont-named-by-no-runner", not af_hit, "0 of the %d runner surfaces name Harness/AudioFont%s" % (len(runners), (": " + ", ".join(af_hit)) if af_hit else ""))

af = TESTS / "Harness" / "AudioFont"
if not af.is_dir():
    skip("audiofont-own-runner-omits-one-file", "slices/Tests/Harness/AudioFont is not in this root")
else:
    sh = (af / "run.sh").read_text(encoding="utf-8") if (af / "run.sh").is_file() else ""
    tests = sorted(p.name for p in af.glob("test_*.py"))
    named_in_sh = [t for t in tests if t in sh]
    missing = [t for t in tests if t not in sh]
    say("audiofont-own-runner-omits-one-file", len(missing) == 1 and len(named_in_sh) == 3,
        "run.sh names %d of %d test files; not named: %s" % (len(named_in_sh), len(tests), ", ".join(missing) or "-"))

# 8. no runner surface names Harness/Crop, and its run.sh runs one file
hc_hit = named("Harness/Crop")
if hc_hit is None:
    skip("harnesscrop-named-by-no-runner", "no slices/runners.tsv in this root")
else:
    say("harnesscrop-named-by-no-runner", not hc_hit, "0 of the %d runner surfaces name Harness/Crop%s" % (len(runners), (": " + ", ".join(hc_hit)) if hc_hit else ""))

# 9. no runner surface names PreparedShotPlaybackChecks.swift; it carries a manual swiftc recipe in its own header
ps_hit = named("PreparedShotPlaybackChecks")
if ps_hit is None:
    skip("preparedshot-named-by-no-runner", "no slices/runners.tsv in this root")
else:
    say("preparedshot-named-by-no-runner", not ps_hit, "0 of the %d runner surfaces name it%s" % (len(runners), (": " + ", ".join(ps_hit)) if ps_hit else ""))
sw = TESTS / "PreparedShotPlaybackChecks.swift"
if not sw.is_file():
    skip("preparedshot-header-is-a-manual-recipe", "slices/Tests/PreparedShotPlaybackChecks.swift is not in this root")
else:
    head = "\n".join(sw.read_text(encoding="utf-8").splitlines()[:6])
    ok = "swiftc -parse-as-library" in head and "-o /tmp/prepared-shot-checks" in head
    say("preparedshot-header-is-a-manual-recipe", ok, "lines 1-6 carry the swiftc recipe and no runner invokes it")

print("CHECKS %d fail=%d" % (len(res), len(res) - sum(res)))
sys.exit(0 if all(res) else 1)
