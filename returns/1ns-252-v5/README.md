# 1ns-252 v5 (CALLER-subtitles): the desk's re-cut answering G1263 - closed selector enum, manifest diff as NOT_RUN input

Card: packets/dia-20261211-0420/1ns-252/TASK.md v5 (sha ffca3cab, round 234/236),
answering the lab's REQUEST G1263 per returns/DESK-ANSWER-1NS-G1263.md. This return
supersedes the staged, never-published v4 (a502335d / 4eb2f6fe / dbd7999f). The two
desk decisions are applied exactly: (a) no root Package.swift is shipped - the manifest
edit is returned as manifest-diff.txt, marked NOT_RUN, for the push seat to apply on a
lane branch; (b) the selector is the closed enum SubtitleLogSelector, and no String
selector exists anywhere in the formatter's signature, so free text cannot reach the
owner's bundle.

## Products

- SubtitleCueDelivery.swift sha256 5bb57b0e0f894ea7ad0dff6d709cf3f9f8f55e3054100cdc367e0eb056e8b943:
  SubtitleLogSelector (String raw values, Equatable, Sendable; embedded, sidecar,
  noExactSidecar, refused, unrecognised), SubtitleLogEvent with
  select(slot:selector: SubtitleLogSelector), SubtitleLogLine rendering
  selector=<rawValue>, emit(_:to:) silent on nil, and
  `public static let defaultSink: GorAVLogSink = GorAVLogLines.defaultSink`.
- SubtitleSidecarSession.swift sha256 357df6ad108efcf22ed0970d97ad94454217abb059a9385e2ce927e3b20b8644:
  `public var logSink: GorAVLogSink = SubtitleLogLine.defaultSink` (prints without any
  host; a host that wants quiet or a test that wants to capture assigns another closure),
  16 emit sites unchanged from v4 (open at init, load + select at the select success
  path, refuse at every typed refusal, error at the catch; none in deliver or
  sampleLastTime, none per batch or per cue), and the select site now emits the closed
  token .sidecar - the tag is never read. Statement: no sixth site emits, no print(
  added in this module.
- LOGLINE-tests.swift sha256 d9e6ffd7a356494fa1c6282832b4dfee365a88b9cff3c33410368a9b3d33199f:
  the counting runner, 15 checks, zero-check green exits 1.
- manifest-diff.txt: the NOT_RUN manifest diff described above.
- files/: the packet exports (bases 8f8d3906 / 4d773f09, fragment afb18a39,
  BASE-SHA256.txt fc5ba64c) and the closure GorAVCore pair compiled against
  (GorAVLogSink.swift 3f84686c, GorAVLogLines.swift e9aa9fa1).

## Runner adaptations from the fragment, each sanctioned by the v5 card

The fragment (afb18a39, kept byte-identical in files/) drives select with String values
that no longer typecheck against the enum. The v5 card orders the select assertion to
drive a SubtitleLogSelector case and assert its token, count staying fifteen. Six
substitutions, no other assertion touched:

1. fragment :42 / runner :55: selector: "tag(en)" -> .sidecar
2. fragment :48 / runner :61 (S3 expected text): selector=tag(en) -> selector=sidecar
3. fragment :61 / runner :74 (S9 events array): "tag(en)" -> .sidecar
4. fragment :77 / runner :90 (fixture): "tag(en)" -> .sidecar
5. fragment :81 / runner :94 (fixture): "auto" -> .embedded
6. fragment :86 / runner :99 (fixture): "path(movie.srt)" -> .sidecar

Mapping rationale: a tag-matched or path-named track is a completed sidecar selection
(.sidecar per the card's own mapping of SubtitleSidecarSelection.selected); "auto" names
no sidecar, so the embedded vocabulary case (.embedded) carries it. Every assertion that
consumes these lines computes them through line(for:), so S6-S12 hold by construction;
only S3's hardcoded expected string changes. One prose slip flagged for the desk, no
action needed: the v5 card and the G1263 answer say "S5 drives a SubtitleLogSelector
case", but in the fragment the select exact-text check is S3 (S5 is the error check).
The substance is unambiguous and is what this return implements.

## Sink spelling, as the card orders it quoted

The tree compiled against is the desk's canonical closure at gorav main 1351be55
(snapshots/main-bytes/gorav-1351be55-modules), whose GorAVCore declares the default sink
as a static member: `public static let defaultSink: GorAVLogSink = { line in print(line) }`,
extension GorAVLogLines, Sources/GorAVCore/GorAVLogSink.swift:9, file sha256
3f84686c150d2feb803e5d77b58c28beb01528d67c1c06f649221bef1ef498ef. That is the declaration
this return uses and quotes. The alternative tree (returns/in2-141, file sha 02b300ed)
declares the same sink as a top-level constant gorAVDefaultLogSink; a closure-wide grep
finds zero occurrences of that name, so the v4 line could not compile against the closure.
No single source line compiles against both trees; the choice follows the desk's declared
run base, and this paragraph names the other spelling so a run against the in2-141 pair
knows what to expect.

## Runs

NOT_RUN here (no Swift toolchain; prerequisite Linux Swift 6.0.3, RUN-COMMAND.md shape A,
module built from the glob in module-glob.txt with per-file shas). Expected: card run
ALL_CHECKS_PASS n=15 exit 0; base red naming SubtitleLogEvent, SubtitleLogLine and
defaultSink absent from the base exports. No run is claimed for this return by anyone;
the ops seat's counts for other cards are their own record, not evidence for v5. The
TRUNCATED-marker acceptance (the bundle file must show no TRUNCATED) needs a real playback
session and stays UNEXECUTED; the S14/S15 dup2 halves run with the card run. The gor
stdout question is carried to the desk, not assumed.

## LEDGER line

CALLER-subtitles: formatter sha256 5bb57b0e0f894ea7ad0dff6d709cf3f9f8f55e3054100cdc367e0eb056e8b943,
wiring sha256 357df6ad108efcf22ed0970d97ad94454217abb059a9385e2ce927e3b20b8644, expected
counted run n=15 (NOT_RUN); gor stdout carried to the desk.

## Scan

Standing credential-pattern grep over every file in this return: no matches, clean (the
vendored closure GorAVLogLines.swift carries only benign doc-word hits). No TRUNCATED
marker in any returned file. No private text can reach the log: the formatter has no
String selector, the wiring emits only the closed token, and the tag/path never enters an
event. No credentials, no user data, no private source or tree paths. Held Grain export
files not used. No root manifest shipped.

waiting on: a Swift 6.0.3 run of this v5 (lab has no toolchain); the push seat's apply of
manifest-diff.txt on a lane branch; the TRUNCATED acceptance on a real session.
