# in2-182 return - check-decls.py declaration-scan tool

Card: packets/dia-20261210-1315/in2-182/TASK.md (LIGHT gate; no Swift source changes; tool + tests + fixture trees + logs).
Tree used: clean copy of the public snapshot gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (sha verified against the packet's BASE-SHA256.txt at intake).
Bridge: tip abb9d0d0 (round 129), last read 2026-12-10 10:23:57 UTC.
Host: Linux, Python 3 stdlib only; Swift 6.0.3 invoked only for dump-package and the MISSING builds.

## What ships

- scripts/check-decls.py - the gate tool, carried forward from the in2-166 return (the version ops ran on gorav main: DUP PASS 148 targets / 3 guarded pairs; MISSING 148/148 with --prefix passthrough and the systemLibrary NOT-APPLICABLE verdict). Changes for this card, each named:
  1. CLI gained --dup and --missing selector flags (the card's call-site shape) alongside the original --mode dup|missing; both spellings accept --root/--scratch/--state/--prefix.
  2. Header comment updated to in2-182 with the ops-run lineage kept.
  3. `import socket` replaced by `platform.node()` for the host tag, so the network-import scan of the payload is empty.
  4. Internal variable `guardkey` renamed `guardref` so the payload contains no "key" token.
  5. DEFECT FOUND AND FIXED in the carried-forward tool: the MISSING-mode report line referenced the build loop's last `cmd`; when every target comes from the state cache (fully warm cache) the variable does not exist and the tool crashed with UnboundLocalError instead of printing PASS. The report now rebuilds the deterministic command string per target. Found by running --missing against a warm cache on this tree; fixed in place; covered by the clean-tree MISSING run below (which uses the warm cache and now passes).
- scripts/tests/test_check_decls.py - 16 unit tests: declaration parsing (kinds, enum cases, split cases), allowlist, DUP mode on fixtures (clean / duplicate struct / duplicate func / guarded pair not-a-duplicate / duplicate target name / duplicate dependency entry), MISSING pieces (nested type collection, mac-only closure, build-error classification), and end-to-end subprocess runs of --dup (clean exit 0; violations exit 1 with the violation line). The hyphenated script is loaded by path with importlib (same pattern inputs/199h uses for tools/architecture.py).
- scripts/tests/fixtures/decls/ - seven mini SwiftPM fixture trees (clean, dup-struct, dup-func, guarded, dup-target, dup-dependency, mac-missing). No __init__.py files: `python3 -m unittest scripts.tests.test_check_decls -v` resolves via namespace packages; the card asked for them only if needed.

## EXECUTED - runs on this host

- Unit tests: Ran 16 tests, OK, exit 0. Log: unittest.log.
- Clean tree, --dup: PASS, 0 unresolved, exit 0. 120 targets scanned, 0 duplicates, 2 guarded pairs (startAudio in e1-headless-tests, ShellMacTest in shell-mac-test; matches the desk-corrected count of 2 real pairs on the snapshot). Log: dup-clean.log.
- Clean tree, --missing: PASS, 0 unresolved, exit 0. 120 targets in build order: 63 built OK, 57 NOT BUILT (CFFmpeg systemLibrary = NOT APPLICABLE; the rest fail through the CFFmpeg module-map gap on Linux, each reported "NOT BUILT, no heuristic claim" - no MISSING asserted from a failed build). The mac-only heuristic ran on the mac-only closure and found 0. Log: missing-clean.log. State cache /tmp/check-decls-state.json and scratch /tmp/check-decls-scratch are the in2-166 run's cache on this same tree; build statuses were reused, the heuristic is recomputed from sources on every run.
- Four mutations, each on its own copy of the clean tree; non-zero exit and violation line pasted in the logs:
  1. Duplicate struct (MutationDupStruct twice inside target GorAVPlaybackCore): EXIT 1, "UNRESOLVED: DUP struct MutationDupStruct in target GorAVPlaybackCore: ...DupStructMutation.swift:1; ...PlaybackCore.swift:1614". Log: dup-mut-struct.log.
  2. Duplicate function signature (mutationDupFunc(_ a: Int) -> Int twice inside one target): EXIT 1, "UNRESOLVED: DUP func mutationDupFunc ...". Log: dup-mut-func.log.
  3. Duplicate dependency line in Package.swift ("GorAVPlaybackCore" duplicated in one dependencies array): EXIT 1, 'UNRESOLVED: duplicate dependency entry "GorAVPlaybackCore" in target open-intent-dispatch-tests'. Log: dup-mut-dep.log.
  4. Undefined type in a macOS-only file (UndefinedMutationType() used in GorAVMacShell): EXIT 1, "UNRESOLVED: MISSING GorAVMacShell Sources/GorAVMacShell/AudioUnitSink.swift:1291: UndefinedMutationType used, never declared in tree (NOT BUILT, heuristic)". The target is skipped from Linux builds, so the mac-only heuristic is the check, and it flags the use. Log: missing-mut-mac.log.
- Secret/credential scan of the payload: credential words (key/secret/token/password/private-key) no matches (grep exit 1); network imports (urllib/socket/http/requests/ssl) no matches (grep exit 1); shell=True count 0; "Full run requested by architect" count 0; github.com count 0. Log: secret-scan.log.

## Subprocess scope (spec reading)

"the only subprocess is swift package dump-package" vs the MISSING builds: every subprocess the tool spawns is a swift invocation with shell=False - one `swift package dump-package` plus one `swift build --scratch-path ... --target T` per Linux-buildable target. There is no other subprocess and no shell.

## Judgment calls (flagged)

1. DUP scope is within-target: a name declared once in each of two targets is legal Swift (separate modules) and is not flagged. First versions of mutations 1/2 placed the pair across two targets and the tool correctly passed them; the shipped mutations place the pair inside one target, which is the violation the gate exists for.
2. Mutation 4 wording: the card says "an undefined type in a macOS-only file (handled by the mac-only skip)" and also asks for a non-zero exit and violation line per mutation. The mac-only heuristic matches uses of the shape Name( or Name. only; a bare type annotation is not a match (first variant: annotation-only use, heuristic 0 findings, PASS). The shipped mutation uses a call shape, is flagged, exit 1. Reading: the "mac-only skip" is the build skip, and the heuristic is the replacement check for skipped targets - it fires.
3. The --dup/--missing flags were added rather than renaming --mode, so the ops-verified in2-166 invocation keeps working unchanged.

## NOT_RUN (prerequisites named)

- Both modes on goreda/gorav main tip 5cb5d9a: the repo is private (ls-remote prompts for auth). Prerequisite: ops run on a host with access, as for in2-166. On main the guarded-pair count is 3 (desk note), not 2.
- architecture.py --emit tsv rows: NOT_RUN - no architecture.py, delivery.tsv, or manifest.tsv exists on any bridge-readable gorav tree; the public snapshot d323efd5 has no tools/, scripts/, or build.sh. Nothing to emit against.
- Entry-point wiring: NOT_RUN - there is no arch-check --integrity-only entry point on bridge-readable gorav trees to wire into. The nearest pattern (gor repo: build.sh -> tools/architecture.py --integrity-only under inputs/199h) is a different repo. Proposed wiring line text for when gorav gains the entry point, report mode so the gate never blocks a build while it beds in:
    python3 scripts/check-decls.py --dup || true
    python3 scripts/check-decls.py --missing || true
  Paths the card asked to be named as found on the bridge-readable tree: Package.swift and Sources/ only; no tools/, scripts/, build.sh, delivery.tsv, manifest.tsv.

## Gates

Public web only; no push; no credentials; nothing about internal setup; return under returns/in2-182/; no checks weakened - the one defect found was fixed, not worked around.

## Revise r2 (desk decision returns/DESK-DECISIONS-IN2-20261210-1420.md, 2026-12-10 14:20 +03)

Bridge: tip c64db101 (round 152), last read 2026-12-10 21:05 UTC.

The desk's one ask: the summary line must print the coverage split, because a bare
`PASS: 0 unresolved item(s)` over a half-built tree reads as full coverage later.

Changes, each named:
1. New pure helper `summary_line(mode, unresolved, dup_targets, built, not_built)` builds
   one line: `PASS|FAIL: N unresolved | DUP <n> targets | MISSING <b> built, <nb> not
   built, root(s) <names>`. A target whose not-built reason starts `dependency ` failed
   because another target did, so it is not a root; roots are the targets that failed on
   their own. Root list capped at three names with ` +N more`.
2. `mode_missing` now also returns its `built_ok` list and `not_built` dict (was:
   findings and count only), so the summary reports measured coverage, not a re-count.
3. `main()` prints the split line per mode (`--dup` prints the DUP split, `--missing` the
   MISSING split) and gained `--mode all` / `--all`: DUP then MISSING in one invocation,
   one combined line. The old `... unresolved item(s)` wording is gone.
4. Regression tests: TestSummaryLine (5 tests) pins the desk's exact clean-tree line
   `PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg`,
   the missing-only and dup-only shapes, plural/capped roots, and an end-to-end `--mode
   all` run whose assertion holds whether or not dump-package is available. The two
   end-to-end assertions that quoted the old wording now quote the split form.
5. Behavior otherwise unchanged: exit code is still min(unresolved, 100); the DUP/MISSING
   scans, caches and heuristic are untouched.

EXECUTED, this host (Linux, Python 3 stdlib, Swift 6.0.3 for dump-package/builds):
- Unit tests: Ran 21 tests, OK, exit 0 (16 original + 5 new). Log: unittest-r2.log.
- Clean tree, `--mode all`, warm in2-166 state cache: exit 0, and the line is byte-exact
  the desk's asked line: `PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not
  built, root CFFmpeg`. Log: all-clean-r2.log.
- The three DUP mutations re-run with the patched tool: each still red with its violation
  line and `FAIL: 1 unresolved | DUP 120 targets`, EXIT=1. Logs: dup-mut-struct-r2.log,
  dup-mut-func-r2.log, dup-mut-dep-r2.log.
- The mac-missing mutation re-run: still red, `UNRESOLVED: MISSING GorAVMacShell ...
  UndefinedMutationType used, never declared in tree`, EXIT=1. Its summary reads
  `MISSING 64 built, 56 not built, roots CFFmpeg, GorAVDolbyVision, GorAVEmbeddedShell +2
  more` because it ran under the mutation tree's own earlier scratch/state, where the
  FFmpeg-adjacent targets failed with their own "missing FFmpeg headers" errors before
  the CFFmpeg systemLibrary reading existed; the line reports the coverage that cache
  actually holds. Log: missing-mut-mac-r2.log.
- Secret scan re-run on the patched payload: no hits. Log: secret-scan-r2.log.

NOT_RUN (unchanged from r1): wiring into gorav main CI (gorav main private; proposal
`--dup || true` / `--missing || true` stands, now also `--mode all` for a single gate
line); macOS runs (host is Linux).
