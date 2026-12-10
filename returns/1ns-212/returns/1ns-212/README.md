# 1ns-212 return - SubtitleSidecarPlan: resolve the fonts directory, refuse escapes

Card: packets/dia-20261210-1245/1ns-212/TASK.md. LEDGER row CONF-global-sub-fonts-dir, "mpv.conf [global] sub-fonts-dir=~~/fonts". Base: the packet's own export at goreda/gorav main, read 2026-12-10 12:49 +03 (base-SubtitleSidecarPlan.swift here).

## Change (Sources/GorAVSubtitles/SubtitleSidecarPlan.swift, whole changed file returned)

- Three new typed cases on SubtitleSidecarPlanRefusal (with CustomStringConvertible strings): fontsDirEmpty, fontsDirEscapesRoot(value), fontsDirNotDirectory(path). Each refusal is its own case, so the caller can tell them apart.
- New pure SubtitleSidecarPlan.resolveFontsDir(_:configRoot:isDirectory:): `~~` expands to the config root passed in, a relative value resolves against that root, an absolute value stays; `.` and `..` are normalised lexically by normalizedPath (no file system access); the result is refused when it escapes the config root (an absolute value outside the root is refused the same way), when the configured value is empty, or when the injected predicate says the final path's last component is not a directory.
- Purity kept: the directory check is the injected predicate parameter. No FileManager, no font file opened, no font bytes, nothing shipped. The file stays Foundation-free (the emptiness check is stdlib-only, noted in a comment).

## Test target (Sources/subtitle-tests/SubtitleSidecarPlanTests.swift, whole file returned)

New F1..F10 block inside runAll(): ~~/fonts expands; relative subs resolves; absolute stays; ~~/../etc refused; empty refused; predicate false refused; dot components normalised; ~~ alone is the root; an absolute path outside the root refused; the three refusal cases are distinct. Every existing case unchanged. Every pinned expectation re-derived independently in Python (EXECUTED).
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: Linux Swift 6.0.3, swift run subtitle-sidecar-plan-tests (goreda or in2 runs it).

## Files

- SubtitleSidecarPlan.swift: the whole changed file (packet export + the additions above).
- base-SubtitleSidecarPlan.swift: the packet's export this change started from.
- SubtitleSidecarPlanTests.swift: the packet's test file plus the F block.

EXECUTED here: base identity (packet export), anchor uniqueness, Python re-derivation of the host expectations.
NOT_RUN here: the test target and any compile (no Swift toolchain).
