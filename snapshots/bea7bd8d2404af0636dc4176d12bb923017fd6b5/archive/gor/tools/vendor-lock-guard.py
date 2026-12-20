#!/usr/bin/env python3
"""A commit that writes into the vendored gorav tree must record the new hashes in the same commit.

The landing path refuses a tree that disagrees with its lock (tools/sync-gorav-vendor.py --check),
but that is a tree check: it names the file, not the commit, and it only runs on the path that moves
the vendored file. A card that writes a vendored file some other way, or a hand commit, leaves the
drift in place and the next sync refuses with "unrecorded vendor drift" and no line naming what
caused it (8f0e131 did exactly that on 2026-12-13).

Usage: vendor-lock-guard.py [--repo DIR] [--vendor-dir PATH] --range A..B
Exit 0 clean, 1 drift, 2 usage.
"""
import argparse
import subprocess
import sys


def git(repo, *args):
    done = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit("vendor-lock-guard: git %s failed: %s" % (" ".join(args), done.stderr.strip()[:200]))
    return done.stdout


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo", default=".")
    parser.add_argument("--vendor-dir", default="archive/gor/Packages/gorav")
    parser.add_argument("--range", required=True, help="commit range, e.g. origin/mac-source-sync..HEAD")
    args = parser.parse_args()
    vendor = args.vendor_dir.strip("/") + "/"
    lock = vendor + "source-lock.json"
    commits = git(args.repo, "rev-list", args.range).split()
    drift = 0
    for sha in commits:
        changed = git(args.repo, "show", "--name-only", "--format=", sha).split("\n")
        written = [p for p in changed if p.startswith(vendor) and p != lock]
        if written and lock not in changed:
            drift += 1
            print("vendor-lock-guard: %s wrote %s without %s" % (sha[:12], written[0], lock))
    print("vendor-lock-guard: %d commit(s) in %s, drift=%d" % (len(commits), args.range, drift))
    return 1 if drift else 0


if __name__ == "__main__":
    sys.exit(main())
