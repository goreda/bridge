#!/bin/bash
# Measure the vendored pin, the drift between lock and tree, and whether the list overload is present. Three outcomes,
# because "the base is not here", "the pin is behind" and "the pin is right" are three different facts.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
repo="${INSTINCT_REPO:-/home/sandbox/work/instinct}"
base="${VENDOR_BASE:-83dfd4e086}"
lock=archive/gor/Packages/gorav/source-lock.json
file=archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleAutoLoad.swift
if ! git -C "$repo" cat-file -e "$base:archive/gor/Package.swift" 2>/dev/null; then
    echo "VENDOR_OVERLOAD_BASE_NOT_PRESENT base=$base repo=$repo - this clone does not carry that commit, so this run measured nothing and says so"
    exit 3
fi
rev=$(git -C "$repo" show "$base:$lock" 2>/dev/null | grep -oE '"revision"[^,]*' | head -1 | cut -d'"' -f4)
locksha=$(git -C "$repo" show "$base:$lock" 2>/dev/null | grep -A1 'SubtitleAutoLoad.swift' | grep -oE '[0-9a-f]{64}' | head -1)
filesha=$(git -C "$repo" show "$base:$file" 2>/dev/null | sha256sum | cut -d' ' -f1)
params=$(git -C "$repo" show "$base:$file" 2>/dev/null | grep -cE 'searchPaths|subFilePaths' || true)
deps=$(git -C "$repo" show "$base:archive/gor/Package.swift" 2>/dev/null | grep -c 'GorAVSubtitles' || true)
drift=no
[ -n "$locksha" ] && [ "$locksha" != "$filesha" ] && drift=yes
echo "base=$base vendor_revision=$rev lock_sha256=$locksha file_sha256=$filesha drift=$drift list_parameters=$params gorav_subtitles_in_deps=$deps"
if [ "$rev" = "7f7f4e15c67ccaece851beff971103d8266f97d1" ] && [ "$drift" = "no" ] && [ "$deps" -gt 0 ]; then
    echo "VENDOR_OVERLOAD_OK revision=$rev drift=cleared gorav_subtitles_in_deps=yes call_site=0 build=not_run_by_this_packet"
    exit 0
fi
echo "VENDOR_OVERLOAD_RED revision=$rev drift=$drift list_parameters=$params gorav_subtitles_in_deps=$deps - the vendored copy is behind the overload"
exit 1
