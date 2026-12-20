#!/bin/bash
# transcode-manifest-digests: transcode gets a manifest it can verify, because it has none.
# The card ships the writer and the checker together: the manifest is produced from the tree, then
# the same bytes are verified against it. Revision 2 - the second branch of the SPEC is the one that
# applies: transcode's tree carries no FILES.tsv digest manifest.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
# transcode has no tree on the bridge yet; the fixture is a stand-in tree of the same shape, and the
# moment transcode's tree arrives the same run.sh takes it as $1.
FIXTURE="${1:-$ROOT/snapshots/middots-lane1-6db9794}"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: the writer produces a manifest for a tree that has none"
ARM=$(mktemp -d); cp -r "$FIXTURE/." "$ARM/"; rm -f "$ARM/FILES.tsv"
out=$(python3 files/write-manifest.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "WRITER_EXIT_$rc"; fails=$((fails+1)); }
[ -f "$ARM/FILES.tsv" ] || { echo "NO_MANIFEST_WRITTEN"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the manifest it wrote verifies against the same tree"
out=$(python3 files/check-two-digests.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "ROUNDTRIP_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^DIGESTS_OK " && echo "OK roundtrip line" || { echo "ROUNDTRIP_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the writer is idempotent, two runs are byte-identical"
FIRST=$(mktemp); cp "$ARM/FILES.tsv" "$FIRST"   # outside the tree: the copy must not become a listed file
python3 files/write-manifest.py "$ARM" >/dev/null 2>&1
if cmp -s "$ARM/FILES.tsv" "$FIRST"; then echo "OK idempotent"; else echo "NOT_IDEMPOTENT"; fails=$((fails+1)); fi
rm -f "$FIRST"

checks=$((checks+1)); echo "case 4: red, one file tampered after the manifest was written"
printf " " >> "$ARM/app.js"
out=$(python3 files/check-two-digests.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "sha256 mismatch app.js" && echo "OK sha line" || { echo "SHA_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^git_blob mismatch app.js manifest=" && echo "OK blob line" || { echo "BLOB_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
