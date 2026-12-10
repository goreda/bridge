# 1ns-185 fixture packs for cue-output-tests (lab-made, invented text only)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Packs read by cue-output-tests main.swift:314 (SidecarFixtureRows, pack
kits/sidecar-fixtures/expected) and :315 (CueBatchFixtureRows, pack
kits/cue-batch-fixtures/expected). Expectations derived from product
sources, NOT_RUN (no Swift toolchain); prerequisite: in2 run on the desk.
sidecar pack, read by SidecarFixtureRows.swift:29-116:
- t01-order-tags: discovery order/tags/formats rows (:62-74) against
  SubtitleAutoLoad.discover exact-then-tagged path-sorted order
  (SubtitleAutoLoad.swift:68-76): film.ass, film.srt, then film.en.srt,
  film.tr.srt; tags null,null,en,tr; formats ass,srt,srt,srt.
- t02-ssa-normalized: ssa reports format ass (SubtitleAutoLoad.swift:67).
- t03-unknown-ext-ignored: .txt never returned (:42).
- t04-rename: rename block (:54-58) then tag de (:70-73).
- t05-replace-source: replaceSourceCases rows (:82-114) against
  SubtitleSidecarSession.replaceSource (:45-65): non-"/" or "://" paths
  refuse unsupportedSource; missing path and the tree directory refuse
  sourceUnavailable; existing film.mp4 returns nil. No closeFirst rows
  (the harness SKIPs closeFirst, :97-100).
- t06-determinism: second-scan row (:76-79); pinned on every table.
cue-batch pack, read by CueBatchFixtureRows.swift:101-176 (consumer
semantics SubtitleCueDelivery.swift:72-88; identities per :27-29):
- c01 script appear/replace/disappear; unknown-identity disappeared is a
  no-op. c02 secondary slot only (:24-44 slot-aware lookup).
- c03 generation fencing: gen 1 without reset refused, with reset accepted
  and cleared, later gen 0 refused. c04 closed clears and latches.
- c05 sample grid: 100 ms rows, disappeared precedes same-slot
  replacement, active table per tMs. Producer replay stays out per the
  SEAM note (:173-176); invented cue text only.
