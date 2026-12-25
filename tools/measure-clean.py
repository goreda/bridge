#!/usr/bin/env python3
"""Run a measurement with the tree's own state on the same line as its result.

A gate that walks the working tree measures the files in it, not the commit. On 2026-12-25 three separate
measurements were green about the commit and red about the tree: a `.build/` directory left by one run broke the
next one, a `.pyc` written by a test made a check see a file nobody authored, and an untracked precut packet made
`check-card-shape.py` fail on a packet no commit carried. Every one of those lines read as a verdict on the
repository, and none of them said which tree it had looked at.

So the untracked set is measured twice, before and after the command:

  before   listed and counted, and the run is marked DIRTY with their names. It is not refused: a desk that had to
           clean the tree before measuring would stop measuring, and the point is to say what the number is about.
  after    whatever the run itself left behind is removed and counted, so the next measurement starts where this
           one did. Only paths that were not untracked before are removed, so a file that was already there is
           never touched - the untracked precut packet that broke check-card-shape is exactly the kind of file
           this must not delete.

Exit code is the wrapped command's. A run that could not clean up after itself exits non-zero on its own, because
a cleanup that failed silently is the same lie as a measurement that did not look.

Usage:
  python3 tools/measure-clean.py -- python3 tools/check-card-shape.py
  python3 tools/measure-clean.py -- python3 tools/verify-croupier.py --gor-repo ... --instinct-repo ...
"""
import argparse
import os
import subprocess
import sys


def git(root, *args):
    cp = subprocess.run(["git", "-C", root] + list(args), capture_output=True, text=True)
    if cp.returncode != 0:
        raise SystemExit("MEASURE_REFUSED git %s failed: %s" % (" ".join(args), cp.stderr.strip()[:300]))
    return cp.stdout


def root_of():
    cp = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    if cp.returncode != 0 or not cp.stdout.strip():
        raise SystemExit("MEASURE_REFUSED not a git checkout, so the untracked set cannot be measured")
    return cp.stdout.strip()


def listing(root):
    files = {p for p in git(root, "ls-files", "--others", "--exclude-standard", "-z").split("\0") if p}
    # `--directory` collapses an untracked directory to one entry but still lists untracked files beside it, so the
    # directory set is the entries that end in "/". Without that, a plain file read as a directory and rmdir was
    # asked to remove it (found 2026-12-25 on the first probe).
    dirs = {p for p in git(root, "ls-files", "--others", "--exclude-standard", "--directory", "-z").split("\0")
            if p.endswith("/")}
    return files, dirs


def names(paths):
    return ", ".join(sorted(paths)) if paths else "-"


def remove(root, files, dirs):
    removed, left = [], []
    for rel in sorted(files):
        path = os.path.join(root, rel)
        try:
            if os.path.isdir(path) and not os.path.islink(path):
                continue
            os.remove(path)
            removed.append(rel)
        except FileNotFoundError:
            pass
        except OSError:
            left.append(rel)
    # Deepest first, so a directory the run created goes once its own files are gone. rmdir only ever removes an
    # empty directory and only one that was not in the untracked set before the run.
    for rel in sorted(dirs, key=lambda p: p.count("/"), reverse=True):
        path = os.path.join(root, rel.rstrip("/"))
        try:
            os.rmdir(path)
        except FileNotFoundError:
            pass
        except OSError:
            left.append(rel)
    return removed, left


def main():
    ap = argparse.ArgumentParser(add_help=True, description=__doc__.splitlines()[0])
    ap.add_argument("command", nargs=argparse.REMAINDER)
    args = ap.parse_args()
    command = args.command
    if command and command[0] == "--":
        command = command[1:]
    if not command:
        print("MEASURE_REFUSED no command given: nothing measured is not a pass")
        return 2

    root = root_of()
    before_files, before_dirs = listing(root)
    if before_files or before_dirs:
        print("MEASURE_DIRTY untracked_before=%d (a gate that walks the tree reads these, not the commit): %s"
              % (len(before_files), names(before_files | before_dirs)))
    else:
        print("MEASURE_TREE untracked_before=0")

    rc = subprocess.run(command, cwd=root).returncode

    after_files, after_dirs = listing(root)
    created_files = after_files - before_files
    created_dirs = after_dirs - before_dirs
    removed, left = remove(root, created_files, created_dirs)
    final_files, final_dirs = listing(root)

    print("MEASURE_CREATED created=%d removed=%d left=%d: %s"
          % (len(created_files), len(removed), len(left), names(created_files)))
    if created_dirs:
        print("MEASURE_DIRS created=%d: %s" % (len(created_dirs), names(created_dirs)))
    # The count is untracked FILES, before and after, because that is the set a gate that walks the tree reads. A
    # directory is only bookkeeping for the removal, and counting it as well made one packet directory and its file
    # read as two untracked things on 2026-12-25.
    print("MEASURE_RESULT rc=%d untracked before=%d after=%d created_by_measurement=%d removed=%d left=%d"
          % (rc, len(before_files), len(final_files), len(created_files), len(removed), len(left)))
    if left:
        print("MEASURE_LEFT %d path(s) the run created and this could not remove: %s" % (len(left), names(left)))
        return 1 if rc == 0 else rc
    return rc


if __name__ == "__main__":
    sys.exit(main())
