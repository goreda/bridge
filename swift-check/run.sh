#!/usr/bin/env bash
# swift-check: run a Swift tree's logic on Linux. Signatures and types are proved here; Apple's
# behaviour is not. No product file name leaves this script's output: counts and classes only.
#
#   run.sh --manifest LIST [--mode parse|typecheck] [--asm] [--swift-home DIR]
#
# LIST is one repo-relative path per line (blank lines and # comments ignored).
# Modes: parse     - swiftc -parse every file; catches syntax, needs no framework stubs.
#        typecheck - swiftc -typecheck with stubs/ on the include path; catches wrong signature,
#                    missing import, wrong type, wrong argument order.
# --asm additionally builds x265 (assembly on) and x264 (assembly on) and prints their version lines.
# Exit 0 clean, 1 errors, 2 usage/setup.
#
# What counts as clean is the same rule as swift-typecheck-gate.sh: a clean run is a compiler that
# exited 0 and said nothing at all. Counting only ": error:" rows made a progress line, a note or a
# warning-only run read as errors=0 exit 0, so the summary could not tell clean from unnoticed output.
# Warnings are counted and named and stay green; noise, an unlocated error and a non-zero exit with
# nothing to explain it are each counted and each red.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
MODE=parse; MANIFEST=""; ASM=0; ROOT="$(pwd)"; SWIFT_HOME="${SWIFT_HOME:-$HOME/.swift-check/swift-5.9.2-RELEASE-ubuntu22.04}"
SWIFT_URL="https://download.swift.org/swift-5.9.2-release/ubuntu2204/swift-5.9.2-RELEASE/swift-5.9.2-RELEASE-ubuntu22.04.tar.gz"
while [ $# -gt 0 ]; do case "$1" in
  --manifest) MANIFEST="${2:?}"; shift 2;;
  --mode) MODE="${2:?}"; shift 2;;
  --asm) ASM=1; shift;;
  --root) ROOT="${2:?}"; shift 2;;
  --swift-home) SWIFT_HOME="${2:?}"; shift 2;;
  *) echo "usage: run.sh --manifest LIST [--mode parse|typecheck] [--asm] [--swift-home DIR]" >&2; exit 2;;
esac; done
[ -n "$MANIFEST" ] && [ -f "$MANIFEST" ] || { echo "swift-check: --manifest LIST is required" >&2; exit 2; }
SWIFTC="${SWIFTC:-$SWIFT_HOME/usr/bin/swiftc}"
if [ ! -x "$SWIFTC" ]; then
  echo "swift-check: toolchain absent at $SWIFT_HOME; fetching the pinned 5.9.2 (linux x86_64)" >&2
  mkdir -p "$(dirname "$SWIFT_HOME")" || exit 2
  curl -fsSL --retry 3 -o "$SWIFT_HOME.tar.gz" "$SWIFT_URL" || { echo "swift-check: download failed" >&2; exit 2; }
  tar -xzf "$SWIFT_HOME.tar.gz" -C "$(dirname "$SWIFT_HOME")" || exit 2
  rm -f "$SWIFT_HOME.tar.gz"
fi
# A compiler that is still absent after the fetch is a setup failure, not a clean tree: without this
# line every file ran through a missing binary, read no error row and the summary said clean.
if [ ! -x "$SWIFTC" ]; then
  echo "swift-check: no compiler at $SWIFTC after fetch; refusing to report a result" >&2
  exit 2
fi
mapfile -t FILES < <(grep -vE '^[[:space:]]*(#|$)' "$MANIFEST")
[ "${#FILES[@]}" -gt 0 ] || { echo "swift-check: manifest is empty" >&2; exit 2; }

located='^.+:[0-9]+:[0-9]+: (fatal )?error:([[:space:]]|$)'
warned='^.+:[0-9]+:[0-9]+: warning:([[:space:]]|$)'
unlocated='(^|[[:space:]])(fatal )?error:'

# classify CAPTURE STATUS -> "errors warnings noise unclassified silent", one count each.
# The order is the gate's: a located error wins, then an unlocated one, then a non-zero exit with no
# diagnostic, then warnings (green), then any remaining output as noise (red), then nothing at all.
classify() {
  local capture=$1 status=$2 e w noise uncl silent
  e=$(grep -cE "$located" -- "$capture")
  w=0; noise=0; uncl=0; silent=0
  if [ "$e" -eq 0 ] && grep -qE "$unlocated" -- "$capture"; then uncl=1; fi
  if [ "$e" -eq 0 ] && [ "$uncl" -eq 0 ] && [ "$status" -ne 0 ]; then silent=1; fi
  if [ "$e" -eq 0 ] && [ "$uncl" -eq 0 ] && [ "$silent" -eq 0 ]; then
    w=$(grep -cE "$warned" -- "$capture")
    if [ "$w" -eq 0 ] && [ -s "$capture" ]; then noise=1; fi
  fi
  printf '%s %s %s %s %s\n' "$e" "$w" "$noise" "$uncl" "$silent"
}

capture=$(mktemp) || exit 2
trap 'rm -f -- "$capture"' EXIT
ERRORS=0; WARNS=0; NOISE=0; UNCL=0; SILENT=0; FAILED=0; FIRST=(); NOISECLASS=()
for f in "${FILES[@]}"; do
  path="$f"; [ -f "$path" ] || path="$ROOT/$f"
  [ -f "$path" ] || { FAILED=$((FAILED+1)); continue; }
  status=0
  if [ "$MODE" = typecheck ]; then
    "$SWIFTC" -typecheck -I "$HERE/stubs" "$path" >"$capture" 2>&1 || status=$?
  else
    "$SWIFTC" -parse "$path" >"$capture" 2>&1 || status=$?
  fi
  read -r e w noise uncl silent <<<"$(classify "$capture" "$status")"
  ERRORS=$((ERRORS+e)); WARNS=$((WARNS+w)); NOISE=$((NOISE+noise)); UNCL=$((UNCL+uncl)); SILENT=$((SILENT+silent))
  if [ "$e" -gt 0 ] && [ "${#FIRST[@]}" -lt 5 ]; then
    FIRST+=("$(grep -E "$located" -- "$capture" | head -1 | sed 's/.*error: //' | cut -c1-90)")
  fi
  if [ "$noise" -gt 0 ] && [ "${#NOISECLASS[@]}" -lt 2 ]; then
    NOISECLASS+=("$(head -1 -- "$capture" | cut -c1-90)")
  fi
done
echo "swift-check: mode=$MODE files=${#FILES[@]} missing=$FAILED errors=$ERRORS warnings=$WARNS noise=$NOISE unclassified=$UNCL silent=$SILENT"
i=0; for e in "${FIRST[@]:-}"; do [ -n "$e" ] && { i=$((i+1)); echo "swift-check:   first-error-$i class: $e"; }; done
i=0; for e in "${NOISECLASS[@]:-}"; do [ -n "$e" ] && { i=$((i+1)); echo "swift-check:   first-noise-$i class: $e"; }; done

if [ "$ASM" = 1 ]; then
  for v in x265 x264; do
    if [ -x "$HERE/tools/$v" ]; then echo "swift-check: $v: $("$HERE/tools/$v" --version 2>/dev/null | head -1)"; fi
  done
fi
if [ "$ERRORS" -eq 0 ] && [ "$FAILED" -eq 0 ] && [ "$NOISE" -eq 0 ] && [ "$UNCL" -eq 0 ] && [ "$SILENT" -eq 0 ]; then
  exit 0
fi
exit 1
