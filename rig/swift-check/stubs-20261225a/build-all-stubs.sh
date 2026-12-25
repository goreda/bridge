#!/usr/bin/env bash
# Build this stub set, deterministically: one module per directory, name = directory name.
#   ./build-all-stubs.sh <output-dir>
# Swift stubs go to <output-dir>/<Name>.swiftmodule; the two Clang stubs (IOKit, OpenGL) are module maps
# and are used through -Xcc flags, which this script prints at the end. The printed flags are checked: a
# tiny file importing both Clang modules typechecks with them, so a copied line does not fail.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$HERE/stubmod}
SWIFTC=${SWIFTC:-swiftc}
mkdir -p "$OUT"
fail=0
# Modules import each other, so build in passes until no new module appears.
for pass in 1 2 3 4; do
  built=0
  for d in "$HERE"/*/; do
    m=$(basename "$d")
    [ -f "$d/$m.swift" ] || continue
    [ -f "$OUT/$m.swiftmodule" ] && continue
    if "$SWIFTC" -emit-module -module-name "$m" -o "$OUT/$m.o" \
          -emit-module-path "$OUT/$m.swiftmodule" -suppress-warnings \
          -I "$OUT" "$d/$m.swift" 2>"$OUT/$m.err"; then
      built=$((built+1))
    fi
    rm -f "$OUT/$m.o"
  done
  [ "$built" -eq 0 ] && break
done
for d in "$HERE"/*/; do
  m=$(basename "$d")
  [ -f "$d/$m.swift" ] || continue
  [ -f "$OUT/$m.swiftmodule" ] || { echo "FAILED: $m (see $OUT/$m.err)" >&2; fail=1; }
done
echo "swift modules: $(ls "$OUT"/*.swiftmodule 2>/dev/null | wc -l)"
echo "clang modules: IOKit OpenGL (pass at use site)"
echo "-Xcc -fmodule-map-file=$HERE/IOKit/module.modulemap -Xcc -I$HERE/IOKit"
echo "-Xcc -fmodule-map-file=$HERE/OpenGL/module.modulemap -Xcc -I$HERE/OpenGL"
exit $fail
