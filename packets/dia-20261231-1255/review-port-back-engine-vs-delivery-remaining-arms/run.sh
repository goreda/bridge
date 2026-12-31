#!/usr/bin/env bash
# The packet's own shape, measured rather than asserted: two arms named, the return cited, and no payload claimed that
# the packet does not carry.
set -u
here=$(cd "$(dirname "$0")" && pwd)
arms=$(grep -c '^\*\*Arm ' "$here/TASK.md")
accept=$(grep -c 'the build arm green at the return.s sha, and the first delivery copy present' "$here/TASK.md")
files=$(find "$here/files" -type f 2>/dev/null | wc -l | tr -d ' ')
ret=$(grep -c 'returns/review-port-back-engine-vs-delivery/RETURN.md' "$here/TASK.md")
arch=$(grep -o 'fe19a8172fc29e80cc95d84f3150493313fea17f11c5fa4cff664e57615e827d' "$here/SPEC.json" | head -1)
rc=0
[ "$arms" = "2" ] || { echo "REMAINING_ARMS_BAD arms=$arms"; rc=1; }
[ "$accept" = "1" ] || { echo "REMAINING_ARMS_BAD acceptance_line=$accept"; rc=1; }
[ "$ret" -ge 1 ] || { echo "REMAINING_ARMS_BAD return_cited=$ret"; rc=1; }
[ -n "$arch" ] || { echo "REMAINING_ARMS_BAD archive_sha=missing"; rc=1; }
echo "REMAINING_ARMS_MEASURED arms=$arms acceptance=$accept return_cited=$ret files=$files archive=$arch"
exit $rc
