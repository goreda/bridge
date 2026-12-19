# in2-7 r2: every admission branch, one vector each

Re-cut 2026-12-19 18:10 (+03). Owner of the module: in2tinct. Return: `returns/in2-7-r2/` on `goreda/bridge`.
Claim time: the lab records it in its first line.

This card replaces `packets/dia-20261215-2310/in2-7`, which you returned as H-0982. That packet stays where it
is and nothing in it is withdrawn; the return is the record of the first run. The id here is `in2-7-r2` and not
`in2-7` because `returns/in2-7/` already holds the 7 December FaceHold return of that name, so the old id cannot
carry a second return.

## What this card adds, in one sentence

The first card asked for six vectors; the policy has **nine refusal branches**, so three of them were never
exercised. This card asks for one vector per branch, with the branch's line number and the exact string it
renders, and it names the one branch that no input can reach.

## The nine refusal branches, read from the pinned source

Line numbers are in `Sources/GorAVNativeProbeKit/DemuxerPolicy.swift`, sha256
`a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a`, 5,845 B, 92 lines. Every string below is
that file's own text; the rendered form shows what the interpolation produces for the vector beside it.

| # | line | branch | vector | rendered string |
| --- | --- | --- | --- | --- |
| 1 | :39 | source kind not admitted | any `SourceDescriptor.Kind` outside the admitted set | none. See the note below: this branch cannot be reached. |
| 2 | :43 | scheme-gated kind with no URL | `kind: .remote`, `sourceURL: nil` | `remote source without a URL` |
| 3 | :45 | scheme not admitted | `kind: .remote`, `sourceURL: "ftp://host/a.mov"` | `remote scheme not admitted: ftp` |
| 4 | :49 | container not admitted | `containerName: "avi"`, one `h264` video, no audio, no other | `container not admitted: avi` |
| 5 | :56 | unknown stream types | mov family, one `h264` video, one `aac` audio, `otherStreamCount: 1`, `subtitleStreamCount: 2` | `unsupported stream types rejected before first decode read (other=1, subtitles=2)` |
| 6 | :70 | single audio, codec outside the set | mov family, one `h264` video, one audio, `audioCodecName: "vorbis"` | `mixed-media audio profile not admitted (container=mov,mp4,m4a,3gp,3g2,mj2 audioCodec=vorbis)` |
| 7 | :81 | multi audio, selected codec outside the set | mov family, one `h264` video, two audio, `audioCodecName: "vorbis"` | the same string as row 6, from the other branch |
| 8 | :85 | video stream count is not one | mov family, two `h264` video, no audio | `expected exactly one video stream, found 2` |
| 9 | :88 | video codec outside the set | mov family, one video with `videoCodecName: "mpeg2video"`, no audio | `video codec not admitted: mpeg2video` |

Rows 6 and 7 are two branches with one string, and that is the point of asking for both: a count of distinct
strings would show eight where there are nine branches.

One admitted control, so the table can be seen to say admit as well as refuse:

| line | vector | expected |
| --- | --- | --- |
| :90 | mov family, one `h264` video, one `aac` audio, no other, no subtitles | `admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264")` |

## The branch at :39 cannot be reached, and that is a finding, not a gap in this card

The guard is `if let kind = sourceKind, !AdmissionTable.isAdmittedSource(kind: kind)`. The admitted set is
`AdmissionTable.swift:48`, `[.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg]`, and the type it is
compared against is declared at `Boundary.swift:54` with exactly those six cases: `case local, remote,
webTorrent, iptv, ytdl, archiveOrg`. Every value of the type is in the set, so the guard's body cannot run, and
no test can produce row 1 without changing the product.

Do not manufacture an input for it and do not change the product to reach it. Report it instead: state the two
lines above, show that the enum has six cases and that all six are admitted, and say that the branch is
unreachable at this pin. If you can construct a seventh case or otherwise reach the branch from the packet's own
bytes, that is a finding in the other direction and the desk wants it.

## What to build

A Linux-only Swift test that drives `DemuxerPolicy.evaluate` with value inputs. No libav, no ffmpeg, no media
file, no network, no product edit. It prints one line per row of the two tables above, each line carrying the
branch's line number and the string or decision it got, and it ends with

    ADMISSION pass=<n> fail=<n>

exiting non-zero if any case fails. Eight refuse rows, one admit row, and one unreachable row reported as
UNREACHABLE with the two supporting lines: `pass=9 fail=0` with the ninth counted as reported, or
`pass=8 fail=0 unreachable=1`, your choice, as long as the count says what it counts.

The packet builds as it stands: `swift build` in the packet root must exit 0, and the packet's own executable
`Sources/demuxer-policy-check/main.swift` calls the policy three times. Run it and report its three lines
verbatim; that is the compile and link proof, the tables above are the card.

## Done means

Executed on the packet's own bytes: the `swift build` exit status, the three lines from the packet's own
executable, the pass and fail counts, the test's exit status, the string for every refuse row verbatim, the
unreachable row's evidence, and `swift --version`. Label every claim EXECUTED or NOT_RUN. A string you had to
guess is a finding about this card: report it rather than matching the expectation.

## Out of scope

No product edits, no `Package.swift` changes, no fixes, no new product files. The run, the test and its log only.
