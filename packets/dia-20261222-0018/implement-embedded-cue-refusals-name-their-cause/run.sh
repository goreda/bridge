#!/bin/sh
set -u
fail=0
card=implement-embedded-cue-refusals-name-their-cause
g() { python3 files/check.py "$1" $3 2>&1 | grep "$2" | awk '{print $3}'; }

v=$(g files/slices the_slice_is_the_pinned_bytes "")
[ "$v" = PASS ] && echo "CHECK the_carried_slice_is_the_pinned_bytes PASS" || { echo "CHECK the_carried_slice_is_the_pinned_bytes FAIL $v"; fail=1; }

v=$(g files/slices every_added_property_holds "")
[ "$v" = FAIL ] && echo "CHECK the_carried_slice_fails_the_added_group PASS" || { echo "CHECK the_carried_slice_fails_the_added_group FAIL $v"; fail=1; }

v=$(g files/slices every_preserved_property_holds "")
[ "$v" = PASS ] && echo "CHECK the_carried_slice_keeps_the_preserved_group PASS" || { echo "CHECK the_carried_slice_keeps_the_preserved_group FAIL $v"; fail=1; }

v=$(g files/candidate every_added_property_holds "--arm")
v2=$(g files/candidate every_preserved_property_holds "--arm")
[ "$v" = PASS ] && [ "$v2" = PASS ] && echo "CHECK the_candidate_passes_both_groups PASS" || { echo "CHECK the_candidate_passes_both_groups FAIL adds=$v keeps=$v2"; fail=1; }

v=$(g files/fixture/arm1 every_added_property_holds "--arm")
v2=$(g files/fixture/arm1 every_preserved_property_holds "--arm")
[ "$v" = FAIL ] && [ "$v2" = PASS ] && echo "CHECK arm_with_collapsed_refusals_is_red_on_adds_only PASS" || { echo "CHECK arm_with_collapsed_refusals_is_red_on_adds_only FAIL adds=$v keeps=$v2"; fail=1; }

v=$(g files/fixture/arm2 every_added_property_holds "--arm")
v2=$(g files/fixture/arm2 every_preserved_property_holds "--arm")
[ "$v" = PASS ] && [ "$v2" = FAIL ] && echo "CHECK arm_with_a_changed_entry_point_is_red_on_keeps_only PASS" || { echo "CHECK arm_with_a_changed_entry_point_is_red_on_keeps_only FAIL adds=$v keeps=$v2"; fail=1; }

echo "CHECKS $card checks=6 fail=$fail"
[ "$fail" = 0 ] && echo "RECEIPT $card checks=6 fail=0"
exit "$fail"
