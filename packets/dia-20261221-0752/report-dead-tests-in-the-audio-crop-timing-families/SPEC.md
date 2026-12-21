# report-dead-tests-in-the-audio-crop-timing-families

Project: gor. Kind: review.
Base: instinct unreproducible (instinct main 0bd7ad53d1 carries none of these slices: 42 pinned paths absent at that commit, 8 present with different bytes, 0 matching; a90add0ddd is in no ref)

Repository: `goreda/instinct`, `archive/gor/` (the delivery tree), read at commit `a90add0ddd` at 07:51 +0300.

**Which landed card this completes.** None, and it changes nothing: it reads what the tree runs. The 07:47 ask named the surface -
the delivery tree's `Tests/`, not the engine's - and this card is the file:line answer for it.

**The ask, in the words it was given.** "Which files under `archive/gor/Tests` are named by no runner anywhere (no `ci/` script,
no `.github/workflows`, no `tools/*tests*.py` discovery) and assert behaviour in audio, crop, A/V sync, playback timing, HUD, or
window geometry. For each, file:line, what it asserts, and the runner you checked to conclude nothing names it. Read-only; no
fixes." Plus: the engine-side half is being done separately, so the two lists are not one population.

**The population, and how it was enumerated.** The bridge's snapshot manifest for `4f8ae6aa` lists 199 directories under
`archive/gor/Tests`; every name this card reports was then confirmed live at the base commit by a directory read, and every file
shipped here was read at that commit. Of the six families, the directories that exist at the base are: audio
(`AudioDeviceHandoff`, `AudioMenu`, `Harness/AudioFont`), crop (`Crop199bd`, `CropAcceptPolicy`, `CropDetect`,
`CropManualFollowthrough`, `CropMenuTitle`, `CropOwner`, `Harness/Crop`, `PiPCropAspect`), A/V sync (`VendorSync`,
`PiPFullscreenSync`), playback timing (`OverlayGeometryTiming`, `FullscreenPiPTransitionTick`, `PlaybackCost`,
`PreparedShotPlaybackChecks.swift`), HUD (`StatusHUDPlacement`), window geometry (`WindowActivationRoute`, `WindowCorners`,
`WindowMenuRouting`, `WindowRoundTrip`, `GeometryTransitions`, `ZoomChromeGeometry`, `FloatingWindow`, `VDAWindow`).

**The runner surfaces checked, each read at the base commit.** A surface "names" a suite when its text carries a
`Tests/<name>` path; the table in `files/slices/runners.tsv` carries every name each surface mentions, so the absence is checkable
and not a claim.

| surface | lines | sha256 | `Tests/` names it carries |
| --- | --- | --- | --- |
| `archive/gor/build.sh` | 7108 | `e8686dffd04d534c8813896e7c6f66497ba12c49c4416e3ef08b5efe1bfd90b2` | 263 |
| `archive/gor/gor-selftest.sh` | 2035 | `b07b6f8f7c7c` (prefix) | 1 |
| `archive/gor/Tests/Runner/run.py` | 31 | `36252b672289` (prefix) | 1 |
| `archive/gor/Tests/Runner/runner.py` | 187 | `c7ab2f934464` (prefix) | 0 |
| `archive/gor/Package.swift` | 84 | `6fe70adf4754` (prefix) | 5 |

There is no `ci/` directory under `archive/gor` at the base (a directory read returns 404) and no `.github/workflows` under
`archive/gor` (404); the repository root carries no workflow that runs these suites. `tools/*.py` was searched by name for
`test`, and the four hits (`tools/build/test_characterization.py`, `tools/depth_analysis/selftest_check.py`,
`tools/depth_analysis/mac_log_check.py`, `tools/update_3d_check.py`) name no `Tests/` suite. The desk's code search indexes the
default branch only, so this check is a read of these five files at the base commit, not a repository-wide search.

## The findings

**1. `Tests/CropDetect/` carries its own aggregate runner, nothing calls it, and `build.sh` says none exists.** Crop family.
`run_all.py:5` `tests = sorted(p for p in here.glob("*_test.py"))`, `:13` `sys.exit(1 if bad or not tests else 0)` - a glob, so a
new or existing test cannot be omitted, and an empty directory fails. `build.sh:2522` `# Tests/CropDetect/: 41 test file(s), no
run.py/run.sh/selftest.sh entry point.` and `:2523` `st_note "NOT_RUN ungated CropDetect: 42 python files and no single entry
point; a runner for this suite has to be written"`. Both sentences are wrong against the base: the entry point exists, and the
counts are stale - the directory holds 30 `*_test.py` and 31 python files, not 41 and 42.

**2. `Tests/CropAcceptPolicy/crop_accept_policy_test.py`** - crop. 71 lines, 2 asserts, first at `:9`; `build.sh:2520-2521` marks
it NOT_RUN. `build.sh` says 2 python files; the directory holds 1.

**3. `Tests/PlaybackCost/`** - playback timing and cost. 7 `test*.py` plus `capture.py`; the largest is `test_periodic.py`, 336
lines, 98 asserts; `test.py:1` says what they are: "Instrumentation contract tests, not proof of on-Mac playback improvement."
`build.sh:2724-2725` marks the suite NOT_RUN and says 9 test files / 11 python files; the base holds 7 and 8.

**4. `Tests/VDAWindow/`** - window geometry. `vda_window_test.py` (99 lines, 1 assert at `:8`) and `vda_windowed_source_test.py`
(73 lines, 1 assert at `:8`); `build.sh:2860-2861` marks it NOT_RUN, and here the counts agree (2 and 2).

**5. `Tests/Harness/AudioFont/`** - audio. No runner surface names it at all. Its own `run.sh:4` runs three of its four test
files - `test_audio.py`, `test_cache_fanout.py`, `test_listeners.py` - and `test_hidden_title_work.py` (40 lines, 8 asserts) is
named by nothing, not even by the harness's own loop. `README.md:3` documents the manual `bash gor/Tests/Harness/AudioFont/run.sh`.

**6. `Tests/Harness/Crop/`** - crop. No runner surface names it; `run.sh:4` runs `test_current_model.py` and `README.md:3`
documents the manual invocation. Nothing automated reaches it.

**7. `Tests/PreparedShotPlaybackChecks.swift`** - playback timing and audio restart. 131 lines, 25 `precondition`/`preconditionFailure`
witness lines printing `PASS ...`; its header `:3-6` is a manual recipe -
`swiftc -parse-as-library archive/gor/Sources/gor/ThreeD.swift (PreparedShotPlayback.swift section) ... -o /tmp/prepared-shot-checks`.
No runner surface names it, and it is not in `Package.swift`'s five `Tests/` names.

**Two files are cited and not shipped.** `PlaybackCost/test.py` (53 lines, 9 asserts) and `PlaybackCost/test_periodic.py` (336
lines, 98 asserts) carry synthetic log strings with macOS home paths, and the packet path gate refuses those in a packet, so they
travel as digests in `files/slices/unshipped.tsv` and `files/pins.tsv` and are read at the base commit instead. Every other file the
findings name is shipped whole.

## What the desk did not do, named

Nothing here was executed. Each of these tests resolves product sources by walking up to `Sources/gor` (`crop_invariant_test.py:8`
is the shape), and the packet carries the tests, not the product tree, so a run in the desk's box would fail for the missing tree
and not for the behaviour. The one Swift file needs `swiftc` against `Sources/gor/ThreeD.swift`; the desk has Swift 6.0.3 and no
product module graph, so that is NOT_RUN. This card reports a tree fact and what each file asserts, not that any test fails.

## The three layers, apart

The source fact is the table above: checkable at `a90add0ddd` by any reader. The lab's own run is its own box against these
slices or the tree, and its answer may be "confirmed", "not present" or "NOT_RUN" with the reason. The real-tree module build is
not in this card at all: nothing here is compiled, and the engine-side half is a separate list, so these two must not be counted
as one population.

## What the report must contain

One line per finding: confirmed with the line numbers in the delivered bytes, or not present, or NOT_RUN with the reason. Plus
any suite in the six families this card missed, named by path - a missing suite is a finding, not a gap.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
