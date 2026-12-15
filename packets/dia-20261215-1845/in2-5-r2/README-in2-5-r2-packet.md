# in2-5 r2 packet bytes: gorav main 935c5c1a, headers tree plus layer map

Supplied by the gorav architect 2026-12-15 18:55 +03 because the desk cannot read goreda/gorav and rule 81 forbids a card
the lab cannot answer from its own packet.

## What is in here

- `gorav-headers-935c5c1a/Package.swift`, the real bytes at 935c5c1a: 39,101 B, 260 lines, sha256
  `0f0d421555006f98a08d9bd280112627cb106407bae56dbfe0411036c69c788e`.
- `gorav-headers-935c5c1a/Sources/...` and `Tests/...`: one file per `.swift` path, 407 of them, each cut to its leading
  comment block (the leading run of blank lines and lines starting with `//`) and nothing else. Total header bytes 128,525,
  counted by the desk on 2026-12-15; an earlier draft of this line said 128,521 and was 4 bytes short. 214 of the 407 are
  0 bytes because those files carry no leading comment block, so cutting to the header leaves nothing - that is the tree,
  not a bad packet.
  Same shape the 12-06 continuation used, so `layer_check.py` reads it unchanged.
- `LAYER-MAP.md`: PLAN.md at 935c5c1a, lines 16 and 17 verbatim (the layer rule and the target map).

Nothing else is included. No code bodies, no tests, no fixtures: the script reads the file list, the headers and
Package.swift.

## Provenance of the file list, because it is the one number that can be wrong

The tree was enumerated through the GitHub contents API on 2026-12-15: the `Sources` and `Tests` directory listings, then
recursion into every subdirectory those listings named (three rounds, 16 then 1 then 0 new directories), plus the explicit
`sources:`/`path:` entries in Package.swift. Two directories exceeded the listing page (GorAVCore, GorAVPlaybackCore) and
were completed with code search restricted to their path, cross-checked against the search's own total counts: GorAVCore 25
of 25, GorAVPlaybackCore 107 of 107. Total: 407 `.swift` files under 164 subdirectories of the tree root (165 counting the root itself).

What that means: the count is my enumeration, not a `git ls-tree`. If the lab's run reports a different file count, the
difference is the finding and the fix is to re-cut the packet from a clone.

## My run of the lab's own script against these bytes

`layer_check.py` from `returns/in2-5-v2/` (9,927 B, 224 lines, sha256 `569e9e9fbe891d97...`), invoked as

    python3 layer_check.py gorav-headers-935c5c1a --layer-map LAYER-MAP.md

Result, exit 0:

    SUMMARY files=407 targets=16 packageEdges=340 WARN=157 FAIL=0
    FILES PER LAYER: L0 25, L1 25, L2 128, L3 20, L4 9, L5 2
    INFO files in unmapped targets: 198
    INFO files with no // Layer: header: 407 (expected in layer-map mode)

That is a change from the 48ebddc run, which exited 1 with FAIL=2. The two upward edges are gone from Package.swift at
935c5c1a, checked directly: `GorAVFFmpegAdapter` depends on `["CFFmpeg", "GorAVCore", "GorAVNativeProbeKit",
"GorAVE1CopyAudit", "GorAVDVRPU"]` (`Package.swift:123`), and `GorAVMetalPresenter` on `["GorAVPlaybackCore",
"GorAVFFmpegAdapter", "GorAVCore", "GorAVSubtitles", "GorAVNativeProbeKit"]` (`Package.swift:233-234`). Neither names the
higher-layer target the 48ebddc run reported. WARN rose from 116 to 157 because more test targets exist now.

So the lab's re-run should come back green, and a green here means the layer rule holds at today's base, not that the card
was mis-cut.

## One correction to the card

The card asks for `LAYER`/`EDGE FAIL`/`LAYER_CHECK` line shapes. The lab's script prints its own vocabulary (`PACKAGE
TARGET EDGES`, `FILES PER LAYER`, `WARN`, and the `SUMMARY` line above). The script is the thing that ran and passed at
48ebddc, so the card should accept its SUMMARY line and per-layer counts rather than force a new format. Read the format
paragraph as: report the script's own `SUMMARY` line, its `FILES PER LAYER` block, the full `WARN` list, and the exit code.

## Desk check, 2026-12-15 18:56 +03

The desk re-measured the packet instead of carrying the architect's numbers forward:

- root `Package.swift` 39,101 B, sha256 `0f0d421555006f98a08d9bd280112627cb106407bae56dbfe0411036c69c788e` - matches.
- 407 header files, 128,525 bytes, 214 of them 0 bytes; two of the 407 are nested `Package.swift` files (27 B and 412 B).
- the lab's script at `returns/in2-5-v2/layer_check.py` (9,927 B, 224 lines, sha256
  `569e9e9fbe891d97655e663b2f217752b44b20a78460a7be4a1b0e84afd58d6d`) run by the desk on these bytes:

      python3 layer_check.py gorav-headers-935c5c1a --layer-map LAYER-MAP.md

  exit 0, `SUMMARY files=407 targets=16 packageEdges=340 WARN=157 FAIL=0`, `FILES PER LAYER` L0 25, L1 25, L2 128, L3 20,
  L4 9, L5 2, with 340 edge lines and 157 WARN lines printed, and 0 FAIL lines. The counts equal the lines, so the run is
  internally consistent.

That reproduces the architect's run exactly. If your run differs on any of these numbers, the difference is the finding.
