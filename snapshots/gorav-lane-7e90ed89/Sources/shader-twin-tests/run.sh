#!/bin/sh
# GLSL twin: byte-compare against the locked fixtures. MSL twin: compile each
# generated .metal with the Apple toolchain (macOS only; prints SKIP elsewhere).
# Any MSL compile error is fixed in VRMSLGenerator's mapping rules, never in a .metal by hand.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
rc=0
(cd "$root" && swift run shader-twin-tests "$here/fixtures") || rc=1
if command -v xcrun >/dev/null 2>&1; then
  out=$(mktemp -d)
  for f in "$here"/msl/*.metal; do
    if xcrun -sdk macosx metal -c "$f" -o "$out/$(basename "$f").air"; then
      echo "MSL compile ok $(basename "$f")"
    else
      echo "MSL compile FAIL $(basename "$f")"; rc=1
    fi
  done
else
  echo "MSL compile SKIP (no xcrun)"
fi
exit $rc
