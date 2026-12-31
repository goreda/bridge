#!/bin/sh
# The only way an archive leaves this box for another seat.
#
# Measured 2026-12-31: a tar cut by hand for the rig seat carried a live GitHub token in .git/config, and nothing in this
# repository would have caught it - the product-source gate reads content, not git plumbing. The stripper that fixes that
# (tools/strip-archive-credentials.py) was written the same day and then called by nothing, which makes a step that exists
# only in someone's memory. This script is the call: it cannot build an archive without the stripper, and if the stripper
# finds a token it refuses to leave an archive behind at all.
#
# Usage: tools/cut-archive.sh <source-dir> <out.tar.gz>
set -u
src=${1:-}
out=${2:-}
[ -z "$src" ] || [ -z "$out" ] && { echo "CUT_ARCHIVE_USAGE tools/cut-archive.sh <source-dir> <out.tar.gz>"; exit 2; }
[ -d "$src" ] || { echo "CUT_ARCHIVE_REFUSED no such directory: $src"; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp "${TMPDIR:-/tmp}/cut.XXXXXX.tar.gz") || { echo "CUT_ARCHIVE_REFUSED no temp file"; exit 2; }
trap 'rm -f "$tmp"' EXIT INT TERM
tar -czf "$tmp" -C "$(dirname "$src")" "$(basename "$src")" || { echo "CUT_ARCHIVE_REFUSED tar failed"; exit 1; }
# The rc must be the STRIPPER's, not the last command in a pipe (measured 2026-12-31 13:50: the first version piped into
# sed, so a red verdict was reported and the archive was still declared OK - the pipe ate the exit code).
python3 "$here/strip-archive-credentials.py" --tar "$tmp" --out "$out" > "$tmp.log" 2>&1
rc=$?
sed 's/^/  /' "$tmp.log"
if [ $rc -ne 0 ]; then
  rm -f "$out"
  echo "CUT_ARCHIVE_REFUSED the stripper did not pass, so no archive exists at $out"
  exit 1
fi
echo "CUT_ARCHIVE_OK src=$src out=$out bytes=$(wc -c < "$out") sha256=$(sha256sum "$out" | cut -d' ' -f1)"
