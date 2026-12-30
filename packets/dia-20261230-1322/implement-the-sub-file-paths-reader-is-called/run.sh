#!/bin/bash
# Measure the application tree at the pinned base. Two sources, in this order: the base packet's own tree/ (what the
# lab receives), then a git clone (INSTINCT_REPO) for a seat that has one. The run prints which source it read, so a
# reader can tell a measurement of the handed tree from a measurement of a clone.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
base="${SUB_FILE_PATHS_BASE:-fb87da3a969d35b6502c06c6101f0e4c17834259}"
root=archive/gor/Sources/gor
packet="${SUB_FILE_PATHS_PACKET:-}"
if [ -z "$packet" ]; then
    for c in "$PWD/tree" "$PWD/sub-file-paths-base/tree" "$(dirname "$0")/../../../tree"; do
        if [ -d "$c/$root" ]; then packet="$c"; break; fi
    done
fi
files=0; config=0; lists=0; source=none
if [ -n "$packet" ] && [ -d "$packet/$root" ]; then
    source="packet=$packet"
    files=$(find "$packet/$root" -type f \( -name '*.swift' -o -name '*.c' -o -name '*.m' \) | wc -l)
    config=$(grep -rnE 'mpv_initialize|mpv_set_option_string|--config-dir|--script-opts' "$packet/$root" 2>/dev/null | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' | wc -l)
    lists=$(grep -rnE 'subFilePaths|configuredSubFilePaths' "$packet/$root" 2>/dev/null | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' | wc -l)
else
    repo="${INSTINCT_REPO:-/home/sandbox/work/instinct}"
    if git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
        source="git=$repo"
        for f in $(git -C "$repo" ls-tree -r --name-only "$base" -- "$root" 2>/dev/null | grep -E '\.(swift|c|m)$'); do
            body=$(git -C "$repo" show "$base:$f" 2>/dev/null); files=$((files+1))
            config=$((config + $(printf '%s\n' "$body" | grep -nE 'mpv_initialize|mpv_set_option_string|--config-dir|--script-opts' | grep -vcE '^[0-9]+:\s*//')))
            lists=$((lists + $(printf '%s\n' "$body" | grep -nE 'subFilePaths|configuredSubFilePaths' | grep -vcE '^[0-9]+:\s*//')))
        done
    fi
fi
echo "source=$source base=$base files_read=$files config_call_sites=$config list_call_sites=$lists measured=chain"
if [ "$files" -gt 0 ]; then
    echo "SUB_FILE_PATHS_OK found=$files config_call_sites=$config list_call_sites=$lists measured=chain build=not_run_by_this_packet reason=no_toolchain_in_the_desk"
    exit 0
fi
echo "SUB_FILE_PATHS_RED found=0 - neither the packet tree nor a clone at INSTINCT_REPO could be read, so this run measured nothing"
exit 1
