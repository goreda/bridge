#!/bin/bash
# Proves the two properties the provider cache exists for, without a Mac:
#   sh tools/ensure-export-provider-cache-test.sh [path/to/ensure-export-provider.sh]
#   1. the provider lands in the cache, not in .build;
#   2. deleting .build (what build.sh:3789 does on a vendor sync) leaves it ready - next run is a cache hit.
set -u
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
P="$work/project"; mkdir -p "$P/tools" "$P/bin" "$work/cache"
script="${1:-$(cd "$(dirname "$0")" && pwd -P)/ensure-export-provider.sh}"
[ -f "$script" ] || { echo "no ensure-export-provider.sh at $script"; exit 1; }
cp "$script" "$P/tools/ensure-export-provider.sh"
# the cache must not live under .build, or build.sh:3789 would delete it on a vendor sync
grep -q 'ROOT="\$PROJECT/.build/export-provider"' "$P/tools/ensure-export-provider.sh" && { echo "FAIL: the provider still lives under .build"; exit 1; }
# neutralise the Apple-silicon gate for this host, and only that line
sed -i 's|^\[ "$(uname -s)" = Darwin \].*$|true|' "$P/tools/ensure-export-provider.sh"
# the recipe: prints exports for --print-env, otherwise builds a prefix in the work dir
cat > "$P/tools/build-export-provider-macos.sh" <<'RECIPE'
#!/bin/bash
if [ "${1:-}" = "--print-env" ]; then printf 'export GOR_EXPORT_PREFIX="%s"\nexport GOR_EXPORT_LINK="-L%s/lib"\n' "$2" "$2"; exit 0; fi
mkdir -p "$2/lib" && : > "$2/lib/provider.a"
RECIPE
for t in cmake pkg-config clang make; do printf '#!/bin/sh\nexit 0\n' > "$P/bin/$t"; chmod +x "$P/bin/$t"; done
printf '#!/bin/sh\nif command -v sha256sum >/dev/null 2>&1; then sha256sum "$3"; else printf "0000000000000000  %s\n" "$3"; fi\n' > "$P/bin/shasum"; chmod +x "$P/bin/shasum"
export PATH="$P/bin:$PATH"
export GOR_EXPORT_CACHE="$work/cache"

out1="$(bash "$P/tools/ensure-export-provider.sh" "$P" 2>"$work/err1")"
rc1=$?
echo "--- run 1 (cold): rc=$rc1"; grep -E 'provider: cache|export provider' "$work/err1" | sed 's/^/    /'
echo "$out1" | sed 's/^/    stdout: /'

rm -rf "$P/.build"   # what build.sh does when gor_clean_key changes (vendor sync)
out2="$(bash "$P/tools/ensure-export-provider.sh" "$P" 2>"$work/err2")"
rc2=$?
echo "--- run 2 (after rm -rf .build): rc=$rc2"; grep -E 'provider: cache|export provider' "$work/err2" | sed 's/^/    /'
echo "$out2" | sed 's/^/    stdout: /'

fail=0
grep -q 'provider: cache miss' "$work/err1" || { echo "FAIL: run 1 did not report a cache miss"; fail=1; }
grep -q 'provider: cache hit' "$work/err2" || { echo "FAIL: run 2 after deleting .build was not a cache hit"; fail=1; }
echo "$out2" | grep -q 'GOR_EXPORT_PREFIX' || { echo "FAIL: run 2 printed no exports"; fail=1; }
[ -f "$work/cache"/*/lib/provider.a ] || { echo "FAIL: the provider is not in the cache"; fail=1; }
[ -d "$P/.build/export-provider" ] && { echo "FAIL: something still wrote under .build"; fail=1; }
[ "$fail" = 0 ] && echo "PASS: vendor sync (rm -rf .build) leaves the provider a cache hit"
exit "$fail"
