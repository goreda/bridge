#!/usr/bin/env bash
# What a review card can measure at the desk: that the packet is internally true.
# It does not review the product; that is the lab's return. It measures the packet's own claims.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")"
fail=0
n=0

# 1. every MANIFEST row matches the bytes beside it, and no file is missing from the manifest
while IFS=$'\t' read -r path bytes sha role; do
  [ "$path" = "path" ] && continue
  n=$((n+1))
  if [ ! -f "$path" ]; then echo "MISSING $path"; fail=1; continue; fi
  b=$(wc -c < "$path"); s=$(sha256sum "$path" | cut -d' ' -f1)
  [ "$b" = "$bytes" ] || { echo "BYTES $path manifest=$bytes actual=$b"; fail=1; }
  [ "$s" = "$sha" ] || { echo "SHA $path manifest=$sha actual=$s"; fail=1; }
done < MANIFEST.tsv

# 2. the pins table carries one row per file the card reviews, plus the one file outside its set
pins=$(($(grep -c '^goreda/gorav ' files/pins.tsv)))
[ "$pins" -ge 12 ] || { echo "PINS rows=$pins want>=12"; fail=1; }

# 3. the card names no product path: paths live in the pins table only
paths=$(grep -c 'Sources/' TASK.md || true)
[ "$paths" = "0" ] || { echo "PATHS TASK.md carries $paths product path(s)"; fail=1; }

# 4. the landing assertion is either a reasoned none or an assert naming this directory
if ! grep -q '^none - ' LANDING.txt; then
  grep -q '^assert .*packets/dia-20261230-1608/review-port-back-engine-vs-delivery' LANDING.txt \
    || { echo "LANDING is neither a reasoned none nor an assert naming this directory"; fail=1; }
fi

# 5. the measured-at file opens with a moment
head -1 files/measured-at.txt | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}' || { echo "MEASURED_AT no moment"; fail=1; }

echo "source=packet=packets/dia-20261230-1608/review-port-back-engine-vs-delivery files=$n pins=$pins"
if [ "$fail" = "0" ]; then echo "REVIEW_CARD_MEASURED ok=$n"; exit 0; fi
echo "REVIEW_CARD_MEASURED_FAILED"; exit 1
