#!/bin/bash
# Rebuilds Resources/vendor/mus2/mus2 from the committed mus2.py + mus2.spec, and records the pyinstaller
# version the build used.
#
# Why this file exists: the shipped binary is COMMITTED in the tree (architecture/delivery.tsv carries
# Resources/vendor/mus2/mus2 at sha256 d57f6e2c..., so a clean machine installs mus2 from the tree and needs no
# pyinstaller at all). What was missing is the rebuild path: nothing in the tree ran pyinstaller, and no record
# said which pyinstaller version produced those bytes. This script is that path and that record.
#
# It never overwrites the committed binary unless asked: it builds into the work dir, prints the pyinstaller
# version and the output sha256, and only copies into the tree with --install.
#
# NOT_RUN: written 2026-12-16; the first Mac run decides it.
#
#   tools/build-mus2-macos.sh <work-dir> <project-root>            # build and print, change nothing
#   tools/build-mus2-macos.sh <work-dir> <project-root> --install  # also copy over the committed binary
#
set -euo pipefail
WORK="${1:?usage: tools/build-mus2-macos.sh <work-dir> <project-root> [--install]}"
ROOT="${2:?usage: tools/build-mus2-macos.sh <work-dir> <project-root> [--install]}"
INSTALL="${3:-}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
ROOT="$(cd "$ROOT" && pwd)"
SRC="$ROOT/Resources/vendor/mus2"
[ -f "$SRC/mus2.spec" ] || { echo "mus2.spec not found in $SRC" >&2; exit 1; }
[ -f "$SRC/mus2.py" ] || { echo "mus2.py not found in $SRC" >&2; exit 1; }
command -v pyinstaller >/dev/null 2>&1 || { echo "pyinstaller is not on PATH (pip3 install pyinstaller)" >&2; exit 1; }
PYI="$(pyinstaller --version)"
echo "pyinstaller $PYI"
echo "inputs: $(shasum -a 256 "$SRC/mus2.py" | cut -d' ' -f1) mus2.py  $(shasum -a 256 "$SRC/mus2.spec" | cut -d' ' -f1) mus2.spec"
( cd "$SRC" && pyinstaller --noconfirm --clean --distpath "$WORK/dist" --workpath "$WORK/build" mus2.spec )
OUT="$WORK/dist/mus2"
[ -f "$OUT" ] || { echo "pyinstaller produced no $OUT" >&2; exit 1; }
echo "output: $(shasum -a 256 "$OUT" | cut -d' ' -f1) ($(wc -c <"$OUT" | tr -d ' ') bytes)"
echo "committed: $(shasum -a 256 "$SRC/mus2" 2>/dev/null | cut -d' ' -f1)"
if [ "$INSTALL" = "--install" ]; then
    cp -f "$OUT" "$SRC/mus2"
    chmod 755 "$SRC/mus2"
    echo "installed: $SRC/mus2"
fi
