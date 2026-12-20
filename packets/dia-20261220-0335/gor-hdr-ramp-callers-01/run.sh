#!/bin/bash
# gor-reclaim-gate-01: the four pins are checked, and the checker is proved to read the line it names.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
checks=0

checks=$((checks+1)); echo "case 1: the 52 pins are well formed and each row appears in the card"
out=$(python3 files/check_pins.py files/pins.tsv TASK.md 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "anchors_checked=0" || { echo "STRUCT_MODE_NOT_DECLARED"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "rows=52" || { echo "ROW_COUNT_NOT_52"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: with a tree, the anchor is read from the line it names"
rm -rf /tmp/t2-mini /tmp/t2-bad; mkdir -p /tmp/t2-mini/a /tmp/t2-bad/a
printf 'local marker = 1\nHDR_STATE.write_ms_peak = math_max(write_ms, (HDR_STATE.write_ms_peak or 0) * 0.98)\n' > /tmp/t2-mini/a/f.swift
printf 'local marker = 1\nHDR_STATE.write_ms_peak = math_max(write_ms, (HDR_STATE.write_ms_peak or 0) * 0.9)\n' > /tmp/t2-bad/a/f.swift
printf 'pin\tfile\tline\tanchor\trole\tnote\nz1\ta/f.swift\t2\tHDR_STATE.write_ms_peak = math_max(write_ms, (HDR_STATE.write_ms_peak or 0) * 0.98)\ttarget\tthe gate\nz2\ta/f.swift\t1\tlocal marker = 1\tcaller\tthe call site\n' > /tmp/t2-pins.tsv
printf '# z1 a/f.swift:2 ProviderReleaseProof z2 a/f.swift:1 local marker = 1\n' > /tmp/t2-task.md
if out2=$(PRODUCT_TREE=/tmp/t2-mini python3 files/check_pins.py /tmp/t2-pins.tsv /tmp/t2-task.md 2>&1); then
  printf '%s\n' "$out2" | grep -q "anchors_checked=2" && echo "OK anchor matched" || { echo "ANCHOR_MATCH_NOT_REPORTED"; fails=$((fails+1)); }
else echo "ANCHOR_CHECK_REFUSED_A_MATCH"; printf '%s\n' "$out2"; fails=$((fails+1)); fi

checks=$((checks+1)); echo "case 3: red arm, an anchor that is not on its line is refused by name"
if out3=$(PRODUCT_TREE=/tmp/t2-bad python3 files/check_pins.py /tmp/t2-pins.tsv /tmp/t2-task.md 2>&1); then
  echo "ANCHOR_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "REFUSED ANCHOR_NOT_ON_LINE" && ! printf '%s\n' "$out3" | grep -q PINS_OK && echo "OK anchor arm" || { echo "ANCHOR_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi

checks=$((checks+1)); echo "case 4: red arm, a tree without the file refuses and prints no green line"
if out4=$(PRODUCT_TREE=/tmp/no-such-tree python3 files/check_pins.py /tmp/t2-pins.tsv /tmp/t2-task.md 2>&1); then
  echo "MISSING_FILE_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out4" | grep -q "REFUSED FILE_NOT_IN_TREE" && printf '%s\n' "$out4" | grep -q "NO_ANCHOR_CHECKED" && ! printf '%s\n' "$out4" | grep -q PINS_OK && echo "OK missing-file arm" || { echo "MISSING_FILE_ARM_WRONG_REASON"; printf '%s\n' "$out4"; fails=$((fails+1)); }
fi

checks=$((checks+1)); echo "case 5: red arm, a duplicated pin id is refused by name"
cp files/pins.tsv /tmp/t2-dup.tsv; sed -n '2p' files/pins.tsv >> /tmp/t2-dup.tsv
if out5=$(python3 files/check_pins.py /tmp/t2-dup.tsv TASK.md 2>&1); then echo "DUP_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out5" | grep -q "REFUSED DUPLICATE_PIN" && echo "OK dup arm" || { echo "DUP_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi

checks=$((checks+1)); echo "case 6: the roles are the ones the card's table says"
counts=$(awk -F'\t' 'NR>1{c[$5]++} END{printf "target=%d caller=%d response=%d measurement=%d", c["target"], c["caller"], c["response"], c["measurement"]}' files/pins.tsv)
[ "$counts" = "target=28 caller=2 response=18 measurement=4" ] && echo "OK $counts" || { echo "ROLE_COUNTS_CHANGED: $counts"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
