#!/bin/bash
# Measure the application tree at the pinned base. A call site is a non-comment line that passes a configuration to mpv;
# a file that merely names mpv.conf in a comment is not a reader, which the first version of this run got wrong.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
repo="${INSTINCT_REPO:-/home/sandbox/work/instinct}"
base="${SUB_FILE_PATHS_BASE:-fb87da3a969d35b6502c06c6101f0e4c17834259}"
root=archive/gor/Sources/gor
files=$(git -C "$repo" ls-tree -r --name-only "$base" -- "$root" 2>/dev/null | grep -cE '\.(swift|c|m)$')
found=0; config=0; lists=0
for f in $(git -C "$repo" ls-tree -r --name-only "$base" -- "$root" 2>/dev/null | grep -E '\.(swift|c|m)$'); do
    body=$(git -C "$repo" show "$base:$f" 2>/dev/null); found=$((found+1))
    config=$((config + $(printf '%s\n' "$body" | grep -nE 'mpv_initialize|mpv_set_option_string|--config-dir|--script-opts' | grep -vcE '^[0-9]+:\s*//')))
    lists=$((lists + $(printf '%s\n' "$body" | grep -nE 'subFilePaths|configuredSubFilePaths' | grep -vcE '^[0-9]+:\s*//')))
done
echo "repo=$repo base=$base files_read=$found config_call_sites=$config list_call_sites=$lists"
if [ "$found" -gt 0 ]; then
    echo "SUB_FILE_PATHS_OK found=$found config_call_sites=$config list_call_sites=$lists build=not_run_by_this_packet reason=no_toolchain_in_the_desk"
    exit 0
fi
echo "SUB_FILE_PATHS_RED found=0 - the pinned base could not be read in $repo, so this run measured nothing"
exit 1
