#!/usr/bin/env bash
# vendor.sh: stage a crate set for rig/rustcheck --vendor, and write the manifest the run names.
#
#   rig/rust-check/vendor.sh <engine-tree> <out-dir>
#
# Why a vendor set at all: rustcheck's build is worth what its inputs are worth. A build that resolves
# from crates.io resolves to whatever the registry served that minute, and the same lockfile then names
# two different byte sets on two runs. A vendor directory plus its manifest makes the run's inputs a
# hash, and lets a later run go --offline.
#
# The script refuses rather than guesses:
#   - no Cargo.lock in the tree            -> exit 2 (a build without a lock is not reproducible)
#   - cargo vendor exits non-zero          -> exit 2, with the vendor log kept
#   - out-dir already holds a vendor set   -> exit 2 (remove it yourself; this script does not overwrite)
#   - network absent                       -> exit 2, and says so; it does not fall back to a partial set
#
# It writes <out-dir>/MANIFEST.txt: file count, byte size, tree sha256, the lockfile sha256, the cargo
# version that staged it, and the config snippet rustcheck passes. rustcheck prints that file's sha256
# in its provenance line, so a run and its crate set are never separated.
set -uo pipefail

TREE="${1:-}"; OUT="${2:-}"
if [ -z "$TREE" ] || [ -z "$OUT" ]; then
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
fi
[ -f "$TREE/Cargo.toml" ] || { echo "vendor: no Cargo.toml in $TREE" >&2; exit 2; }
[ -f "$TREE/Cargo.lock" ] || { echo "vendor: no Cargo.lock in $TREE; refusing to vendor an unlocked tree" >&2; exit 2; }
if [ -e "$OUT" ] && [ -n "$(ls -A "$OUT" 2>/dev/null)" ]; then
  echo "vendor: $OUT is not empty; remove it yourself, this script does not overwrite a crate set" >&2
  exit 2
fi
mkdir -p "$OUT" || exit 2

CARGO="${CARGO:-$(command -v cargo || true)}"
[ -n "$CARGO" ] || { echo "vendor: no cargo on PATH; pass CARGO=/path/to/cargo" >&2; exit 2; }

LOG="$(dirname "$OUT")/vendor-$(date -u +%Y%m%dT%H%M%SZ).log"
if ! "$CARGO" vendor --locked --versioned-dirs --manifest-path "$TREE/Cargo.toml" "$OUT" >"$LOG" 2>&1; then
  echo "vendor: cargo vendor failed; log kept at $LOG" >&2
  tail -20 "$LOG" >&2
  exit 2
fi

FILES="$(find "$OUT" -type f ! -name MANIFEST.txt | wc -l)"
BYTES="$(find "$OUT" -type f ! -name MANIFEST.txt -printf '%s\n' | awk '{s+=$1} END {print s+0}')"
TREE_SHA="$(find "$OUT" -type f ! -name MANIFEST.txt -printf '%P\n' | LC_ALL=C sort | while read -r f; do
  printf '%s\0' "$f"; sha256sum "$OUT/$f" | cut -d' ' -f1; done | sha256sum | cut -d' ' -f1)"
LOCK_SHA="$(sha256sum "$TREE/Cargo.lock" | cut -d' ' -f1)"
CARGO_V="$("$CARGO" -V 2>/dev/null)"

{
  echo "# rig/rustcheck vendor manifest"
  echo "files $FILES"
  echo "bytes $BYTES"
  echo "tree_sha256 $TREE_SHA"
  echo "lock_sha256 $LOCK_SHA"
  echo "cargo $CARGO_V"
  echo "staged_at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "# pass to rustcheck as: --vendor $OUT (add --offline to forbid the network)"
} > "$OUT/MANIFEST.txt"

echo "vendor: files=$FILES bytes=$BYTES tree_sha256=$TREE_SHA lock_sha256=$LOCK_SHA"
echo "vendor: manifest at $OUT/MANIFEST.txt"
