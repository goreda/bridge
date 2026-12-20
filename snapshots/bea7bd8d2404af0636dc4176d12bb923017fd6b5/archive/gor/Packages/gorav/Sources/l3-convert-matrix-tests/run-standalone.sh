#!/bin/sh
# Standalone runner for the l3-convert-matrix golden checker. Not a SwiftPM target.
# Lane "reference": ReferenceConverter is a portable MODEL of the pinned L3SampleConverter's observable
# contract (it is not the product converter and no FFmpeg is involved); a pass here is a model pass only.
# Lane "provider": the real pinned converter. It needs L3_PROVIDER=1 plus L3_PROVIDER_FLAGS carrying the
# pinned GorAVFFmpegAdapter and CFFmpeg module/link flags. Without them the provider lane is NOT_RUN (exit 2).
# The golden matrix (default kits/l3-matrix/matrix.json, or $1 / L3_MATRIX) is NOT in this tree: without it
# the result is NOT_RUN (exit 2), never a pass. COMMAND UNVERIFIED: never compiled or run here (static check only:
# the reference lane sources are closed over their own types; the provider lane needs the pinned adapter).
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
matrix=${1:-${L3_MATRIX:-$root/kits/l3-matrix/matrix.json}}
if [ ! -f "$matrix" ]; then
    echo "NOT_RUN: l3 golden matrix not found at $matrix" >&2
    exit 2
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
compiler=${SWIFTC:-swiftc}
if [ "${L3_PROVIDER:-0}" = 1 ]; then
    if [ -z "${L3_PROVIDER_FLAGS:-}" ]; then
        echo "NOT_RUN: provider lane needs L3_PROVIDER_FLAGS (pinned GorAVFFmpegAdapter and CFFmpeg)" >&2
        exit 2
    fi
    # shellcheck disable=SC2086
    "$compiler" -DL3_PROVIDER $L3_PROVIDER_FLAGS \
        "$root/Sources/l3-convert-matrix-tests/main.swift" "$root/Sources/l3-convert-matrix-tests/ReferenceConverter.swift" "$root/Sources/l3-convert-matrix-tests/ProviderRunner.swift" -o "$work/l3"
else
    "$compiler" "$root/Sources/l3-convert-matrix-tests/main.swift" "$root/Sources/l3-convert-matrix-tests/ReferenceConverter.swift" -o "$work/l3"
fi
"$work/l3" "$matrix"
