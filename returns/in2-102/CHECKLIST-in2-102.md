# in2-102 plan: one Mac checklist for what Linux could not answer. Lab: in2.
Bridge last read 2026-12-09 05:06 UTC (tip c321c06a). Standing queue approval, bridge only, no chat message, no repo writes. Plan only: nothing here was run (NOT_RUN for every step; prerequisite for all: a Mac with Xcode and the gorav package, macOS target). Sources: in2-93, 96, 98, 99, 100, 1ns-129.
Decisions (from in2-99): D1 empty cue (leave / skip in overlay / refuse at load), D2 REGION name and lines overflow, D3 region references, D4 presenter hunk, D5 positioning and regions, D6 refusal name for non-srt, D7 srt versus vtt priority.
Save every output as plain text under returns-from-mac/, one file per step, and note the macOS and Xcode versions.

## Steps, in order (most decisions settled first)
| step | needs | settles | informs |
|---|---|---|---|
| M1 | AppKit, no package | D4 | D1 |
| M2 | debug build of GorAVMetalPresenter | D4 | D1 |
| M3 | same as M2 | D4 | D1 |
| M4 | M2 with the hunk | D4 | D1 (option A or B) |
| M5 | the shell app | none | D6, D7, D5 |
| M6 | Darwin build | none | all (gate for any wiring) |

### M1. What AppKit measures for empty, newline and blank labels (in2-98 (b), in2-93, 1ns-129 e2)
Same call as MetalPresenter.swift:126, standalone, in a command-line tool linking AppKit:
```swift
import AppKit
let l = NSTextField(wrappingLabelWithString: ""); l.alignment = .center
l.font = .systemFont(ofSize: 22, weight: .medium); l.isSelectable = false
for s in ["", "\n", "\n\n", "   ", "\t", "x", "x\n", "\nx", "x\n\nx"] {
  l.stringValue = s
  let h = l.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: 1232, height: .greatestFiniteMagnitude)).height
  print(s.debugDescription, h) }
```
Save: the 9 lines. Reading: if "" prints 0, the in2-98 model H0 holds (an empty cue refuses the layout of both labels); if "" prints a line height, H1 holds (an empty strip). "\n", "\n\n" and "   " say whether ASS `\N` and VTT blank-payload cues (in2-98 C3, C6) would be refused too. Settles D4 (is the hunk needed, and is lines.isEmpty enough or do blank strings need a rule). Informs D1: under H1 option A shows a strip, under H0 it breaks the other slot.

### M2. Real presenter view, empty cue (in2-98 (c), archive copy; the gorav copy has no guard, run it too if wanted)
Written from the source read (displayCues :93, subtitleLayoutRefused :71, init as above), not compiled: adjust names if the compiler objects. Needs `@testable import` (debug build) and the film-rect closure, otherwise layout refuses every cue (MetalPresenter.swift:116):
```swift
@testable import GorAVMetalPresenter
import GorAVSubtitles; import AppKit
let v = MetalPresenterView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720)); v.subtitleVideoRect = { v.bounds }
func cue(_ l: [String]) -> SubtitleCue { SubtitleCue(index: 1, startSeconds: 0, endSeconds: 1, lines: l) }  // init: SubtitleCue.swift:17
let cases: [([String]?, [String]?)] = [([], nil), ([""], nil), (["a"], []), ([], ["a"]), (["a"], nil), (["", ""], nil)]
for (p, s) in cases { v.displayCues(primary: p.map(cue), secondary: s.map(cue)); v.layoutSubtreeIfNeeded()
  print(p, s as Any, "refused:", v.subtitleLayoutRefused, v.subviews.compactMap { $0 as? NSTextField }.map { "hidden=\($0.isHidden) \($0.frame)" }) }
```
Save: the 6 lines. Reading: compare with out of in2-98 model98-out.txt rows C1, C2, C7, C8, C6. A `refused: true` on row 1 or 3 confirms the pair refusal. Settles D4.

### M3. Position change while an empty cue shows (in2-98 (a), EmbeddedSession :448-450)
After the last displayCues of M2 for ([], nil) and (["a"], []): `print(v.setSubtitlePosition(50)) (view method, MetalPresenter.swift:157; the shell path is EmbeddedSession :448 -> :417)`. Save the two Bool lines. false means the user gets unsupportedCommand while an empty cue is on screen. Settles D4.

### M4. The in2-93 hunk (returns/in2-93/PRESENTER-PROPOSED.diff, applies to both copies, in2-98)
Apply it, rebuild, rerun M2 and M3. Save the same lines. Expect, from the Linux model: rows ([], nil) and ([], [a]) no longer refuse; ([""], nil) and blank strings do whatever M1 says. Compare with in2-96 option B (skip no-line cues upstream): B makes M2 row 1 unreachable. Settles whether the hunk or option B is enough, so D4 and D1 together.

### M5. What the shell shows for a .vtt today (in2-99 outside-module note; OpenIntentClassification.swift:53)
Steps: put movie.mkv and movie.vtt in one folder; open the movie in the shell app; then drop movie.vtt alone on the window. Save: the app's visible result and every EmbeddedEvent printed through onEvent (look for .failed("subtitleSidecar:...") in GorAVEmbeddedSession.swift:469). Reading: with .vtt not discovered (AutoLoad.swift:11) the first case should show no event; the second shows how a refused subtitle drop looks. Informs D6 (is the unsupportedASS name seen by a user), D7, D5.

### M6. Darwin build and the existing programs (in2-95 NOT_RUN, in2-103)
`swift build` in the package, then `swift run` of subtitle-srt, -ass, -track, -controller, -plan, vtt-parser and cue-output tests with the bridge stacks applied (in2-90 stack, then stack 2). Save: the build log, the PASS/FAIL lines, the Swift version. Also note: B-AUTOLOAD-FILE symlink and FIFO rows ran on Linux only (in2-103); Darwin's file-system rules may differ. Fixture-driven rows still need the product packs (in2-100); that is not a Mac item. Informs all decisions as a gate: nothing is wired before this passes.

## Not a Mac item (left out on purpose)
Fixture packs (in2-100, product test tree), spec lines 3790-4027 (reading), in2-97 choices (owner), anything on screen for a loaded .vtt before D6/D7 and the wiring steps of in2-99 are done.
