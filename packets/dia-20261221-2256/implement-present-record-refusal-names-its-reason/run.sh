#!/bin/bash
# implement-present-record-refusal-names-its-reason: the six refusals are named, the shipped boolean answer unchanged
set -uo pipefail
cd "$(dirname "$0")" || exit 1
SW=${SWIFTC:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swiftc}
tmp=$(mktemp); rc=0
run_witness() {
    local dir="$1" tag="$2" main="$3"
    sed -n '437,$p' "$dir/PhotonExportReadbackCore.swift" > "/tmp/region-$tag.swift"
    "$SW" -O "$main" files/witness/FrameIdentity.swift "/tmp/region-$tag.swift" -o "/tmp/w-$tag" 2>"$tmp" || {
        echo "WITNESS $tag did not compile"; sed -n 1,3p "$tmp"; rc=1; return 1; }
    "/tmp/w-$tag" 2>&1
}
cand=$(run_witness files/candidate cand files/witness/cand/main.swift); printf '%s\n' "$cand"
cfails=$(printf '%s\n' "$cand" | grep -c '^FAIL ')
cadds=$(printf '%s\n' "$cand" | grep -c '^PASS adds-')
python3 files/check.py files/candidate | sed 's/^/TEXT /'
tadds=$(python3 files/check.py files/candidate | grep -c '^CHECK adds-.* PASS')
tfails=$(python3 files/check.py files/candidate | grep -c '^CHECK .* FAIL ')
adds=$((cadds + tadds))
[ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] || { echo "MAIN arm (candidate) failed: witness fails=$cfails text fails=$tfails"; rc=1; }
base=$(run_witness files/slices slices files/witness/base/main.swift)
bfails=$(printf '%s\n' "$base" | grep -c '^FAIL adds-')
bkeeps=$(( $(printf '%s\n' "$base" | grep -c '^FAIL keeps-') + $(python3 files/check.py files/slices | grep -c '^CHECK keeps-.* FAIL ') ))
btext=$(python3 files/check.py files/slices | grep -c '^CHECK adds-.* FAIL ')
echo "BASELINE slices RED on $((bfails + btext)) of $adds added checks, keeps- failures $bkeeps"
[ $((bfails + btext)) -eq "$adds" ] || { echo "BASELINE does not fail every added check - the gap the card names is not the gap it measures"; rc=1; }
[ "$bkeeps" -eq 0 ] || { echo "BASELINE fails a keeps- check - the preservation checks are not measuring preservation"; rc=1; }
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    out=$(run_witness "files/fixture/$arm" "$arm" files/witness/cand/main.swift; python3 files/check.py "files/fixture/$arm")
    afails=$(printf '%s\n' "$out" | grep -cE '^(FAIL|CHECK .* FAIL) ')
    if printf '%s\n' "$out" | grep -qE "^FAIL $expect |^CHECK $expect FAIL " && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own diagnosis only ($expect), $afails of $adds+5"
    else
        echo "REVERSE $arm did not isolate its own diagnosis ($expect, $afails failed)"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp" /tmp/w-cand /tmp/w-slices /tmp/w-arm1 /tmp/w-arm2 /tmp/w-arm3 /tmp/region-cand.swift /tmp/region-slices.swift /tmp/region-arm1.swift /tmp/region-arm2.swift /tmp/region-arm3.swift
echo "RECEIPT implement-present-record-refusal-names-its-reason checks=$adds+5 fail=$((cfails + tfails))"
[ "$rc" -eq 0 ] && [ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] && exit 0
exit 1
