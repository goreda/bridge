#!/usr/bin/env python3
"""The base a gate is gating against, resolved in one place.

Measured 2026-12-25, same tree, two clones, only the base differing: check-packet-carries-base.py read
`PACKET_BASE_RED files=11 violations=11` with origin/main resolving and `PACKET_BASE_OK files=0 violations=0` without
it, because one `except: continue` in cut_dirs_this_tree() was labelled a deliberate tolerance. Five more gates
changed colour or went silent the same way, and check-landing-scope-declaration.py printed `base=origin/main` and
exited 0 without ever resolving that ref. A gate that passes because it could not look is not a gate, and a green in
the queue behind one is provisional.

The rule this file exists to make mechanical:

 - prepush resolves the base once, `git rev-parse --verify origin/main^{commit}`, and passes the sha down as
   GATE_BASE_SHA and CUT_REF_RANGE=<sha>...HEAD. A gate run by hand resolves the ref itself.
 - a base that cannot be resolved is BASE_UNRESOLVED: red, and no count, because nothing was measured. It is not a
   pass and it is not a failure - it is the outcome that used to be spelled `files=0`.
 - no fallback to HEAD~n and no fallback to whatever a local ref happens to hold. A stale origin/main is the other
   half of the same defect: the croupier's clone read 43 commits of other people's work as "this push" and the gate
   printed a verdict from a base it never resolved.
"""
import os
import subprocess


class BaseUnresolved(Exception):
    """The base this gate would have read could not be resolved. Red, and never a count."""


def _commit(ref, root):
    p = subprocess.run(["git", "rev-parse", "--verify", "--quiet", ref + "^{commit}"],
                       capture_output=True, text=True, cwd=str(root))
    return p.stdout.strip() if p.returncode == 0 and p.stdout.strip() else None


def resolve(ref=None, root="."):
    """The commit sha a gate's range starts from, or raise BaseUnresolved naming what failed.

    GATE_BASE_SHA is what prepush resolved once and handed down, and it wins: a gate that re-resolved a ref name
    itself could read a different base from the gate beside it in the same run.
    """
    env_sha = os.environ.get("GATE_BASE_SHA", "").strip()
    if env_sha:
        if _commit(env_sha, root):
            return env_sha
        raise BaseUnresolved("GATE_BASE_SHA=%s does not name a commit in this repository" % env_sha)
    rng = os.environ.get("CUT_REF_RANGE", "").strip()
    if rng and "..." in rng:
        left = rng.split("...", 1)[0]
        if _commit(left, root):
            return left
        raise BaseUnresolved("CUT_REF_RANGE=%s starts at %s, which does not resolve" % (rng, left))
    ref = ref or os.environ.get("GATE_BASE_REF", "origin/main")
    sha = _commit(ref, root)
    if not sha:
        raise BaseUnresolved("%s does not resolve in this clone" % ref)
    return sha


def refuse(gate, exc):
    """Print the one line an unresolved base produces and return the exit code for it. No count."""
    print("BASE_UNRESOLVED gate=%s %s" % (gate, exc))
    print("BASE_UNRESOLVED_RED gate=%s no count: this gate did not run" % gate)
    return 1


def range_args(sha, head="HEAD"):
    """The three-dot range a gate passes to `git diff`, with the base as a sha rather than a name."""
    return "%s...%s" % (sha, head)
