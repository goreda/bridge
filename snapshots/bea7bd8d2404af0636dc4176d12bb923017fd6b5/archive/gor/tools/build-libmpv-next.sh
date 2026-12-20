#!/bin/bash
# tools/build-libmpv-next.sh: builds the libmpv the export's "libmpv" frame path needs and installs it into gor's vendor (EXPORT-PLAN step 2).
# Why: mpv 0.41's render API has only the old gpu renderer, which refuses Photon's //!PARAM and inline //!TEXTURE blocks (owner run 2026-11-30 22:08: "Unrecognized command
# 'PARAM NG_GAMMA'", probe frames identical with and without the look). mpv master since 37d7b13 (PR #18845, merged 2026-11-22) renders the render API with the gpu-next
# (libplacebo) renderer, the player's renderer, over OpenGL. This script builds that mpv as libmpv only, against a libplacebo built next to it, and installs two files into
# vendor/mpv/lib: libmpv.2.dylib and the libplacebo it links (by @loader_path).
# Safety: Homebrew's mpv, libplacebo and ffmpeg are not changed (only the build tools meson, ninja, pkgconf are installed if missing); the player's mpv is not touched; Vulkan is
# off in both builds (no loader, no MoltenVK in this path); each run builds in its own folder ~/gor-libmpv-next/run-<time>; nothing is deleted; the previous vendor libmpv is
# moved to ~/gor-libmpv-next/backup before the new one is copied in; any failed check stops before the vendor is touched.
# Use: bash tools/build-libmpv-next.sh        Undo: bash tools/build-libmpv-next.sh --restore   (puts the newest backup back)
set -euo pipefail
root="${GOR_ROOT:-$(cd "$(dirname "$0")/.." && pwd -P)}"
vlib="$root/Resources/vendor/mpv/lib"
work="$HOME/gor-libmpv-next"
ts=$(date +%y%m%d-%H%M%S)
run="$work/run-$ts"; src="$run/src"; prefix="$run/prefix"; stage="$run/stage"; backup="$work/backup"
mpv_min=37d7b13   # PR #18845 merge commit: the render API's gpu-next renderer
say() { printf '[libmpv-next] %s\n' "$*"; }
stop() { printf '[libmpv-next] STOP: %s (vendor not touched: %s)\n' "$*" "$vlib" >&2; exit 1; }

if [ "${1:-}" = "--restore" ]; then
    last=$(ls -t "$backup"/libmpv.2.dylib.* 2>/dev/null | awk '!/\.next-/ {print; exit}')
    [ -n "$last" ] || stop "no backup in $backup"
    [ -f "$vlib/libmpv.2.dylib" ] && mv "$vlib/libmpv.2.dylib" "$backup/libmpv.2.dylib.next-$ts"
    cp "$last" "$vlib/libmpv.2.dylib"
    say "restored $last -> $vlib/libmpv.2.dylib (the replaced one is kept as $backup/libmpv.2.dylib.next-$ts)"
    exit 0
fi

[ -d "$vlib" ] || stop "vendor lib folder not found: $vlib"
for c in git brew codesign install_name_tool otool nm; do command -v "$c" >/dev/null || stop "$c not found"; done
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_UPGRADE=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1
for t in meson ninja pkgconf; do
    brew list --formula "$t" >/dev/null 2>&1 || { say "installing build tool $t"; brew install "$t"; }
done
export PATH="$(brew --prefix)/bin:$PATH"
mkdir -p "$src" "$prefix" "$stage" "$backup"
say "run folder $run"

# libplacebo master, OpenGL only. Its submodules carry glad, jinja and markupsafe, so no pip.
say "fetching libplacebo"
git clone --quiet --recursive --shallow-submodules --depth 1 https://code.videolan.org/videolan/libplacebo.git "$src/libplacebo"
pl_sha=$(git -C "$src/libplacebo" rev-parse --short HEAD)
say "building libplacebo $pl_sha"
meson setup "$src/libplacebo/build" "$src/libplacebo" --prefix="$prefix" --libdir=lib --buildtype=release \
    -Dvulkan=disabled -Dopengl=enabled -Dd3d11=disabled -Dshaderc=disabled -Dglslang=disabled -Ddemos=false -Dtests=false
meson install -C "$src/libplacebo/build"

# mpv master (must contain 37d7b13), libmpv only.
say "fetching mpv"
git clone --quiet --depth 600 https://github.com/mpv-player/mpv.git "$src/mpv"
git -C "$src/mpv" merge-base --is-ancestor "$mpv_min" HEAD 2>/dev/null || stop "mpv HEAD does not contain $mpv_min (PR #18845)"
mpv_sha=$(git -C "$src/mpv" rev-parse --short HEAD)
grep -q "MPV_RENDER_PARAM_RENDERER = 23" "$src/mpv/include/mpv/render.h" || stop "render.h has no MPV_RENDER_PARAM_RENDERER = 23 (the export code asks for it by that id)"
say "building libmpv from mpv $mpv_sha"
PKG_CONFIG_PATH="$prefix/lib/pkgconfig:${PKG_CONFIG_PATH:-}" meson setup "$src/mpv/build" "$src/mpv" --prefix="$prefix" --libdir=lib --buildtype=release \
    -Dlibmpv=true -Dcplayer=false -Dvulkan=disabled -Dlua=disabled -Djavascript=disabled \
    -Dmanpage-build=disabled -Dhtml-build=disabled -Dpdf-build=disabled
meson compile -C "$src/mpv/build"
meson install -C "$src/mpv/build"

lib="$prefix/lib/libmpv.2.dylib"
[ -f "$lib" ] || stop "the build produced no $lib"
nm -gU "$lib" | grep -q "_mpv_render_context_create" || stop "$lib has no mpv_render_context_create"
pl_edge=$(otool -L "$lib" | awk '/libplacebo/ {print $1; exit}')
[ -n "$pl_edge" ] || stop "libmpv does not link libplacebo"
case "$pl_edge" in "$prefix"/*) ;; *) stop "libmpv links $pl_edge, not the libplacebo built in $prefix";; esac
pl_name=$(basename "$pl_edge")
[ -f "$prefix/lib/$pl_name" ] || stop "built libplacebo $prefix/lib/$pl_name not found"
if otool -L "$lib" "$prefix/lib/$pl_name" | grep -qi "vulkan\|moltenvk"; then stop "a Vulkan library is linked"; fi

# Stage: relink libplacebo by @loader_path, sign ad hoc; then move the old vendor libmpv to the backup and copy the two files in.
cp "$lib" "$stage/libmpv.2.dylib"; cp "$prefix/lib/$pl_name" "$stage/$pl_name"; chmod u+w "$stage"/*.dylib
install_name_tool -id "@loader_path/$pl_name" "$stage/$pl_name"
install_name_tool -change "$pl_edge" "@loader_path/$pl_name" "$stage/libmpv.2.dylib"
install_name_tool -id "@loader_path/libmpv.2.dylib" "$stage/libmpv.2.dylib"
codesign -f -s - "$stage/$pl_name" "$stage/libmpv.2.dylib"
if otool -L "$stage/libmpv.2.dylib" "$stage/$pl_name" | grep -v ':$' | grep -q "$work"; then stop "a staged dylib still points into $work"; fi
[ -f "$vlib/libmpv.2.dylib" ] && mv "$vlib/libmpv.2.dylib" "$backup/libmpv.2.dylib.$ts"
cp "$stage/$pl_name" "$vlib/$pl_name"
cp "$stage/libmpv.2.dylib" "$vlib/libmpv.2.dylib"
printf 'mpv %s\nlibplacebo %s\nbuilt %s\n' "$mpv_sha" "$pl_sha" "$ts" > "$vlib/libmpv.2.dylib.build.txt"
say "installed $vlib/libmpv.2.dylib (mpv $mpv_sha) and $vlib/$pl_name (libplacebo $pl_sha); previous libmpv kept as $backup/libmpv.2.dylib.$ts"
otool -L "$vlib/libmpv.2.dylib" | awk 'NR>1 {print "[libmpv-next]   " $1}'
say "done. Choose \"libmpv\" in the export menu."
