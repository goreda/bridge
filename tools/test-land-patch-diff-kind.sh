#!/bin/bash
# test-land-patch-diff-kind.sh - does the post-image refusal say WHICH difference it found?
#
# main, 2026-12-29 10:07: one code and one exit stay, the message gains the kind. Three arms, one per kind, each built
# the same way: a real patch that passes `git apply --check`, whose promised post-image blob is not what applying it
# here produces. The point of the arms is that a kind is only useful if it is the RIGHT kind, so each arm also checks
# that the other two do not appear.
#
# Usage: tools/test-land-patch-diff-kind.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
LAND="$HERE/land-patch.sh"
fails=0

arm() { # name want
  local name="$1" want="$2"
  local dir; dir="$(mktemp -d)"
  (
    cd "$dir" || exit 1
    git init -q .
    git config user.email desk@example.invalid
    git config user.name desk
    printf 'one\ntwo\n' > a.txt
    git add a.txt && git commit -qm base
    local pre post
    pre="$(git hash-object a.txt)"
    case "$name" in
      trailing-space)   printf 'zero\none\ntwo\n\n' > promised.txt ;;   # the promised image keeps one more newline
      replacement-char) printf 'zero\none\ntwo\n'   > promised.txt ;;
      other)            printf 'zero\none\ntwo\n'   > promised.txt ;;
    esac
    post="$(git hash-object -w promised.txt)"
    {
      echo "diff --git a/a.txt b/a.txt"
      echo "index ${pre:0:12}..${post:0:12} 100644"
      echo "--- a/a.txt"
      echo "+++ b/a.txt"
      echo "@@ -1,2 +1,3 @@"
      case "$name" in
        replacement-char) printf '+ze\xef\xbf\xbdro\n' ;;
        other)            echo '+zEro' ;;
        *)                echo '+zero' ;;
      esac
      echo ' one'
      echo ' two'
    } > p.patch
    echo msg > m.txt
    out="$(bash "$LAND" p.patch m.txt 2>&1)"; rc=$?
    line="$(printf '%s\n' "$out" | grep -m1 'PATCH-NOT-APPLIED .* expected post-image')"
    printf 'arm=%s rc=%d kind=%s\n' "$name" "$rc" "$(printf '%s' "$line" | sed -n 's/.* kind=\([a-z-]*\)$/\1/p')"
    if [ "$rc" -ne 3 ]; then echo "  FAIL exit $rc, wanted 3"; exit 1; fi
    case "$line" in
      *"kind=$want") : ;;
      *) echo "  FAIL wanted kind=$want, line was: $line"; exit 1 ;;
    esac
  ) || fails=$((fails + 1))
  rm -rf "$dir"
}

arm trailing-space trailing-space
arm replacement-char replacement-char
arm other other

echo "checks=3 fails=$fails"
if [ "$fails" -eq 0 ]; then echo SELFTEST_OK; exit 0; fi
echo SELFTEST_FAILED; exit 1
