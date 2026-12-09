# 1ns-136 second reader: in2-98 (presenter layout guard hunt)
EXECUTED: hash checks, cmps, patch dry-runs, line-number reads of both MetalPresenter copies and GorAVEmbeddedSession, greps, model/reach output reads. NOT_RUN: Swift, the model, AppKit, Darwin.

## (a) Copies, diff dry-run
sha256sum -c: 0 non-OK. MetalPresenter-archive-LATEST.swift cmp == snapshots/LATEST/archive/gor/Packages/gorav/Sources/GorAVMetalPresenter/core/MetalPresenter.swift (1461 lines); MetalPresenter-gorav-LATEST.swift cmp == snapshots/LATEST/gorav copy (662 lines). PRESENTER-PROPOSED.diff dry-run: archive applies at :93 with no offset; gorav applies at :57 with offset -36, 0 fuzz. Both as reported. CONFIRMED.

## (b) Line numbers in the archive copy
All EXECUTED by read, all EXACT: displayCues :93-96 (stringValue :94-95, isHidden = cue == nil :96; needsLayout :97). configureCue :86-91 (65% black :87, drawsBackground :88). layout :108-112 with subtitleLayoutRefused = !layoutCueLabels(...) at :111. cueFrames :115-150: cellSize measure :126, guard height.isFinite && height > 0 else return nil :127; hidden labels skipped with height 0 at :124. layoutCueLabels :152-156: nil frames -> false :153, frames applied only under apply :154. setSubtitlePosition :157-165: while a label is shown, measures first (:160-161) and returns false on refusal. EmbeddedSession :448-450 (unsupportedCommand "subtitle position or measured layout unavailable" :450) and the result-ignoring calls at :633 and :1021 (`_ =`). CONFIRMED.

## (c) Nothing reads subtitleLayoutRefused
EXECUTED. Grep of the whole snapshots/LATEST tree: the name appears only in the archive MetalPresenter.swift, at :71 (private(set) declaration) and :111 (set). No read anywhere. CONFIRMED (stronger than the report: tree-wide, not only archive Sources; and private(set) confines reads to the file anyway).

## (d) Four case-table rows vs model98-out.txt and code
C1 (lines [], text ""): reached by VTT empty payload (reach98 R7 [[],["x"]]). H0 base: "nil (layout refused, no frame applied to either label)" = table's "nil: both labels refused". H1 base: h=26 y=24 = "one-line strip". Code path: :96 shows the label, :126-127 measure+guard, :153-154 no frame. MATCH.
C2 ([""], text ""): reach98 has no row producing [""] (R1 gives ["",""], R4/R6 refuse, R7 gives []); EmbeddedCuePacket.compactText (stack2 :86-91) splits omitting empty subsequences and filters whitespace-only lines, so [""] cannot arrive from a packet either. Table's "not reached" holds. Model: H0 base nil, H0 hunk still nil (hunk keys on lines.isEmpty; [""] is not empty), H1 both one-line. MATCH.
C7 (text primary + lines [] secondary): H0 base nil (the text cue loses its frame: one guard fails the pair, :153-154); H0 hunk: primary placed h=26 y=24, secondary "-"; H1 base both laid out, hunk hides the secondary. MATCH with the table.
C10 (control, primary text only): h=26 y=24 in H0/H1, base and hunk identical. MATCH.
model98-out.txt is exactly 50 lines, as the report says.

## (e) The 662-line copy with fixed 90 pt labels
EXECUTED. The gorav copy is 662 lines (wc). layout() :72-79 sets both labels to fixed height 90 (:77-78) with no measurement and no guard; configureCue :50-56 has the same 65% black drawsBackground (:51-52); displayCues :57-62 shows any non-nil cue (:60). The report's citations (:51-52, :60, :77) are exact, so "an empty cue draws a 90 pt dark empty box" follows by read (visual NOT_RUN). CONFIRMED.

## (f) What the report does not say
1. The gorav copy has NO setSubtitlePosition at all (grep: absent), so the "position change returns unsupportedCommand" consequence exists only in the archive copy. The report scopes that bullet under "Archive copy", so it is accurate, but the absence in the gorav copy is unstated.
2. cueFrames :124 gives hidden labels height 0 and skips them: this is what makes the hunk work in the archive copy (a hidden lines-[] cue is never measured, so the pair guard cannot fail on it). The report's "For each SHOWN label" gestures at it; the mechanism line is :124.
3. displayCues body runs to :97 (needsLayout), so ":93-96" covers the four content lines, not the full body. Trivial.
4. reach98 R2 shows an ASS override-only body refuses overrideOnlyText, closing another theoretical path to [""]. Supports the table's C2 row; unstated.
5. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by cmp, patch dry-run and code reads. Second reader: 1ns-136. Max 90 lines.
