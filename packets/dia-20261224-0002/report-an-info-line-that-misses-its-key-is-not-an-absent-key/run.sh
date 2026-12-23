#!/bin/sh
set -u
fail=0
card=report-an-info-line-that-misses-its-key-is-not-an-absent-key
v=$(python3 files/check.py 2>&1)
n=0
for name in anchors_stay_inside_the_file claim_fields_are_listed no_product_source_in_the_packet spec_names_the_base spec_names_the_file_and_its_size; do
  n=$((n+1))
  line=$(printf '%s\n' "$v" | grep "^$name ")
  case "$line" in
    *PASS) echo "CHECK $name PASS" ;;
    *) echo "CHECK $name FAIL ${line#* }"; fail=1 ;;
  esac
done
echo "RECEIPT $card wrapper_checks=$n fail=$fail"
exit $fail
