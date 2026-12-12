#!/bin/sh
# Usage: docs/bridge/in-product-check.sh <card:path> [<card:path> ...]
#
# Answers the question the queue's `in-product` column asks: is the file a card introduces actually in
# the PRODUCT repo? The probe is `tools github get-file-content` against goreda/gorav's default branch,
# because that is the only place the answer lives - a bridge commit proves nothing about the product.
#
# Example:
#   sh docs/bridge/in-product-check.sh in2-217:Sources/GorAVPlaybackCore/DisplaySize.swift
#
# Exit 0 when every file is present, 1 when any is missing.
set -e
# A probe that cannot reach the product repo must not print MISSING: "I could not ask" and "it is not
# there" are different answers, and the whole point of this column is that they stop being confused.
# Control probe: a file that is certainly in the product. If the control cannot be read, the probe is
# broken (no CLI, no network, no auth) and every answer below would be a false MISSING - so say
# UNMEASURABLE and stop.
if ! tools github get-file-content --owner goreda --repo gorav --path Package.swift --json >/dev/null 2>&1; then
    echo "UNMEASURABLE: the control (goreda/gorav Package.swift) could not be read, so this probe cannot answer." >&2
    echo "UNMEASURABLE is not MISSING: run this where the tools CLI can reach GitHub." >&2
    exit 2
fi
rc=0
for pair in "$@"; do
    card=${pair%%:*}
    path=${pair#*:}
    if tools github get-file-content --owner goreda --repo gorav --path "$path" --json >/dev/null 2>&1; then
        echo "in-product  $card  $path"
    else
        echo "MISSING     $card  $path"
        rc=1
    fi
done
exit $rc
