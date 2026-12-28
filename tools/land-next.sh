#!/usr/bin/env bash
# land-next.sh - land ONE packet on the bridge, then prove the commit resolves there.
#
#   tools/land-next.sh --packet DIR --patch FILE --message FILE [--repo DIR] [--authority FILE] [--dry-run]
#
# BOUNDARY, in code and not only in memory: this runner runs no compiler and no product test target.
# It runs git, and the desk's own text checkers (python3/bash). A packet whose LANDING.txt asks for a
# compile or a product test target is refused by name (L6) rather than handed to a scheduler that would
# have to compile it. Owner 2026-12-24 04:04 named compile; 04:12 named the bridge rig and the labs'
# own machines. Landing is neither: it is a git write plus a text scan.
#
# Named refusals, each one a stop and never a skip:
#   L1_TREE_UNNAMED        LANDING.txt carries no assert line, so the tree cannot be named
#   L1_TREE_NOT_BRIDGE     the assert names product source, so this is the gor lane's packet
#   L2_CLONE_SHALLOW       the clone is shallow: every pin reads unresolved, so the proof would lie
#   L3_NO_POSTIMAGE        the patch carries no index lines, so a post-image cannot be compared
#   L4_NO_AUTHORITY        no write-authority row for this packet
#   L5_TREE_DIRTY          uncommitted work or a stale index lock in the clone
#   L6_ASKS_FOR_COMPILE    the packet asks for a compiler or a product test target
#   L7_NO_PATCH            no patch file, so there is nothing to land
#
# After a zero exit from land-patch.sh the runner does not trust it: it resolves the commit from the
# public URL, checks the commit is an ancestor of that URL's main, compares each post-image blob at the
# commit, runs the packet's own witness in a detached worktree, and requires the witness RECEIPT LINE
# (an exit code can be swallowed by a pipe, a wrapper or `|| true`; the line cannot).
#
# Verdicts: landed | landed-red | landed-unverified | already-landed | refused:<code> | would-land
#
# `already-landed` is the third outcome, not a refusal: the tree already carries every post-image, so the runner
# records that and re-applies nothing. It exits 0 and says so in the verdict line. There is no `L3_ALREADY_LANDED`
# refusal code and there never was one in the code: a promise in a header that no branch keeps is the defect this
# desk keeps finding, and the four outcomes are the whole vocabulary - landed, landed-red, landed-unverified,
# already-landed - with `refused:<code>` and `would-land` for the queue.
set -uo pipefail

REPO=""; PACKET=""; PATCH=""; MSG=""; AUTHORITY=""; DRY=0; URL="https://github.com/goreda/bridge"
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="${2:-}"; shift 2;;
    --packet) PACKET="${2:-}"; shift 2;;
    --patch) PATCH="${2:-}"; shift 2;;
    --message) MSG="${2:-}"; shift 2;;
    --authority) AUTHORITY="${2:-}"; shift 2;;
    --url) URL="${2:-}"; shift 2;;
    --dry-run) DRY=1; shift;;
    *) echo "land-next: unknown argument $1"; exit 2;;
  esac
done

refuse() { local code="$1"; shift; echo "REFUSED $code - $*"; echo "LAND-NEXT verdict=refused:$code"; exit 10; }

[ -n "$PACKET" ] || { echo "usage: land-next.sh --packet DIR --patch FILE --message FILE [--repo DIR] [--authority FILE] [--dry-run]"; exit 2; }
[ -d "$PACKET" ] || refuse L1_NO_PACKET "no such packet directory: $PACKET"
REPO="${REPO:-$(git -C "$PACKET" rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$REPO" ] && [ -d "$REPO/.git" ] || refuse L5_NOT_A_REPO "no git repository at: ${REPO:-<none>}"

L="${PACKET%/}/LANDING.txt"
[ -f "$L" ] || refuse L1_TREE_UNNAMED "$L does not exist, so the tree is unnamed"

# ---- L6 then L1: what the packet asks for, and which tree it belongs to -------------------------
assert_line="$(grep -m1 '^assert ' "$L" || true)"
[ -n "$assert_line" ] || refuse L1_TREE_UNNAMED "$L carries no assert line, so nothing names the tree or the proof"
if printf '%s' "$assert_line" | grep -qiE '(swift[[:space:]]+build|swift[[:space:]]+test|xcodebuild|cargo[[:space:]]+(build|test)|(^|[^a-z])make([^a-z]|$)|gorTests|product test target)'; then
  refuse L6_ASKS_FOR_COMPILE "the assert asks for a compiler or a product test target: $assert_line"
fi
if printf '%s' "$assert_line" | grep -qE '(tools/|packets/|docs/)'; then
  tree=bridge
elif printf '%s' "$assert_line" | grep -qE '(Sources/|\.swift|\.m$|\.mm$|\.c$|Package\.swift)'; then
  refuse L1_TREE_NOT_BRIDGE "the assert names product source, which is the gor lane's tree: $assert_line"
else
  refuse L1_TREE_UNNAMED "the assert names neither a bridge path nor a product path: $assert_line"
fi
echo "L1-TREE-OK tree=$tree assert=$assert_line"

# ---- L2: the clone must be complete -------------------------------------------------------------
shallow="$(git -C "$REPO" rev-parse --is-shallow-repository 2>/dev/null)"
[ "$shallow" = "false" ] || refuse L2_CLONE_SHALLOW "is-shallow-repository=$shallow at $REPO; every pin would read unresolved and the proof would report on the clone, not the tree"
echo "L2-CLONE-OK commits=$(git -C "$REPO" rev-list --count HEAD 2>/dev/null)"

# ---- L5: the clone must be clean before anything is applied -------------------------------------
[ ! -e "$REPO/.git/index.lock" ] || refuse L5_TREE_DIRTY "$REPO/.git/index.lock is present"
dirty="$(git -C "$REPO" status --porcelain | head -5)"
[ -z "$dirty" ] || refuse L5_TREE_DIRTY "uncommitted work in $REPO: $(printf '%s' "$dirty" | tr '\n' ' ')"
echo "L5-TREE-OK clean"

# ---- L4: who authorized writing this tree -------------------------------------------------------
rel="${PACKET#"$REPO"/}"
AUTHORITY="${AUTHORITY:-$REPO/desk-records/land-authority.tsv}"
row=""
[ -f "$AUTHORITY" ] && row="$(awk -F'\t' -v p="$rel" '$1==p {print; exit}' "$AUTHORITY")"
[ -n "$row" ] || refuse L4_NO_AUTHORITY "no row for '$rel' in ${AUTHORITY##*/}; the runner never infers write authority"
echo "L4-AUTHORITY-OK $(printf '%s' "$row" | cut -f2-)"

# ---- L7 and L3: is there a patch, and is its work already in the tree? --------------------------
[ -n "$PATCH" ] && [ -f "$PATCH" ] || refuse L7_NO_PATCH "no patch file (--patch), so there is nothing to land"
targets="$(awk '
  /^diff --git / { path = $4; sub(/^b\//, "", path) }
  /^index [0-9a-f]+\.\./ { split($2, a, "\\."); print path "\t" a[2]; path = "" }' "$PATCH")"
[ -n "$targets" ] || refuse L3_NO_POSTIMAGE "the patch carries no index lines, so a post-image cannot be compared"

all_match=1; n=0
while IFS="$(printf '\t')" read -r path post; do
  [ -n "$path" ] || continue
  n=$((n+1))
  if [ ! -f "$REPO/$path" ]; then all_match=0; continue; fi
  got="$(git -C "$REPO" hash-object "$REPO/$path")"
  [ "${got:0:${#post}}" = "$post" ] || all_match=0
done <<EOF
$targets
EOF
if [ "$all_match" = "1" ]; then
  echo "LAND-NEXT verdict=already-landed paths=$n the tree already carries every post-image; nothing re-applied"
  exit 0
fi
echo "L3-NOT-LANDED-YET paths=$n"

if [ "$DRY" = "1" ]; then
  echo "LAND-NEXT verdict=would-land packet=$rel paths=$n (dry run: land-patch.sh not called, nothing committed)"
  exit 0
fi

# ---- land it with the helper, and do not trust its exit code alone ------------------------------
pre="$(git -C "$REPO" rev-parse HEAD)"
out="$(cd "$REPO" && tools/land-patch.sh "$PATCH" "$MSG" 2>&1)"; rc=$?
printf '%s\n' "$out" | tail -20
case "$rc" in
  0) ;;
  3) git -C "$REPO" reset -q "$pre"; echo "LAND-NEXT verdict=refused:stat-mismatch index cleared to $pre"; exit 10;;
  5) git -C "$REPO" reset -q "$pre"; echo "LAND-NEXT verdict=refused:no-source-gate index cleared to $pre"; exit 10;;
  *) git -C "$REPO" reset -q "$pre"; echo "LAND-NEXT verdict=refused:land-patch-exit-$rc index cleared to $pre"; exit 10;;
esac
commit="$(git -C "$REPO" rev-parse HEAD)"
echo "COMMITTED $commit"

# ---- the commit must resolve at the URL, not merely exist in this clone ------------------------
main_sha="$(git ls-remote "$URL" refs/heads/main | awk '{print $1}' | head -1)"
[ -n "$main_sha" ] || { echo "LAND-NEXT verdict=landed-unverified reason=ls-remote-returned-nothing commit=$commit"; exit 20; }
git -C "$REPO" fetch -q "$URL" main 2>/dev/null
if ! git -C "$REPO" merge-base --is-ancestor "$commit" "$main_sha" 2>/dev/null; then
  echo "LAND-NEXT verdict=landed-unverified reason=commit-not-under-url-main commit=$commit url_main=$main_sha"
  exit 20
fi
echo "RESOLVES $commit under refs/heads/main@$main_sha"

while IFS="$(printf '\t')" read -r path post; do
  [ -n "$path" ] || continue
  at_commit="$(git -C "$REPO" rev-parse "$commit:$path" 2>/dev/null || true)"
  [ -n "$at_commit" ] || { echo "LAND-NEXT verdict=landed-unverified reason=path-absent-at-commit path=$path"; exit 20; }
  [ "${at_commit:0:${#post}}" = "$post" ] || { echo "LAND-NEXT verdict=landed-unverified reason=blob-differs-at-commit path=$path want=$post got=$at_commit"; exit 20; }
done <<EOF
$targets
EOF
echo "BLOBS-OK $n path(s) at $commit"

# ---- the packet's own witness, on the landed commit, read by its receipt line ------------------
cmd="${assert_line#assert }"
wt="$(mktemp -d /tmp/land-verify-XXXXXX)"
git -C "$REPO" worktree add -q --detach "$wt" "$commit" 2>/dev/null
wout="$(cd "$wt" && bash -c "$cmd" 2>&1)"; wrc=$?
printf '%s\n' "$wout" | tail -8
git -C "$REPO" worktree remove --force "$wt" 2>/dev/null
if printf '%s' "$wout" | grep -qE 'RECEIPT .*fail=0'; then
  receipt="$(printf '%s' "$wout" | grep -E 'RECEIPT .*fail=0' | tail -1)"
  echo "LAND-NEXT verdict=landed packet=$rel commit=$commit resolved_under=refs/heads/main@$main_sha witness=$receipt"
  exit 0
fi
echo "LAND-NEXT verdict=landed-red packet=$rel commit=$commit witness_exit=$wrc the commit resolves and the witness is red; this goes back as a defect card"
exit 21
