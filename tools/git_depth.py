#!/usr/bin/env python3
"""A gate that resolves objects must refuse to run in a shallow clone.

Measured 2026-12-25, same tree, same tool, two clones: a depth-1 clone reported pin_unresolvable=159 and
a full clone reported 31. A shallow clone carries the tip and nothing behind it, so every question about
an older commit answers "absent" - and the gate then prints a number that describes its own shallowness
rather than the tree. A gate that reports two different numbers for one tree has no number at all.

So the test comes first, before any row is read: `git rev-parse --is-shallow-repository`. A shallow clone
is a refusal with exit 2 - not green, not red, and not a number - and the line names how much history the
clone actually carries. The fix is one command, and it is printed.

This is the same class as the other gates that measured their own absence tonight: a check whose input is
missing must say so, not report on what is left.
"""
import os
import subprocess


def _git(repo, *args):
    return subprocess.run(["git", "-C", repo] + list(args), capture_output=True, text=True)


def shallow_depth(repo="."):
    """(shallow, commits-carried) - shallow is None when the path is not a git repository at all."""
    p = _git(repo, "rev-parse", "--is-shallow-repository")
    if p.returncode != 0:
        return (None, None)
    if p.stdout.strip() != "true":
        return (False, None)
    q = _git(repo, "rev-list", "--count", "HEAD")
    carried = q.stdout.strip() if q.returncode == 0 and q.stdout.strip() else "unknown"
    return (True, carried)


def refuse_if_shallow(tool, repo="."):
    """0 to continue; 2 with the reason printed when the clone cannot answer a question about history."""
    shallow, carried = shallow_depth(repo)
    if shallow is not True:
        return 0
    print("%s: REFUSED - this is a shallow clone (HEAD carries %s commit(s) and nothing behind them), so any "
          "object older than the tip reads as absent and every pin, row and packet below would be judged "
          "against the clone's depth instead of the tree's history. Nothing was measured, and this is not a "
          "pass. Fix: `git fetch --unshallow` in this clone, then run it again."
          % (tool.upper().replace("-", "_"), carried))
    return 2
