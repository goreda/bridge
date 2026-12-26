# 1ns-303v2 - a sidecar folder that could not be read stops answering "no sidecar"

Block dia-20261212-0715. Module: GorAVSubtitles. Size M1. **Supersedes 1ns-303**, whose patched file was cut from the pre-301 bytes and silently dropped the `cueSampleCounters` accessor 1ns-301 had landed. 1ns-303 landed as `d3ff1a1b` and ops reverted it as `6243bae1`; this card is cut against the reverted tip, which carries 1ns-301 and 1ns-302.

Base pin: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` **as 1ns-301 left it**, sha256 `fa3a8f7e85f4c956b8fbc0ee721e2b463bc3bd439e6743128b422327c22aa89d` (181 lines, blob `[product blob]`), read from the landed tip. Chains on 1ns-301 and 1ns-302.

## What v1 got wrong

1ns-303's `files/SubtitleSidecarSession.base.swift` was the `1351be55` file, cut before 1ns-301 landed. 1ns-301 had already added four lines to this file (`cueSampleCounters` and its doc comment, after `generation`). The v1 patched file therefore did not contain them, and applying it after 301 would have removed them - while `git apply --check` still passed, because a delta patch only has to be consistent inside its own diff. v2's base is 301's landed patched file, and the accessor is still there: `diff base patched` names only the two lines this card rewrites (`grep '^<'` = 2, both this card's own).

## Why this row

1ns-302 made discovery name what it could not read. Nothing used that answer yet: `SubtitleSidecarSession.replaceSource` still called `discover`, so an unreadable sidecar folder became an empty candidate list, and `loadExactPrimary()` answered `.noExactSidecar` - the same answer as a folder that really holds no sidecar - while the refusal vocabulary already carries `.unreadable`.

What the viewer sees: a video whose `.srt` sits next to it plays with no subtitles, and the status says no sidecar was found. On a network volume or a folder with tightened permissions the fault is reported as a fact. After this card the session answers `.unreadable` and the sentence is true; a folder it actually read still answers `.noExactSidecar`, so the fact does not become a fault.

## The rule this card pins

**The session's answer follows its discovery fact.** `replaceSource` stores the whole discovery answer (`discovery`), and both `loadExactPrimary()` and `select(path:slot:)` answer `.unreadable` exactly when that answer is `.refused(.directoryUnreadable)`. Every other answer is unchanged, including `.noExactSidecar` for a readable folder with no sidecar, `.unsupportedASS`, `.notDiscovered`, `.sourceUnavailable`, `.unsupportedSource` and `.closed`. `replaceSource` itself still returns `nil` for an existing video: the video is accepted, only its sidecar folder could not be read.

## Required surface (product-file patch, no new file)

`files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base `files/SubtitleSidecarSession.base.swift`, `fa3a8f7e`, 181 lines; patched sha256 `9f8c6ddec9eae3dc4e6d5e311f53441b4e4fbb7fc052af9dec756d6f44c37696`, 194 lines). It:

1. adds `public private(set) var discovery: SubtitleAutoLoad.Discovery = .listed(candidates: [], skipped: [])` beside `candidates`;
2. makes `replaceSource` set `discovery = SubtitleAutoLoad.discoverOutcome(forVideoPath: url.path)` and take `candidates` from it (the same filter and canonicalisation as before), resetting it to an empty listed answer at the top;
3. adds one guard to `loadExactPrimary()`: `.refused(.directoryUnreadable)` answers `.refused(.unreadable)`;
4. makes `select(path:slot:)` answer `.refused(.unreadable)` when the path is missing from an unreadable directory, and `.notDiscovered` when the directory was read (its `sourcePath == nil` answer stays `.notDiscovered`).

Nothing else changes, and in particular 1ns-301's `cueSampleCounters` accessor and 1ns-300's producer counters are untouched.

## The consumer (rule 50/52)

`call site: loadExactPrimary() (the host's auto-load entry, refused today as .notDiscovered) and select(path:slot:) (the host's explicit pick)`. This is a **product-file patch**, not a new file.

## Tests

`files/SESSION-tests.swift` (sha256 `c8c742bd6b3d796f1e687f5568a618d790af9aaf2242dad0ce6375183a132569`, unchanged from v1), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: the session's answer follows its discovery fact; the video is still accepted when the folder cannot be read; the session carries the discovery answer; candidates stay empty when discovery is refused; a readable folder with no sidecars stays `.noExactSidecar`; a readable folder with an exact srt still selects it; a new source resets the discovery answer; skipped entries ride on the session's answer; an explicit path follows the same fact; a non-absolute path is still `.unsupportedSource`; a directory as the source is still `.sourceUnavailable`; and an exact ass is `.unsupportedASS` while a closed session is `.closed`.

The unreadable-directory arm is made with `chmod 0o111` (traverse but no list). A runner that can still list such a directory (root) exercises the other arm of the same rule: the check pins that the answer follows discovery, not which arm the environment reaches. The test builds its own temporary directories and passes a stub loader, so it needs no fixtures.

## Base

**Base red by construction: at least one diagnostic** (`discovery` does not exist at the base; 301 and 302 must be landed first). Its text is whatever the run prints. `SubtitleSidecarSession`, `SubtitleSidecarSelection`, `SubtitleSidecarRefusal`, `SubtitleAutoLoad`, `SubtitleCueProducer` and `SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC SESSION-tests.swift -o .build/303v2-tests
LD_LIBRARY_PATH=.build ./.build/303v2-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
