#!/usr/bin/env python3
# record_installed_version.py: one case per exit code, each run against fixtures, plus the shipped record's header and receipt cell.
import os, subprocess, sys, tempfile
tree = sys.argv[1]
TOOL = os.path.join(tree, "archive/gor/tools/record_installed_version.py")
SHIPPED = os.path.join(tree, "archive/gor/INSTALLED-VERSION.tsv")
HEADER = ["installed_at", "delivery", "tree", "build", "qualification", "build_sh_sha256", "receipt"]
if not os.path.isfile(TOOL) or not os.path.isfile(SHIPPED):
    print("SCOPE missing tool or record under %s" % tree); sys.exit(1)
A, B, C64, D, E, F = "a" * 40, "b" * 40, "c" * 64, "d" * 64, "e" * 40, "f" * 40
GOOD = ("delivery=%s\ntree=%s\nbuild=%s\ntree_matches_delivery=yes\n"
        "installed_at=2026-12-20T02:00:00Z\nupdate_against=%s\n"
        "build_sh_sha256=%s\nqualification=INCOMPLETE\n" % (A, B, C64, A, D))
PRE = "\t".join(HEADER) + "\n" + "\t".join(["2026-12-19T00:00:00Z", A, B, C64, "INCOMPLETE", D, "old.txt"]) + "\n"
findings = 0
codes = []

def case(name, expect, receipt, sha=None, check_only=False, pre=None, expect_written=False, bad_header=False):
    global findings
    with tempfile.TemporaryDirectory() as tmp:
        rec = os.path.join(tmp, "receipts")
        os.makedirs(rec)
        path = os.path.join(rec, "receipt.txt")
        open(path, "w").write(receipt)
        repo = os.path.join(tmp, "repo")
        os.makedirs(repo)
        record = os.path.join(repo, "INSTALLED-VERSION.tsv")
        if bad_header:
            open(record, "w").write("wrong\theader\n")
        elif pre is not None:
            open(record, "w").write(pre)
        before = open(record).read() if os.path.exists(record) else None
        cmd = [sys.executable, TOOL, "--receipt", path, "--repo", repo]
        if sha:
            cmd += ["--sha", sha]
        if check_only:
            cmd.append("--check-only")
        p = subprocess.run(cmd, capture_output=True, text=True)
        after = open(record).read() if os.path.exists(record) else None
        ok = p.returncode == expect
        if expect_written:
            ok = ok and after is not None and len(after.splitlines()) == 2 and after.splitlines()[0].split("\t") == HEADER
        else:
            ok = ok and before == after
        print("CASE %-32s rc=%d expect=%d %s" % (name, p.returncode, expect, "ok" if ok else "FAIL"))
        if not ok:
            findings += 1
        codes.append(p.returncode)

case("green-fresh", 0, GOOD, expect_written=True)
case("red-no-delivery", 2, GOOD.replace("delivery=%s\n" % A, ""))
case("red-bad-tree", 3, GOOD.replace("tree=%s" % B, "tree=xyz"))
case("red-bad-stamp", 3, GOOD.replace("installed_at=2026-12-20T02:00:00Z", "installed_at=2026-12-20 02:00:00"))
case("red-other-tree-same-delivery", 4, GOOD.replace("tree=%s" % B, "tree=%s" % E), pre=PRE)
case("red-sha-conflict", 5, GOOD, sha=F)
case("red-record-header", 6, GOOD, bad_header=True)
case("red-check-only-no-record", 7, GOOD, check_only=True)
shipped = open(SHIPPED, encoding="utf-8").read().splitlines()
head_ok = shipped[0].split("\t") == HEADER
cells = shipped[1].split("\t") if len(shipped) > 1 else []
receipt_ok = len(cells) == 7 and cells[6] == cells[1][:12] + ".txt"
print("SHIPPED header=%s cells=%d receipt=%s" % ("ok" if head_ok else "FAIL", len(cells), cells[6] if len(cells) == 7 else "?"))
if not head_ok:
    print("SHIPPED_HEADER %s" % shipped[0]); findings += 1
if not receipt_ok:
    print("SHIPPED_RECEIPT %s" % (cells[6] if len(cells) == 7 else "?")); findings += 1
receipt_name = cells[6] if len(cells) == 7 else ""
receipt_path = None
for dp, _, fs in os.walk(os.path.join(tree, "archive/gor")):
    if receipt_name and receipt_name in fs:
        receipt_path = os.path.join(dp, receipt_name)
        break
cited = None
for dp, _, fs in os.walk(os.path.join(tree, "archive/gor/docs/receipts")):
    for f in fs:
        p2 = os.path.join(dp, f)
        t2 = open(p2, encoding="utf-8", errors="replace").read()
        if "install-receipts/" + receipt_name in t2:
            cited = os.path.relpath(p2, tree)
if receipt_path:
    fields = {}
    for line in open(receipt_path, encoding="utf-8", errors="replace").read().splitlines():
        if "=" in line:
            k, _, v = line.partition("=")
            fields[k.strip()] = v.strip()
    ok = (len(cells) == 7 and fields.get("delivery") == cells[1]
          and fields.get("tree") == cells[2] and fields.get("build") == cells[3])
    print("RECEIPT name=%s bytes=present fields=%s cited_by=%s" % (receipt_name, "ok" if ok else "MISMATCH", cited or "none"))
    if not ok:
        print("RECEIPT_FIELDS %s" % receipt_name); findings += 1
else:
    print("RECEIPT name=%s bytes=absent cited_by=%s" % (receipt_name, cited or "none"))
    if not cited:
        print("RECEIPT_CITE none"); findings += 1
distinct = sorted(set(codes))
print("RECORD_%s cases=%d codes=%s header=%d receipt=%s cited=%s"
      % ("OK" if findings == 0 else "FAIL", len(codes), ",".join(str(c) for c in distinct), len(HEADER), "ok" if receipt_ok else "FAIL", os.path.basename(cited) if cited else "none"))
sys.exit(0 if findings == 0 else 1)
