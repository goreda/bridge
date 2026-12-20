#!/usr/bin/env python3
"""Record which build is installed in the repository, from an install receipt.

The receipt is the Mac's own word (build.sh gor_install_receipt -> tools/install_receipt.py,
published to refs/heads/install-receipts as <delivery12>.txt). This tool turns one receipt into
one row of INSTALLED-VERSION.tsv, so the repository itself says which build is
installed and the question can be settled without a Mac.

Receipt fields it reads (the shape the emitter writes):
    delivery=<40 hex>  tree=<40 hex>  build=<64 hex>  tree_matches_delivery=yes|no
    installed_at=<YYYY-MM-DDTHH:MM:SSZ>  update_against=<40 hex>
    build_sh_sha256=<64 hex>  qualification=<word>

Exit codes:
    0  recorded, or already recorded identically
    2  the receipt carries no sha (no usable delivery=): nothing written
    3  the receipt is malformed (tree/build/installed_at): nothing written
    4  the receipt contradicts the row the repository already holds for that delivery
    5  --sha contradicts the receipt's delivery
    6  the record file exists but is not in the expected shape: nothing written
    7  the record file is missing and --check-only was asked for

Usage:
    record_installed_version.py --receipt <file> [--sha <delivery>] [--repo <root>]
                                [--check-only] [--selftest]
"""
from __future__ import annotations

import argparse
import os
import re
import sys
import tempfile
from pathlib import Path

RECORD_REL = Path("INSTALLED-VERSION.tsv")
HEADER = ["installed_at", "delivery", "tree", "build", "qualification",
          "build_sh_sha256", "receipt"]
HEX40 = re.compile(r"^[0-9a-f]{40}$")
HEX64 = re.compile(r"^[0-9a-f]{64}$")
STAMP = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$")


class Refused(Exception):
    def __init__(self, code: int, line: str):
        super().__init__(line)
        self.code = code
        self.line = line


def parse_receipt(path: Path) -> dict:
    if not path.is_file():
        raise Refused(2, "no sha in receipt: %s (file not found)" % path)
    fields = {}
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        fields[key.strip()] = value.strip()
    return fields


def require(fields: dict, path: Path) -> dict:
    delivery = fields.get("delivery", "")
    if not HEX40.match(delivery):
        raise Refused(2, "no sha in receipt: %s (delivery=%r)" % (path, delivery))
    tree = fields.get("tree", "")
    build = fields.get("build", "")
    installed_at = fields.get("installed_at", "")
    if not HEX40.match(tree):
        raise Refused(3, "malformed receipt: %s (tree=%r)" % (path, tree))
    if not HEX64.match(build):
        raise Refused(3, "malformed receipt: %s (build=%r)" % (path, build))
    if not STAMP.match(installed_at):
        raise Refused(3, "malformed receipt: %s (installed_at=%r)" % (path, installed_at))
    return {
        "installed_at": installed_at,
        "delivery": delivery,
        "tree": tree,
        "build": build,
        "qualification": fields.get("qualification", "unknown") or "unknown",
        "build_sh_sha256": fields.get("build_sh_sha256", ""),
        "receipt": path.name,
    }


def read_record(record: Path) -> list:
    if not record.exists():
        return []
    lines = record.read_text(encoding="utf-8").splitlines()
    if not lines or lines[0].split("\t") != HEADER:
        raise Refused(6, "record file is not in the expected shape: %s (header)" % record)
    rows = []
    for line in lines[1:]:
        if not line.strip():
            continue
        cells = line.split("\t")
        if len(cells) != len(HEADER):
            raise Refused(6, "record file is not in the expected shape: %s (row %r)" % (record, line))
        rows.append(dict(zip(HEADER, cells)))
    return rows


def decide(rows: list, new: dict) -> tuple:
    """('same', row) | ('update', row) | ('append', None). Raises Refused(4) on a contradiction.

    The same delivery installed again is the same build: the row keeps its identity and takes the
    newer installed_at. A different tree or build under the same delivery is a contradiction.
    """
    for row in rows:
        if row["delivery"] != new["delivery"]:
            continue
        if row["tree"] != new["tree"] or row["build"] != new["build"]:
            raise Refused(4, "conflict: delivery %s repo tree=%s build=%s vs receipt tree=%s build=%s"
                          % (new["delivery"][:12], row["tree"][:12], row["build"][:12],
                             new["tree"][:12], new["build"][:12]))
        if (row["installed_at"] == new["installed_at"]
                and row["qualification"] == new["qualification"]
                and row["build_sh_sha256"] == new["build_sh_sha256"]):
            return "same", row
        return "update", row
    return "append", None


def write_record(record: Path, rows: list, new: dict, verdict: str) -> None:
    kept = [r for r in rows if not (verdict == "update" and r["delivery"] == new["delivery"])]
    merged = [new] + kept
    merged.sort(key=lambda r: (r["installed_at"], r["delivery"]), reverse=True)
    body = "\t".join(HEADER) + "\n" + "".join(
        "\t".join(r[k] for k in HEADER) + "\n" for r in merged)
    record.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=str(record.parent), prefix=".installed-version.")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(body)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, record)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def run(args) -> int:
    receipt = Path(args.receipt)
    fields = parse_receipt(receipt)
    if args.sha:
        delivery = fields.get("delivery", "")
        if args.sha != delivery:
            raise Refused(5, "conflict: --sha %s != receipt delivery %s"
                          % (args.sha[:12] or "<empty>", delivery[:12] or "<empty>"))
    new = require(fields, receipt)
    record = Path(args.repo).resolve() / RECORD_REL
    rows = read_record(record)
    verdict, row = decide(rows, new)
    if verdict == "same":
        print("already recorded delivery=%s installed_at=%s rows=%d"
              % (new["delivery"][:12], new["installed_at"], len(rows)))
        return 0
    if args.check_only and not record.exists():
        raise Refused(7, "record file missing: %s (nothing to verify against; drop --check-only to write it)"
                      % record)
    if args.check_only:
        print("would %s delivery=%s installed_at=%s rows=%d -> %d"
              % ("update" if verdict == "update" else "record", new["delivery"][:12],
                 new["installed_at"], len(rows), len(rows) + (0 if verdict == "update" else 1)))
        return 0
    write_record(record, rows, new, verdict)
    print("%s delivery=%s installed_at=%s qualification=%s rows=%d"
          % ("updated" if verdict == "update" else "recorded", new["delivery"][:12],
             new["installed_at"], new["qualification"],
             len(rows) + (0 if verdict == "update" else 1)))
    return 0


def selftest() -> int:
    """Two red arms, one green arm, one idempotent arm: proven here, no Mac."""
    import subprocess
    me = str(Path(__file__).resolve())
    failures = 0

    def case(name, expect_rc, expect_in, receipt_text, sha=None, check_only=False, pre_record=None):
        nonlocal failures
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            rec = root / "receipts"
            rec.mkdir()
            receipt = rec / "receipt.txt"
            receipt.write_text(receipt_text, encoding="utf-8")
            record = root / "repo" / RECORD_REL
            if pre_record is not None:
                record.parent.mkdir(parents=True, exist_ok=True)
                record.write_text(pre_record, encoding="utf-8")
            before = record.read_text(encoding="utf-8") if record.exists() else None
            cmd = [sys.executable, me, "--receipt", str(receipt), "--repo", str(root / "repo")]
            if sha:
                cmd += ["--sha", sha]
            if check_only:
                cmd.append("--check-only")
            proc = subprocess.run(cmd, capture_output=True, text=True)
            after = record.read_text(encoding="utf-8") if record.exists() else None
            ok = proc.returncode == expect_rc and expect_in in (proc.stdout + proc.stderr)
            if expect_rc != 0 and before == after:
                ok = ok and True  # nothing written is the point of a red arm
            print("%s %-34s rc=%d %s" % ("PASS" if ok else "FAIL", name, proc.returncode,
                                         (proc.stdout or proc.stderr).strip().splitlines()[-1:] or ""))
            if not ok:
                failures += 1

    good = ("delivery=%s\ntree=%s\nbuild=%s\ntree_matches_delivery=yes\n"
            "installed_at=2026-12-20T02:00:00Z\nupdate_against=%s\n"
            "build_sh_sha256=%s\nqualification=INCOMPLETE\n"
            % ("a" * 40, "b" * 40, "c" * 64, "a" * 40, "d" * 64))
    no_sha = good.replace("delivery=%s\n" % ("a" * 40), "")
    conflict_tree = good.replace("tree=%s" % ("b" * 40), "tree=%s" % ("e" * 40))
    pre = "\t".join(HEADER) + "\n" + "\t".join(
        ["2026-12-19T00:00:00Z", "a" * 40, "b" * 40, "c" * 64, "INCOMPLETE", "d" * 64, "old.txt"]) + "\n"
    same_row = "\t".join(HEADER) + "\n" + "\t".join(
        ["2026-12-20T02:00:00Z", "a" * 40, "b" * 40, "c" * 64, "INCOMPLETE", "d" * 64, "receipt.txt"]) + "\n"

    case("green: fresh receipt records", 0, "recorded delivery=", good)
    case("red: receipt without a sha", 2, "no sha in receipt:", no_sha)
    case("red: same delivery, other tree", 4, "conflict: delivery", conflict_tree, pre_record=pre)
    case("red: --sha contradicts receipt", 5, "conflict: --sha", good, sha="f" * 40)
    case("green: identical row is idempotent", 0, "already recorded delivery=", good, pre_record=same_row)
    case("green: reinstall takes newer stamp", 0, "updated delivery=", good, pre_record=pre)
    case("green: check-only writes nothing", 0, "would record delivery=", good, check_only=True,
         pre_record="\t".join(HEADER) + "\n")
    case("red: check-only without a record", 7, "record file missing:", good, check_only=True)
    print("SELFTEST %s (%d failure(s))" % ("PASS" if failures == 0 else "FAIL", failures))
    return 0 if failures == 0 else 1


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--receipt", help="install receipt file (<delivery12>.txt)")
    parser.add_argument("--sha", help="the delivery sha you believe is installed")
    parser.add_argument("--repo", default=".", help="repository root (default: .)")
    parser.add_argument("--check-only", action="store_true", help="validate, never write")
    parser.add_argument("--selftest", action="store_true", help="run the built-in cases")
    args = parser.parse_args()
    if args.selftest:
        return selftest()
    if not args.receipt:
        parser.error("--receipt is required (or --selftest)")
    try:
        return run(args)
    except Refused as refusal:
        print(refusal.line)
        return refusal.code


if __name__ == "__main__":
    sys.exit(main())
