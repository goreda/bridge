#!/bin/sh
# One command. Standard library only, no compiler, nothing written beside the payload.
#
# What this proves, and why it is the packet's own job: the card asks for an exit code, and the two
# entry points do not produce the same one. The shell wrapper always calls the python with
# --report-only, so an upward edge comes back as a FAIL line with rc 0; rc 1 exists only when the
# python is run directly. A card that asks the wrapper for rc 1 asks for something that never happens.
# Every assertion below is a return code or a count of FAIL lines, never the text of a FAIL line: the
# absolute path in that line depends on where the tree sits.
set -e
cd "$(dirname "$0")/files"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
checks=0
ok() { checks=$((checks + 1)); echo "CHECK_OK $1"; }
bad() { echo "SELFTEST_FAILED $1"; exit 1; }
failcount() { printf '%s\n' "$1" | grep -c '^FAIL ' || true; }

echo "--- case 1 of 4: the python, run directly, on the upward fixture"
set +e
out=$(python3 check/layer_check.py fixture-upward --package fixture-upward/Package.swift --layer-map fixture-upward/LAYER-MAP.md 2>&1)
rc=$?
set -e
[ "$rc" -eq 1 ] || bad "the python on the upward fixture exited $rc, not 1"
ok "python direct, upward edge: rc=1"
n=$(failcount "$out")
[ "$n" -eq 1 ] || bad "the upward run printed $n FAIL lines, not 1"
ok "python direct, upward edge: 1 FAIL line"
printf '%s\n' "$out" | grep -q '^SUMMARY .* packageEdges=1 .*FAIL=1$' || bad "the upward SUMMARY is not packageEdges=1 FAIL=1: $(printf '%s\n' "$out" | grep '^SUMMARY ')"
ok "python direct, upward edge: SUMMARY packageEdges=1 FAIL=1"

echo "--- case 2 of 4: the shell wrapper on the same fixture"
set +e
wout=$(sh check/layer-check.sh fixture-upward/Package.swift fixture-upward/LAYER-MAP.md 2>&1)
wrc=$?
set -e
[ "$wrc" -eq 0 ] || bad "the wrapper on the upward fixture exited $wrc, not 0"
ok "wrapper, upward edge: rc=0"
[ "$wrc" -ne 1 ] || bad "the wrapper exited 1, which this card says it never does"
n=$(failcount "$wout")
[ "$n" -eq 1 ] || bad "the wrapper printed $n FAIL lines, not 1"
ok "wrapper, upward edge: 1 FAIL line"
printf '%s\n' "$wout" | grep -q '^SUMMARY .* packageEdges=1 .*FAIL=1$' || bad "the wrapper's upward SUMMARY is not packageEdges=1 FAIL=1: $(printf '%s\n' "$wout" | grep '^SUMMARY ')"
ok "wrapper, upward edge: SUMMARY packageEdges=1 FAIL=1"

echo "--- case 3 of 4: the python, run directly, on the clean fixture"
set +e
cout=$(python3 check/layer_check.py fixture-clean --package fixture-clean/Package.swift --layer-map fixture-clean/LAYER-MAP.md 2>&1)
crc=$?
set -e
[ "$crc" -eq 0 ] || bad "the python on the clean fixture exited $crc, not 0"
ok "python direct, clean tree: rc=0"
n=$(failcount "$cout")
[ "$n" -eq 0 ] || bad "the clean run printed $n FAIL lines, not 0"
ok "python direct, clean tree: no FAIL line"
printf '%s\n' "$cout" | grep -q '^SUMMARY .*FAIL=0$' || bad "the clean SUMMARY does not end FAIL=0: $(printf '%s\n' "$cout" | grep '^SUMMARY ')"
ok "python direct, clean tree: SUMMARY FAIL=0"

echo "--- case 4 of 4: the shell wrapper on the clean fixture"
set +e
cwout=$(sh check/layer-check.sh fixture-clean/Package.swift fixture-clean/LAYER-MAP.md 2>&1)
cwrc=$?
set -e
[ "$cwrc" -eq 0 ] || bad "the wrapper on the clean fixture exited $cwrc, not 0"
ok "wrapper, clean tree: rc=0"
n=$(failcount "$cwout")
[ "$n" -eq 0 ] || bad "the wrapper on the clean tree printed $n FAIL lines, not 0"
ok "wrapper, clean tree: no FAIL line"

echo "--- the two fixtures differ in the edge and in nothing else"
cmp -s fixture-upward/Package.swift fixture-clean/Package.swift && bad "the two Package.swift files are identical, so the second case proves nothing"
ok "the upward and clean Package.swift differ"
for f in Sources/LowLayer/Low.swift Sources/TopLayer/Top.swift LAYER-MAP.md; do
  cmp -s "fixture-upward/$f" "fixture-clean/$f" || bad "$f differs between the two fixtures"
done
ok "the sources and the layer map are identical between the two fixtures"

echo "--- both scripts are the ci bytes that govern our gates"
psha=$(sha256sum check/layer_check.py | cut -d' ' -f1)
[ "$psha" = "bb88a5c6c47f40940c70b8cc1458c0501a80c50d0a15c74273c39a139e88fcf6" ] || bad "the python is not ci/layer_check.py at 85ef59f0b: $psha"
ok "python sha256 bb88a5c6, ci/layer_check.py at 85ef59f0b"
wsha=$(sha256sum check/layer-check.sh | cut -d' ' -f1)
[ "$wsha" = "621df8f4acd57d551920a96dabc3d32bfdbec72bf6ed584f9b072a77dc93a737" ] || bad "the wrapper is not ci/layer-check.sh at 85ef59f0b: $wsha"
ok "wrapper sha256 621df8f4, ci/layer-check.sh at 85ef59f0b"

echo "SELFTEST_OK checks=$checks cases=4"
