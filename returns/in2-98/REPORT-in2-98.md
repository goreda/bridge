# in2-98 hunt: presenter layout guard with an empty label (1ns-129 e2). Lab: in2.
Bridge last read 2026-12-09 04:15 UTC (tip adc2dd47). Standing queue approval, bridge only, no chat message, no repo writes. Reading card.
EXECUTED = run on Linux (Swift 6.0.3). NOT_RUN = needs AppKit on a Mac. Files copied whole: MetalPresenter-archive-LATEST.swift, MetalPresenter-gorav-LATEST.swift.

## (a) The two public copies differ
- archive/gor/Packages/gorav/.../core/MetalPresenter.swift (1461 lines; same as 2ddfc14e and a8153e1a per in2-93). Measures labels. Lines below are this copy.
- gorav/Sources/.../core/MetalPresenter.swift (662 lines). No measuring: layout() (:72-79) sets both labels to a fixed 90 pt height. No guard, no refusal.
Archive copy:
- displayCues :93-96: stringValue = primary?.text ?? "" (SubtitleCue.text = lines joined by newline, SubtitleCue.swift:26), isHidden = (cue == nil). A cue with lines [] is non-nil, so its label is shown with text "".
- configureCue :86-91: drawsBackground = true, background black 65% alpha.
- layout :108-112 -> layoutCueLabels :152-156 -> cueFrames :115-150. For each SHOWN label: `cell.cellSize(forBounds:)` then `guard measured.height.isFinite, measured.height > 0 else { return nil }` (:126-127). One failing label returns nil for the pair: no frame is applied to either label (:154), subtitleLayoutRefused = true (:111). Nothing reads subtitleLayoutRefused (grep over the archive Sources: set only).
- setSubtitlePosition :157-165 and EmbeddedSession :448-450: while a label is shown, the position change measures first. A 0 height makes it return false; the session then returns .unsupportedCommand("subtitle position or measured layout..."). Calls at EmbeddedSession :633 and :1021 ignore the result.

## (b) Inputs that can give a shown label height 0 or less
Which of these produce 0 is AppKit's answer: NOT_RUN. The model below runs the control flow for two stated hypotheses. H0: an empty string measures 0. H1: an empty string measures one line. Heights are injected (26 pt per line, INVENTED); the placement code is the real SubtitleTypography.swift (Foundation-only). Reach = what the real parsers produce today (reach98-out.txt, EXECUTED, stack 2).
| case (label text) | reached by a real parser? | archive, H0 | archive, H1 | needs a Mac |
|---|---|---|---|---|
| C1 lines [] (text "") | yes, VTT empty payload (R7) | nil: both labels refused | one-line strip | yes |
| C2 [""] (text "") | not by these parsers (R1-R9); EmbeddedCuePacket drops blank lines | nil | one-line strip | yes |
| C3 blanks only "   " | yes, VTT payload line of spaces (R8) | laid out, 1 line | same | yes (a space may measure 0) |
| C4 ["a",""] / C5 ["","a"] | yes, ASS a\N\Nb gives a middle empty line (R3) | laid out | same | yes |
| C6 ["",""] (text "\n") | yes, ASS text \N only (R1) | model: 2 lines (assumed) | same | yes |
| C7 text + empty secondary | VTT/other source in the secondary slot | nil: the text cue loses its frame too | both laid out | yes |
| C8 empty primary + text secondary | same | nil: secondary text not placed | both laid out | yes |
| C9 both lines [] | same | nil | two strips | yes |
| C10-C12 controls (text, two texts, no cues) | yes | laid out, as before | same | no |
Model output: model98-out.txt (50 lines, H0 and H1, with and without the hunk). ASS and the secondary slot reach the presenter only if a loader routes them: the sidecar session refuses ASS today (in2-99 row 10); the embedded path was not read here.

## (c) What the user sees, and does the hunk of in2-93 remove it
- archive, H1 (empty measures one line): a one-line-high dark 65% strip with no text where the empty cue shows. Visible, harmless-looking, wrong. Hunk removes it for lines [] only.
- archive, H0 (empty measures 0): layout refuses for the pair. The labels keep their previous frames; a label never laid out has a zero frame (not visible). An empty cue then also blocks the placement of a real text cue in the other slot (C7, C8), and a position change returns unsupportedCommand. Hunk removes it for lines [] (C1, C7, C8, C9: model, hunk rows). It does NOT remove C2 ([""]); no real parser makes C2 today.
- gorav copy: no guard, so no refusal; an empty cue draws a 90 pt dark empty box (by reading :51-52, :60, :77; NOT_RUN visually). Hunk removes it for lines [].
- The hunk keys on lines.isEmpty only. Text that is blank but has lines (VTT "   ", ASS "\N") still shows a strip (C3, C6). That matches how SRT blank text behaves (refused at load), so it is a separate choice; not made.
- PRESENTER-PROPOSED.diff dry-run applies to both copies (archive: no offset; gorav: offset -36, 0 fuzz) (EXECUTED).
- Option B of in2-96 (skip no-line cues in overlay) also removes the presenter case: the presenter then never receives a no-line cue.

## (d) Linux model
Done as above, for control flow only. It cannot answer whether AppKit returns 0 for an empty string or a "\n" string; the card's (b) needs one Mac run of cellSize on text "", "\n", "   ". A test for that would be two lines of AppKit code: NOT_RUN.

## Limits
Presenter code not built (AppKit). The in2-93 claim "likely draws an empty box" stands only for H1 and the gorav copy; under H0 the effect is worse (both labels refused). Constants of the model are invented.
