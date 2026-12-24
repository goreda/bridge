#!/bin/bash
# report-zoomed-rail-origin-against-the-ceiling: what the scaled box does to the ceiling, measured not asserted
set -uo pipefail
cd "$(dirname "$0")" || exit 1
SW=${SWIFTC:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swiftc}
tmp=$(mktemp); rc=0
run_harness() {
    local main="$1" tag="$2"
    "$SW" -O "$main" -o "/tmp/h-$tag" 2>"$tmp" || { echo "HARNESS $tag did not compile"; sed -n 1,3p "$tmp"; rc=1; return 1; }
    "/tmp/h-$tag" 2>&1
}
cand=$(run_harness files/harness/main.swift cand); printf '%s\n' "$cand"
cfails=$(printf '%s\n' "$cand" | grep -c '^FAIL ')
cpass=$(printf '%s\n' "$cand" | grep -c '^PASS ')
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS ')
checks=$((cpass + tpass))
[ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] || { echo "MAIN harness failed: harness fails=$cfails text fails=$tfails"; rc=1; }
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    out=$(run_harness "files/fixture/$arm/main.swift" "$arm")
    afails=$(printf '%s\n' "$out" | grep -c '^FAIL ')
    if printf '%s\n' "$out" | grep -q "^FAIL $expect " && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own diagnosis only ($expect), $afails of $checks"
    else
        echo "REVERSE $arm did not isolate its own diagnosis ($expect, $afails failed)"
        # 2026-12-25: this set rc=1 and did not count the failure, so the RECEIPT line printed fail=0 while the script
        # exited 1 - the verdict and the exit code disagreed, and a reader of the receipt saw a green. An arm that did
        # not isolate its diagnosis is a failed check, so it is counted where the receipt reads it. Measured on a box
        # with no swiftc: every arm lands here, which is how the disagreement became visible.
        tfails=$((tfails+1))
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp" /tmp/h-cand /tmp/h-arm1 /tmp/h-arm2 /tmp/h-arm3
echo "RECEIPT report-zoomed-rail-origin-against-the-ceiling checks=$checks fail=$((cfails + tfails))"
[ "$rc" -eq 0 ] && [ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] && exit 0
exit 1
