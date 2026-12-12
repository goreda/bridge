#!/bin/sh
# Usage: docs/bridge/precut-file-check.sh <new-file-name>...
#
# Before a card is cut, every file name it introduces is checked against every packet the desk has
# already written. A name that is already taken is a silent overwrite waiting to happen: the second
# card's bytes replace the first card's, and the first card's acceptance number stops describing the
# file that is on main.
#
# Exit 0 when every name is free, 1 when any name is taken.
set -e
rc=0
for name in "$@"; do
    hits=$(find packets -path '*/files/*' -name "$name" -exec dirname {} \; 2>/dev/null | sort -u)
    if [ -n "$hits" ]; then
        echo "TAKEN $name"
        printf '%s\n' "$hits" | sed 's/^/  /'
        rc=1
    else
        echo "free  $name"
    fi
done
exit $rc
