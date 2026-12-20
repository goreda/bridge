# gor-whisper-pin

Project: gor. Kind: guard.

One claim: `build.sh` pins whisper.cpp to `v1.9.6` with tarball sha256 `7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445`, fetches it under `$project_root/.gor-whisper` and builds from `.gor-whisper/whisper.cpp-1.9.6`, refuses with exit 1 when the tarball's sha differs, and inserts `add_subdirectory(whisper-live)` into that pinned tree's `examples/CMakeLists.txt` before `add_subdirectory(deprecation-warning)` only when the line is absent.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The pin is four assignments and an order: the sha is checked before the tarball is opened, and the insertion is guarded so a second run does not add the line twice. Nothing re-reads it, so a version bumped in one assignment and not the other leaves a download that is verified against the wrong hash - or a build that silently stops carrying the live example.

## What is on the bridge today

Read off `build.sh`: `whisper_pin_version="v1.9.6"`, `whisper_pin_sha256` the 64 hex above, `whisper_pin_root="$project_root/.gor-whisper"`, `whisper_src_dir="$whisper_pin_root/whisper.cpp-${whisper_pin_version#v}"`. The `shasum -a 256 -c -` line carries its `exit 1` arm and sits before the `tar -xzf`. The insertion is guarded by `grep -q 'add_subdirectory(whisper-live)'` and the `sed` is anchored on `add_subdirectory(deprecation-warning)`.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `WHISPER_PIN OK pins=4 checks=6`, exit 0.
- Red: the last hex digit of `whisper_pin_sha256` changed in a copy that is green first - a pin that no longer matches the version it names -> `PIN_VALUE whisper_pin_sha256`, `WHISPER_PIN FAIL pins=3 checks=6`, exit 1.
- The count base is checks, not pins: `pins=4` counts the four assignments that matched their exact value, `checks=6` counts the four assignments plus the sha-before-tar arm plus the guarded insertion. One changed assignment lowers `pins` and leaves `checks` alone, which is the difference between a wrong pin and a missing check.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is the script's own text - the pin values, the sha check and its order - and the pinned tarball is not in the capture, so nothing here proves a whisper-live build.

## Pin candidate

- `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/build.sh:4794` anchor `whisper_pin_sha256="7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445"` - the assignment the red arm moves

Pin generation stays with ops; this is the candidate, read off the tree named above.
