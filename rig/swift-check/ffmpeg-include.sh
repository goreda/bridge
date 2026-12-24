#!/usr/bin/env bash
# Stage the ffmpeg include tree the module pass needs, from a tree the caller already has.
#   ./ffmpeg-include.sh <ffmpeg-source-or-dev-dir> <out-dir>
# Prints the directory to pass to `rig/apptarget --ffmpeg`.
#
# Why this is not vendored in this repository: the include tree is 4,771 files and about 78 MB of third-party headers,
# and they are not this repository's to license. Why it is not fetched here with a hash check: the machine this script
# was written on has no route to the network, so a pin written here would be a number nobody verified - the exact
# artifact this rig refuses elsewhere. So the script takes the tree the caller has, verifies its identity by version
# instead of trusting a directory name, stages it with a manifest, and says what the headers are and under what licence.
#
# The version is 59, not 60. ffmpeg 7.1's libavutil is major 59; major 60 is ffmpeg 8.0. Measured 2026-12-24 against
# the release tarballs: ffmpeg-7.1.tar.xz (sha256 40973d44970dbc83ef302b0609f2e74982be2d85916dd2ee7472d30678a7abe6,
# the tarball the gor tree's own Packages/gorav-provider/ffmpeg-provider-source-lock-7.1.json names) carries
# LIBAVUTIL_VERSION_MAJOR 59, and ffmpeg-8.0.tar.xz carries 60. This script previously demanded 60 and called it
# "ffmpeg 7.1", so it refused the exact source the provider is built from. Refusing a major that is not the
# provider's is still the point: the check exists so a different header tree cannot be measured by accident.
set -uo pipefail
SRC=${1:?usage: ffmpeg-include.sh <ffmpeg-source-or-dev-dir> <out-dir>}
OUT=${2:?usage: ffmpeg-include.sh <ffmpeg-source-or-dev-dir> <out-dir>}
WANT_MAJOR=59
fail=0

find_dir() {
  for cand in "$SRC/include" "$SRC"; do
    [ -d "$cand/libavcodec" ] && { echo "$cand"; return 0; }
  done
  return 1
}
INC=$(find_dir) || { echo "ffmpeg-include: no libavcodec under $SRC (looked in $SRC/include and $SRC)" >&2; exit 2; }

VH="$INC/libavutil/version.h"
[ -f "$VH" ] || { echo "ffmpeg-include: no libavutil/version.h under $INC - this is not an ffmpeg include tree" >&2; exit 2; }
MAJOR=$(sed -n 's/^#define LIBAVUTIL_VERSION_MAJOR[[:space:]]*\([0-9]\+\).*/\1/p' "$VH" | head -1)
if [ "$MAJOR" != "$WANT_MAJOR" ]; then
  echo "ffmpeg-include: libavutil major is ${MAJOR:-unknown}, this rig is pinned to $WANT_MAJOR (ffmpeg 7.1)" >&2
  echo "ffmpeg-include: a different major changes the headers the C shim compiles against, so it is refused rather than measured" >&2
  exit 3
fi

mkdir -p "$OUT" || exit 2
for d in "$INC"/libav* "$INC"/libsw*; do
  [ -d "$d" ] || continue
  name=$(basename "$d")
  rm -rf "$OUT/$name"
  cp -R "$d" "$OUT/$name" || fail=1
done
# The include dirs some headers reference relative to their parent.
for f in "$INC"/libav*.h; do [ -f "$f" ] && cp "$f" "$OUT"/ 2>/dev/null; done

TREE_SHA=$(cd "$OUT" && find . -type f -print0 | sort -z | xargs -0 sha256sum 2>/dev/null | sha256sum | cut -d' ' -f1)
{
  echo "# ffmpeg include tree, staged by rig/swift-check/ffmpeg-include.sh"
  echo
  echo "version: ffmpeg 7.1 (libavutil major $MAJOR, read from libavutil/version.h)"
  echo "files: $(find "$OUT" -type f | wc -l)"
  echo "bytes: $(du -sb "$OUT" | cut -f1)"
  echo "tree sha256 (sorted file hashes): $TREE_SHA"
  echo "staged from: $(cd "$INC" && pwd)"
  echo "staged at: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo
  echo "These headers are ffmpeg's, not this repository's: they are LGPL 2.1 or later (see ffmpeg's COPYING and"
  echo "LICENSE.md in the source release). They are staged outside the tree and are not committed here."
} > "$OUT/MANIFEST.txt"

echo "ffmpeg-include: staged $(find "$OUT" -type f | wc -l) files, ffmpeg 7.1, tree sha256 $TREE_SHA"
echo "ffmpeg-include: pass --ffmpeg $OUT"
[ "$fail" -eq 0 ] || { echo "ffmpeg-include: some directories failed to copy" >&2; exit 1; }
