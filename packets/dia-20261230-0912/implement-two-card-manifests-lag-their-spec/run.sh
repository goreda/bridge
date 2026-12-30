#!/bin/bash
# Measure the two card manifests against the bytes in their own directories. This run is the card's own
# measurement: at the cut it prints the mismatches by name, and it prints CARD_MANIFEST_OK only when every row
# agrees with its file AND every file carries a row.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
cards="packets/dia-20261220-0523/cards/gorav-playbackcore-blob packets/dia-20261220-0523/cards/middots-main-sha-ref-binding"
fails=0; rows=0; cards_seen=0
for c in $cards; do
    [ -f "$c/MANIFEST.tsv" ] || { echo "MISSING_MANIFEST $c"; fails=$((fails+1)); continue; }
    cards_seen=$((cards_seen+1))
    while IFS=$'\t' read -r path bytes sha role; do
        case "$path" in path|''|'#'*) continue;; esac
        rows=$((rows+1))
        f="$c/$path"
        if [ ! -f "$f" ]; then echo "NO_SUCH_FILE $c/$path (row says $bytes B)"; fails=$((fails+1)); continue; fi
        actual_bytes=$(stat -c%s "$f"); actual_sha=$(sha256sum "$f" | cut -d' ' -f1)
        [ "$actual_bytes" = "$bytes" ] || { echo "STALE_BYTES $c/$path row=$bytes disk=$actual_bytes"; fails=$((fails+1)); }
        [ "$actual_sha" = "$sha" ] || { echo "STALE_SHA $c/$path row=$sha disk=$actual_sha"; fails=$((fails+1)); }
    done < "$c/MANIFEST.tsv"
    # a file with no row is the other half of a stale record
    while IFS= read -r f; do
        grep -qF -- "$(printf '%s\t' "$f")" "$c/MANIFEST.tsv" || { echo "NO_ROW $c/$f"; fails=$((fails+1)); }
    done < <( cd "$c" && find . -type f ! -name MANIFEST.tsv | sed 's|^\./||' | sort )
done
if [ "$fails" -eq 0 ]; then
    echo "CARD_MANIFEST_OK cards=$cards_seen rows=$rows mismatch=0"
    exit 0
fi
echo "CARD_MANIFEST_RED cards=$cards_seen rows=$rows mismatch=$fails - this is the state the card was cut in"
exit 1
