#!/usr/bin/env python3
"""rig — one entry point for the record keeper and the replay.

  rig run                 replay every scenario against the corpus, print the coverage table
  rig run --all           replay against every record, not only the latest per session
  rig feed <package>...   grow the corpus from gor diag packages (zip, directory or single log)
  rig coverage            coverage table only

Boundary: the simulator speaks from recorded observations; it is not Apple's behaviour.
"""

from __future__ import annotations

import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import feed as feed_mod  # noqa: E402
import simulate as sim_mod  # noqa: E402

DEFAULT_CORPUS = os.path.join(ROOT, "corpus")


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if not argv or argv[0] not in ("run", "feed", "coverage", "-h", "--help"):
        argv = ["run"] + argv
    ap = argparse.ArgumentParser(prog="rig", description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="command", required=True)

    run_p = sub.add_parser("run", help="replay scenarios against the corpus")
    run_p.add_argument("scenarios", nargs="*", help="scenario files (default: scenarios/*.json)")
    run_p.add_argument("--all", action="store_true", help="every record, not only the latest per session")
    run_p.add_argument("--json", action="store_true")
    run_p.add_argument("--corpus-dir", default=DEFAULT_CORPUS)

    feed_p = sub.add_parser("feed", help="grow the corpus from diag packages")
    feed_p.add_argument("packages", nargs="+")
    feed_p.add_argument("--json", action="store_true")
    feed_p.add_argument("--corpus-dir", default=DEFAULT_CORPUS)

    cov_p = sub.add_parser("coverage", help="coverage table only")
    cov_p.add_argument("--corpus-dir", default=DEFAULT_CORPUS)

    args = ap.parse_args(argv)

    if args.command == "feed":
        code = feed_mod.main(
            [p for p in args.packages] + ["--corpus-dir", args.corpus_dir] + (["--json"] if args.json else []))
        return code
    if args.command == "coverage":
        return sim_mod.main(["--coverage", "--corpus-dir", args.corpus_dir])
    run_argv = list(args.scenarios) + ["--corpus-dir", args.corpus_dir]
    if args.all:
        run_argv.append("--all")
    if args.json:
        run_argv.append("--json")
    return sim_mod.main(run_argv)


if __name__ == "__main__":
    sys.exit(main())
