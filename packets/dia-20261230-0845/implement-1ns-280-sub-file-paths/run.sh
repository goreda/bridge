#!/bin/bash
# The desk's own measurement, at the cut. This card asks for work that is not in the tree yet, so every product arm
# measures an ABSENCE and passes while the absence is real. The product bytes are not in this packet - the bridge is
# public - so the product arms need the exported tree named on the command line or in GORAV_TREE. Without it the arms
# print NOT_RUN with the reason and the run exits 2: a run that measured nothing is not a pass.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tree="${1:-${GORAV_TREE:-}}"
fails=0; checks=0; notrun=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "CHECK $2 PASS $3"; else echo "CHECK $2 FAIL $3"; fails=$((fails+1)); fi; }
if [ -z "$tree" ]; then
    echo "NOT_RUN product-arms reason=no-product-tree (pass the export path or set GORAV_TREE)"
    notrun=$((notrun+2))
else
    f="$tree/archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleAutoLoad.swift"
    [ -f "$f" ] || f="$tree/Sources/GorAVSubtitles/SubtitleAutoLoad.swift"
    if [ ! -f "$f" ]; then
        echo "NOT_RUN product-arms reason=pin-file-not-found-under=$tree"; notrun=$((notrun+2))
    else
        # arm 1: the single entry point takes no configured list
        sig=$(grep -c 'discover(forVideoPath:.*paths' "$f" 2>/dev/null || true)
        chk $(( sig == 0 ? 0 : 1 )) no-configured-list-parameter "matches=$sig"
        # arm 2: no source file names the configured key
        hits=$(grep -rl 'sub-file-paths' "$(dirname "$f")" 2>/dev/null | wc -l | tr -d ' ')
        chk $(( hits == 0 ? 0 : 1 )) no-source-names-sub-file-paths "files_matching=$hits"
    fi
fi
echo "RUN_SUMMARY checks=$checks fails=$fails not_run=$notrun"
[ "$fails" -eq 0 ] || exit 1
[ "$notrun" -eq 0 ] || exit 2
