#!/usr/bin/env bash
# Type-check standalone Swift source (including post-images of changes).
# --diagnostics FILE classifies a captured failure, not a successful run.
#
# What counts as clean (owner 2026-12-22, via main): a clean run is one where the compiler exited 0 and
# said nothing at all. Anything the compiler printed that is not a diagnostic - a progress line, a note,
# an informational banner - is output the gate cannot classify, and a gate that calls it clean is a gate
# that will call anything clean. Warnings are named, counted and exit 0: they are not errors.
set -uo pipefail
located='^.+:[0-9]+:[0-9]+: (fatal )?error:([[:space:]]|$)'
warned='^.+:[0-9]+:[0-9]+: warning:([[:space:]]|$)'
unlocated='(^|[[:space:]])(fatal )?error:'

report_errors() {
    local capture=$1 rows
    rows=$(grep -E "$located" -- "$capture")
    if [[ -n $rows ]]; then
        printf '%s\n' "$rows"
        return 0
    fi
    return 1
}

report_warnings() {
    local capture=$1 tag=$2 rows count
    rows=$(grep -E "$warned" -- "$capture")
    count=$(printf '%s\n' "$rows" | grep -cE "$warned")
    printf '%s\n' "$rows"
    printf 'WARNS %s %s\n' "$count" "$tag"
    return 0
}

# classify CAPTURE TAG MODE [STATUS]
#   run:       a real compiler run. Its exit status is evidence and is used.
#   synthetic: --diagnostics, a supplied capture with no live status. It is classified and claims
#              nothing about a run: an empty capture says so instead of claiming either way.
classify() {
    local capture=$1 tag=$2 mode=$3 status=${4:-0}
    if report_errors "$capture"; then
        return 1
    fi
    if grep -qE "$unlocated" -- "$capture"; then
        cat -- "$capture"
        printf '\nGATE unclassified-error %s\n' "$tag"
        return 1
    fi
    if [[ $mode == run && $status -ne 0 ]]; then
        cat -- "$capture"
        printf '\nGATE non-zero-exit-without-diagnostic rc=%s %s\n' "$status" "$tag"
        return 1
    fi
    if grep -qE "$warned" -- "$capture"; then
        report_warnings "$capture" "$tag"
        return 0
    fi
    if [[ -s $capture ]]; then
        cat -- "$capture"
        printf '\nGATE compiler-said-something %s\n' "$tag"
        return 1
    fi
    if [[ $mode == synthetic ]]; then
        printf 'GATE diagnostics-empty %s\n' "$tag"
        return 0
    fi
    printf 'TEMIZ %s\n' "$tag"
    return 0
}

capture=$(mktemp) || exit 2
trap 'rm -f -- "$capture"' EXIT

if [[ ${1:-} == --diagnostics ]]; then
    if [[ $# != 2 || ! -f ${2:-} || ! -r ${2:-} ]]; then
        printf 'GATE unreadable-diagnostics\n' >&2
        exit 2
    fi
    if ! cat -- "$2" >"$capture"; then
        printf 'GATE unreadable-diagnostics\n' >&2
        exit 2
    fi
    classify "$capture" "$2" synthetic
    exit $?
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
    "$compiler" -typecheck "$input" >"$capture" 2>&1 || status=$?
    if ! classify "$capture" "$file" run "$status"; then failed=1; fi
done
exit "$failed"
