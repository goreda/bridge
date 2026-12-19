#!/bin/sh
# One command. Standard library only, no compiler, nothing written beside the payload.
#
# Three things are proven here, in this order:
#   1. the gorav tree in this packet is the pinned tree (file count, total bytes, empty-file count, and the two
#      file digests the card names), so a run on it is a run on gorav main f0d172a7 and not on something else;
#   2. the layer check runs on that tree with the packet's own script bytes and comes back with the recorded
#      SUMMARY fields;
#   3. the two entry points produce the two different exit codes the card is about: rc 1 only from the python
#      run directly, rc 0 from the shell wrapper, which always passes --report-only.
# Every assertion is a return code, a count or a structured SUMMARY field. No assertion compares the text of a
# FAIL or WARN line, because those lines carry an absolute path that depends on where the tree sits.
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
sha_of() { sha256sum "$1" | cut -d' ' -f1; }

echo "--- the tree in this packet is the pinned tree"
n=$(find gorav-tree -type f | wc -l | tr -d ' ')
[ "$n" -eq 629 ] || bad "the tree holds $n files, not 629"
ok "tree file count 629"
b=$(find gorav-tree -type f -exec cat {} + | wc -c | tr -d ' ')
[ "$b" -eq 199224 ] || bad "the tree holds $b bytes, not 199224"
ok "tree byte count 199224"
z=$(find gorav-tree -type f -size 0 | wc -l | tr -d ' ')
[ "$z" -eq 359 ] || bad "the tree holds $z empty files, not 359"
ok "empty files by construction 359"
psha=$(sha_of gorav-tree/Package.swift)
[ "$psha" = "115612c30d5cc7cf981b30a8493094a188e9a34f59df8062c72e9f364556dc5a" ] || bad "gorav-tree/Package.swift is not the pinned file: $psha"
ok "Package.swift sha256 115612c3"
[ "$(wc -c < gorav-tree/Package.swift | tr -d ' ')" -eq 40135 ] || bad "Package.swift is not 40135 bytes"
ok "Package.swift 40135 bytes"
msha=$(sha_of gorav-tree/LAYER-MAP.md)
[ "$msha" = "fb68b7ada05efe587a5c15005e2aae4c1bf229a2655eca6cd63b0d44eb022310" ] || bad "gorav-tree/LAYER-MAP.md is not the pinned map: $msha"
ok "LAYER-MAP.md sha256 fb68b7ad"
[ "$(wc -c < gorav-tree/LAYER-MAP.md | tr -d ' ')" -eq 1448 ] || bad "LAYER-MAP.md is not 1448 bytes"
ok "LAYER-MAP.md 1448 bytes"

echo "--- the check on the packet's tree, python run directly"
set +e
tout=$(python3 check/layer_check.py gorav-tree --package gorav-tree/Package.swift --layer-map gorav-tree/LAYER-MAP.md 2>&1)
trc=$?
set -e
[ "$trc" -eq 0 ] || bad "the python on the packet's tree exited $trc, not 0: $(printf '%s\n' "$tout" | grep '^SUMMARY ')"
ok "python on the packet's tree: rc=0"
printf '%s\n' "$tout" | grep -q '^SUMMARY files=539 targets=23 packageEdges=350 conditionedEdges=12 WARN=1 FAIL=0$' || bad "the SUMMARY on the packet's tree is not the recorded one: $(printf '%s\n' "$tout" | grep '^SUMMARY ')"
ok "python on the packet's tree: SUMMARY files=539 targets=23 packageEdges=350 conditionedEdges=12 WARN=1 FAIL=0"
printf '%s\n' "$tout" | grep -q '^WARN ' || bad "the run printed no WARN line, so the recorded WARN=1 is not accounted for"
ok "python on the packet's tree: the WARN line is printed"

echo "--- the check on the packet's tree, shell wrapper"
set +e
twout=$(sh check/layer-check.sh gorav-tree/Package.swift gorav-tree/LAYER-MAP.md 2>&1)
twrc=$?
set -e
[ "$twrc" -eq 0 ] || bad "the wrapper on the packet's tree exited $twrc, not 0"
ok "wrapper on the packet's tree: rc=0"
printf '%s\n' "$twout" | grep -q '^SUMMARY files=539 targets=23 packageEdges=350 conditionedEdges=12 WARN=1 FAIL=0$' || bad "the wrapper's SUMMARY on the packet's tree differs: $(printf '%s\n' "$twout" | grep '^SUMMARY ')"
ok "wrapper on the packet's tree: the same SUMMARY line"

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
psha=$(sha_of check/layer_check.py)
[ "$psha" = "bb88a5c6c47f40940c70b8cc1458c0501a80c50d0a15c74273c39a139e88fcf6" ] || bad "the python is not ci/layer_check.py at 85ef59f0b: $psha"
ok "python sha256 bb88a5c6, ci/layer_check.py at 85ef59f0b"
wsha=$(sha_of check/layer-check.sh)
[ "$wsha" = "621df8f4acd57d551920a96dabc3d32bfdbec72bf6ed584f9b072a77dc93a737" ] || bad "the wrapper is not ci/layer-check.sh at 85ef59f0b: $wsha"
ok "wrapper sha256 621df8f4, ci/layer-check.sh at 85ef59f0b"

echo "--- every digest this packet pins is a full 64-character sha256"
for s in "$psha" "$wsha" 115612c30d5cc7cf981b30a8493094a188e9a34f59df8062c72e9f364556dc5a fb68b7ada05efe587a5c15005e2aae4c1bf229a2655eca6cd63b0d44eb022310; do
  [ "${#s}" -eq 64 ] || bad "a pinned digest is ${#s} characters, not 64: $s"
  printf '%s' "$s" | grep -Eq '^[0-9a-f]{64}$' || bad "a pinned digest is not lowercase hex: $s"
done
ok "all four pinned digests are 64-character lowercase hex"

echo "SELFTEST_OK checks=$checks cases=4"
