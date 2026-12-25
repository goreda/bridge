#!/usr/bin/env bash
# land-patch.sh - land one patch, and refuse when the commit would not carry what the patch carries.
#
#   tools/land-patch.sh PATCH MSGFILE [--skip-push]
#
# Run from inside the repository the patch belongs to. The step that matters is step 3: the
# numbers in the commit are the diff's own numbers, never the patch header's.
#
#   1. git apply --check, then git apply. A patch that DELETES a file is verified by the file being gone
#      (added 2026-12-25: a deletion patch was read as an existing file whose post-image was missing, so the
#      helper refused every deletion - which would have refused 2537 item 3's removal of 15,291 files)
#   2. git add -A - new files included. This is the step that was missed three times tonight
#      (rig/verdict, DECLARED-GAPS.txt, provider_required.c): the message described a file that
#      `git commit -a` could not see, so the commit shipped a claim and not the file.
#   3. compare `git diff --cached --numstat` against `git apply --numstat`; on any difference
#      print STAT-MISMATCH, leave the tree staged, and exit 3 without committing
#   4. commit, push, then print `git show --stat` so the numbers land in the record too
#
# Exit: 0 landed, 2 usage/apply problem, 3 stat mismatch, 4 push problem, 5 the no-source gate refused the commit.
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
# A patch's own index lines are the post-image it promises. `git apply` can print "Skipped patch" and exit 0
# while changing nothing - measured on gor-photon-settle-family-rho at 0c8de563, where the paths were
# root-relative and the tree carried them one directory down. A zero exit is not evidence; the blob is.
targets="$(awk '
  /^diff --git / { path = $4; sub(/^b\//, "", path) }
  /^new file mode/ { newfile = 1 }
  /^deleted file mode/ { deleted = 1 }
  /^index [0-9a-f]+\.\./ {
    split($2, a, "\\.\\."); post = a[2]
    print path "\t" post "\t" (newfile ? "new" : (deleted ? "deleted" : "existing")); newfile = 0; deleted = 0
  }' "$PATCH")"
if [ -z "$targets" ]; then
  echo "land-patch: the patch carries no index lines, so the post-image cannot be verified. Refusing."
  exit 2
fi
while IFS="$(printf '\t')" read -r path post kind; do
  [ -n "$path" ] || continue
  if [ "$kind" = "deleted" ]; then
    if [ -f "$path" ]; then
      echo "PATCH-NOT-DELETED $path - the patch deletes it and the file is still there"
      echo "land-patch: refusing. Nothing is committed."
      exit 3
    fi
    continue
  fi
  if [ "$kind" = "existing" ] && [ ! -f "$path" ]; then
    echo "PATCH-PATH-MISSING $path - the patch names it relative to the directory it is applied from, and it is not there"
    echo "land-patch: refusing rather than applying a patch whose paths do not resolve from here."
    exit 2
  fi
  if [ ! -f "$path" ]; then
    echo "PATCH-NOT-APPLIED $path - the file does not exist after apply"
    exit 3
  fi
  got="$(git hash-object "$path")"
  if [ "${got:0:${#post}}" != "$post" ]; then
    echo "PATCH-NOT-APPLIED $path expected post-image $post got $got"
    echo "land-patch: git apply exited zero but the file is not the post-image the patch names. Nothing is committed."
    exit 3
  fi
done <<EOF
$targets
EOF
echo "PATCH-POSTIMAGE-OK $(printf '%s' "$targets" | grep -c . ) file(s) match their index lines"
git add -A || { echo "land-patch: git add -A failed"; exit 2; }



expected="$(git apply --numstat "$PATCH" | awk -F'\t' '{a+=$1; d+=$2; n++} END{printf "%d files +%d -%d", n, a, d}')"
actual="$(git diff --cached --numstat | awk -F'\t' '{a+=$1; d+=$2; n++} END{printf "%d files +%d -%d", n, a, d}')"
if [ "$expected" != "$actual" ]; then
  echo "STAT-MISMATCH expected=$expected actual=$actual"
  echo "land-patch: not committing. The staged tree is left as it is; nothing was pushed."
  exit 3
fi
echo "STAT-OK $actual"

# The no-source gate does not live in a git hook. core.hooksPath is /dev/null on the boxes that cut these
# patches (measured 2026-12-25), so the hook there is not a gate at all, and a check someone remembers to run
# is not one either. The same checker runs here, on the paths this commit carries, before the commit exists:
# a patch that would put product source, or a product path in a record, on the public bridge cannot land.
NO_SOURCE=tools/check-bridge-no-source.py
if [ -f "$NO_SOURCE" ]; then
  mapfile -t staged_paths < <(git diff --cached --name-only)
  # A deletion carries no content, so there is nothing for this check to read: it is passed by name, not by a
  # silence. Only the paths that still exist are judged, and a commit of nothing but deletions says so.
  present=()
  for staged in "${staged_paths[@]}"; do
    [ -f "$staged" ] && present+=("$staged")
  done
  if [ "${#present[@]}" -gt 0 ]; then
    python3 "$NO_SOURCE" --paths "${present[@]}"
    ns=$?
    if [ "$ns" -eq 1 ]; then
      echo "land-patch: NO-SOURCE GATE REFUSED this commit - a path above carries product source or a product path in a record; nothing was committed, nothing was pushed"
      exit 5
    elif [ "$ns" -ne 0 ]; then
      echo "land-patch: NO-SOURCE GATE DID NOT MEASURE (checker exit $ns) - a run that could not read its input is a stop, not a pass; nothing was committed"
      exit 5
    fi
    echo "NO-SOURCE GATE PASS ${#present[@]} path(s)"
  elif [ "${#staged_paths[@]}" -gt 0 ]; then
    echo "NO-SOURCE GATE SKIP - all ${#staged_paths[@]} path(s) in this commit are deletions, so there is no content to judge"
  fi
else
  echo "land-patch: NO-SOURCE GATE NOT RUN - $NO_SOURCE is not in this repository, so this is not the bridge"
fi

git commit -q -F "$MSG" || { echo "land-patch: commit failed"; exit 2; }
echo "COMMITTED $(git rev-parse HEAD)"
if [ "$SKIP_PUSH" = "0" ]; then
  git push origin HEAD:main || { echo "land-patch: push failed"; exit 4; }
fi
git show --stat --oneline HEAD
