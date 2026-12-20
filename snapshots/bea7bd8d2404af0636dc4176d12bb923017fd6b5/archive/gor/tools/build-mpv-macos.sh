#!/bin/bash
# REBUILD PATH, NOT THE SHIPPED BINARY.
#
# Builds mpv 0.41.0 from pinned source against the FFmpeg 7.1 provider that is already committed in this repo
# (Packages/gorav-provider/ffmpeg-7.1.tar.xz, sha256 40973d44...), so the whole closure is our own build and no
# /opt/homebrew/Cellar edge can appear.
#
# THE LIMIT, and it is the owner's rule (A/V sync never breaks): what this script produces NEVER replaces
# Resources/vendor/mpv/bin/mpv. It is a rebuild path, not an install path, and it writes nothing into the tree.
# Replacing the shipped binary needs, in this order: a Mac build receipt from this script, then evidence from real
# playback that A/V sync and crop behaviour are unchanged. Until that evidence exists the manifest row says
# "rebuild path, not shipped binary" and the shipped bytes stay the ones the owner's machine has.
#
# NOT_RUN: written 2026-12-16 from the upstream build instructions and the committed provider recipe; the first Mac
# run decides it. Open unknowns, named rather than hidden: the provider is built static here, so mpv links it
# statically (no dylib closure to relocate) - if waf insists on shared libs the configure step says so; and
# libplacebo is not built by this script, so a build that needs it fails at configure instead of guessing.
#
# Pinned inputs (tarball hash computed 2026-12-16 from the official tag archive):
#   https://github.com/mpv-player/mpv/archive/refs/tags/v0.41.0.tar.gz
#   7262018 bytes, sha256 ee21092a5ee427353392360929dc64645c54479aefdb5babc5cfbb5fad626209
#
#   tools/build-mpv-macos.sh <work-dir> <project-root>
#
set -euo pipefail
export MACOSX_DEPLOYMENT_TARGET=13.0
URL='https://github.com/mpv-player/mpv/archive/refs/tags/v0.41.0.tar.gz'
SHA='ee21092a5ee427353392360929dc64645c54479aefdb5babc5cfbb5fad626209'
TARBALL='mpv-0.41.0.tar.gz'
FF_TARBALL='ffmpeg-7.1.tar.xz'
FF_SHA='40973d44970dbc83ef302b0609f2e74982be2d85916dd2ee7472d30678a7abe6'
WORK="${1:?usage: tools/build-mpv-macos.sh <work-dir> <project-root>}"
ROOT="${2:?usage: tools/build-mpv-macos.sh <work-dir> <project-root>}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
ROOT="$(cd "$ROOT" && pwd)"
PROV="$ROOT/Packages/gorav-provider"
[ -f "$PROV/$FF_TARBALL" ] || { echo "committed provider tarball missing: $PROV/$FF_TARBALL" >&2; exit 1; }
[ -f "$PROV/ffmpeg-7.1-flags.txt" ] || { echo "provider flags missing: $PROV/ffmpeg-7.1-flags.txt" >&2; exit 1; }
echo "$FF_SHA  $PROV/$FF_TARBALL" | shasum -a 256 -c - >/dev/null || { echo "provider tarball sha256 mismatch" >&2; exit 1; }

echo "== stage 1: FFmpeg 7.1 provider (static, committed tarball, committed flags)"
rm -rf "$WORK/ffmpeg-7.1" "$WORK/ffprefix"
tar -xJf "$PROV/$FF_TARBALL" -C "$WORK"
FFFLAGS="$(sed -n 's/^\.\/configure //p' "$PROV/ffmpeg-7.1-flags.txt" | head -1)"
[ -n "$FFFLAGS" ] || { echo "no ./configure line in ffmpeg-7.1-flags.txt" >&2; exit 1; }
FFFLAGS="$(printf '%s' "$FFFLAGS" | sed "s#--prefix=[^ ]*#--prefix=$WORK/ffprefix#")"
( cd "$WORK/ffmpeg-7.1" && ./configure $FFFLAGS --enable-static --disable-shared && make -j"$(sysctl -n hw.ncpu)" && make install )

echo "== stage 2: mpv 0.41.0 from the pinned tag archive"
[ -f "$WORK/$TARBALL" ] || curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "$URL" -o "$WORK/$TARBALL"
echo "$SHA  $WORK/$TARBALL" | shasum -a 256 -c - >/dev/null || { echo "sha256 mismatch for $TARBALL" >&2; exit 1; }
rm -rf "$WORK/mpv-0.41.0"
tar -xzf "$WORK/$TARBALL" -C "$WORK"
cd "$WORK/mpv-0.41.0"
export PKG_CONFIG_PATH="$WORK/ffprefix/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
./waf configure --prefix="$WORK/mpvprefix" --enable-lgpl --disable-x11 --disable-wayland --disable-caca --disable-jack --disable-pulse --disable-alsa
./waf build -j"$(sysctl -n hw.ncpu)"
./waf install

BIN="$WORK/mpvprefix/bin/mpv"
[ -x "$BIN" ] || { echo "no mpv binary at $BIN" >&2; exit 1; }
echo "== result (nothing written into the tree)"
echo "mpv: $(shasum -a 256 "$BIN" | cut -d' ' -f1) ($(wc -c <"$BIN" | tr -d ' ') bytes) at $BIN"
echo "shipped: $(shasum -a 256 "$ROOT/Resources/vendor/mpv/bin/mpv" 2>/dev/null | cut -d' ' -f1)"
echo "otool edges:"
otool -L "$BIN" | sed -n '2,$p' | sed 's/^/  /'
echo "REBUILD PATH, NOT THE SHIPPED BINARY: replacing Resources/vendor/mpv/bin/mpv needs a Mac build receipt from this"
echo "script and then real-playback evidence that A/V sync and crop behaviour are unchanged. Neither exists yet."
