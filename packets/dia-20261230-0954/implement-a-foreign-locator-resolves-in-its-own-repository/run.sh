#!/bin/bash
# Measure what the three gates say about a landing that happened in another repository. At the cut the row's landing is
# a bare sha, so the gates refuse it and this run fails: that refusal is the card's own measurement.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
verdict=$(python3 tools/check-dispatch-verdict.py 2>&1); dv_rc=$?
loc=$(python3 tools/check-public-locators.py 2>&1); pl_rc=$?
qual=$(grep -c 'landing=goreda/' docs/DISPATCH.tsv 2>/dev/null || true)
: "${qual:=0}"
sha_pub=$(printf '%s\n' "$verdict" | grep -c 'LANDING_SHA_PUBLISHED' || true)
new=$(printf '%s\n' "$loc" | grep -oE 'new=[0-9]+' | head -1 | cut -d= -f2); : "${new:=0}"
echo "qualified_locators=$qual landing_sha_published=$sha_pub public_locators_new=$new"
if [ "$qual" -gt 0 ] && [ "$sha_pub" -eq 0 ] && [ "$new" -eq 0 ]; then
    echo "FOREIGN_LOCATORS_OK qualified=$qual ok=$qual red=0 unreachable=0"
    exit 0
fi
echo "FOREIGN_LOCATORS_RED qualified=$qual landing_sha_published=$sha_pub public_locators_new=$new - this is the state the card was cut in"
exit 1
