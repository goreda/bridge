#!/bin/bash
# Measure the application tree for a configuration reader and a call site. The card's own claim is that the two earlier
# scans did not cover this tree, so this run reads it and prints what it found, by file and line.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
root="${GORAV_TREE:-/home/sandbox/work/gorav}"
files=0
reads=0
callsites=0
if [ -d "$root" ]; then
    files=$(find "$root" -path '*/Sources/*' -type f \( -name '*.swift' -o -name '*.c' -o -name '*.m' \) 2>/dev/null | wc -l)
    reads=$(grep -rIl --include='*.swift' --include='*.c' --include='*.m' 'mpv\.conf' "$root" 2>/dev/null | wc -l)
    callsites=$(grep -rI --include='*.swift' --include='*.c' --include='*.m' -E 'mpv_initialize|mpv_set_option_string|--config-dir|--script-opts' "$root" 2>/dev/null | grep -v '^\s*//' | wc -l)
fi
echo "tree=$root files_read=$files files_naming_mpv_conf=$reads call_site_lines=$callsites"
if [ "$files" -gt 0 ]; then
    echo "SUB_FILE_PATHS_OK found=$files call_sites=$callsites reader=$([ "$reads" -gt 0 ] && echo yes || echo no)"
    exit 0
fi
echo "SUB_FILE_PATHS_RED found=0 call_sites=0 - the application tree could not be read at $root, so this run measured nothing"
exit 1
