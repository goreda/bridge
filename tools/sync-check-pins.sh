#!/bin/sh
# One source, many packets: every packet's check_pins.py is a copy of tools/check_pins.py.
# Run after any change to the canonical file; a packet whose copy differs is rewritten, and the
# count of rewritten copies is printed. Nothing else in a packet is touched.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/tools/check_pins.py"
[ -f "$src" ] || { echo "REFUSED NO_SOURCE $src"; exit 2; }
want=$(sha256sum "$src" | cut -d' ' -f1)
n=0; same=0
for f in $(find "$root/packets" -type f -name check_pins.py | sort); do
  have=$(sha256sum "$f" | cut -d' ' -f1)
  if [ "$have" = "$want" ]; then same=$((same+1)); else cp "$src" "$f"; n=$((n+1)); fi
done
echo "sync-check-pins: source=$want rewritten=$n already_current=$same"
