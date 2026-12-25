#!/usr/bin/env python3
"""Run the privacy gate against what is on origin, not against this worktree.

The local push hook and the remote check are not the same sentence. On 2026-12-25 two commits were pushed straight
to bridge main by an admin token: the local prepush passed, the remote "privacy" workflow also passed, and both
were true - while the push itself had bypassed the pull-request rule, and the remote run had never measured the
restricted-value class, because the private list does not exist in CI. "Local hook passed" said nothing about
origin, and "the check is required" said nothing about who it binds.

So this reads origin: it takes the branch tip (or a given sha) from the remote, materialises that commit's tree in
a temporary worktree, and runs tools/check-bridge-privacy.py there with the private list. The tree measured is the
pushed bytes, not the desk's working copy, and no untracked file can be in it.

  BRIDGE_FETCH_URL=<url>   the clone's own URL carries a token, so the destination is named by the run
  --rev <sha|branch>       default: the remote's main
  --values <path>          default: BRIDGE_PRIVACY_VALUES, then INSTINCT_CLONE/returns/RESTRICTED-VALUES.tsv

One line, then the checker's own summary:

  VERIFY_ORIGIN sha=<40 hex> privacy_rc=<n> restricted_class=<measured|NOT MEASURED> <checker summary>

Exit code is the checker's. A run that cannot read origin, or that cannot reach the private list, exits non-zero
without printing a verdict: nothing measured is not a pass.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile


def die(msg):
    print("VERIFY_ORIGIN_REFUSED %s" % msg)
    sys.exit(2)


def git(*args, cwd=None):
    cp = subprocess.run(["git"] + list(args), capture_output=True, text=True, cwd=cwd)
    return cp.returncode, cp.stdout.strip(), cp.stderr.strip()


def main():
    ap = argparse.ArgumentParser(add_help=True, description=__doc__.splitlines()[0])
    ap.add_argument("--url", default=os.environ.get("BRIDGE_FETCH_URL", ""))
    ap.add_argument("--rev", default="refs/heads/main")
    ap.add_argument("--values", default="")
    ap.add_argument("--keep", action="store_true", help="leave the temporary worktree in place for inspection")
    a = ap.parse_args()

    url = a.url
    if not url:
        die("no remote given: set BRIDGE_FETCH_URL or pass --url (the URL carries a token, so it is never printed)")

    values = a.values or os.environ.get("BRIDGE_PRIVACY_VALUES", "")
    if not values:
        clone = os.environ.get("INSTINCT_CLONE", "")
        if clone:
            values = os.path.join(clone, "returns", "RESTRICTED-VALUES.tsv")
    if not values or not os.path.isfile(values):
        # Without the list the restricted class cannot be measured, and a green over the other classes would read
        # as a green over all of them. That is the exact failure this tool exists to stop, so it refuses instead.
        die("the private restricted-value list is not readable (BRIDGE_PRIVACY_VALUES, or INSTINCT_CLONE holding it)")

    rc, out, err = git("rev-parse", "--show-toplevel")
    if rc != 0:
        die("not a git checkout: %s" % err[:200])
    root = out

    rc, out, err = git("ls-remote", url, a.rev, cwd=root)
    if rc != 0 or not out:
        die("cannot read %s from origin: %s" % (a.rev, err[:200] or "no such ref"))
    sha = out.split()[0]

    rc, _, err = git("cat-file", "-e", sha + "^{commit}", cwd=root)
    if rc != 0:
        rc, _, err = git("fetch", "--no-tags", "--quiet", url, a.rev, cwd=root)
        if rc != 0:
            die("origin has %s but this clone cannot fetch it: %s" % (sha[:9], err[:200]))

    tmp = tempfile.mkdtemp(prefix="verify-origin-")
    worktree = os.path.join(tmp, "tree")
    rc, _, err = git("worktree", "add", "--detach", worktree, sha, cwd=root)
    if rc != 0:
        shutil.rmtree(tmp, ignore_errors=True)
        die("cannot materialise %s: %s" % (sha[:9], err[:200]))

    try:
        env = dict(os.environ, BRIDGE_PRIVACY_VALUES=values)
        checker = os.path.join(worktree, "tools", "check-bridge-privacy.py")
        if not os.path.isfile(checker):
            die("%s carries no tools/check-bridge-privacy.py, so the gate was not run" % sha[:9])
        cp = subprocess.run([sys.executable, checker, "--root", "."], cwd=worktree, env=env,
                            capture_output=True, text=True)
        summary = [ln for ln in cp.stdout.splitlines() if ln.startswith("BRIDGE_PRIVACY ")]
        summary = summary[-1] if summary else (cp.stdout.strip().splitlines() or [""])[-1]
        measured = "RESTRICTED_VALUES_UNAVAILABLE" not in cp.stdout
        print("VERIFY_ORIGIN sha=%s privacy_rc=%d restricted_class=%s %s"
              % (sha, cp.returncode, "measured" if measured else "NOT MEASURED", summary[:400]))
        if cp.returncode != 0:
            for ln in cp.stdout.splitlines():
                if ln.startswith("BRIDGE_PRIVACY ") or "fail=" in ln:
                    continue
                if ln.strip() and ("FAIL" in ln or "REFUSED" in ln or "HIT" in ln):
                    print("  %s" % ln[:300])
        return cp.returncode
    finally:
        if a.keep:
            print("VERIFY_ORIGIN_KEPT %s" % worktree)
        else:
            git("worktree", "remove", "--force", worktree, cwd=root)
            shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
