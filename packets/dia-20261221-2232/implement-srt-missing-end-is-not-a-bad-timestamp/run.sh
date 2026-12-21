#!/bin/bash
# implement-srt-missing-end-is-not-a-bad-timestamp: a timing line with no end field is refused as the line's shape
set -uo pipefail
cd "$(dirname "$0")" || exit 1
SW=${SWIFTC:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swiftc}
tmp=$(mktemp); rc=0
run_witness() {
    local dir="$1" tag="$2"
    "$SW" -O files/witness/main.swift files/witness/SubtitleCue.swift "$dir/SRTParser.swift" -o "/tmp/w-$tag" 2>"$tmp" || {
        echo "WITNESS $tag did not compile"; sed -n 1,3p "$tmp"; rc=1; return 1; }
    "/tmp/w-$tag" 2>&1
}
cand=$(run_witness files/candidate cand); printf '%s\n' "$cand"
cfails=$(printf '%s\n' "$cand" | grep -c '^FAIL ')
cadds=$(printf '%s\n' "$cand" | grep -c '^PASS adds-')
python3 files/check.py files/candidate | sed 's/^/TEXT /'
tadds=$(python3 files/check.py files/candidate | grep -c '^CHECK adds-.* PASS')
tfails=$(python3 files/check.py files/candidate | grep -c '^CHECK .* FAIL ')
adds=$((cadds + tadds))
[ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] || { echo "MAIN arm (candidate) failed: witness fails=$cfails text fails=$tfails"; rc=1; }
base=$(run_witness files/slices slices); bfails=$(printf '%s\n' "$base" | grep -c '^FAIL adds-')
bkeeps=$(printf '%s\n' "$base" | grep -c '^FAIL keeps-')
btext=$(python3 files/check.py files/slices | grep -c '^CHECK adds-.* FAIL ')
echo "BASELINE slices RED on $((bfails + btext)) of $adds added checks, keeps- failures $bkeeps"
[ $((bfails + btext)) -eq "$adds" ] || { echo "BASELINE does not fail every added check - the gap the card names is not the gap it measures"; rc=1; }
[ "$bkeeps" -eq 0 ] || { echo "BASELINE fails a keeps- check - the preservation checks are not measuring preservation"; rc=1; }
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    out=$(run_witness "files/fixture/$arm" "$arm"; python3 files/check.py "files/fixture/$arm")
    afails=$(printf '%s\n' "$out" | grep -cE '^(FAIL|CHECK .* FAIL) ')
    if printf '%s\n' "$out" | grep -qE "^FAIL $expect |^CHECK $expect FAIL " && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own diagnosis only ($expect), $afails of $adds+4"
    else
        echo "REVERSE $arm did not isolate its own diagnosis ($expect, $afails failed)"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp" /tmp/w-cand /tmp/w-slices /tmp/w-arm1 /tmp/w-arm2 /tmp/w-arm3
echo "RECEIPT implement-srt-missing-end-is-not-a-bad-timestamp checks=$adds+4 fail=$((cfails + tfails))"
[ "$rc" -eq 0 ] && [ "$cfails" -eq 0 ] && [ "$tfails" -eq 0 ] && exit 0
exit 1
