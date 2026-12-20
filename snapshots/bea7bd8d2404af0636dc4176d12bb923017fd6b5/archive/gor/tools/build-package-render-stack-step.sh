#!/bin/bash
# Called by build.sh AFTER the app is built and signed, BEFORE the swap. Packages the render-stack declaration for the signed executable and verifies it.
# Order in build.sh: build -> sign -> this step -> codesign verify / bootcheck -> rename/swap.
# Without the provider environment (GOR_EXPORT_PREFIX unset) the build is a no-provider build: this prints one line and exits 0, nothing is written, the app reports the encoder as not linked.
# With GOR_EXPORT_PREFIX set, any failure here exits non-zero so build.sh must stop before the swap.
# Usage: tools/build-package-render-stack-step.sh <signed gor.app> <project dir> <release|sibling> [<commit sha40>]
set -euo pipefail
APP="${1:?signed app}"; PROJECT="${2:?project dir}"; LAYOUT="${3:?release|sibling}"; COMMIT="${4:-}"
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ -z "${GOR_EXPORT_PREFIX:-}" ]; then echo "render-stack: no provider environment, skipping (encoder will report not linked)"; exit 0; fi
[ -n "${GOR_EXPORT_LINK:-}" ] || { echo "render-stack: GOR_EXPORT_PREFIX is set but GOR_EXPORT_LINK is not; refusing to package" >&2; exit 2; }
[ -d "$APP" ] || { echo "render-stack: signed app not found: $APP" >&2; exit 2; }
codesign --verify --deep --strict "$APP" || { echo "render-stack: app is not validly signed; package after signing" >&2; exit 2; }
ARGS=(--app "$APP" --project "$PROJECT" --layout "$LAYOUT")
[ "$LAYOUT" != release ] || ARGS+=(--commit "${COMMIT:?release layout needs the commit sha40}")
python3 "$HERE/package_render_stack.py" "${ARGS[@]}"
codesign --verify --deep --strict "$APP" || { echo "render-stack: signature broken after packaging" >&2; exit 2; }
echo "render-stack: packaged and verified"
