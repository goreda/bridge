#!/usr/bin/env bash
# Type-check standalone Swift source (including post-images of changes).
# --diagnostics FILE classifies a captured failure, not a successful run.
set -uo pipefail
located='^.+:[0-9]+:[0-9]+: (fatal )?error:([[:space:]]|$)'
unlocated='(^|[[:space:]])(fatal )?error:'

report_errors() {
    local output=$1 rows
    rows=$(printf '%s\n' "$output" | grep -E "$located")
    if [[ -n $rows ]]; then
        printf '%s\n' "$rows"
        return 0
    fi
    return 1
}

if [[ ${1:-} == --diagnostics ]]; then
    if [[ $# != 2 || ! -f ${2:-} ]] || ! output=$(cat -- "$2"); then
        printf 'GATE unreadable-diagnostics\n' >&2
        exit 2
    fi
    if ! report_errors "$output"; then
        if [[ -n $output ]]; then printf '%s\n' "$output"; fi
        printf 'GATE unclassified-error %s\n' "$2"
    fi
    exit 1
fi

if [[ $# == 0 ]]; then
    printf 'usage: %s FILE.swift ... | --diagnostics FILE\n' "$0" >&2
    exit 2
fi
compiler=${SWIFTC:-swiftc}
if ! command -v -- "$compiler" >/dev/null 2>&1; then
    printf 'GATE compiler-unavailable %s\n' "$compiler" >&2
    exit 1
fi
failed=0
for file in "$@"; do
    if [[ $file != *.swift || ! -f $file || ! -r $file ]]; then
        printf 'GATE not-a-readable-swift-source %s\n' "$file" >&2
        failed=1
        continue
    fi
    input=$file
    if [[ $input == -* || $input == @* ]]; then input=./$input; fi
    status=0
    output=$("$compiler" -typecheck "$input" 2>&1) || status=$?
    if report_errors "$output"; then
        failed=1
    elif [[ $status != 0 ]]; then
        if [[ -n $output ]]; then printf '%s\n' "$output"; fi
        printf 'GATE non-zero-exit-without-diagnostic rc=%s %s\n' "$status" "$file"
        failed=1
    elif [[ $output =~ $unlocated ]]; then
        printf '%s\nGATE unclassified-error %s\n' "$output" "$file"
        failed=1
    else
        printf 'TEMIZ %s\n' "$file"
    fi
done
exit "$failed"
