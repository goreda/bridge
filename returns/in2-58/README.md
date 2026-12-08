# in2-58 ytdlp-process-tests (G-050f), lab: in2. Test only, adds no product module.
LAB-BOARD last read: 2026-12-08 13:30 UTC (bridge tip 1a5e07f7).

## Source read
snapshots/4f8ae6aa9cb42ca4e3f549d4190f890daa96954f/archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/
- YtdlpProcessSource.swift (123 lines) sha256 cf2f1c3ca2079c7995e288f3b0790fae33f8ec86cbd228f0a2fc2e013b22e8eb (same hash in snapshots/2ddfc14e)
- LabYtdlpAdapter.swift (243 lines) sha256 dc04b472b9feb7e36d8b3596e3d60f81b6f719a91221eab96c290a9af66c3217
Not gorav 58d81302 (not on the bridge). The card's :16-:33 anchors were not used.

## Files
main.swift (the test host), log-swift6.txt, log-swift5.txt, README.md, SHA256SUMS.

## EXECUTED (Linux swiftc 6.0.3, prerequisite: /bin/sh and sleep present; the two source files above compiled with main.swift as one module)
`swiftc -swift-version N YtdlpProcessSource.swift LabYtdlpAdapter.swift main.swift`, N = 6 and 5.
70 checks, ALL PASS in both modes; the two logs are byte identical. Repeated twice with the same result. No sleep processes were left behind after the runs.
The fake extractor is a /bin/sh script the test writes into a temp dir (absolute path, mode 755) and deletes at the end. No network, no real yt-dlp, no real cookies (the cookies case uses an empty temp file).

## Coverage by token
| Token | How reached |
| --- | --- |
| success | fake prints one-line JSON with a URL; URL, title, height, codecs, argv shape, stdin=/dev/null, split writes, stderr noise at exit 0 |
| process_config | relative/empty executable; timeout 0, negative, NaN, infinite, 301 (also: nothing spawned) |
| bad_url, cap_invalid, cookies_missing | refused before spawn (nothing spawned) |
| spawn_failed | absolute path that does not exist; file without exec bit |
| bad_json | not JSON, empty, array, truncated |
| no_formats, no_format_within_cap | empty object/list; only a 2160p video |
| timeout | process group kill: background child sleep and leader gone; TERM-ignoring child needs the SIGKILL step (returns < 3 s); valid JSON printed before the timeout still fails |
| cancelled | before start (nothing spawned), during run (child gone), stays cancelled on reuse, cancel after completion changes nothing |
| stdout_limit, stderr_limit | 9 MiB on stdout; 100000 B on stderr; 1 MiB valid JSON stays under the cap |
| auth_required, geo_blocked, unsupported_url, network, unavailable, extractor_failed | non-zero exit with matching stderr; also killed-by-signal and empty-stderr cases; error text carries no stderr content |

NOT reachable with a fake (no test, named so): pipe_failed, spawn_actions, spawn_attributes, spawn_setup, allocation, pipe_read (need syscall/OS failure injection), process_platform_unavailable (non-Linux build only; on Linux the file prints NOT_RUN).
NOT_RUN: live yt-dlp, macOS, any network, real cookies.

## Observations (not changed, no source edits)
- Redaction of stderr is not exercised through the thrown error (it never carries stderr); tested: the error description is the bare token.
- The timeout window is wall time from spawn; the TERM-to-KILL gap is 0.3 s and the hard reap at 0.6 s as read in the source. The test only asserts the 3 s bound, not those constants.

## Package.swift stanza (TEXT only, lab does not edit Package.swift; no such target exists today)
Place main.swift at Sources/ytdlp-process-tests/main.swift. Target name from the card; `GorAVPlaybackCore` is where the two source files live in the snapshot path. Verify against the real gorav Package.swift at 58d81302 (NOT_RUN: not seen).
```swift
.executableTarget(name: "ytdlp-process-tests", dependencies: ["GorAVPlaybackCore"], path: "Sources/ytdlp-process-tests"),
```
and in products: `.executable(name: "ytdlp-process-tests", targets: ["ytdlp-process-tests"])`.
Caveat: the lab built the sources and main.swift as ONE module. As a separate target, main.swift needs `@testable`-free access: YtdlpProcessSource, YtdlpProcessCancellation, LabYtdlp, LabYtdlpError are all `public`, and the test uses only public API, but add `import GorAVPlaybackCore` at the top. That import line is the only edit needed and was NOT_RUN (not built as a separate module).
