#!/usr/bin/env bash
# land-patch.sh - land one patch, and refuse when the commit would not carry what the patch carries.
#
#   tools/land-patch.sh PATCH MSGFILE [--skip-push]
#
# Run from inside the repository the patch belongs to. The step that matters is step 3: the
# numbers in the commit are the diff's own numbers, never the patch header's.
#
#   1. git apply --check, then git apply
#   2. git add -A - new files included. This is the step that was missed three times tonight
#      (rig/verdict, DECLARED-GAPS.txt, provider_required.c): the message described a file that
#      `git commit -a` could not see, so the commit shipped a claim and not the file.
#   3. compare `git diff --cached --numstat` against `git apply --numstat`; on any difference
#      print STAT-MISMATCH, leave the tree staged, and exit 3 without committing
#   4. commit, push, then print `git show --stat` so the numbers land in the record too
#
# Exit: 0 landed, 2 usage/apply problem, 3 stat mismatch, 4 push problem.
set -uo pipefail
PATCH="${1:?usage: land-patch.sh PATCH MSGFILE [--skip-push]}"
MSG="${2:?usage: land-patch.sh PATCH MSGFILE [--skip-push]}"
SKIP_PUSH=0
[ "${3:-}" = "--skip-push" ] && SKIP_PUSH=1
[ -f "$PATCH" ] || { echo "land-patch: no such patch: $PATCH"; exit 2; }
[ -f "$MSG" ]   || { echo "land-patch: no such message file: $MSG"; exit 2; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "land-patch: not inside a git repository"; exit 2; }

if ! git apply --check "$PATCH"; then echo "land-patch: git apply --check refused the patch"; exit 2; fi
git apply "$PATCH" || { echo "land-patch: git apply failed"; exit 2; }
git add -A || { echo "land-patch: git add -A failed"; exit 2; }

expected="$(git apply --numstat "$PATCH" | awk -F'\t' '{a+=$1; d+=$2; n++} END{printf "%d files +%d -%d", n, a, d}')"
actual="$(git diff --cached --numstat | awk -F'\t' '{a+=$1; d+=$2; n++} END{printf "%d files +%d -%d", n, a, d}')"
if [ "$expected" != "$actual" ]; then
  echo "STAT-MISMATCH expected=$expected actual=$actual"
  echo "land-patch: not committing. The staged tree is left as it is; nothing was pushed."
  exit 3
fi
echo "STAT-OK $actual"

git commit -q -F "$MSG" || { echo "land-patch: commit failed"; exit 2; }
echo "COMMITTED $(git rev-parse HEAD)"
if [ "$SKIP_PUSH" = "0" ]; then
  git push origin HEAD:main || { echo "land-patch: push failed"; exit 4; }
fi
git show --stat --oneline HEAD
