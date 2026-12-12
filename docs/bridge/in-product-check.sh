#!/bin/sh
# Usage: docs/bridge/in-product-check.sh <card:path:kind> [...]
#        kind = new  (the card INTRODUCES this file - the only case `in-product` can answer)
#        kind = edit (the card MODIFIES a shipped file - presence proves nothing, it was always there)
#
# Answers the question the queue's `in-product` column asks: is the file a card introduces actually in
# the PRODUCT repo? The probe is `tools github get-file-content` against goreda/gorav's default branch,
# because that is the only place the answer lives - a bridge commit proves nothing about the product.
#
# Measured 2026-12-12: run against `in2-192:.../IdleReading.swift` and `in2-202:.../HostTransform.swift`
# it printed `in-product` for both - and both files were shipped BEFORE those cards. A probe that cannot
# tell "the card delivered this" from "this was already there" answers a narrower question than the
# column asks, so the kind is now required and an edit row is never counted as in-product.
#
# Example:
#   sh docs/bridge/in-product-check.sh in2-217:Sources/GorAVPlaybackCore/DisplaySize.swift:new
#
# Exit 0 when every new-file row is present, 1 when any is missing, 2 when the probe cannot answer,
# 3 when the CALLER left out the kind. 2 and 3 are different classes and must not share a code:
# 2 is the state of the world (no CLI, no network), 3 is a mistake in the invocation. A caller that
# cannot tell them apart retries the wrong one.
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
for spec in "$@"; do
    card=${spec%%:*}
    rest=${spec#*:}
    kind=${rest##*:}
    path=${rest%:*}
    case "$kind" in
        new|edit) ;;
        *) echo "UNSPECIFIED  $card  $path  - say :new or :edit; the column cannot be answered without it" >&2; exit 3 ;;
    esac
    if tools github get-file-content --owner goreda --repo gorav --path "$path" --json >/dev/null 2>&1; then
        if [ "$kind" = "edit" ]; then
            echo "present (edit - presence proves nothing)  $card  $path"
        else
            echo "in-product  $card  $path"
        fi
    else
        if [ "$kind" = "edit" ]; then
            echo "GONE (edit - the shipped file a card edits is missing from the product)  $card  $path"
            rc=1
        else
            echo "MISSING     $card  $path"
            rc=1
        fi
    fi
done
exit $rc
