#!/usr/bin/env bash
# bootstrap.sh: one command on any box with a network - install the pinned Swift and prove it runs.
#   ./bootstrap.sh [--prefix DIR]
# Installs swift 6.0.3 for Ubuntu 22.04 x86_64 into DIR (default ~/.swift-check) and prints the
# toolchain path plus its version. Nothing else is installed; no root is needed.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${SWIFT_CHECK_HOME:-$HOME/.swift-check}"
[ "${1:-}" = "--prefix" ] && { PREFIX="${2:?}"; shift 2; }
V=6.0.3
DIR="$PREFIX/swift-$V-RELEASE-ubuntu22.04"
URL="https://download.swift.org/swift-$V-release/ubuntu2204/swift-$V-RELEASE/swift-$V-RELEASE-ubuntu22.04.tar.gz"
if [ ! -x "$DIR/usr/bin/swiftc" ]; then
  mkdir -p "$PREFIX" || exit 2
  echo "bootstrap: fetching swift $V into $PREFIX" >&2
  curl -fsSL --retry 3 -o "$PREFIX/swift-$V.tar.gz" "$URL" || { echo "bootstrap: download failed" >&2; exit 2; }
  tar -xzf "$PREFIX/swift-$V.tar.gz" -C "$PREFIX" || exit 2
  rm -f "$PREFIX/swift-$V.tar.gz"
fi
echo "bootstrap: SWIFT_HOME=$DIR"
"$DIR/usr/bin/swiftc" --version | head -2
echo "bootstrap: next: SWIFT_HOME=$DIR $HERE/run.sh --manifest LIST --root TREE"
