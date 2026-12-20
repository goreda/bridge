# ffprobe classify card - removing the CLI dependency from the vendor tree

Status: open, not started. No line of this card is implemented in the tree as of 2026-12-16.
Card id: ffprobe-classify-1. Created 2026-12-16 by the BB6 seat.

## 1. Authority

Architect, block 2487 BB6 Q3: do not vendor a second FFmpeg generation; remove the CLI dependency; the
classify entry goes inside the vendored engine, where libav is already linked.

Binding correction on this seat (2026-12-16 21:51, amending the "it rides M1a" sentence of the same Q3):
the classify entry does **not** ride M1a. It is this card. M1a keeps its own scope (BB4a-c: the refusal is
visible, the probe fallback, the `[GOR-ENGINE]` lines, the owner test).

Why the two are separate: M1a changes what gorav says about a file it is handed, and its verdict is checked by
the owner on his own machine. This card changes the engine's public surface and has to compile inside the
vendored package on macOS first. Folding them together would put a build-surface change and a visible
behaviour change in one install, so a red build could not say which one broke.

## 2. The rule this card implements

- No second FFmpeg generation in the vendor tree. The tree already links one (`Packages/gorav-provider`,
  `ffmpeg-provider.lock`). A vendored `ffprobe` beside it would be a second copy of libav and a second set of
  hashes, versions and A/B sync questions.
- The bytes the code needs come from the engine that is already linked: `MediaInventory.load(path)` returns a
  container name and the stream fields the call sites below parse today.
- Until the entry exists, the interim rule is BB4b: the vendored binary if it is there, one
  `[GOR-ENGINE] probe=dev-fallback path=<p>` line if a development build falls back to Homebrew, and a refusal
  that is shown in the HUD if neither is there. No silent fallback.

## 3. Every call site, at tip db67903

Seven sites read a CLI probe today. Six parse JSON; one (`Source.swift:1479`) only names the binary for the
crop scanner.

| # | Site | What it reads today | What the entry must return |
| --- | --- | --- | --- |
| 1 | `Sources/gor/Media/Files.swift:947` | `-select_streams v:0 -show_entries stream=width,height -of csv` | width, height of the first video stream |
| 2 | `Sources/gor/ThreeD/Source.swift:327` (through `StereoSourceProbe.verdict`, `:395`) | side data type (Stereo 3D / Spherical), profile, codec tag | the stereo/spherical verdict inputs |
| 3 | `Sources/gor/ThreeD/Source.swift:750` (`SourceFormatProbe.pipeFacts`) | full stream JSON: codec, width, height, avg and r frame rate, time_base, SAR, pix_fmt and bits, colour transfer/primaries/matrix/range, codec_tag_string (Dolby Vision), side_data displaymatrix and rotation, tags rotate | the same `SourceFacts`; this site already has an ffmpeg-only fallback (`pipeFactsFromFFmpeg`, `:751`), which is the shape the entry replaces |
| 4 | `Sources/gor/ThreeD/Source.swift:1479` | names `ffmpeg/bin/ffprobe` and `ffmpeg/bin/ffmpeg` for the cropdetect scan | the scan's stream facts (no probe process) |
| 5 | `Sources/gor/ThreeD/Source.swift:2319` (`inspectSync`) | `-show_streams -show_format -of json` under `-rw_timeout`, memoised | container and stream inventory for the browser panel |
| 6 | `Sources/gor/Export/Job.swift:3017` (`StreamInventoryProbe`) | streams plus format for the export inventory; the attachment digest uses `ffmpeg -dump_attachment` beside the probe | the export inventory; the attachment digest stays on ffmpeg |
| 7 | `Sources/gor/Playback/Gorav.swift:1876` (`probe`) | `-show_format -show_streams -of json`: container name, video/audio stream counts and first codecs, subtitle count | `ProbeFacts`, which feeds the DemuxerPolicy admission |

Two findings that belong to this card and not to a code change yet:

- Site 7 does not look in the vendor tree at all: `Gorav.swift:1876` tries `/opt/homebrew/bin/ffprobe` and
  `/usr/local/bin/ffprobe` only, while sites 1, 3, 4, 5 and 6 start with `GORResources.vendorPath(...)`. That
  is a second, independent reason the gorav offer refuses on a machine whose ffprobe is not in Homebrew, and it
  is why BB4b's `probe=dev-fallback` line has to name the path it used.
- Sites 3 and 6 also read ffmpeg itself (banner, `-dump_attachment`). The entry replaces the probe reads, not
  the ffmpeg calls, so `ffmpeg/bin/ffmpeg` keeps its manifest row after this card.

## 4. Order of work

One site per commit, each commit naming the site and the field set it moves. The order is by risk, lowest
first: 1, 2, 5, 7, 3, 6, then 4 with the crop scanner.

The dev fallback stays in place until the last site moves, so a half-moved tree still plays video. The card is
closed when no `ffprobe` string is left in `Sources/` except the fallback's own and the manifest rows for
`ffmpeg/bin/ffprobe` are retired with the same commit that removes the last read.

## 5. What this card does not do

- It does not touch M1a, BB4a-c, or the owner test in BB4d.
- It does not change `architecture/vendor-manifest.tsv` in this patch. The `ffmpeg/bin/ffprobe` row stays,
  with its `unhashed` sha256, until the last read moves.
- It does not name a date. The entry has to compile inside the vendored package on macOS, and no lane on this
  side can compile that package; the first Mac receipt for the card's first commit is the gate.
