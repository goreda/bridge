#!/bin/sh
# gor G-050j: one patch, two locks, checked before every provider build.
#
# The provider inputs are owner-provided (Packages/gorav-provider); the patch step and its lock are
# carried in by tools/sync-gorav-vendor.py (Packages/gorav/archive/kits/ffmpeg-configure-diff). Both
# name the same patch. A silent disagreement here means the two build paths apply different bytes,
# which is the failure this whole change exists to prevent.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
field() {
    python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' "$1" "$2"
}
mine="$root/Packages/gorav-provider/ffmpeg-provider-source-lock-7.1.json"
kit="$root/Packages/gorav/archive/kits/ffmpeg-configure-diff/provider-patch.lock.json"
patch_file="$root/Packages/gorav/archive/kits/ffmpeg-configure-diff/gorav-7.1-http-redirect-crosshost.patch"
for f in "$mine" "$kit" "$patch_file"; do
    [ -f "$f" ] || { echo "check-provider-patch-lock: missing $f" >&2; exit 2; }
done
fail=0
for key in patch_sha256 http_c_sha256; do
    a=$(field "$mine" "$key"); b=$(field "$kit" "$key")
    [ -n "$a" ] || { echo "check-provider-patch-lock: provider lock has no $key" >&2; fail=1; continue; }
    [ "$a" = "$b" ] || { echo "check-provider-patch-lock: $key drift: $a vs $b" >&2; fail=1; }
done
want=$(field "$mine" patch_sha256)
got=$(sha256sum "$patch_file" | cut -d' ' -f1)
[ "$want" = "$got" ] || { echo "check-provider-patch-lock: carried patch bytes do not match the lock: $got" >&2; fail=1; }
[ "$fail" = 0 ] && echo "check-provider-patch-lock: one patch ($want)"
exit "$fail"
