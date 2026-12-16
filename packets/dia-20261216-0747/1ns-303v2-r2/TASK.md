# 1ns-303v2 r2 - a sidecar folder that could not be read stops answering "no sidecar"

Recut 2026-12-16 07:47 +03 at the served tip. Supersedes `packets/dia-20261212-0715/1ns-303v2/`, which was cut against the
reverted `6243bae1`. Same patch, same test, same twelve checks; what is new is the base line, the provenance, and an honest
account of the one difference between the packet's base and the product's file.

Module: GorAVSubtitles. Size M1. Return: `returns/1ns-303v2-r2/`. Claim time: write it on this card's first line.

## Base: the packet's bytes, and why they are not the file at the tip

The patch replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift`. The bytes it applies to are the file **as 1ns-301
left it on this bridge**: sha256 `fa3a8f7e85f4c956b8fbc0ee721e2b463bc3bd439e6743128b422327c22aa89d`, 181 lines, carried here as
`files/SubtitleSidecarSession.base.swift`.

The product file at the served tip `dc5a15bbb5b478111b0c6559f69282be7a0a0d38` is a **different file**: 177 lines, sha256
`4d773f099d4737c7918a9362c50f56c3ac656d158254ea1b50e808c688e7ca70`, measured from the packet's own copy of that tree
(`packets/dia-20261215-1940/in2-6-r2/Sources/GorAVSubtitles/SubtitleSidecarSession.swift`, cut at gorav `935c5c1a`, and
`935c5c1a` differs from `dc5a15bb` only in STATE.md). That copy does **not** carry 1ns-301's `cueSampleCounters` accessor; the
base in this packet does.

That four-line difference is the whole reason this card is at v2 and not v1: a patch built against the tip's raw file removes
301's accessor, exactly as 1ns-303 v1 did while `git apply --check` still passed. So apply the patch to the packet's base, and
measure the card against the packet's own bytes.

What the desk cannot tell you: when 1ns-301's four lines reach the product file itself. The patch assumes they are there
because it is built on them, and that chain is not this lane's to run.

## What this packet carries, and what it does not

It carries this card, `files/SubtitleSidecarSession.base.swift`, `files/SubtitleSidecarSession.patched.swift` (sha256
`9f8c6ddec9eae3dc4e6d5e311f53441b4e4fbb7fc052af9dec756d6f44c37696`, 194 lines), `files/SESSION-tests.v2.swift` (sha256
`a174b1d3f59b2a04ddb0476ebc185260b74ec1f2ecbc613f618ac8233e92360c`, 152 lines - the runner this card is measured with) and
`files/SESSION-tests.swift` (sha256 `c8c742bd6b3d796f1e687f5568a618d790af9aaf2242dad0ce6375183a132569`, 153 lines - the
first cut, kept as history; do not run it).

It does **not** carry the GorAVSubtitles module tree. The run below builds that module, and this lane is not given it; the
desk cannot say whether the module at the tip compiles this patch. If your seat has the tree, run the A/B against it and
report the environment. If it does not, say NOT_RUN and name what is missing rather than substituting a re-implementation.

## What v1 got wrong

1ns-303's `files/SubtitleSidecarSession.base.swift` was the `1351be55` file, cut before 1ns-301 landed. 1ns-301 had already
added four lines to this file (`cueSampleCounters` and its doc comment, after `generation`). The v1 patched file therefore did
not contain them, and applying it after 301 would have removed them - while `git apply --check` still passed, because a delta
patch only has to be consistent inside its own diff. v2's base is 301's landed patched file, and the accessor is still there:
`diff base patched` names only the two lines this card rewrites (`grep '^<'` = 2, both this card's own).

## Why this row

1ns-302 made discovery name what it could not read. Nothing used that answer yet: `SubtitleSidecarSession.replaceSource` still
called `discover`, so an unreadable sidecar folder became an empty candidate list, and `loadExactPrimary()` answered
`.noExactSidecar` - the same answer as a folder that really holds no sidecar - while the refusal vocabulary already carries
`.unreadable`.

What the viewer sees: a video whose `.srt` sits next to it plays with no subtitles, and the status says no sidecar was found.
On a network volume or a folder with tightened permissions the fault is reported as a fact. After this card the session answers
`.unreadable` and the sentence is true; a folder it actually read still answers `.noExactSidecar`, so the fact does not become
a fault.

## The rule this card pins

**The session's answer follows its discovery fact.** `replaceSource` stores the whole discovery answer (`discovery`), and both
`loadExactPrimary()` and `select(path:slot:)` answer `.unreadable` exactly when that answer is `.refused(.directoryUnreadable)`.
Every other answer is unchanged, including `.noExactSidecar` for a readable folder with no sidecar, `.unsupportedASS`,
`.notDiscovered`, `.sourceUnavailable`, `.unsupportedSource` and `.closed`. `replaceSource` itself still returns `nil` for an
existing video: the video is accepted, only its sidecar folder could not be read.

## Required surface (product-file patch, no new file)

`files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base
`files/SubtitleSidecarSession.base.swift`, `fa3a8f7e`, 181 lines; patched sha256
`9f8c6ddec9eae3dc4e6d5e311f53441b4e4fbb7fc052af9dec756d6f44c37696`, 194 lines). It:

1. adds `public private(set) var discovery: SubtitleAutoLoad.Discovery = .listed(candidates: [], skipped: [])` beside
   `candidates`;
2. makes `replaceSource` set `discovery = SubtitleAutoLoad.discoverOutcome(forVideoPath: url.path)` and take `candidates` from
   it (the same filter and canonicalisation as before), resetting it to an empty listed answer at the top;
3. adds one guard to `loadExactPrimary()`: `.refused(.directoryUnreadable)` answers `.refused(.unreadable)`;
4. makes `select(path:slot:)` answer `.refused(.unreadable)` when the path is missing from an unreadable directory, and
   `.notDiscovered` when the directory was read (its `sourcePath == nil` answer stays `.notDiscovered`).

Nothing else changes, and in particular 1ns-301's `cueSampleCounters` accessor and 1ns-300's producer counters are untouched.

## The consumer (rule 50/52)

`call site: loadExactPrimary() (the host's auto-load entry, refused today as .notDiscovered) and select(path:slot:) (the
host's explicit pick)`. This is a **product-file patch**, not a new file.

## Tests

`files/SESSION-tests.v2.swift` (sha256 `a174b1d3f59b2a04ddb0476ebc185260b74ec1f2ecbc613f618ac8233e92360c`, 152 lines),
**twelve** checks executed, `ALL_CHECKS_PASS n=12`: an unlistable directory answers `.unreadable`, not `.noExactSidecar`; the
video is still accepted when the folder cannot be read; the session's discovery answer names the directory it could not read;
candidates stay empty when discovery is refused; a readable folder with no sidecars stays `.noExactSidecar`; a readable folder
with an exact srt still selects it; a new source resets the discovery answer; skipped entries ride on the session's answer; an
explicit path in an unlistable directory answers `.unreadable`; a non-absolute path is still `.unsupportedSource`; a directory
as the source is still `.sourceUnavailable`; and an exact ass is `.unsupportedASS` while a closed session is `.closed`.

Three checks - W1, W3 and W9 - demand the refusal with no fallback arm: they assert `discovery.refusal == .directoryUnreadable`
on the session's own resolved directory and the `.unreadable` answer, so a runner that cannot make a directory unlistable
(root) fails them rather than silently checking something else. W8 is unchanged. The unreadable-directory arm is made with
`chmod 0o111` (traverse but no list). The test builds its own temporary directories and passes a stub loader, so it needs no
fixtures.

## Base red by behaviour, not by a broken build

The base arm compiles: a support file compiled into that arm only - `a-arm-support-303v2.swift`, sha256 prefix `76461ca1`,
2,914 B, never a product file and never compiled into the patched arm - supplies the missing surface (`Discovery`,
`DiscoveryRefusal`, the skipped-entry pair, `discoverOutcome` delegating to the shipped `discover`, and a computed
`SubtitleSidecarSession.discovery` that reports only what the base knows). The support file is carried here as `files/a-arm-support-303v2.swift` (sha256 `76461ca187456ef2d501430beb7ca873ba410bb418221973e0f2d5ec0d437ad1`, 2,914 B, 74 lines) and is compiled into the A arm only, so both arms of this card can be built from this packet. Measured by the desk with this runner: B arm (17 files) module rc 0,
runner build rc 0, `ALL_CHECKS_PASS n=12`, exit 0; A arm (18 files, the support file compiled here only) module rc 0, runner
build rc 0, `FAILURES=4`, exit 1, falling on W1, W3, W8 and W9 by behaviour while W2, W4, W5, W6, W7, W10, W11 and W12 pass on
both arms. No failure is a compile error, and a base arm that does not build is a broken test, not red evidence. The permission
scenario is measured on Linux only, where a `0o111` directory cannot be listed by a non-root user; macOS was not measured and
this card claims nothing there.

`SubtitleSidecarSession`, `SubtitleSidecarSelection`, `SubtitleSidecarRefusal`, `SubtitleAutoLoad`, `SubtitleCueProducer` and
`SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC SESSION-tests.v2.swift -o .build/303v2-tests
LD_LIBRARY_PATH=.build ./.build/303v2-tests
```

A/B required: **A** the base file in place, with the support file compiled into that arm only, builds and the test prints failures on W1, W3, W8 and W9 with no `ALL_CHECKS_PASS`; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line from each run.

## Locator

`packets/dia-20261216-0747/1ns-303v2-r2/TASK.md` on bridge main, with the four files' sha256 quoted above. The `docs/DISPATCH.tsv` row
for `1ns-303v2-r2` names the served commit once the croupier lands this packet; the desk's own patch commit is not a served
ref and is not offered as one.
