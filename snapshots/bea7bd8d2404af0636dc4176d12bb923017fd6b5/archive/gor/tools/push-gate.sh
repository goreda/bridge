#!/bin/sh
# One push path: the record checks the receipt runs in its first minute, then the push itself.
#
# Why this exists rather than a hook: on 2026-12-14 the sandbox that does the pushing reports
#   git config --show-origin --get-all core.hooksPath  ->  command line: /dev/null
# so `git push` runs no hook at all. A hook that the push path never executes is the same class as a
# gate that is written, committed, carded, and run by nobody. The hook stays (archive/gor/.githooks/
# pre-push, for the owner's Mac and CI), but the push path is this script, because this script runs
# wherever a seat pushes from.
#
# Usage: tools/push-gate.sh <remote> <ref> [<ref> ...]
# Exit 0 only when both checks pass and the push itself succeeded.
set -u

if [ "$#" -lt 2 ]; then
    echo "usage: $0 <remote> <ref> [<ref> ...]" >&2
    exit 2
fi

top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "push-gate REFUSED: not a git tree" >&2; exit 1; }
root="$top/archive/gor"
if [ ! -d "$root" ]; then
    echo "push-gate REFUSED: $root not found; the record checks cannot run, so nothing is pushed" >&2
    exit 1
fi

status=0
last_rc=0
run() {
    name=$1
    shift
    out=$( cd "$root" && "$@" 2>&1 )
    rc=$?
    last_rc=$rc
    if [ "$rc" -ne 0 ]; then
        echo "push-gate REFUSED: $name (rc=$rc)" >&2
        printf '%s\n' "$out" | tail -20 >&2
        status=1
    else
        printf '%s\n' "$out" | tail -1
    fi
}

# Each check prints its own rc, so a landing message can carry 'test-gate rc=<n>' and
# 'delivery rc=<n>' and a reader can see the wrapper was actually used rather than assumed.
run "test-gate manifest" python3 tools/test_gate_manifest.py --root . --check
test_gate_rc=$last_rc
run "delivery manifest" python3 Tests/Architecture/manifest_tree_test.py --head-only
delivery_rc=$last_rc
# A commit that edits a pinned station file must repin it in the same commit. a11c1bd9 did not, and the
# Architecture gates step failed hours later on bytes nobody had touched since. The base is the remote
# branch being pushed to, so only the commits this push actually carries are judged.
pin_base=""
pin_remote=$1
shift_args=$(shift; echo "$@")
for spec in $shift_args; do
    case "$spec" in
        *:*) dest=${spec##*:} ;;
        *) continue ;;
    esac
    if git rev-parse --verify --quiet "refs/remotes/$pin_remote/$dest" >/dev/null 2>&1; then
        pin_base=$(git merge-base HEAD "refs/remotes/$pin_remote/$dest" 2>/dev/null || true)
    fi
    [ -n "$pin_base" ] && break
done
run "station pins" python3 Tests/Structure/station_pin_commit_check.py --root . --base "${pin_base:-HEAD~1}"
pins_rc=$last_rc
echo "push-gate: test-gate rc=$test_gate_rc delivery rc=$delivery_rc station-pins rc=$pins_rc"

if [ "$status" -ne 0 ]; then
    echo "push-gate: the tree fails the record checks the receipt runs first; nothing was pushed" >&2
    exit 1
fi

# A push may add and it may edit, but it must never empty a tree. On 2026-12-17 a landing committed from a
# partial index (a blobless no-checkout clone with one file materialised) and pushed a tree of 1 path over a
# tree of 43507: git allowed it because the commit was a fast-forward, and the next comparison showed only the
# additions that followed, so the loss was invisible where it was read. Count the target's paths before and
# after and refuse a drop. GOR_ALLOW_TREE_SHRINK=1 is the deliberate way through, for a retirement that really
# does remove paths.
remote=$1
shift
for ref in "$@"; do
    dest=${ref#*:}
    dest=${dest#refs/heads/}
    before=$(git ls-tree -r --name-only "refs/remotes/$pin_remote/$dest" 2>/dev/null | wc -l | tr -d ' ')
    if [ -z "${before}" ] || [ "${before}" = 0 ]; then
        git fetch -q "$remote" "+refs/heads/${dest}:refs/remotes/${remote}/${dest}" 2>/dev/null || true
        before=$(git ls-tree -r --name-only "refs/remotes/$pin_remote/$dest" 2>/dev/null | wc -l | tr -d ' ')
    fi
    after=$(git ls-tree -r --name-only HEAD | wc -l | tr -d ' ')
    echo "push-gate: tree paths ${remote}/${dest} before=${before:-unmeasured} after=${after}"
    if [ -n "${before}" ] && [ "${before}" != 0 ] && [ "${after}" -lt "${before}" ] && [ "${GOR_ALLOW_TREE_SHRINK:-0}" != 1 ]; then
        echo "push-gate REFUSED: this push would take ${remote}/${dest} from ${before} paths to ${after}; a landing that removes paths needs GOR_ALLOW_TREE_SHRINK=1 and its own review" >&2
        exit 1
    fi
done
echo "push-gate: checks passed; pushing to $remote $*"
exec git push "$remote" "$@"
