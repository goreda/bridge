#!/bin/sh
# Standalone runner for Tests/parity/ClockParity.swift. Not a SwiftPM target.
# COMMAND UNVERIFIED: never compiled or run (no swiftc here).
# The real clock source (AVSyncDecider, MediaWallAnchor, FrameDecision) lives in the module source
# Sources/GorAVPlaybackCore/PlaybackCore.swift, which depends on other files of that module and on C targets,
# so it cannot be compiled alone. The runner builds the EXISTING GorAVPlaybackCore library target with
# swift build --target and links a staged copy of the test that has exactly one added first line
# `import GorAVPlaybackCore` (every other byte unchanged; checked by cmp below). The three types are public.
# Corpus: schema 1, 24 decisionCases + 5 anchorCases (the test source refuses any other schema or count).
# The corpus fixture is NOT in this tree: pass its path as $1 or CLOCK_PARITY_CORPUS. Without it: NOT_RUN, exit 2.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
corpus=${1:-${CLOCK_PARITY_CORPUS:-}}
if [ -z "$corpus" ] || [ ! -f "$corpus" ]; then
    echo "NOT_RUN: clock parity corpus fixture not provided (need schema 1, 24 decision + 5 anchor vectors)" >&2
    exit 2
fi
work=$(mktemp -d)
ext=swift
stage=$work/stage.$ext
trap 'rm -rf "$work"' EXIT HUP INT TERM
swift build --package-path "$root" --scratch-path "$work/build" --target GorAVPlaybackCore
bin=$(swift build --package-path "$root" --scratch-path "$work/build" --show-bin-path)
objs=$(find "$bin" -type f -name '*.o' -path "$bin/*.build/*" | sort)
if [ -z "$objs" ]; then
    echo "NOT_RUN: no module objects found under $bin" >&2
    exit 2
fi
cmaps=""
for m in $(find "$bin" -name module.modulemap | sort); do cmaps="$cmaps -Xcc -fmodule-map-file=$m"; done
# C-target modulemaps live in the package sources, not the bin dir (GorAVCAtomics): add only the ones
# the bin dir does not already carry, or the module gets defined twice.
for m in $(find "$root/Sources" -name module.modulemap | sort); do
    name=${m%/*}; name=${name##*/}
    if ! find "$bin" -name module.modulemap | grep -q "/$name[./]"; then cmaps="$cmaps -Xcc -fmodule-map-file=$m"; fi
done
{ printf 'import GorAVPlaybackCore\n'; cat "$root/Tests/parity/ClockParity.swift"; } > "$stage"
tail -n +2 "$stage" | cmp -s - "$root/Tests/parity/ClockParity.swift" || {
    echo "NOT_RUN: staged test copy differs from the source beyond the import line" >&2; exit 2; }
# shellcheck disable=SC2086
"${SWIFTC:-swiftc}" -parse-as-library -I "$bin/Modules" -I "$bin" $cmaps \
    "$stage" $objs -o "$work/clock-parity"
"$work/clock-parity" "$corpus"
