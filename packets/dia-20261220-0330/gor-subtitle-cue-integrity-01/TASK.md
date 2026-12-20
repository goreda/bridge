# gor-subtitle-cue-integrity-01: does every sample fall in one bucket, and every opened cue close once?

Cut 2026-12-20 03:30 (+03). For: 1ns. Class: product card (real product slice; the lines are the delivered
tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

A cue enters at `loadCues` (`p1`), becomes a `Cue` in the store at `p2`, and is cleared at `p3`. The display path
asks the timing source for a time (`p4`), leaves early when the store is empty (`p5`), reads the cues (`p6`) and
picks the active one at `p8`, in a selection the comment at `p7` says has to handle overlap.

The question is the accounting: does every sample the picture draws fall into exactly one bucket, and does every
cue that opens once close once. A cue that never closes stays on screen; a cue that closes twice loses a sample
that belonged to it; a sample that falls in no bucket is a hole. The card asks for the counts that show which of
those happens, not a reading of the selection code.

There is no subtitle reader class in this tree; the cue path is the eight lines below. The card does not name
readers it cannot pin.

Pins, read off the delivered tree `55175f4fe` (`archive/gor/Sources/gor/Subtitles/SubtitleView.swift`):

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1583` | `    func loadCues(_ cues: [(start: Double, end: Double, text: String)]) {` | target |
| `p2` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1584` | `        SubtitleCueStore.shared.cues = cues.map { Cue(start: $0.start, end: $0.end, text: $0.text) }` | target |
| `p3` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1444` | `        SubtitleCueStore.shared.cues = []` | target |
| `p4` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1591` | `        let time=SubtitleMenuTiming.lookupTime(playbackTime:playbackTime,delay:subtitleDelay,external:!SubtitleCueStore.shared.cues.isEmpty)` | caller |
| `p5` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1605` | `        guard !SubtitleCueStore.shared.cues.isEmpty else {` | target |
| `p6` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1616` | `        let cues = SubtitleCueStore.shared.cues` | caller |
| `p7` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1622` | `        // Overlapping cues: the latest-start cue may already be over while an earlier,` | measurement |
| `p8` | `archive/gor/Sources/gor/Subtitles/SubtitleView.swift:1627` | `            if time <= cues[lo - back].end { active = cues[lo - back]; break }` | target |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- For a run of at least 300 samples over cues with a gap, an overlap and a cue that ends exactly on a sample: the
  count of samples drawn per cue, the count of cues opened, and the count of cues closed. The three have to agree
  cue by cue, and the receipt prints them.
- The sample that lands on a cue's end boundary and the sample that lands on its start boundary, each with the cue
  it was assigned to, so the boundary rule is visible rather than described.
- The overlap case: the two cues that overlap, the sample inside the overlap, and which of the two it went to, with
  the line that decided it (`p8`).
- What happens to a cue that is still open when the store is cleared (`p3`): whether it closes, and what the counts
  say about it.
- A run with an empty store, to show the guard at `p5` leaving without a draw and without a count change.
- The line numbers you read, and whether each landed on its anchor. A row that does not is a pin error, reported
  with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 8 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number or line.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.

## Limitation (2026-12-20)

Limitation (2026-12-20): 'the producer is the output's only caller' holds by module discipline, not by the compiler. SubtitleCueOutput.sample and reset are public, so another module could call them and move the output's own non-finite and fenced counters; the guarantee is held by archive/gor/Tests/Structure/subtitle_cue_integrity_test.py (module lock + mutant M5). Making them internal is shelved as cue-output-internal-shelved.diff (sha256 134742ea) until a Mac build can verify -enable-testing and @testable.
