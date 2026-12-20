#!/bin/sh
# gor build-free install gate (owner 2026-12-17 10:23; extended 2026-12-19).
#
# The update must not compile. When CI has published the product, the install takes those exact bytes:
# one zip, its sha256 sidecar and a MANIFEST that names the commit it was built from. This file is the
# only gate between those bytes and the installed app, and it refuses on any doubt: no directory, no
# sidecar, no manifest, hash mismatch, commit mismatch, a writable store entry, a bundle without its
# executable, a bad or unverifiable signature, a size over the cap.
#
# A refusal is not an error. The caller falls through to today's build path, unchanged, and prints one
# line saying so. Nothing here writes outside its own temp directory until every check has passed, and
# it stages into the build's own stage directory, never onto the installed app: the swap, its backup
# and the signing-continuity check stay where they already are, in build.sh.
#
# Env:
#   GOR_ARTIFACT_DIR         directory holding gor.zip, gor.zip.sha256, MANIFEST
#   GOR_ARTIFACT_STORE       when DIR is unset, DIR = STORE/<GOR_ARTIFACT_EXPECT_SHA>
#   GOR_ARTIFACT_EXPECT_SHA  the delivery commit this install applies; the manifest must name it
#   GOR_ARTIFACT_STAGE_APP   where the verified bundle is placed (default: $project_root/gor.app)
#   GOR_ARTIFACT_TARGET      older name for STAGE_APP (kept so an older caller still means the same)
#   GOR_ARTIFACT_TEAM        when set, the signature must carry this TeamIdentifier (Developer ID case)
#   GOR_ARTIFACT_MAX_ZIP     bytes, default 2147483648
#   GOR_ARTIFACT_MAX_APP     inflated bytes, default 4294967296
#   GOR_TMP_ROOT             temp root (default TMPDIR or /tmp)
#
# POSIX sh on purpose: tools/gor-artifact-verify-test.sh exercises this same code on Linux.

gor_artifact_say() { printf 'artifact: %s\n' "$*" >&2; }
gor_artifact_sha() { shasum -a 256 "$1" 2>/dev/null | awk 'NR==1{print $1}'; }
gor_artifact_refuse() { gor_artifact_say "refused ($1)"; return 1; }
gor_artifact_short() { printf '%s' "$1" | cut -c1-12; }

# stat(1) differs: BSD takes -f, GNU takes -c. The BSD attempt's own output is discarded when it fails,
# because a GNU stat -f writes filesystem lines to stdout before it exits non-zero.
gor_artifact_mode() { # octal permission bits of a path
    if _v=$(stat -f '%Lp' "$1" 2>/dev/null); then printf '%s' "$_v"; return 0; fi
    stat -c '%a' "$1" 2>/dev/null
}
gor_artifact_bytes() {
    if _v=$(stat -f '%z' "$1" 2>/dev/null); then printf '%s' "$_v"; return 0; fi
    stat -c '%s' "$1" 2>/dev/null
}
gor_artifact_manifest() { # key -> first value in a line-oriented MANIFEST
    sed -n "s/^$1=//p" "$2" 2>/dev/null | head -1
}

# A store entry must not be writable by anyone but its owner: on this Mac that is the runner's user,
# not the owner's own account, so ownership is not compared to the caller - only that it is unambiguous.
gor_artifact_trusted_entry() { # path
    _m=$(gor_artifact_mode "$1")
    case "$_m" in ''|*[!0-7]*) return 1 ;; esac
    [ $(( 0$_m & 18 )) -eq 0 ] || return 1
    [ -L "$1" ] && return 1
    return 0
}

gor_artifact_verify() {
    dir=${GOR_ARTIFACT_DIR:-}
    [ -n "$dir" ] || { gor_artifact_say 'no artifact directory: the build runs as before'; return 1; }
    [ -d "$dir" ] || { gor_artifact_refuse "no-directory $dir"; return 1; }
    gor_artifact_trusted_entry "$dir" || { gor_artifact_refuse "writable-or-aliased-directory $dir"; return 1; }

    zip="$dir/gor.zip"; sum="$dir/gor.zip.sha256"; man="$dir/MANIFEST"
    for f in "$zip" "$sum" "$man"; do
        [ -f "$f" ] || { gor_artifact_refuse "missing $(basename "$f")"; return 1; }
        gor_artifact_trusted_entry "$f" || { gor_artifact_refuse "writable-or-aliased $(basename "$f")"; return 1; }
    done

    # The manifest is what binds the bytes to a commit. Without a commit to compare, refuse: an
    # artifact that cannot be tied to the tree being installed is a stale artifact waiting to happen.
    want_sha=${GOR_ARTIFACT_EXPECT_SHA:-}
    case "$want_sha" in
        *[!0-9a-f]*|'') gor_artifact_refuse "no-expected-commit"; return 1 ;;
    esac
    [ ${#want_sha} -eq 40 ] || { gor_artifact_refuse "expected-commit-not-40-hex"; return 1; }
    have_sha=$(gor_artifact_manifest commit "$man")
    [ "$have_sha" = "$want_sha" ] || { gor_artifact_refuse "commit-mismatch manifest=${have_sha:-none} want=${want_sha}"; return 1; }
    [ "$(gor_artifact_manifest schema "$man")" = 1 ] || { gor_artifact_refuse 'manifest-schema'; return 1; }
    [ "$(gor_artifact_manifest export_provider "$man")" = true ] || { gor_artifact_refuse 'export-provider-absent (the app would lose export)'; return 1; }

    zip_bytes=$(gor_artifact_bytes "$zip")
    case "$zip_bytes" in ''|*[!0-9]*) gor_artifact_refuse 'zip-size-unreadable'; return 1 ;; esac
    max_zip=${GOR_ARTIFACT_MAX_ZIP:-2147483648}
    [ "$zip_bytes" -le "$max_zip" ] || { gor_artifact_refuse "zip-too-large bytes=$zip_bytes max=$max_zip"; return 1; }

    want=$(awk 'NR==1{print $1}' "$sum")
    case "$want" in *[!0-9a-f]*|'') gor_artifact_refuse 'sidecar-unreadable'; return 1 ;; esac
    [ ${#want} -eq 64 ] || { gor_artifact_refuse 'sidecar-not-sha256'; return 1; }
    got=$(gor_artifact_sha "$zip")
    [ "$want" = "$got" ] || { gor_artifact_refuse "zip-sha256-mismatch want=$(gor_artifact_short "$want") got=$(gor_artifact_short "$got")"; return 1; }
    man_sha=$(gor_artifact_manifest zip_sha256 "$man")
    [ "$man_sha" = "$got" ] || { gor_artifact_refuse "manifest-sha256-mismatch"; return 1; }

    tmp=$(mktemp -d "${GOR_TMP_ROOT:-${TMPDIR:-/tmp}}/artifact-stage.XXXXXX") || { gor_artifact_refuse 'no-temp'; return 1; }
    # ditto on macOS keeps the bundle's own metadata; unzip is the POSIX-box path the test uses.
    if command -v ditto >/dev/null 2>&1; then
        ditto -x -k "$zip" "$tmp" >/dev/null 2>&1 || { rm -rf "$tmp"; gor_artifact_refuse 'unzip-failed'; return 1; }
    else
        unzip -q "$zip" -d "$tmp" || { rm -rf "$tmp"; gor_artifact_refuse 'unzip-failed'; return 1; }
    fi
    app="$tmp/${app_name:-gor}.app"
    if [ ! -d "$app" ]; then rm -rf "$tmp"; gor_artifact_refuse 'no-app-in-zip'; return 1; fi
    if [ ! -x "$app/Contents/MacOS/${app_name:-gor}" ]; then rm -rf "$tmp"; gor_artifact_refuse 'no-executable'; return 1; fi
    if ! grep -q 'com.gokcebalkan.gor' "$app/Contents/Info.plist" 2>/dev/null; then
        rm -rf "$tmp"; gor_artifact_refuse 'bundle-id'; return 1
    fi
    app_bytes=$(du -sk "$app" 2>/dev/null | awk 'NR==1{print $1*1024}')
    case "$app_bytes" in ''|*[!0-9]*) app_bytes=0 ;; esac
    max_app=${GOR_ARTIFACT_MAX_APP:-4294967296}
    [ "$app_bytes" -le "$max_app" ] || { rm -rf "$tmp"; gor_artifact_refuse "app-too-large bytes=$app_bytes max=$max_app"; return 1; }
    if ! codesign --verify --deep --strict "$app" >/dev/null 2>&1; then
        rm -rf "$tmp"; gor_artifact_refuse 'signature-unverifiable'; return 1
    fi
    if [ -n "${GOR_ARTIFACT_TEAM:-}" ]; then
        if ! codesign -d --verbose=4 "$app" 2>&1 | grep -q "TeamIdentifier=$GOR_ARTIFACT_TEAM"; then
            rm -rf "$tmp"; gor_artifact_refuse 'team-identifier'; return 1
        fi
    fi

    target=${GOR_ARTIFACT_STAGE_APP:-${GOR_ARTIFACT_TARGET:-${project_root:-.}/${app_name:-gor}.app}}
    rm -rf "$target" || { rm -rf "$tmp"; gor_artifact_refuse "stage-target-busy $target"; return 1; }
    if ! mv "$app" "$target"; then rm -rf "$tmp"; gor_artifact_refuse "stage-move-failed $target"; return 1; fi
    rm -rf "$tmp"
    printf 'ARTIFACT verify commit=%s zip_bytes=%s app_bytes=%s zip_sha256=%s build_id=%s\n' \
        "$(gor_artifact_short "$want_sha")" "$zip_bytes" "$app_bytes" "$(gor_artifact_short "$got")" \
        "$(gor_artifact_manifest build_id "$man")"
    return 0
}

# The name build.sh and the older test call. Same decision, staged instead of installed.
gor_artifact_stage() { gor_artifact_verify; }
gor_artifact_install() { gor_artifact_stage; }
