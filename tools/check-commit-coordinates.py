#!/usr/bin/env python3
"""Refuse a pushed commit message that names a product file and a line inside it.

A commit message says WHAT changed, not WHERE the product keeps it. A bare file name can be the subject ("the stub for
this file stands in for a call in that one"), so it stays allowed - measured over the last fifty commits, the one that
named a product file was legitimate and none of them were a rename or a delete. A coordinate is different: `name:750`
in a message is never anything but a location, and the location belongs in the product's own repository.

Only the commits being pushed are judged. The messages already on the branch are a record and are not rewritten; they
stay as a finding.
"""
import os
import re
import subprocess
import sys

COORDINATE = re.compile(r'\b[A-Za-z0-9_.-]+\.swift:\d+')


def commits(base):
    out = subprocess.run(['git', 'log', '--format=%H%x00%B%x00', base + '..HEAD'],
                         capture_output=True, text=True)
    if out.returncode != 0:
        print('COMMIT_COORDINATES_NO_INPUT git could not list %s..HEAD: %s' % (base, out.stderr.strip()[:200]))
        return None
    parts = out.stdout.split('\x00')
    return [(parts[i].strip(), parts[i + 1]) for i in range(0, len(parts) - 1, 2) if parts[i].strip()]


def main():
    base = os.environ.get('GATE_BASE_SHA', '')
    if not base:
        print('COMMIT_COORDINATES_NO_INPUT GATE_BASE_SHA is unset: no base, no scope, nothing judged')
        return 1
    rows = commits(base)
    if rows is None:
        return 1
    if not rows:
        # 2026-12-31 (main): the one gate that says nothing to measure is the one gate whose population is a commit
        # count, and its own OK line reads `commits=%d bad=%d`. So the NOTHING line names the same two counters - a
        # gate that cannot state its population has not measured anything, and a reader cannot tell it from a gate
        # that looked and found nothing.
        print('COMMIT_COORDINATES_NOTHING_TO_MEASURE reason=no commit between %s and HEAD commits=0 bad=0 '
              'unread=0 - the range is empty, so no commit message was read' % base)
        return 0
    bad = 0
    for sha, message in rows:
        if COORDINATE.search(message):
            bad += 1
            print('COMMIT_COORDINATE %s carries a product file and line in its message (<product-file>:<line>); '
                  'say what changed, not where the product keeps it' % sha[:9])
    print('COMMIT_COORDINATES_OK commits=%d bad=%d base=%s' % (len(rows), bad, base[:9]) if not bad
          else 'COMMIT_COORDINATES_RED commits=%d bad=%d' % (len(rows), bad))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
