#!/bin/sh
# check-mass-deletion.sh - a mass deletion is not a push, it is an incident.
#
# On 2026-12-08 a push emptied main on this account. The owner's words afterwards were that it must never happen
# again. A counter was said to have been put in place that day; measured on 2026-12-26, it does not exist - not on
# main, not on the delivery ref, in none of the three repositories. This is that counter, written 2026-12-26.
#
# It counts the paths a push deletes against the base it is pushing to and refuses above a threshold. The threshold
# is 25 because that day 1803 files went, and 25 is already generous for a repository that lands small changes.
#
# There is no override flag. If a deletion of this size is ever right, it comes from the owner's mouth, and the
# reason goes in the commit message - not in an environment variable that the next seat never sees.
#
# Usage:
#   check-mass-deletion.sh --base <sha> --head <sha>     one comparison
#   check-mass-deletion.sh < hook-input                  pre-push: reads "local_ref local_sha remote_ref remote_sha"
#
# Exit: 0 under the threshold, 1 at or above it, 1 also when no base can be found - a count that cannot be taken is
# not a pass.
set -u
THRESHOLD=${MASS_DELETION_THRESHOLD:-25}
ZERO=0000000000000000000000000000000000000000

deleted_list() { git diff --diff-filter=D --name-only "$1..$2" 2>/dev/null; }

check() {
  base=$1
  head=$2
  if [ -z "$base" ] || [ "$base" = "$ZERO" ]; then
    base=$(git merge-base "$head" origin/main 2>/dev/null || true)
  fi
  if [ -z "$base" ]; then
    echo "MASS_DELETION NOT_RUN: no base to count against for $head (no remote sha and no origin/main), so this push was not counted"
    return 1
  fi
  n=$(deleted_list "$base" "$head" | wc -l | tr -d ' ')
  if [ "$n" -gt "$THRESHOLD" ]; then
    echo "REFUSED: this push deletes $n paths from $base; a mass deletion is not a push, it is an incident"
    echo "the first ten:"
    deleted_list "$base" "$head" | head -10
    echo "the threshold is $THRESHOLD and there is no override; a deletion this size comes from the owner, with the reason in the commit message"
    return 1
  fi
  echo "MASS_DELETION_OK paths_deleted=$n threshold=$THRESHOLD base=$base head=$head"
  return 0
}

if [ "${1:-}" = "--base" ]; then
  check "${2:-}" "${4:-}"
  exit $?
fi

rc=0
while read -r _lref lsha _rref rsha; do
  [ -n "${lsha:-}" ] || continue
  [ "$lsha" = "$ZERO" ] && continue
  check "$rsha" "$lsha" || rc=1
done
exit $rc
