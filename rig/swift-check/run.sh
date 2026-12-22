#!/usr/bin/env bash
# swift-check: run a Swift tree's logic on Linux. Signatures and types are proved here; Apple's
# behaviour is not. No product file name leaves this script's output unless --names is passed.
#
#   run.sh --manifest LIST [--mode parse|typecheck] [--root DIR] [--asm] [--swift-home DIR]
#           [--names N] [--gaps] [--jobs N]
#
# LIST is one repo-relative path per line (blank lines and # comments ignored).
# Modes: parse     - swiftc -parse every file; catches syntax, needs no framework stubs.
#        typecheck - swiftc -emit-module per SwiftPM target, in dependency order, with stubs/
#                    on the include path; catches wrong signature, missing import, wrong type
#                    and wrong argument order, with each file's real neighbours.
# --names N  print up to N diagnostics as file:line:col: text (default: counts only).
# --gaps     print the gap histogram: which stub class is missing, and the top symbols in it.
# --asm additionally builds x265 (assembly on) and x264 (assembly on) and prints their version lines.
# Exit 0 clean, 1 errors, 2 usage/setup.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
MODE=parse; MANIFEST=""; ASM=0; ROOT="$(pwd)"; SWIFT_HOME="${SWIFT_HOME:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04}"
EXTRA=()
SWIFT_URL="https://download.swift.org/swift-6.0.3-release/ubuntu2204/swift-6.0.3-RELEASE/swift-6.0.3-RELEASE-ubuntu22.04.tar.gz"
while [ $# -gt 0 ]; do case "$1" in
  --manifest) MANIFEST="${2:?}"; shift 2;;
  --mode) MODE="${2:?}"; shift 2;;
  --asm) ASM=1; shift;;
  --root) ROOT="${2:?}"; shift 2;;
  --swift-home) SWIFT_HOME="${2:?}"; shift 2;;
  --names) EXTRA+=(--names "${2:?}"); shift 2;;
  --jobs) EXTRA+=(--jobs "${2:?}"); shift 2;;
  --gaps) EXTRA+=(--gaps); shift;;
  --all-files) EXTRA+=(--all-files); shift;;
  --clean) EXTRA+=(--clean); shift;;
  --debug) EXTRA+=(--debug); shift;;
  --per-file) EXTRA+=(--per-file); shift;;
  --continue) EXTRA+=(--continue); shift;;
  --compile-timeout) EXTRA+=(--compile-timeout "${2:?}"); shift 2;;
  *) echo "usage: run.sh --manifest LIST [--mode parse|typecheck] [--root DIR] [--asm] [--swift-home DIR] [--names N] [--gaps] [--jobs N]" >&2; exit 2;;
esac; done
[ -n "$MANIFEST" ] && [ -f "$MANIFEST" ] || { echo "swift-check: --manifest LIST is required" >&2; exit 2; }
SWIFTC="${SWIFTC:-$SWIFT_HOME/usr/bin/swiftc}"
if [ ! -x "$SWIFTC" ]; then
  echo "swift-check: toolchain absent at $SWIFT_HOME; fetching the pinned 6.0.3 (linux x86_64)" >&2
  mkdir -p "$(dirname "$SWIFT_HOME")" || exit 2
  curl -fsSL --retry 3 -o "$SWIFT_HOME.tar.gz" "$SWIFT_URL" || { echo "swift-check: download failed" >&2; exit 2; }
  tar -xzf "$SWIFT_HOME.tar.gz" -C "$(dirname "$SWIFT_HOME")" || exit 2
  rm -f "$SWIFT_HOME.tar.gz"
fi
# A compiler that is still absent after the fetch is a setup failure, not a clean tree. Without this
# line parse mode ran every file through a missing binary, read no ": error:" and exited 0.
if [ ! -x "$SWIFTC" ]; then
  echo "swift-check: no compiler at $SWIFTC after fetch; refusing to report a result" >&2
  exit 2
fi
if [ "$MODE" = typecheck ]; then
  command -v python3 >/dev/null 2>&1 || { echo "swift-check: typecheck needs python3 (stdlib only)" >&2; exit 2; }
  # ONE classifier for both lanes (owner's ask, 2026-12-22): with --per-file the run goes through
  # rig/perfile, the same primary-file attribution the app-target lane uses, so the two lanes cannot
  # report different numbers for the same tree. --app names the source root; it defaults to the app
  # target's directory when there is one, else the manifest's own directory.
  if [[ " ${EXTRA[*]-} " == *" --per-file "* ]]; then
    APP="${SWIFT_CHECK_APP:-}"
    if [ -z "$APP" ]; then
      for cand in "$ROOT/Sources/gor" "$ROOT/Sources" "$ROOT"; do
        [ -d "$cand" ] && { APP="$cand"; break; }
      done
    fi
    BUILD="$HERE/../.swiftcheck"
    if [ ! -d "$BUILD/appmod" ] || [ ! -d "$BUILD/stubmod" ]; then
      echo "swift-check: no module set yet - running the module pass once (stub set + the tree's modules)" >&2
      MP="$(python3 "$HERE/../apptarget" --tree "$ROOT" --module-pass --stub-missing \
              ${SWIFT_CHECK_FFMPEG:+--ffmpeg "$SWIFT_CHECK_FFMPEG"} 2>&1)" ||
        { printf '%s\n' "$MP" >&2; echo "swift-check: module pass failed" >&2; exit 2; }
      printf '%s\n' "$MP" >&2
      # A module the pass had to stub is a hole in the surface: every name it would have exported reads
      # as "cannot find ... in scope" and the lane would call product code a defect. Refuse to measure.
      case "$MP" in
        *stubbed=*) echo "swift-check: refusing to measure - the module pass left modules stubbed: $(printf '%s\n' "$MP" | sed -n 's/.*stubbed=\([^ ]*\).*/\1/p' | head -1)" >&2; exit 2;;
      esac
    fi
    PF=()
    for a in "${EXTRA[@]-}"; do [ "$a" = "--per-file" ] || PF+=("$a"); done
    exec python3 "$HERE/../perfile" --tree "$ROOT" --app "$APP" --stubs "$HERE/stubs" \
      --manifest "$MANIFEST" --stub-modules "$BUILD/stubmod" --modules "$BUILD/appmod" \
      --work "$BUILD" ${PF[@]+"${PF[@]}"}
  fi
  exec python3 "$HERE/swiftcheck.py" --manifest "$MANIFEST" --root "$ROOT" \
    --swift-home "$SWIFT_HOME" "${EXTRA[@]}"
fi
mapfile -t FILES < <(grep -vE '^[[:space:]]*(#|$)' "$MANIFEST")
[ "${#FILES[@]}" -gt 0 ] || { echo "swift-check: manifest is empty" >&2; exit 2; }

# Parse mode's own classification, the same rule as swift-typecheck-gate.sh and as swiftcheck.py's
# error classes: a clean file is a compiler that exited 0 and said nothing at all. Counting only
# ": error:" rows made a progress line, a note or a warning-only run read as errors=0 exit 0, so the
# summary could not tell clean from output nobody looked at. Warnings are counted and named and stay
# green; noise, an unlocated error and a non-zero exit with nothing to explain it are each red.
located='^.+:[0-9]+:[0-9]+: (fatal )?error:([[:space:]]|$)'
warned='^.+:[0-9]+:[0-9]+: warning:([[:space:]]|$)'
unlocated='(^|[[:space:]])(fatal )?error:'

# classify CAPTURE STATUS -> "errors warnings noise unclassified silent", one count each.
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
  "$SWIFTC" -parse "$path" >"$capture" 2>&1 || status=$?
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
[ "$ERRORS" -eq 0 ] && [ "$FAILED" -eq 0 ] && [ "$NOISE" -eq 0 ] && [ "$UNCL" -eq 0 ] && [ "$SILENT" -eq 0 ] && exit 0
exit 1
