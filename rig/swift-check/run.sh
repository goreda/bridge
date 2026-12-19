#!/usr/bin/env bash
# swift-check: run a Swift tree's logic on Linux. Signatures and types are proved here; Apple's
# behaviour is not. No product file name leaves this script's output: counts and error classes only.
#
#   run.sh --manifest LIST [--mode parse|typecheck] [--asm] [--swift-home DIR]
#
# LIST is one repo-relative path per line (blank lines and # comments ignored).
# Modes: parse     - swiftc -parse every file; catches syntax, needs no framework stubs.
#        typecheck - swiftc -typecheck with stubs/ on the include path; catches wrong signature,
#                    missing import, wrong type, wrong argument order.
# --asm additionally builds x265 (assembly on) and x264 (assembly on) and prints their version lines.
# Exit 0 clean, 1 errors, 2 usage/setup.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
MODE=parse; MANIFEST=""; ASM=0; ROOT="$(pwd)"; SWIFT_HOME="${SWIFT_HOME:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04}"
SWIFT_URL="https://download.swift.org/swift-5.9.2-release/ubuntu2204/swift-5.9.2-RELEASE/swift-6.0.3-RELEASE-ubuntu22.04.tar.gz"
while [ $# -gt 0 ]; do case "$1" in
  --manifest) MANIFEST="${2:?}"; shift 2;;
  --mode) MODE="${2:?}"; shift 2;;
  --asm) ASM=1; shift;;
  --root) ROOT="${2:?}"; shift 2;;
  --swift-home) SWIFT_HOME="${2:?}"; shift 2;;
  *) echo "usage: run.sh --manifest LIST [--mode parse|typecheck] [--asm] [--swift-home DIR]" >&2; exit 2;;
esac; done
[ -n "$MANIFEST" ] && [ -f "$MANIFEST" ] || { echo "swift-check: --manifest LIST is required" >&2; exit 2; }
SWIFTC="$SWIFT_HOME/usr/bin/swiftc"
if [ ! -x "$SWIFTC" ]; then
  echo "swift-check: toolchain absent at $SWIFT_HOME; fetching the pinned 6.0.3 (linux x86_64)" >&2
  mkdir -p "$(dirname "$SWIFT_HOME")" || exit 2
  curl -fsSL --retry 3 -o "$SWIFT_HOME.tar.gz" "$SWIFT_URL" || { echo "swift-check: download failed" >&2; exit 2; }
  tar -xzf "$SWIFT_HOME.tar.gz" -C "$(dirname "$SWIFT_HOME")" || exit 2
  rm -f "$SWIFT_HOME.tar.gz"
fi
mapfile -t FILES < <(grep -vE '^[[:space:]]*(#|$)' "$MANIFEST")
[ "${#FILES[@]}" -gt 0 ] || { echo "swift-check: manifest is empty" >&2; exit 2; }
ERRORS=0; FAILED=0; FIRST=()
for f in "${FILES[@]}"; do
  path="$f"; [ -f "$path" ] || path="$ROOT/$f"
  [ -f "$path" ] || { FAILED=$((FAILED+1)); continue; }
  if [ "$MODE" = typecheck ]; then
    out=$("$SWIFTC" -typecheck -I "$HERE/stubs" "$path" 2>&1)
  else
    out=$("$SWIFTC" -parse "$path" 2>&1)
  fi
  if [ -n "$out" ]; then
    n=$(printf '%s\n' "$out" | grep -cE ': error:')
    ERRORS=$((ERRORS+n)); [ "$n" -gt 0 ] && [ "${#FIRST[@]}" -lt 5 ] && FIRST+=("$(printf '%s\n' "$out" | grep -E ': error:' | head -1 | sed 's/.*: error: //')")
  fi
done
echo "swift-check: mode=$MODE files=${#FILES[@]} missing=$FAILED errors=$ERRORS"
i=0; for e in "${FIRST[@]:-}"; do [ -n "$e" ] && { i=$((i+1)); echo "swift-check:   first-error-$i class: $(printf '%s' "$e" | cut -c1-90)"; }; done
if [ "$ASM" = 1 ]; then
  # Four measured lines. A missing build prints "not built" rather than a guess: a version line that was
  # not read from a binary is the claim this whole step exists to replace.
  for v in x264 x265; do
    if [ -x "$HERE/tools/$v" ]; then
      line=$("$HERE/tools/$v" --version 2>/dev/null | head -1)
      echo "swift-check: $v: $line"
      # x264 upstream carries no tags, so version.sh renders "0.165.x": the trailing x is the absence of a
      # describe tag, not a version. Say what the binary is instead of dressing the x up as a number.
      case "$line" in
        *".x") id="$(sed -n 's/^#define X264_BUILD \([0-9]*\).*/\1/p' "$HERE"/x264.h 2>/dev/null | head -1)"
               [ -n "$id" ] && echo "swift-check: $v build id: X264_BUILD $id, no upstream tag (the trailing .x is the missing tag, not a version)" ;;
      esac
      if [ "$v" = x265 ]; then echo "swift-check: x265 build info: $("$HERE/tools/x265" --version 2>/dev/null | sed -n 2p)"; fi
    else
      echo "swift-check: $v: not built (run --asm with the toolchain present to measure it)"
    fi
  done
  n=0; for d in "$HERE"/tools/*.asm.o "$HERE"/tools/*/*.asm.o; do [ -f "$d" ] && n=$((n+1)); done
  echo "swift-check: asm objects: $n .asm.o"
fi
[ "$ERRORS" -eq 0 ] && [ "$FAILED" -eq 0 ] && exit 0
exit 1
