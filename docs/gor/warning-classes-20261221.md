# gor warning classes, measured from one compile log (2026-12-21)

One table, one source. Every row below comes from a log that still exists, and the log's
identity is written here so the numbers can be re-derived instead of remembered.

## Source

- File: `gor-compile-only-1fd01205-25f56f63.log`
- Bytes: 1237406. Lines: 13032. Errors: 0. `warning:` lines: 3061.
- sha256: `f0aa654e3fc86b9e8889d5f4908d4333bab3ba6b46eeb8261813d66fbe402ebe`
- Compile paths inside the log are runner paths under the build directory, not product source coordinates;
  so the log belongs to the same tree this table is checked in beside.
  The prefix above was the runner's home directory; it is written as `~` because the bridge is public and the account name is not part of the finding.
- The log is a compile-only run. It says nothing about a green app build, a test run, or what the owner sees.

## Command that produced the table

```sh
python3 - gor-compile-only-1fd01205-25f56f63.log <<'PY'
import re,sys,collections
cls=collections.OrderedDict()
for ln in open(sys.argv[1],errors='replace'):
    m=re.search(r'^(/\S+\.(?:swift|m|c|mm|h)):(\d+):(\d+): warning: (.*)$', ln)
    if not m: continue
    path,line,msg=m.group(1),m.group(2),m.group(4)
    key=re.sub(r"'[^']*'","'X'",msg)
    key=re.sub(r'\d+','N',key).split(';')[0][:70]
    if key not in cls: cls[key]=[0,path,line]
    cls[key][0]+=1
for k,(n,p,l) in cls.items(): print(f'{n:5d}  {p}:{l}  {k}')
PY
```

Class = the warning text with the quoted identifier replaced by `X` and every number by `N`.
Two rows can share a text (explicit self, immutable value never used) because they sit in
different files; they are kept apart on purpose, since a fix is per file.

## Table

| # | class | message template | count | first file:line | bucket |
|---|---|---|---|---|---|
| 1 | conditional downcast is an implicit optional conversion | `conditional downcast from 'A' to 'B' is equivalent to an implicit conversion to an optional 'B'` | 17 | `Sources/gor/App/MenuActions.swift:143` | real |
| 2 | implicit capture needs Sendable | `implicit capture of 'X' requires that 'Y' conforms to 'Sendable'` | 17 | `Sources/gor/Camera/GorEffects.swift:71` | real |
| 3 | conditional cast always succeeds | `conditional cast from 'A' to 'B' always succeeds` | 16 | `Sources/gor/Media/Music.swift:1002` | real |
| 4 | explicit self in closure | `call to method 'X' in closure requires explicit use of 'self' to make capture semantics explicit` | 33 | `Sources/gor/Media/Torrent.swift:3506` | real |
| 5 | await without an async operation | `no 'async' operations occur within 'await' expression` | 64 | `Sources/gor/Playback/Gorav.swift:934` | real |
| 6 | value mutated after capture by a sendable closure | `'X' mutated after capture by sendable closure` | 32 | `Sources/gor/Media/Torrent.swift:883` | real |
| 7 | explicit self in closure | `reference to property 'X' in closure requires explicit use of 'self'` | 34 | `Sources/gor/Controller/Session.swift:159` | real |
| 8 | immutable value never used | `immutable value 'X' was never used` | 170 | `Sources/gor/Display/Brightness.swift:684` | real |
| 9 | OpenGL API deprecated | `'X' was deprecated in macOS N.N: OpenGL API deprecated. (Define GL_SILENCE_DEPRECATION to silence these warnings)` | 391 | `Sources/gor/Export/LibmpvSource.swift:166` | real |
| 10 | value defined but never used | `value 'X' was defined but never used` | 17 | `Sources/gor/Export/UI.swift:1002` | real |
| 11 | loadTracks deprecated | `'tracks(withMediaType:)' was deprecated in macOS N.N: Use loadTracks(withMediaType:) instead` | 145 | `Sources/gor/Export/UI.swift:1968` | real |
| 12 | naturalSize deprecated | `'naturalSize' was deprecated in macOS N.N: Use load(.naturalSize) instead` | 49 | `Sources/gor/Export/UI.swift:1969` | real |
| 13 | preferredTransform deprecated | `'preferredTransform' was deprecated in macOS N.N: Use load(.preferredTransform) instead` | 33 | `Sources/gor/Export/UI.swift:1969` | real |
| 14 | duration deprecated | `'duration' was deprecated in macOS N.N: Use load(.duration) instead` | 65 | `Sources/gor/Export/UI.swift:1971` | real |
| 15 | unused result of a call | `result of call to 'X' is unused` | 91 | `Sources/gor/ThreeD/Control.swift:1769` | real |
| 16 | switch over a non-frozen SDK enum | `switch covers known cases, but 'MLComputeDevice?' may have additional unknown values; this is an error in the Swift 6 language mode` | 16 | `Sources/gor/ThreeD/Depth.swift:581` | stale |
| 17 | timeRange deprecated | `'timeRange' was deprecated in macOS N.N: Use load(.timeRange) instead` | 32 | `Sources/gor/ThreeD/Depth.swift:2630` | real |
| 18 | formatDescriptions deprecated | `'formatDescriptions' was deprecated in macOS N.N: Use load(.formatDescriptions) instead` | 64 | `Sources/gor/ThreeD/Depth.swift:2634` | real |
| 19 | immutable value never used | `initialization of immutable value 'X' was never used` | 85 | `Sources/gor/ThreeD/Depth.swift:2810` | real |
| 20 | nominalFrameRate deprecated | `'nominalFrameRate' was deprecated in macOS N.N: Use load(.nominalFrameRate) instead` | 16 | `Sources/gor/ThreeD/Source.swift:549` | real |
| 21 | minFrameDuration deprecated | `'minFrameDuration' was deprecated in macOS N.N: Use load(.minFrameDuration) instead` | 16 | `Sources/gor/ThreeD/Source.swift:550` | real |
| 22 | canProvideSampleCursors deprecated | `'canProvideSampleCursors' was deprecated in macOS N.N: Use load(.canProvideSampleCursors) instead` | 16 | `Sources/gor/ThreeD/Source.swift:554` | real |
| 23 | no throwing call in try | `no calls to throwing functions occur within 'try' expression` | 21 | `Tests/gorTests/ExportSealQueryClientChecks.swift:553` | real |
| 24 | variable never mutated | `variable 'X' was never mutated; consider changing to 'let' constant` | 86 | `Tests/gorTests/ExportRunConstructionChecks.swift:144` | real |

Bucket totals: real 23, stale 1, environment 0, unknown 0. Rows: 24.

## The one stale class

Row 16, `Sources/gor/ThreeD/Depth.swift:581`, is not a defect in this code today: the switch
is over `MLComputeDevice?`, an enum imported from the SDK, and the SDK does not freeze it,
so the compiler cannot prove the switch exhaustive. The condition that ends the stale label
is named in the warning itself, and it has two halves:

- the project moves to the Swift 6 language mode, where the same line is an error rather than a warning;
- Apple freezes `MLComputeDevice` or adds a case, at which point the switch must be handled here.

Until one of those happens, a fix would be a `@unknown default` added to silence a compiler
that is describing a future, not a bug.

## What this table is not

- It is not the owner's 21-class list. That list came from a Mac build log of 2026-12-21 10:43
  (5849 lines) that is not in any durable file on either side; it cannot be reproduced and no
  count from it is quoted here. An earlier triage of it (20 vendor FFmpeg C, 1 real OpenGL) is
  withdrawn for the same reason.
- It is not a plan. No warning is fixed by checking this file in.
- It does not cover the FFmpeg C build: this log carries no FFmpeg or libav warning class
  (4 lines mention either word, none of them a warning class).

