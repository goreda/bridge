#!/bin/sh
set -u
fail=0
card=report-an-info-line-that-misses-its-key-is-not-an-absent-key
v=$(python3 files/check.py 2>&1)
n=0
for name in claim_fields_are_listed no_product_coordinate_in_the_public_half no_product_source_in_the_packet spec_uses_the_withheld_base_form; do
  n=$((n+1))
  line=$(printf '%s\n' "$v" | grep "^$name ")
  case "$line" in
    *PASS) echo "CHECK $name PASS" ;;
    *) echo "CHECK $name FAIL $(printf '%s' "$line" | cut -d' ' -f3-)"; fail=1 ;;
  esac
done
printf '%s\n' "$v" | sed -n 's/^\(COORD_SCAN .*\)$/\1/p'
echo "RECEIPT $card wrapper_checks=$n fail=$fail"
exit $fail
