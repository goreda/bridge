#!/bin/bash
# Builds gifsicle 1.100 from its pinned source tarball into Resources/vendor/gifsicle/bin/gifsicle.
#
# Why a recipe and not a download: gifsicle publishes source, not macOS binaries (www.lcdf.org/gifsicle), so the
# shipped bytes cannot be fetched from an official release. The manifest row records THIS script's sha256 plus the
# tarball sha256 as the recipe identity, and the output hash only as a losslessness check (class B in
# architecture/vendor-manifest.tsv).
#
# NOT_RUN: written 2026-12-16 from the upstream build instructions; the first Mac run decides it. The tarball
# sha256 below was computed from the official URL on 2026-12-16, and the tarball is 616929 bytes.
#
#   tools/build-gifsicle-macos.sh <work-dir> <project-root>
#
set -euo pipefail
export MACOSX_DEPLOYMENT_TARGET=13.0
URL='https://www.lcdf.org/gifsicle/gifsicle-1.100.tar.gz'
SHA='abc59ee738c8c09d97a5b5e473d00cb43316dbe4af941c4c2840e32ca01df386'
TARBALL='gifsicle-1.100.tar.gz'
WORK="${1:?usage: tools/build-gifsicle-macos.sh <work-dir> <project-root>}"
ROOT="${2:?usage: tools/build-gifsicle-macos.sh <work-dir> <project-root>}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
ROOT="$(cd "$ROOT" && pwd)"
DEST="$ROOT/Resources/vendor/gifsicle/bin"
[ -f "$WORK/$TARBALL" ] || curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "$URL" -o "$WORK/$TARBALL"
echo "$SHA  $WORK/$TARBALL" | shasum -a 256 -c - >/dev/null || { echo "sha256 mismatch for $TARBALL" >&2; exit 1; }
rm -rf "$WORK/gifsicle-1.100"
tar -xzf "$WORK/$TARBALL" -C "$WORK"
cd "$WORK/gifsicle-1.100"
./configure --prefix="$WORK/prefix"
make -j"$(sysctl -n hw.ncpu)"
make install
mkdir -p "$DEST"
cp -f "$WORK/prefix/bin/gifsicle" "$DEST/gifsicle"
chmod 755 "$DEST/gifsicle"
echo "built: $("$DEST/gifsicle" --version | head -1)"
shasum -a 256 "$DEST/gifsicle"
