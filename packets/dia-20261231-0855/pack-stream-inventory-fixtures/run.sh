#!/usr/bin/env bash
# The pack's own measurement: the packet is internally true, and it is the set the spec describes.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")"
fail=0
n=0

# 1. every MANIFEST row matches the bytes beside it, and no payload file is missing from the manifest
while IFS=$'\t' read -r path bytes sha role; do
  [ "$path" = "path" ] && continue
  n=$((n+1))
  if [ ! -f "$path" ]; then echo "MISSING $path"; fail=1; continue; fi
  b=$(wc -c < "$path"); s=$(sha256sum "$path" | cut -d' ' -f1)
  [ "$b" = "$bytes" ] || { echo "BYTES $path manifest=$bytes actual=$b"; fail=1; }
  [ "$s" = "$sha" ] || { echo "SHA $path manifest=$sha actual=$s"; fail=1; }
done < MANIFEST.tsv

# 2. the payload is 24 entries and 716872 bytes, over 22 distinct blobs - the numbers the spec names
entries=$(find files/StreamInventoryFixtures -type f | wc -l)
bytes=$(find files/StreamInventoryFixtures -type f -exec wc -c {} + | tail -1 | awk '{print $1}')
blobs=$(find files/StreamInventoryFixtures -type f -exec sh -c 'git hash-object "$1"' _ {} \; | sort -u | wc -l)
[ "$entries" = "24" ] || { echo "ENTRIES actual=$entries want=24"; fail=1; }
[ "$bytes" = "716872" ] || { echo "PAYLOAD_BYTES actual=$bytes want=716872"; fail=1; }
[ "$blobs" = "22" ] || { echo "BLOBS actual=$blobs want=22"; fail=1; }

# 3. the two excluded containers are absent, by name, and no file with their names travelled
for bad in att.mkv aac/att.mkv; do
  [ -e "files/StreamInventoryFixtures/$bad" ] && { echo "EXCLUDED_PRESENT $bad"; fail=1; }
done

# 4. no container in the pack carries an embedded attachment: the gate is run over the whole set, not a sample
gate=""
for cand in ../../../tools/check-media-attachments.py tools/check-media-attachments.py; do
  [ -f "$cand" ] && gate="$cand" && break
done
if [ -n "$gate" ]; then
  out=$(python3 "$gate" files/StreamInventoryFixtures 2>&1) || true
  printf '%s\n' "$out" | grep -E '^MEDIA_ATTACHMENT ' && { echo "ATTACHMENT_IN_PACK"; fail=1; }
  printf '%s\n' "$out" | grep -E '^MEDIA_ATTACHMENTS ' || { echo "GATE_UNMEASURED the gate printed no count"; fail=1; }
else
  echo "GATE_UNMEASURED tools/check-media-attachments.py not found from this directory"
  fail=1
fi

# 5. the landing assertion is an assert naming this directory
grep -q '^assert .*packets/dia-20261231-0855/pack-stream-inventory-fixtures' LANDING.txt \
  || { echo "LANDING is not an assert naming this directory"; fail=1; }

echo "source=packet=packets/dia-20261231-0855/pack-stream-inventory-fixtures files=$n entries=$entries bytes=$bytes blobs=$blobs"
if [ "$fail" = "0" ]; then echo "STREAM_INVENTORY_PACK_MEASURED entries=$entries bytes=$bytes blobs=$blobs"; exit 0; fi
echo "STREAM_INVENTORY_PACK_FAILED"; exit 1
