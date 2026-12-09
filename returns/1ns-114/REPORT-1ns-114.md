# REPORT 1ns-114: second reader of in2-76. Read and re-run only. Base: bridge main 13f7c65f. Snapshot = snapshots/LATEST/gorav/Sources/GorAVSubtitles.

## (a) EXECUTED. sha256sum -c returns/in2-76/SHA256SUMS: all OK (0 non-OK lines).

## (b) Cited file:line vs the snapshot (EXECUTED reads; the snapshot files equal the in2-72 copies in2-76 numbered from, per the desk's earlier cmp chain)
- F1 SubtitleSchedule.swift:29-32: MATCH - :29-30 the inner `for j in 0..<i where ...` pair loop, :31 `found.append(.overlap(...))`. SubtitlePlan.swift:238 MATCH (`self.schedule = SubtitleSchedule(cues:)` in init). SubtitleController.swift:41 and :48 MATCH (primarySchedule / secondarySchedule builds).
- F2 SubtitleTrack.swift:45: MATCH - one guard throws unreadable for both a missing file and a UTF-8 decode failure.
- F3 SubtitlePlan.swift:171 and :173-177: MATCH - :171 `for line in c.lines { feedText(line) }` (no per-cue line-count prefix), :173-177 the styles loop feeding name/fontName/fontSize/colour (no style-count prefix). Comment at :143-150 MATCH - it contains the sentence "The marker+payload pair can never coincide with a single representable-ms feed".
- F4 SubtitlePlan.swift:296: MATCH - `track = newTrack` runs before makePlan's guard at :283.
- F5 SubtitlePlan.swift:210-211 and :216: MATCH - effectivePlayResX/Y pass raw values through; usedDefaultPlayRes at :216.
- F6 SubtitlePlan.swift:162: MATCH - first feed line of compute (feedOptInt(playResX)); Track.format is nowhere fed.
- F7 SubtitleController.swift:54: MATCH - `guard seconds.isFinite else { return }`, silent drop.
- F8 SubtitleController.swift:98: MATCH - CueIdentity(trackContentID: tid, cueIndex: cue.index), no duplicate-index finding.
- F9 SubtitleTrack.swift:44: MATCH - ext guard lists srt/ass/ssa, no vtt, although VTTParser exists in the module.
All nine findings' citations match the snapshot text.

## (c) Swift NOT_RUN (no swiftc on this box; prerequisite unmet). F3a re-derived by hand from SubtitlePlan.swift:162-177 (EXECUTED arithmetic on the feed sequence):
compute feeds, in order: playResX opt, playResY opt, cues.count, then per cue: index, startMs, endMs, styleName opt, then each line via feedText (= feed(byteCount) then the bytes), then per style: feedText(name), feedText(fontName), feed(fontSize.bitPattern), feed(colour). Input A (one cue, lines [], one Style("", "", 0, 0)) and input B (the same cue, lines ["","","",""], no styles) produce the IDENTICAL feed sequence after the shared prefix: A contributes feed(0) for the empty name, feed(0) for the empty fontName, feed(0) for fontSize bits, feed(0) for colour; B contributes feed(0) four times for the four empty lines. Four feed(0) values either way, nothing else. FNV-1a over identical sequences gives identical ids, so the P17 collision (both 188d50139d14bee5) is REAL by construction. Root cause exactly as in2-76 says: no count prefix delimits the lines section from the styles section (:171 vs :173). F3b's P18 pair defeats the :143-150 guarantee via the feedMs marker path (start 1e16 unrepresentable -> marker+bits collides with a representable-ms feed of -0.001); I did not recompute the FNV pair by hand (64-bit multiply chain, error-prone) - marked NOT_RUN, but the mechanism reading is sound: the marker is a single fed byte value that a representable-ms feed can also produce, so the "never coincide" sentence is too strong as written.

## (d) Ranking by likelihood an ordinary real file hits them (most likely first)
1. F2 (undecodable sidecar reported as unreadable): Turkish cp1254 and Notepad UTF-16 .srt files are everyday; the file fails to load with a misleading error.
2. F9 (.vtt refused unknownFormat): .vtt sidecars are common; hits any user dropping one in (if not intended).
3. F1 (quadratic schedule build): real files of 1k-5k cues build fine (5k ~0.1 s class); only very large or hostile files (20k+) stall, and the crash needs ~12k ALL-overlapping cues - hostile only.
4. F6 (SRT and ASS twins share a contentID): ordinary files load fine; matters only for a cross-format contentID cache.
5. F5 (raw 0/negative PlayRes): unreachable from parsed files after in2-68 R6; needs a public-init caller passing bad values.
6. F7 (setDelay NaN/inf silently dropped): API misuse, no file involved.
7. F8 (duplicate cue index, equal identities): unreachable on parsed tracks after the in2-72 counter; public init only.
8. F3 (contentID collisions): needs generated or hostile content (empty-lines/styles or extreme times).
9. F4 (generation exhaustion holds the wrong track): requires UInt64.max generations; effectively unreachable.

## (e) Do any proposed one-line diffs change an existing contentID? YES, two of them.
- F3a's proposal (insert `feed(UInt64(c.lines.count))` before SubtitlePlan.swift:171 and `feed(UInt64(styles.count))` before :173) changes EVERY contentID, including ids of ordinary files already persisted.
- F6's proposal (`feedText(format)` at the start of compute, SubtitlePlan.swift:162) changes every contentID.
The other proposals do not touch the hash input: F1 caps stored issues (SubtitleSchedule.swift:31 - issues are not hashed), F2 adds an error case (SubtitleTrack.swift:45), F4 reorders updateTrack (:296), F5 changes the effectivePlayRes accessors (:210-211; the HASHED playRes values are unchanged), F7 changes a return signature (:54).

Swift NOT_RUN throughout; every match above is a text read of the snapshot, and (c) is hand arithmetic on the documented feed order.
