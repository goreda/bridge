#!/usr/bin/env python3
"""feed.py <package> [<package> ...] — grow the behaviour corpus from diag packages.

One command per package, or many at once. It never invents a record, and a
package that yields nothing turns red ("package not read") instead of quietly
adding an empty batch.

  python3 tools/feed.py /downloads/gor-logs-20261219-195139-....zip
  python3 tools/feed.py /downloads/pk/session-195139 /downloads/gor-build.txt

Boundary: the simulator speaks from recorded observations; it is not Apple's behaviour.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import diag_parse as dp  # noqa: E402

BOUNDARY = "the simulator speaks from recorded observations; it is not Apple's behaviour."
DIAG_FILES = {"gor_diag.log", "mpv.log", "gor_direct.log"}


def load_keys(path):
    keys = set()
    if os.path.exists(path):
        with open(path) as fh:
            for line in fh:
                line = line.strip()
                if not line:
                    continue
                try:
                    keys.add(dp.record_key(json.loads(line)))
                except json.JSONDecodeError:
                    continue
    return keys


def append_jsonl(path, rows):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "a") as fh:
        for row in rows:
            fh.write(json.dumps(row, sort_keys=True) + "\n")


def feed(package, corpus_dir, quiet=False):
    """Returns a result dict. Red is a state in the dict, not an exception."""
    records, file_stats, sessions = dp.parse_package(package)
    rec_path = os.path.join(corpus_dir, "records.jsonl")
    known = load_keys(rec_path)
    new, dup = [], 0
    for rec in records:
        key = dp.record_key(rec)
        if key in known:
            dup += 1
            continue
        known.add(key)
        rec["key"] = key
        new.append(rec)

    unknown = sum(s["unknown"] for s in file_stats)
    samples = [(s["file"], ln, sample) for s in file_stats for ln, sample in s["unknown_samples"]][:3]
    blind = [s["file"] for s in file_stats if s["file"] in DIAG_FILES and s["records"] == 0]
    surfaces = {}
    for rec in new:
        surfaces[rec["surface"]] = surfaces.get(rec["surface"], 0) + 1

    sha = dp.package_sha256(package)
    red = (len(records) == 0) or bool(blind)
    result = {
        "package": os.path.basename(package.rstrip("/")),
        "sha256": sha,
        "files": len(file_stats),
        "lines": sum(s["lines"] for s in file_stats),
        "records": len(records),
        "new": len(new),
        "duplicate": dup,
        "unknown": unknown,
        "unknown_samples": samples,
        "blind_files": blind,
        "surfaces": surfaces,
        "sessions": sessions,
        "red": red,
    }

    if new:
        append_jsonl(rec_path, new)
        append_jsonl(os.path.join(corpus_dir, "packages.jsonl"), [{
            "package": result["package"], "sha256": sha,
            "fed_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "records": len(records), "new": len(new), "duplicate": dup,
            "unknown": unknown, "sessions": sessions,
        }])

    if not quiet:
        print(f"package  {result['package']}  sha256={(sha or '-')[:12]}")
        print(f"files {result['files']}  lines {result['lines']}  records {result['records']}"
              f"  new {result['new']}  duplicate {result['duplicate']}")
        for sid, build in sessions.items():
            print(f"session  {sid}  build={build}")
        if surfaces:
            print("surfaces " + ", ".join(f"{k}={v}" for k, v in sorted(surfaces.items())))
        print(f"unknown structured lines {unknown}")
        for fname, ln, sample in samples:
            print(f"  ? {fname}:{ln}: {sample[:120]}")
        if len(records) == 0:
            print("RED  package not read: no records came out of this package (the parser does not know its format)")
        elif blind:
            print(f"RED  package not read: {', '.join(blind)} unrecognized (lines present, no records)")
        print(f"boundary: {BOUNDARY}")
    return result


def main(argv=None):
    ap = argparse.ArgumentParser(description="Grow the behaviour corpus from gor diag packages.")
    ap.add_argument("packages", nargs="+")
    ap.add_argument("--corpus-dir", default=os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "corpus"))
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)

    results = [feed(p, args.corpus_dir, quiet=args.json) for p in args.packages]
    if args.json:
        print(json.dumps(results, indent=2, sort_keys=True))
    return 1 if any(r["red"] for r in results) else 0


if __name__ == "__main__":
    sys.exit(main())
