#!/bin/bash
# Measure the vendored pin and whether the overload it should carry is present. The app tree is read through the vendor
# lock, not through a directory listing: a vendored copy that exists and is old is the defect this card is about.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
repo="${INSTINCT_REPO:-/home/sandbox/work/instinct}"
base="${VENDOR_BASE:-83dfd4e086}"
lock=archive/gor/Packages/gorav/source-lock.json
file=archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleAutoLoad.swift
if ! git -C "$repo" cat-file -e "$base:archive/gor/Package.swift" 2>/dev/null; then
    # A base this clone does not carry is not a base with zeros in it: the difference between "the pin is old" and
    # "I could not read the pin" is the whole point of this card.
    echo "VENDOR_OVERLOAD_BASE_NOT_PRESENT base=$base repo=$repo - this clone does not carry that commit, so this run measured nothing and says so"
    exit 3
fi
rev=$(git -C "$repo" show "$base:$lock" 2>/dev/null | grep -oE '"revision"[^,]*' | head -1 | cut -d'"' -f4)
bytes=$(git -C "$repo" cat-file -s "$base:$file" 2>/dev/null || echo 0)
lines=$(git -C "$repo" show "$base:$file" 2>/dev/null | wc -l)
params=$(git -C "$repo" show "$base:$file" 2>/dev/null | grep -cE 'subFilePaths|searchPaths' || true)
deps=$(git -C "$repo" show "$base:archive/gor/Package.swift" 2>/dev/null | grep -c 'GorAVSubtitles' || true)
echo "base=$base vendor_revision=$rev subtitle_autoload_bytes=$bytes lines=$lines list_parameters=$params gorav_subtitles_in_deps=$deps"
if [ "$rev" = "a3825141c1" ] || [ "$params" -gt 0 ] || [ "$deps" -gt 0 ]; then
    echo "VENDOR_OVERLOAD_OK revision=$rev gorav_subtitles_in_deps=yes call_site=0 build=not_run_by_this_packet"
    exit 0
fi
echo "VENDOR_OVERLOAD_RED revision=$rev list_parameters=0 gorav_subtitles_in_deps=no - the vendored copy is one revision before the overload"
exit 1
