# 1ns-134 second reader: in2-99 (plan: wiring WebVTT into the track loader)
EXECUTED: hash checks, file:line reads against snapshots/LATEST/gorav and the stack files, probe-row code reads, outside-module greps. NOT_RUN: Swift, probe99, Darwin, presenter.

## (a) sha256sum -c
0 non-OK (REPORT, probe99.swift, probe99-out.txt, probe-fixtures, DESK-NOTE, SHA256SUMS).

## (b) The 13 rows of table (a), file:line against the public files
1 SubtitleTrack.swift:44 ext guard - EXACT (`guard ext == "srt" || ext == "ass" || ext == "ssa" else { throw ...unknownFormat }`).
2 SubtitleTrack.swift:48-56 branch - EXACT (srt branch :48-51, ASS fallthrough :52-55).
3 SubtitleTrack.swift:15 doc comment - EXACT (`"srt" or "ass" (.ssa normalizes to "ass")`).
4 SubtitleCue.swift:7-22 - EXACT (struct at :7, index/start/end/lines :8-11, styleName :15, init closes :22; no cue-settings/region/identifier field).
5 SubtitleAutoLoad.swift:11 extensions - EXACT (`["srt", "ass", "ssa"]`).
6 SubtitleAutoLoad.swift:67 ssa->ass - EXACT (`let format = ext == "ssa" ? "ass" : ext`; vtt would pass through).
7 SubtitleSidecarPlan.swift:87, 98, 105, 127 `format == "srt"` - EXACT, all four.
8 SubtitleSidecarPlan.swift:57 (`case unsupportedASS`), :70 (string "unsupportedASS"), SubtitleSidecarSession.swift:4 - EXACT, all three.
9 SubtitleSidecarSession.swift:68 (exact srt), :71 (exact ass refused), :77 (select guard) - EXACT.
10 SubtitleSidecarSession.swift:88-89 (post-load gate) and 116-117 (setController gate) - EXACT; both also require styles, overrides, skipped all empty.
11 EmbeddedCuePacket.swift:18, 76-78 - EXACT on the in2-94 stack-2 copy (:18 Codec enum incl. webvtt; :76 case .webvtt, :78 VTTParser.parseThrowing). Confirmed absent from LATEST; the stack copy is the right base.
12 grep of SubtitleController, SubtitleSchedule, SubtitleCueOutput, SubtitleCueDelivery for format/vtt/"srt": NO hits. SubtitlePlan.swift:146 is a comment - EXACT (but see f2: three more comment-only hits exist).
13 SubtitlePlanContentID "SubtitlePlan.swift:132 on" - OFF BY ONE: :132 is the doc comment, the enum opens at :133 and compute at :134. Signature confirmed: cues, styles, playRes, overrides, skippedStyles; no format, no regions.
OFF: row 13 by one line (comment vs declaration). All others exact.

## (c) Probe rows P1-P8 vs code
P1 unknownFormat on .vtt: thrown only at SubtitleTrack.swift:44; .vtt fails the guard. CONSISTENT.
P2 ["ass","srt","ssa"]: AutoLoad.swift:11 verbatim. CONSISTENT.
P3 discover -> []: discovery walks the extensions set; vtt not in it. CONSISTENT.
P4 .auto with a vtt candidate -> noExactSidecar: SidecarPlan:87 wants tag==nil && format=="srt", :90 ass check misses, :93 noExactSidecar. CONSISTENT (not unsupportedASS: the ass check at :90 only fires for an exact ass).
P5 .path -> unsupportedASS: :95 finds the path, :98 guard refuses. CONSISTENT.
P6 .tag("en") -> unsupportedASS: :102 finds the tag, :105 refuses. CONSISTENT.
P7 tags kept literal: VTTParser stores payload lines verbatim (6.4 tag scanning never runs, in2-89/in2-92); [["<v Bob>hi</v>"]] matches. CONSISTENT.
P8 controller takes format "vtt": SubtitleController has no format test anywhere (row 12 grep); selectPrimary stores the track. CONSISTENT.

## (d) Outside-module lines
Both PRESENT in the public snapshots. GorAVPlaybackCore/OpenIntentClassification.swift:53 EXACT: `case "srt", "ass", "ssa", "vtt", "sub": kind = .subtitle`. GorAVEmbeddedShell/GorAVEmbeddedSession.swift:334 EXACT: `self.onEvent?(.failed("subtitleSidecar:\(refusal)"))` inside replaceSubtitleSource; the 309-335 range covers selectSubtitle through that print (block closes at 336, off by one at most).

## (e) Step order vs D1-D7
EXECUTED as a consistency read. Table (c) maps D1, D2, D3, D5 to step 2, D6, D7 to step 3, D4 to step 4; the order in (d) settles D1-D3 first (step 1), designs the vtt branch in step 2 (needs D5 for row 4), applies D6/D7 in step 3, D4 in step 4, and only then lets a dropped .vtt reach the loader (step 5). No step runs before the decision it needs; the dependency direction is consistent. CONSISTENT. The "no owner ruling found" claim: a grep of returns/in2-92..99 REPORT files finds only "no pick / goreda decides" notes (in2-96, in2-97) and no ruling; I did not sweep every bridge file, so EXECUTED over in2-92..99 only.

## (f) What the report does not say
1. STALE CLAIM: "the spec lines 3790-4027 remain unread line by line (in2-92 limit)". True of in2-92 itself, but returns/1ns-128 (second reader of in2-92) has since read exactly those lines line by line - start tag, class, annotation, charref, end tag, timestamp states and the loop tail - and confirmed in2-92's searched result: no step fails or refuses, every path appends or returns a tag. The gap the report cites is closed; the conclusion stands on a stronger base.
2. Row 12's parenthetical singles out SubtitlePlan.swift:146 as the comment hit, but :71, :200 and :360 also mention SRT (all comments/docs). No code hit; the row's point stands.
3. Row 13 is off by one (see b13).
4. P4's outcome is noExactSidecar, not unsupportedASS; the table's row 7 text ("a misnamed refusal ... used for any non-srt format") could read as if .auto also yields unsupportedASS for vtt. It does not: .auto only yields unsupportedASS for an exact ass candidate (:90-91). The probe and table agree; only the prose is loose.
5. Nothing contradicts the issuer on the wiring map itself.

Swift NOT_RUN throughout; verification by file:line reads and greps. Second reader: 1ns-134. Max 90 lines.
