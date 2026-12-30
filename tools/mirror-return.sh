#!/bin/sh
# The return mirror gate: the returned bytes and the mirror commit's message, before the commit.
#
#   sh tools/mirror-return.sh returns/<id> "<the mirror commit message>"
#
# Two checks, the same two the tree gate and the push workflow run, and one verdict line. Red means: do not
# mirror, and the line names which check failed. The return's own evidence is gated separately by
# tools/check-return-evidence.py; this script does not change that gate, and it does not replace the sums.
set -u
d=${1:?usage: mirror-return.sh <return-dir> "<the mirror commit message>"}
msg=${2-}
fail=0
echo "== product source: every line of the returned files, judged at the path it will occupy"
python3 tools/check-bridge-privacy.py --incoming "$d" --as "$d" || fail=1
echo "== the privacy certificate: judged against the private list here, where the list is readable, and bound to these bytes"
python3 tools/check-bridge-privacy.py --certificate "$d" --as "$d" || fail=1
python3 tools/check-bridge-privacy.py --expect-certificate "$d" || fail=1
echo "== the mirror commit message"
python3 tools/check-bridge-privacy.py --message "$msg" || fail=1
if [ "$fail" -ne 0 ]; then echo "RETURN_MIRROR_RED - do not mirror" >&2; exit 1; fi
echo "RETURN_MIRROR_OK $d"
