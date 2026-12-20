#!/bin/bash
# The CVPixelBuffer handoff check: no compiler, no Mac, one verdict line.
#
# The warning class it guards (Swift 6 language mode):
#   implicit capture of 'X' requires that 'X' (aka 'X') conforms to 'X'; this is an error in the Swift N language mode
# and the two shapes this repository refuses to answer it with: an @unchecked Sendable conformance, and a suppression flag.
#
# A source check, not a build: it reads the file and decides. It is deliberately narrow - it looks at the one file that
# performs this handoff - so it cannot pass by accident somewhere else.
#
# usage: gorav-sendable-handoff-check.sh <path to Sources/gor/Camera/GorEffects.swift>
set -u
FILE="${1:-}"
if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
    echo "HANDOFF_CHECK verdict=NOT_RUN reason=no-file-given path=${FILE:-<none>}"
    exit 2
fi
bytes=$(wc -c < "$FILE" | tr -d ' ')
lines=$(wc -l < "$FILE" | tr -d ' ')
sha=$(shasum -a 256 "$FILE" 2>/dev/null | cut -d' ' -f1)
[ -z "$sha" ] && sha=$(sha256sum "$FILE" | cut -d' ' -f1)

unchecked=$(grep -c '@unchecked Sendable' "$FILE")
suppress=$(grep -cE 'nonisolated\(unsafe\)|@preconcurrency|GL_SILENCE_DEPRECATION|-Wno-' "$FILE")
# The handoff itself: a retained pointer in, the same +1 consumed on the queue, and no captured pixel-buffer value.
retained=$(grep -c 'Unmanaged.passRetained(pixels)' "$FILE")
taken=$(grep -c 'takeRetainedValue()' "$FILE")
captured=$(grep -cE 'HandedFrame|frame\.buffer' "$FILE")

ok=1
[ "$unchecked" -ne 0 ] && ok=0
[ "$suppress" -ne 0 ] && ok=0
[ "$retained" -lt 1 ] && ok=0
[ "$taken" -lt 1 ] && ok=0
[ "$captured" -ne 0 ] && ok=0

verdict=PASS
[ "$ok" -eq 0 ] && verdict=FAIL
echo "HANDOFF_CHECK verdict=$verdict unchecked=$unchecked suppress=$suppress pass_retained=$retained take_retained=$taken captured_buffer_value=$captured file=$FILE bytes=$bytes lines=$lines sha256=$sha"
[ "$ok" -eq 0 ] && exit 1
exit 0
