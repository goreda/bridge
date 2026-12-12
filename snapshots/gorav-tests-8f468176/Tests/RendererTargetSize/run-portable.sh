#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
compiler=${SWIFTC:-swiftc}
for mode in debug release; do
    if [ "$mode" = release ]; then set -- -O; else set --; fi
    "$compiler" "$@" -warnings-as-errors \
        "$root/Sources/GorAVMetalPresenter/core/RendererTargetSize.swift" \
        "$root/Tests/RendererTargetSize/main.swift" -o "$work/test-$mode"
    "$work/test-$mode"
done
