#!/bin/sh
# Negative controls for perfile's MISSING-NAME classifier (owner card 2027-01-03).
# Three synthetic cases, each must produce its OWN class name; with the classifier switched off all
# three must fall back to the old label and print no MISSING-NAME line at all. That is what proves the
# classifier is doing the work rather than the tree happening to look right.
# usage: check-missing-classifier.sh [swift-home]
set -u
swift_home=${1:-/workspace/swift}
tree=/tmp/pfcls
rm -rf "$tree"; mkdir -p "$tree/Sources/RealLib" "$tree/Tests/probe"
cat > "$tree/Package.swift" <<'SW'
// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "pfcls",
    targets: [
        .target(name: "RealLib", path: "Sources/RealLib"),
        .testTarget(name: "probe", dependencies: [], path: "Tests/probe"),
    ]
)
SW
echo 'public struct RealType { public init() {} }' > "$tree/Sources/RealLib/Real.swift"
echo '// MovedType used to be declared in this file; it now lives outside this tree.' > "$tree/Sources/RealLib/notes.swift"
printf 'func probe() {\n    _ = NeverExistedType()\n    _ = RealType()\n    _ = MovedType()\n}\n' > "$tree/Tests/probe/main.swift"

run() { PATH=/workspace/swift/usr/bin:$PATH python3 /workspace/rig/perfile --tree "$tree" --app Tests/probe \
        --start 0 --count 1 --swift-home "$swift_home" 2>&1; }

fail=0
on=$(run)
for want in never-existed exists-not-reachable moved-or-removed; do
  if printf '%s\n' "$on" | grep -q "class=$want"; then
    echo "CONTROL ok   class=$want named"
  else
    echo "CONTROL FAIL class=$want not named"; fail=1
  fi
done
off=$(RIG_NO_MISSING_CLASSIFIER=1 run)
n_off=$(printf '%s\n' "$off" | grep -c 'MISSING-NAME' || true)
if [ "$n_off" = "0" ] && printf '%s\n' "$off" | grep -q 'perfile: RED '; then
  echo "CONTROL ok   classifier-off falls back to the old RED label, MISSING-NAME lines=0"
else
  echo "CONTROL FAIL classifier-off still printed $n_off MISSING-NAME lines"; fail=1
fi
[ "$fail" = "0" ] && echo "MISSING-CLASSIFIER PASS 3/3 classes named, fallback proven" || echo "MISSING-CLASSIFIER RED"
exit "$fail"
