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
# A patch's own index lines are the post-image it promises. `git apply` can print "Skipped patch" and exit 0
# while changing nothing - measured on gor-photon-settle-family-rho at 0c8de563, where the paths were
# root-relative and the tree carried them one directory down. A zero exit is not evidence; the blob is.
#
# A PURE RENAME carries no index line at all: `similarity index 100%`, `rename from`, `rename to`, and nothing else.
# Reading only index lines refused every pure rename as "the patch carries no index lines" - measured on
# packets/dia-20261225-0801, check `a-pure-move-lands`, rc=2. So renames are read too, and their post-image is the
# destination existing while the source is gone, with the blob unchanged when the similarity is 100%.
# WHY THE MESSAGE NAMES THE KIND (main, 2026-12-29 10:07). One code, one exit: the script does not need to tell these
# apart, a person does. This check caught a real class today - a read surface that appends a trailing newline to the
# text it returns - and every firing cost a fresh investigation, because the refusal said only that two digests differ.
# So the refusal now says which of three it was. The code stays PATCH-NOT-APPLIED and the exit stays 3.
#
#   trailing-space     the file and the promised post-image are equal once trailing whitespace is stripped from every
#                      line. A carrier that appends a newline at end of file produces exactly this.
#   replacement-char   the file carries U+FFFD (EF BF BD): the character a decoder writes over bytes that are not valid
#                      UTF-8. For a binary that is the file dying; for text it is the carrier editing the bytes.
#   other              neither. The digests are all this message can honestly say.
diff_kind() {
  _path="$1"; _post="$2"
  if LC_ALL=C grep -qaU $'\xef\xbf\xbd' "$_path" 2>/dev/null; then
    echo "replacement-char"; return
  fi
  if git cat-file -e "$_post" 2>/dev/null; then
    if [ "$(git cat-file blob "$_post" | sed -e 's/[[:space:]]*$//')" = "$(sed -e 's/[[:space:]]*$//' "$_path")" ]; then
      echo "trailing-space"; return
    fi
  fi
  echo "other"
}

targets="$(awk '
  /^diff --git / { path = $4; sub(/^b\//, "", path); kind = "existing"; newfile = 0; deleted = 0; renamed = 0 }
  /^new file mode/ { newfile = 1 }
  /^deleted file mode/ { deleted = 1 }
  /^similarity index / { sim = $3 }
  /^rename from / { from = $0; sub(/^rename from /, "", from); renamed = 1 }
  /^rename to / { to = $0; sub(/^rename to /, "", to); print to "\t-\trenamed\t" from "\t" sim; renamed = 0; from = ""; sim = "" }
  /^index [0-9a-f]+\.\./ {
    if (renamed) next
    split($2, a, "\\.\\."); post = a[2]
    print path "\t" post "\t" (newfile ? "new" : (deleted ? "deleted" : "existing")) "\t-\t-"; newfile = 0; deleted = 0
  }' "$PATCH")"
if [ -z "$targets" ]; then
  echo "land-patch: the patch carries no index lines and no rename pair, so the post-image cannot be verified. Refusing."
  exit 2
fi
# The pre-image of a renamed source has to be read before apply: after it, the source is gone.
preblobs=""
while IFS="$(printf '\t')" read -r path post kind from sim; do
  [ "$kind" = "renamed" ] || continue
  if [ -f "$from" ]; then preblobs="$preblobs$from\t$(git hash-object "$from")\n"; fi
done <<EOF
$targets
EOF
git apply "$PATCH" || { echo "land-patch: git apply failed"; exit 2; }
while IFS="$(printf '\t')" read -r path post kind from sim; do
  [ -n "$path" ] || continue
  if [ "$kind" = "deleted" ]; then
    if [ -f "$path" ]; then
      echo "PATCH-NOT-DELETED $path - the patch deletes it and the file is still there"
      echo "land-patch: refusing. Nothing is committed."
      exit 3
    fi
    continue
  fi
  if [ "$kind" = "renamed" ]; then
    if [ -f "$from" ]; then
      echo "PATCH-NOT-RENAMED $from - the patch renames it to $path and the source is still there"
      echo "land-patch: refusing. Nothing is committed."
      exit 3
    fi
    if [ ! -f "$path" ]; then
      echo "PATCH-NOT-APPLIED $path - the rename's destination does not exist after apply"
      exit 3
    fi
    if [ "${sim%\%}" = "100" ]; then
      want="$(printf "$preblobs" | awk -F'\t' -v f="$from" '$1==f {print $2; exit}')"
      got="$(git hash-object "$path")"
      if [ -n "$want" ] && [ "$got" != "$want" ]; then
        echo "PATCH-RENAME-CHANGED $path similarity is 100% and the blob moved from $want to $got"
        echo "land-patch: refusing. Nothing is committed."
        exit 3
      fi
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
    echo "PATCH-NOT-APPLIED $path expected post-image $post got $got kind=$(diff_kind "$path" "$post")"
    echo "land-patch: git apply exited zero but the file is not the post-image the patch names. Nothing is committed."
    exit 3
  fi
done <<EOF
$targets
EOF
echo "PATCH-POSTIMAGE-OK $(printf '%s' "$targets" | grep -c . ) file(s) match their post-images"
git add -A || { echo "land-patch: git add -A failed"; exit 2; }

# Step 3 compares what the patch carries against what the commit carries. Counting lines was the wrong instrument:
# a rename the staged side reports as add+delete reads as three paths where the patch reads two, and the statistic
# then refuses a landing that is exactly right - measured on packets/dia-20261225-0801, check
# `a-move-lands-when-the-staged-side-cannot-see-the-rename`, STAT-MISMATCH expected=2 files +1 -0 actual=3 files +9 -8.
# The comparison is a set of (path, kind) pairs, with git's rename detection on, so both sides speak the same
# vocabulary: A added, M modified, D deleted, R renamed (path = destination).
expected="$(printf '%s\n' "$targets" | awk -F'\t' 'NF>=3 {k=($3=="new"?"A":($3=="deleted"?"D":($3=="renamed"?"R":"M"))); print k "\t" $1}' | sort)"
actual="$(git diff --cached --name-status -M | awk -F'\t' '{s=substr($1,1,1); if (s=="R") print "R\t" $3; else print s "\t" $2}' | sort)"
if [ "$expected" != "$actual" ]; then
  echo "STAT-MISMATCH the patch carries $(printf '%s' "$expected" | grep -c .) path(s), the commit carries $(printf '%s' "$actual" | grep -c .)"
  diff <(printf '%s\n' "$expected") <(printf '%s\n' "$actual") | sed -n '1,12p' | sed 's/^/  /'
  echo "land-patch: not committing. The staged tree is left as it is; nothing was pushed."
  exit 3
fi
echo "STAT-OK $(printf '%s' "$actual" | grep -c .) path(s) agree with the patch"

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
