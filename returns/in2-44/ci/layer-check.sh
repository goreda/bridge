#!/bin/sh
# ci/layer-check.sh - report-only layer check for CI (in2-20, r4 in2-36: parse problem and crash messages).
# Usage: ci/layer-check.sh PACKAGE_SWIFT LAYER_MAP_MD
# Runs layer_check.py (same directory, or LAYER_CHECK_PY) with --report-only
# on the tree that holds PACKAGE_SWIFT. Prints the FAIL and WARN lists and the
# SUMMARY line.
# Exit codes:
#   0  the check ran; FAIL lines (if any) are only reported, never fatal
#   2  the check itself could not run or crashed: an input is missing, python3
#      or layer_check.py is missing, layer_check.py exited non-zero (r4: exit 2 =
#      empty or incomplete Package.swift parse, exit 3 = crash; it never exits
#      non-zero in --report-only otherwise), or it printed no SUMMARY line.
# It never exits 1. POSIX sh, no bashisms. No workflow file is touched.
PKG=$1
MAP=$2
HERE=$(cd "$(dirname "$0")" && pwd)
PY=${LAYER_CHECK_PY:-$HERE/layer_check.py}

die() { echo "layer-check: $1" >&2; exit 2; }

[ $# -eq 2 ] || die "usage: layer-check.sh PACKAGE_SWIFT LAYER_MAP_MD"
[ -f "$PKG" ] || die "missing input: Package.swift not found: $PKG"
[ -f "$MAP" ] || die "missing input: layer map not found: $MAP"
[ -f "$PY" ] || die "missing layer_check.py: $PY"
command -v python3 >/dev/null 2>&1 || die "python3 not found"

ROOT=$(cd "$(dirname "$PKG")" && pwd)
OUT=$(mktemp "${TMPDIR:-/tmp}/layer-check.XXXXXX") || die "cannot create a temp file"
trap 'rm -f "$OUT"' EXIT

python3 "$PY" "$ROOT" --package "$PKG" --layer-map "$MAP" --report-only >"$OUT" 2>"$OUT.err"
RC=$?
if [ $RC -ne 0 ]; then
  if [ $RC -eq 2 ] && grep -q '^PARSE-PROBLEM' "$OUT"; then
    # r4 (in2-36, F2): the Package.swift read was empty or incomplete; a green result would mean nothing.
    echo "layer-check: Package.swift parse gave nothing usable (exit 2):" >&2
    grep '^WARN ' "$OUT" >&2
  else
    # exit 3 is a crash of layer_check.py (r4, F9); any other non-zero is treated the same way.
    echo "layer-check: layer_check.py crashed (exit $RC):" >&2
  fi
  cat "$OUT.err" >&2
  rm -f "$OUT.err"
  exit 2
fi
rm -f "$OUT.err"
grep -q '^SUMMARY ' "$OUT" || die "layer_check.py printed no SUMMARY line"

echo "layer-check (report-only): $PKG with $MAP"
echo "--- FAIL list"
grep '^FAIL ' "$OUT" || echo "(none)"
echo "--- WARN list"
grep '^WARN ' "$OUT" || echo "(none)"
echo "--- summary"
grep '^SUMMARY ' "$OUT"
exit 0
