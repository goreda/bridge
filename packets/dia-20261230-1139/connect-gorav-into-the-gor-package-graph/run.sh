#!/bin/bash
# Measure the app package graph at the pinned base. A package graph is read from Package.swift, not from a directory
# listing: a target that exists and is not referenced is not in the graph.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
repo="${INSTINCT_REPO:-/home/sandbox/work/instinct}"
base="${PACKAGE_GRAPH_BASE:-fb87da3a969d35b6502c06c6101f0e4c17834259}"
pkg=archive/gor/Package.swift
bytes=$(git -C "$repo" cat-file -s "$base:$pkg" 2>/dev/null || echo 0)
deps=$(git -C "$repo" show "$base:$pkg" 2>/dev/null | grep -c '\.package(' || true)
gorav=$(git -C "$repo" show "$base:$pkg" 2>/dev/null | grep -ci 'gorav' || true)
calls=$(git -C "$repo" grep -c -I -E 'GorAVSubtitles|import GorAV' "$base" -- archive/gor/Sources/gor 2>/dev/null | wc -l || true)
echo "package=$pkg bytes=$bytes dependencies=$deps gorav_in_package=$gorav files_calling_gorav=$calls"
if [ "$gorav" -gt 0 ] && [ "$calls" -gt 0 ]; then
    echo "PACKAGE_GRAPH_OK gorav_in_graph=yes call_site=$calls build=not_run_by_this_packet reason=no_toolchain_in_the_desk"
    exit 0
fi
echo "PACKAGE_GRAPH_RED gorav_in_graph=no call_site=$calls build=not_run - this is the state the card was cut in"
exit 1
