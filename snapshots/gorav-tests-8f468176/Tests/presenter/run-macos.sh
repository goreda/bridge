#!/bin/sh
# Standalone macOS-only runner for Tests/presenter/EmbeddingGeometryTests.swift. Not a new SwiftPM target.
# Exercises the real MetalPresenterView (AppKit, QuartzCore, Metal). No mock NSView.
# COMMAND UNVERIFIED: never compiled or run (no Mac, no swiftc here). Off macOS: explicit SKIP, exit 2 = NOT_RUN.
# How it reaches the type: the test source has no import of the module, so a staged copy gets exactly one
# added first line `import GorAVMetalPresenter` (every other byte unchanged; the copy is hashed and compared
# below). Everything the test uses (init(frame:), onResize, metalLayer, layout, viewDidChangeBackingProperties)
# is public API of the existing GorAVMetalPresenter library target, built with swift build --target.
# Objects are taken from the module build directories under the real --show-bin-path, not by a guessed path.
set -eu
if [ "$(uname -s)" != Darwin ]; then
    echo "SKIP/NOT_RUN: EmbeddingGeometryTests needs macOS (AppKit, QuartzCore, Metal)" >&2
    exit 2
fi
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d)
ext=swift
stage=$work/stage.$ext
trap 'rm -rf "$work"' EXIT HUP INT TERM
swift build --package-path "$root" --scratch-path "$work/build" --target GorAVMetalPresenter
bin=$(swift build --package-path "$root" --scratch-path "$work/build" --show-bin-path)
objs=$(find "$bin" -type f -name '*.o' -path "$bin/*.build/*" | sort)
if [ -z "$objs" ]; then
    echo "NOT_RUN: no module objects found under $bin" >&2
    exit 2
fi
{ printf 'import GorAVMetalPresenter\n'; cat "$root/Tests/presenter/EmbeddingGeometryTests.swift"; } > "$stage"
tail -n +2 "$stage" | cmp -s - "$root/Tests/presenter/EmbeddingGeometryTests.swift" || {
    echo "NOT_RUN: staged test copy differs from the source beyond the import line" >&2; exit 2; }
# shellcheck disable=SC2086
"${SWIFTC:-swiftc}" -parse-as-library -I "$bin/Modules" -I "$bin" \
    "$stage" $objs -o "$work/embedding-geometry"
"$work/embedding-geometry"
