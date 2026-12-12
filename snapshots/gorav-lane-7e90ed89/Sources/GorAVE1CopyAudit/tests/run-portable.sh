#!/bin/sh
# AUTHORED NEW (2026-12-10, lane/gor/e1-native-prep).
# Portable runner for the E1 CPU-frame-copy audit: no Swift, no Apple SDK, no
# network. Compiles the SAME C core the Swift decoder imports and drives fake
# frame flows through it, so the counter's increment/no-increment behaviour is
# provable on any host with a C compiler.
#
# Usage: sh Sources/GorAVE1CopyAudit/tests/run-portable.sh
# Exit: 0 = all checks pass, non-zero = failure (compiler or assertion).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$here/../../.." && pwd)
out=${TMPDIR:-/tmp}/e1-copy-audit-portable
cc_bin=${CC:-cc}

"$cc_bin" -std=c11 -Wall -Wextra -Werror -O2 \
    -I "$root/Sources/GorAVE1CopyAudit/include" \
    "$root/Sources/GorAVE1CopyAudit/src/gorav_e1_copy_audit.c" \
    "$here/test_e1_copy_audit.c" \
    -o "$out"
"$out"

# The gate's own line, printed from the same core: the native gate binary prints
# exactly these two lines (E1-COPY-AUDIT / E1-COPY-GATE) for a real run, so the
# shape the Mac run must produce is checkable here first. A run with no frames,
# a missing hwdec or any copy in any bucket is FAIL with the reason named.
demo=${TMPDIR:-/tmp}/e1-copy-audit-gate-demo
"$cc_bin" -std=c11 -Wall -Wextra -Werror -O2 \
    -I "$root/Sources/GorAVE1CopyAudit/include" \
    "$root/Sources/GorAVE1CopyAudit/src/gorav_e1_copy_audit.c" \
    "$here/gate_demo.c" \
    -o "$demo"
"$demo"
