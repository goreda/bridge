#!/bin/sh
# Apply a patch and prove the tree changed.
#
# Why (2026-12-17 16:51): `git apply` printed nothing, exited 0 and wrote nothing when it was run from the
# package directory - it reported "Skipped patch" only under --verbose. The landing that followed read
# "APPLIED" and shipped no bytes. A patch step is not done when apply exits 0; it is done when the files it
# names have new bytes.
#
# Usage: apply-patch.sh <patch> [--directory <dir>] [<repo-root>]
# Exit: 0 changed, 1 apply refused, 2 apply claimed success but no named file changed (the silent no-op).
set -eu
patch=${1:?patch path required}
shift
dir=""
if [ "${1:-}" = "--directory" ]; then dir=$2; shift 2; fi
root=${1:-.}
cd "$root"
files=$(grep -E '^\+\+\+ b/' "$patch" | sed 's|^+++ b/||' | sort -u)
[ -n "$files" ] || { echo "APPLY_PATCH REFUSED reason=the patch names no target file" >&2; exit 1; }
# The directory needs its separator: "$dir$f" built archive/gorSources/... and hashed nothing, so both sides
# came back empty and equal and a real apply printed NOOP (2026-12-17 17:11).
target() { if [ -n "$dir" ]; then printf '%s/%s' "${dir%/}" "$1"; else printf '%s' "$1"; fi; }
before=$(for f in $files; do printf '%s %s\n' "$f" "$(sha256sum "$(target "$f")" 2>/dev/null | cut -d' ' -f1)"; done)
if [ -n "$dir" ]; then
  git apply -p1 --directory="$dir" "$patch" || { echo "APPLY_PATCH REFUSED reason=git apply declined the patch" >&2; exit 1; }
else
  git apply -p1 "$patch" || { echo "APPLY_PATCH REFUSED reason=git apply declined the patch" >&2; exit 1; }
fi
after=$(for f in $files; do printf '%s %s\n' "$f" "$(sha256sum "$(target "$f")" 2>/dev/null | cut -d' ' -f1)"; done)
if [ "$before" = "$after" ]; then
  echo "APPLY_PATCH NOOP reason=git apply exited 0 and none of the $(echo "$files" | wc -l | tr -d ' ') named file(s) changed bytes; the patch was skipped, not applied" >&2
  exit 2
fi
echo "APPLY_PATCH OK files=$(echo "$files" | wc -l | tr -d ' ')"
for f in $files; do printf '  %s %s\n' "$f" "$(sha256sum "$(target "$f")" | cut -d' ' -f1 | cut -c1-16)"; done
