#!/bin/sh
# gorav G-050j: the ONE place the provider patch is applied, for every build path.
#
# Why this file exists: the CI workflow patched the pinned source and the owner build script did
# not, and nothing tied either of them to the patch the lock names. Two copies of a build step
# diverge; one shared step cannot. This script verifies the patch against a lock, applies it, and
# verifies the result, so any build path that forgets to call it has a visible hole where the patch
# step should be (see scripts/check-provider-patch-single-path.sh).
#
# usage: apply-provider-patch.sh <ffmpeg-source-dir> <lock-json>
#   <ffmpeg-source-dir>  the extracted pinned source tree (contains libavformat/http.c)
#   <lock-json>          a lock with "patch_sha256", and optionally "http_c_sha256" as a
#                        post-condition. The digest has one home; this script holds none.
set -eu
src=${1:?usage: apply-provider-patch.sh <ffmpeg-source-dir> <lock-json>}
lock=${2:?usage: apply-provider-patch.sh <ffmpeg-source-dir> <lock-json>}
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
patch_file="$here/gorav-7.1-http-redirect-crosshost.patch"

sha() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
    else shasum -a 256 "$1" | cut -d' ' -f1; fi
}
field() {
    python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ""))' "$1" "$2"
}

[ -f "$src/libavformat/http.c" ] || { echo "apply-provider-patch: not an FFmpeg source tree: $src" >&2; exit 2; }
[ -f "$patch_file" ] || { echo "apply-provider-patch: patch missing: $patch_file" >&2; exit 2; }

want_patch=$(field "$lock" patch_sha256)
[ -n "$want_patch" ] || { echo "apply-provider-patch: $lock has no patch_sha256" >&2; exit 2; }
got_patch=$(sha "$patch_file")
[ "$got_patch" = "$want_patch" ] || {
    echo "apply-provider-patch: patch digest mismatch" >&2
    echo "  expected $want_patch" >&2
    echo "  found    $got_patch  ($patch_file)" >&2
    exit 3
}

if grep -q 'gorav G-050j' "$src/libavformat/http.c"; then
    echo "apply-provider-patch: guard already present in $src" >&2
    exit 4
fi

( cd "$src" && patch -p1 --forward --silent < "$patch_file" )

want_http=$(field "$lock" http_c_sha256)
if [ -n "$want_http" ]; then
    got_http=$(sha "$src/libavformat/http.c")
    [ "$got_http" = "$want_http" ] || {
        echo "apply-provider-patch: patched http.c digest mismatch" >&2
        echo "  expected $want_http" >&2
        echo "  found    $got_http" >&2
        exit 5
    }
fi
echo "apply-provider-patch: patch $got_patch applied to $src; http.c $(sha "$src/libavformat/http.c")"
