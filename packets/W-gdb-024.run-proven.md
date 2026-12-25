# W-gdb-024 demux parity golden digest kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-024

```packet-json
[product source removed 2026-12-25: 154 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
demux parity is asserted by a runner, but there are no independent golden digest tables for synthetic interleaved streams (B-frame reorder, no-timestamp packets, corrupt tail), so a packet-order regression can ship as A/V desync.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede; first 60 lines below) - the parity surface.
- real test command: swift run demux-parity-tests <fixture> (existing; args per suite README/STATUS).

## expected behaviour
a generator emitting synthetic stream descriptions plus golden digest tables (packet sequence, pts/dts order, duration) and a checker replaying a candidate demuxer's emitted stream against the golden table; covers the three classes above.

## exact call site and interface
DemuxParity's comparison vocabulary (pinned excerpt); kit = generator + goldens + checker.

## behaviour that must not change
the existing parity suite stays green; synthetic streams only - no media bytes.

## acceptance test (from the product repo)
goldens reproduce byte-identically from the generator; one permuted packet order fails the checker.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede, lines 1-34 of 91)
```swift id=source1
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

### Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede, lines 36-60 of 91)
```swift id=source1_1
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"stream":{"video":{"codec":"h264","gop":24,"bframes":2},"audio":{"codec":"aac","frameMs":21.33}},"golden":{"packetOrder":"<deliverable digest>","ptsMonotonicAfterReorder":true,"durationSeconds":4.0}}
```

```text id=rf1
# kits/demux-goldens — W-gdb-024 demux parity golden digest kit (v2.1)

Independent golden digest tables for synthetic interleaved streams, for the demux
parity runner (gorav lane, packet W-gdb-024 @ bridge pin 3eb39d3). Synthetic stream
descriptions only: no media bytes anywhere in this kit.

v2.1 corrects one documentation sentence (review F7); code and goldens are
identical to v2. v2 addressed independent review d713f22a (6 findings). Schema is
`demux-goldens/v2`; v1 goldens are not comparable (digest input changed).

## Layout

- `digests.py` — comparison vocabulary. `Rat`, `packet_line` and `fnv_add` mirror
  `Sources/demux-parity-tests/DemuxParity.swift` @ 2112af0 (sha256 8d64bede)
  (reduced rationals, `pts=.. dts=.. dur=..` lines, FNV-1a with the per-add 0xff
  terminator mix); the review verified this mirror — keep it intact.
  `digest_line` extends the packet line with `seq`, `track`, `frame_type` and
  `corrupt`, so the packet-sequence digest is sensitive to packet identity and
  position: permuting two packets with identical (nil) timestamps also changes
  the digest (review F3).
- `generate.py` — generator. Emits the synthetic stream descriptions
  (`streams/*.json`) and the golden digest tables (`goldens/*.digest.txt`).
  Deterministic: re-running regenerates byte-identical files.
- `check.py` — checker. `--replay` is the packet's acceptance test;
  `--candidate FILE` replays one candidate demuxer's emitted stream description
  against its golden. Every FAIL line starts `FAIL <stream_id>: ...`; exit 0/1.
- `streams/` — three synthetic stream descriptions (generated, committed).
- `goldens/` — three golden digest tables (generated, committed).

## Streams (the packet's three classes)

| stream_id | class | shape |
| --- | --- | --- |
| synthetic-bframe-reorder | bframe-reorder | h264-like GOP 24 / 2 B-frames @ 25 fps + aac-like audio (1024/48000 s frames + one final partial frame), packets emitted in interleaved dts order so pts reorders |
| synthetic-no-timestamps | no-timestamps | intra-only video, pts nil on every 7th frame, pts+dts nil on the final 3 packets |
| synthetic-corrupt-tail | corrupt-tail | the bframe-reorder stream with its last 4 emitted packets corrupt (timestamps stripped, corrupt flag); golden honestly reports pts_monotonic_after_reorder: false (pts hole) and duration_seconds: 99/25 (recoverable prefix), not 4/1 |

## Golden digest row

`{ packet sequence digest, pts/dts order, duration }`, as the packet names it:

- `seq_fnv` — FNV-1a over the emission-order `digest_line` of ALL packets
  (corrupt packets included, with `corrupt=true` and nil timestamps)
- `packets` / `corrupt_tail` — non-corrupt count / corrupt count
- `pts_monotonic_after_reorder` — an actual reorder check (review F2): per
  non-corrupt track, packets are reordered from emission (dts) order to
  presentation order by sorting on pts; the field is `true` iff pts are then
  strictly increasing with a constant cadence and dts is non-decreasing in
  emission order. A wrong-but-unique pts assignment fails the cadence check
  when its values no longer form an arithmetic progression, and fails the dts
  check when it breaks emission order, as does a hole in the pts sequence
  (this is why the corrupt-tail golden reports `false`: its corrupt video
  frame removes one pts). `n/a` when a track has missing pts. Scope limits,
  stated honestly: the check sorts, so it is permutation-invariant - rotating
  a track's exact same pts value set is still a valid reorder and passes;
  the packet sequence digest (seq_fnv) is what binds emission order, and
  timestamps alone cannot validate frame content.
- `pts_reorder_observed` — `true` when a track's emission pts order differs from
  its presentation order (distinguishes a real B-frame reorder from a stream
  that never reorders; review F2)
- `duration_seconds` — see Owner decisions below.

The packet's fixture block carries `"packetOrder": "<deliverable digest>"` — a
placeholder; the real digest values are generated by this kit and live in
`goldens/`, regenerated and verified by `--replay`.

## Owner decisions (packet pins no definition; review F1/F5)

These are kit-chosen definitions, not packet-pinned. The owner decides whether
they stand.

1. **duration_seconds** = max over tracks of the sum of non-corrupt packet
   durations, as a reduced rational. **Corrupt packets are excluded** — their
   durations are unrecoverable by definition — and this exclusion is stated
   here, in `generate.stream_duration`'s docstring, and visible in every golden
   via the `corrupt_tail` count (review F1). Aligned to the packet fixture's
   `durationSeconds: 4.0` semantics: the audio track carries one final partial
   frame so both tracks land exactly on 4.0 s, and the bframe-reorder and
   no-timestamps goldens report `duration_seconds: 4/1`. The corrupt-tail
   golden reports `99/25` — the recoverable duration after its corrupt tail,
   which is the honest value for that class.
2. **Aggregation scope** (`max` across tracks, per-track sum) is unpinned by the
   packet and chosen by this kit (review F5).
3. **Digest input extension** beyond the Swift `Pkt.description` triple (adding
   seq/track/frame_type/corrupt) is a kit choice made under review F3; the
   pinned FNV/Rat mirror itself is unchanged.

## Acceptance test (from the packet)

    python3 kits/demux-goldens/check.py --replay

Expected: exit 0; stdout `demux-goldens: K/K golden digests byte-identical PASS`;
one permuted packet order fails the checker with the stream id (negative control,
runs inside `--replay`; progress goes to stderr so stdout stays the acceptance line).

Negative controls in `--replay`:
1. permuted-order — two emitted packets of the bframe-reorder stream swapped;
   the checker must FAIL with every FAIL line starting `FAIL <stream_id>:`
   (asserted, review F4).
1b. nil-tail-permutation — the last two corrupt-tail packets swapped (all
   timestamps nil); the extended digest input must still catch it (review F3).
2. tampered-golden — one hex digit flipped in a golden; tree compare must detect.
3. corrupt-tail-repair — a candidate that fabricates timestamps for the corrupt
   tail must FAIL.

## Checking a candidate demuxer

Have the candidate emit a stream description in the `streams/*.json` shape
(pts/dts/dur as reduced rationals or null, emission order), then:

    python3 kits/demux-goldens/check.py --candidate candidate.json

Exit 0 and `PASS <stream_id>` iff the candidate reproduces the golden row exactly.

Python 3 stdlib only; no build step. Determinism: JSON with sorted keys, fixed
field order in goldens, exact-rational interleave sorting (fractions.Fraction).

```

```text id=rf2
[product source removed 2026-12-25: 193 lines of product code; BLOCK 2536(a)]
```

```text id=rf3
[product source removed 2026-12-25: 58 lines of product code; BLOCK 2536(a)]
```

```text id=rf4
[product source removed 2026-12-25: 265 lines of product code; BLOCK 2536(a)]
```

```text id=rf5
schema: demux-goldens/v2
stream: synthetic-bframe-reorder
class: bframe-reorder
packets: 288
corrupt_tail: 0
seq_fnv: 1089c4dff6c1f8f2
pts_monotonic_after_reorder: true
pts_reorder_observed: true
duration_seconds: 4/1

```

```text id=rf6
schema: demux-goldens/v2
stream: synthetic-corrupt-tail
class: corrupt-tail
packets: 284
corrupt_tail: 4
seq_fnv: fe3b555418628054
pts_monotonic_after_reorder: false
pts_reorder_observed: true
duration_seconds: 99/25

```

```text id=rf7
schema: demux-goldens/v2
stream: synthetic-no-timestamps
class: no-timestamps
packets: 100
corrupt_tail: 0
seq_fnv: 233e15667c3515f3
pts_monotonic_after_reorder: n/a
pts_reorder_observed: false
duration_seconds: 4/1

```

```text id=rf8
{
 "class": "bframe-reorder",
 "packets": [
  {
   "corrupt": false,
   "dts": "0/1",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "0/1",
   "seq": 0,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "0/1",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "0/1",
   "seq": 1,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/375",
   "seq": 2,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/25",
   "seq": 3,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/375",
   "seq": 4,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/125",
   "seq": 5,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/25",
   "seq": 6,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/375",
   "seq": 7,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/75",
   "seq": 8,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/25",
   "seq": 9,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/125",
   "seq": 10,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/375",
   "seq": 11,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "4/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/25",
   "seq": 12,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/375",
   "seq": 13,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "24/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "24/125",
   "seq": 14,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/25",
   "seq": 15,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/75",
   "seq": 16,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/375",
   "seq": 17,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "6/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/5",
   "seq": 18,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/125",
   "seq": 19,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/375",
   "seq": 20,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "7/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/25",
   "seq": 21,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/375",
   "seq": 22,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "7/25",
   "seq": 23,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/25",
   "seq": 24,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/375",
   "seq": 25,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "9/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/25",
   "seq": 26,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/375",
   "seq": 27,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "48/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "48/125",
   "seq": 28,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/25",
   "seq": 29,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "152/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/375",
   "seq": 30,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "32/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/75",
   "seq": 31,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "11/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/5",
   "seq": 32,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/125",
   "seq": 33,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "176/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/375",
   "seq": 34,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "12/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/25",
   "seq": 35,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "184/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/375",
   "seq": 36,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "64/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/125",
   "seq": 37,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "13/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/5",
   "seq": 38,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/15",
   "seq": 39,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "208/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/375",
   "seq": 40,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "14/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/25",
   "seq": 41,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "72/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "72/125",
   "seq": 42,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/375",
   "seq": 43,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "14/25",
   "seq": 44,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/375",
   "seq": 45,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/25",
   "seq": 46,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/25",
   "seq": 47,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/375",
   "seq": 48,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "17/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/25",
   "seq": 49,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/375",
   "seq": 50,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/125",
   "seq": 51,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "18/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/25",
   "seq": 52,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "272/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/375",
   "seq": 53,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/75",
   "seq": 54,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "19/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "21/25",
   "seq": 55,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "96/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "96/125",
   "seq": 56,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "296/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "296/375",
   "seq": 57,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "4/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/25",
   "seq": 58,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "304/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "304/375",
   "seq": 59,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/125",
   "seq": 60,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "21/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/5",
   "seq": 61,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/75",
   "seq": 62,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "328/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "328/375",
   "seq": 63,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "22/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "24/25",
   "seq": 64,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/125",
   "seq": 65,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "344/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "344/375",
   "seq": 66,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "23/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "22/25",
   "seq": 67,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "352/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "352/375",
   "seq": 68,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "24/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "23/25",
   "seq": 69,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "24/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "24/25",
   "seq": 70,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "368/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "368/375",
   "seq": 71,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/1",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "27/25",
   "seq": 72,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "376/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "376/375",
   "seq": 73,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/125",
   "seq": 74,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "26/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/1",
   "seq": 75,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "392/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "392/375",
   "seq": 76,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/15",
   "seq": 77,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "27/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "26/25",
   "seq": 78,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/125",
   "seq": 79,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "416/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "416/375",
   "seq": 80,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "28/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/5",
   "seq": 81,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "424/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "424/375",
   "seq": 82,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "144/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "144/125",
   "seq": 83,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "29/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "28/25",
   "seq": 84,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "88/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/75",
   "seq": 85,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "448/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "448/375",
   "seq": 86,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "6/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "29/25",
   "seq": 87,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "152/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/125",
   "seq": 88,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "464/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "464/375",
   "seq": 89,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "31/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "33/25",
   "seq": 90,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "472/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "472/375",
   "seq": 91,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "32/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "31/25",
   "seq": 92,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/25",
   "seq": 93,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "488/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "488/375",
   "seq": 94,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "33/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "32/25",
   "seq": 95,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "496/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "496/375",
   "seq": 96,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "168/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "168/125",
   "seq": 97,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "34/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "36/25",
   "seq": 98,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "512/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "512/375",
   "seq": 99,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/75",
   "seq": 100,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "7/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "34/25",
   "seq": 101,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "176/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/125",
   "seq": 102,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "536/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "536/375",
   "seq": 103,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "36/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "7/5",
   "seq": 104,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "544/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "544/375",
   "seq": 105,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "184/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/125",
   "seq": 106,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "37/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "39/25",
   "seq": 107,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/75",
   "seq": 108,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "568/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "568/375",
   "seq": 109,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "38/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "37/25",
   "seq": 110,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "192/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "192/125",
   "seq": 111,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "584/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "584/375",
   "seq": 112,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "39/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "38/25",
   "seq": 113,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "592/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "592/375",
   "seq": 114,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "42/25",
   "seq": 115,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/5",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/5",
   "seq": 116,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "608/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "608/375",
   "seq": 117,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "41/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/5",
   "seq": 118,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "616/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "616/375",
   "seq": 119,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "208/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/125",
   "seq": 120,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "42/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "41/25",
   "seq": 121,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "632/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "632/375",
   "seq": 122,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/75",
   "seq": 123,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "43/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/5",
   "seq": 124,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "216/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "216/125",
   "seq": 125,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "656/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "656/375",
   "seq": 126,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "44/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "43/25",
   "seq": 127,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "664/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "664/375",
   "seq": 128,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/125",
   "seq": 129,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "9/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "44/25",
   "seq": 130,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/75",
   "seq": 131,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "688/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "688/375",
   "seq": 132,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "46/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "48/25",
   "seq": 133,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/125",
   "seq": 134,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "704/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "704/375",
   "seq": 135,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "47/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "46/25",
   "seq": 136,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "712/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "712/375",
   "seq": 137,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "48/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "47/25",
   "seq": 138,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "48/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "48/25",
   "seq": 139,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "728/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "728/375",
   "seq": 140,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "49/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "51/25",
   "seq": 141,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "736/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "736/375",
   "seq": 142,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/125",
   "seq": 143,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "49/25",
   "seq": 144,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "752/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "752/375",
   "seq": 145,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "152/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/75",
   "seq": 146,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "51/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/1",
   "seq": 147,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/125",
   "seq": 148,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "776/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "776/375",
   "seq": 149,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "52/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "54/25",
   "seq": 150,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "784/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "784/375",
   "seq": 151,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "264/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "264/125",
   "seq": 152,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "53/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "52/25",
   "seq": 153,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/15",
   "seq": 154,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "808/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "808/375",
   "seq": 155,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "54/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "53/25",
   "seq": 156,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "272/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/125",
   "seq": 157,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "824/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "824/375",
   "seq": 158,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "11/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "57/25",
   "seq": 159,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "832/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "832/375",
   "seq": 160,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/5",
   "seq": 161,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/25",
   "seq": 162,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "848/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "848/375",
   "seq": 163,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "57/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "56/25",
   "seq": 164,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "856/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "856/375",
   "seq": 165,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "288/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "288/125",
   "seq": 166,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "58/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/5",
   "seq": 167,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "872/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "872/375",
   "seq": 168,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "176/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/75",
   "seq": 169,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "59/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "58/25",
   "seq": 170,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "296/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "296/125",
   "seq": 171,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "896/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "896/375",
   "seq": 172,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "12/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "59/25",
   "seq": 173,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "904/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "904/375",
   "seq": 174,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "304/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "304/125",
   "seq": 175,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "61/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "63/25",
   "seq": 176,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "184/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/75",
   "seq": 177,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "928/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "928/375",
   "seq": 178,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "62/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "61/25",
   "seq": 179,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "312/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "312/125",
   "seq": 180,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "944/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "944/375",
   "seq": 181,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "63/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "62/25",
   "seq": 182,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "952/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "952/375",
   "seq": 183,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "64/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "66/25",
   "seq": 184,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/25",
   "seq": 185,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "968/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "968/375",
   "seq": 186,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "13/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "64/25",
   "seq": 187,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "976/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "976/375",
   "seq": 188,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "328/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "328/125",
   "seq": 189,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "66/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/5",
   "seq": 190,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "992/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "992/375",
   "seq": 191,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/3",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/3",
   "seq": 192,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "67/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "69/25",
   "seq": 193,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "336/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "336/125",
   "seq": 194,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1016/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1016/375",
   "seq": 195,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "68/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "67/25",
   "seq": 196,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1024/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1024/375",
   "seq": 197,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "344/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "344/125",
   "seq": 198,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "69/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "68/25",
   "seq": 199,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "208/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/75",
   "seq": 200,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1048/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1048/375",
   "seq": 201,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "14/5",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "72/25",
   "seq": 202,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "352/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "352/125",
   "seq": 203,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1064/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1064/375",
   "seq": 204,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "71/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "14/5",
   "seq": 205,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1072/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1072/375",
   "seq": 206,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "72/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "71/25",
   "seq": 207,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "72/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "72/25",
   "seq": 208,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1088/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1088/375",
   "seq": 209,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "73/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/1",
   "seq": 210,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1096/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1096/375",
   "seq": 211,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "368/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "368/125",
   "seq": 212,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "74/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "73/25",
   "seq": 213,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1112/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1112/375",
   "seq": 214,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/75",
   "seq": 215,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "74/25",
   "seq": 216,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "376/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "376/125",
   "seq": 217,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1136/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1136/375",
   "seq": 218,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "76/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "78/25",
   "seq": 219,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1144/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1144/375",
   "seq": 220,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "384/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "384/125",
   "seq": 221,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "77/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "76/25",
   "seq": 222,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/75",
   "seq": 223,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1168/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1168/375",
   "seq": 224,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "78/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "77/25",
   "seq": 225,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "392/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "392/125",
   "seq": 226,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1184/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1184/375",
   "seq": 227,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "79/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "81/25",
   "seq": 228,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1192/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1192/375",
   "seq": 229,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "79/25",
   "seq": 230,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/5",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/5",
   "seq": 231,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1208/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1208/375",
   "seq": 232,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "81/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/5",
   "seq": 233,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1216/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1216/375",
   "seq": 234,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "408/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "408/125",
   "seq": 235,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "82/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "84/25",
   "seq": 236,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1232/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1232/375",
   "seq": 237,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/75",
   "seq": 238,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "83/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "82/25",
   "seq": 239,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "416/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "416/125",
   "seq": 240,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1256/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1256/375",
   "seq": 241,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "84/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "83/25",
   "seq": 242,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1264/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1264/375",
   "seq": 243,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "424/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "424/125",
   "seq": 244,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "17/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "87/25",
   "seq": 245,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/75",
   "seq": 246,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1288/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1288/375",
   "seq": 247,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "86/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/5",
   "seq": 248,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "432/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "432/125",
   "seq": 249,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1304/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1304/375",
   "seq": 250,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "87/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "86/25",
   "seq": 251,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1312/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1312/375",
   "seq": 252,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/5",
   "seq": 253,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "88/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/25",
   "seq": 254,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1328/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1328/375",
   "seq": 255,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "89/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "88/25",
   "seq": 256,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1336/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1336/375",
   "seq": 257,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "448/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "448/125",
   "seq": 258,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "18/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "89/25",
   "seq": 259,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1352/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1352/375",
   "seq": 260,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "272/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/75",
   "seq": 261,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "91/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "93/25",
   "seq": 262,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "456/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "456/125",
   "seq": 263,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1376/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1376/375",
   "seq": 264,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "92/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "91/25",
   "seq": 265,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1384/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1384/375",
   "seq": 266,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "464/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "464/125",
   "seq": 267,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "93/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "92/25",
   "seq": 268,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/15",
   "seq": 269,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1408/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1408/375",
   "seq": 270,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "94/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "96/25",
   "seq": 271,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "472/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "472/125",
   "seq": 272,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1424/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1424/375",
   "seq": 273,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "19/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "94/25",
   "seq": 274,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1432/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1432/375",
   "seq": 275,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "96/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/5",
   "seq": 276,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "96/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "96/25",
   "seq": 277,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1448/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1448/375",
   "seq": 278,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "97/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "99/25",
   "seq": 279,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1456/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1456/375",
   "seq": 280,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "488/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "488/125",
   "seq": 281,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "98/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "97/25",
   "seq": 282,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1472/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1472/375",
   "seq": 283,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "296/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "296/75",
   "seq": 284,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "99/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "98/25",
   "seq": 285,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "496/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "496/125",
   "seq": 286,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1496/375",
   "dur": "4/375",
   "frame_type": "A",
   "pts": "1496/375",
   "seq": 287,
   "track": 1
  }
 ],
 "params": {
  "audio": {
   "codec": "aac-like",
   "frame": "1024/48000 s",
   "note": "final partial frame lands the track exactly on the stream duration"
  },
  "video": {
   "bframes": 2,
   "codec": "h264-like",
   "fps": 25,
   "gop": 24,
   "timebase": "1/25"
  }
 },
 "schema": "demux-goldens/v2",
 "stream_id": "synthetic-bframe-reorder",
 "tracks": [
  {
   "frames": 100,
   "index": 0,
   "kind": "video"
  },
  {
   "frames": 188,
   "index": 1,
   "kind": "audio"
  }
 ]
}

```

```text id=rf9
{
 "class": "corrupt-tail",
 "packets": [
  {
   "corrupt": false,
   "dts": "0/1",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "0/1",
   "seq": 0,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "0/1",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "0/1",
   "seq": 1,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/375",
   "seq": 2,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/25",
   "seq": 3,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/375",
   "seq": 4,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/125",
   "seq": 5,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/25",
   "seq": 6,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/375",
   "seq": 7,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/75",
   "seq": 8,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/25",
   "seq": 9,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/125",
   "seq": 10,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/375",
   "seq": 11,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "4/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/25",
   "seq": 12,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/375",
   "seq": 13,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "24/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "24/125",
   "seq": 14,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/25",
   "seq": 15,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/75",
   "seq": 16,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/375",
   "seq": 17,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "6/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/5",
   "seq": 18,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/125",
   "seq": 19,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/375",
   "seq": 20,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "7/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/25",
   "seq": 21,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/375",
   "seq": 22,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "7/25",
   "seq": 23,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/25",
   "seq": 24,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/375",
   "seq": 25,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "9/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/25",
   "seq": 26,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/375",
   "seq": 27,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "48/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "48/125",
   "seq": 28,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/25",
   "seq": 29,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "152/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/375",
   "seq": 30,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "32/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/75",
   "seq": 31,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "11/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/5",
   "seq": 32,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/125",
   "seq": 33,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "176/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/375",
   "seq": 34,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "12/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/25",
   "seq": 35,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "184/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/375",
   "seq": 36,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "64/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/125",
   "seq": 37,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "13/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/5",
   "seq": 38,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/15",
   "seq": 39,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "208/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/375",
   "seq": 40,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "14/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/25",
   "seq": 41,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "72/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "72/125",
   "seq": 42,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/375",
   "seq": 43,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "14/25",
   "seq": 44,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/375",
   "seq": 45,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/25",
   "seq": 46,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/25",
   "seq": 47,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/375",
   "seq": 48,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "17/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/25",
   "seq": 49,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/375",
   "seq": 50,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/125",
   "seq": 51,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "18/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/25",
   "seq": 52,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "272/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/375",
   "seq": 53,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/75",
   "seq": 54,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "19/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "21/25",
   "seq": 55,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "96/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "96/125",
   "seq": 56,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "296/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "296/375",
   "seq": 57,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "4/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/25",
   "seq": 58,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "304/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "304/375",
   "seq": 59,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/125",
   "seq": 60,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "21/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/5",
   "seq": 61,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/75",
   "seq": 62,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "328/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "328/375",
   "seq": 63,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "22/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "24/25",
   "seq": 64,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/125",
   "seq": 65,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "344/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "344/375",
   "seq": 66,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "23/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "22/25",
   "seq": 67,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "352/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "352/375",
   "seq": 68,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "24/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "23/25",
   "seq": 69,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "24/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "24/25",
   "seq": 70,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "368/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "368/375",
   "seq": 71,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1/1",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "27/25",
   "seq": 72,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "376/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "376/375",
   "seq": 73,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/125",
   "seq": 74,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "26/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/1",
   "seq": 75,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "392/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "392/375",
   "seq": 76,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/15",
   "seq": 77,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "27/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "26/25",
   "seq": 78,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/125",
   "seq": 79,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "416/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "416/375",
   "seq": 80,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "28/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/5",
   "seq": 81,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "424/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "424/375",
   "seq": 82,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "144/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "144/125",
   "seq": 83,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "29/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "28/25",
   "seq": 84,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "88/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/75",
   "seq": 85,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "448/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "448/375",
   "seq": 86,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "6/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "29/25",
   "seq": 87,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "152/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/125",
   "seq": 88,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "464/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "464/375",
   "seq": 89,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "31/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "33/25",
   "seq": 90,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "472/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "472/375",
   "seq": 91,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "32/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "31/25",
   "seq": 92,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/25",
   "seq": 93,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "488/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "488/375",
   "seq": 94,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "33/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "32/25",
   "seq": 95,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "496/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "496/375",
   "seq": 96,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "168/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "168/125",
   "seq": 97,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "34/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "36/25",
   "seq": 98,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "512/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "512/375",
   "seq": 99,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "104/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "104/75",
   "seq": 100,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "7/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "34/25",
   "seq": 101,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "176/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/125",
   "seq": 102,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "536/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "536/375",
   "seq": 103,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "36/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "7/5",
   "seq": 104,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "544/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "544/375",
   "seq": 105,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "184/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/125",
   "seq": 106,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "37/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "39/25",
   "seq": 107,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "112/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "112/75",
   "seq": 108,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "568/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "568/375",
   "seq": 109,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "38/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "37/25",
   "seq": 110,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "192/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "192/125",
   "seq": 111,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "584/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "584/375",
   "seq": 112,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "39/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "38/25",
   "seq": 113,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "592/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "592/375",
   "seq": 114,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "42/25",
   "seq": 115,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/5",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/5",
   "seq": 116,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "608/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "608/375",
   "seq": 117,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "41/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/5",
   "seq": 118,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "616/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "616/375",
   "seq": 119,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "208/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/125",
   "seq": 120,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "42/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "41/25",
   "seq": 121,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "632/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "632/375",
   "seq": 122,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "128/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "128/75",
   "seq": 123,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "43/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/5",
   "seq": 124,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "216/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "216/125",
   "seq": 125,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "656/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "656/375",
   "seq": 126,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "44/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "43/25",
   "seq": 127,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "664/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "664/375",
   "seq": 128,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/125",
   "seq": 129,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "9/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "44/25",
   "seq": 130,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "136/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "136/75",
   "seq": 131,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "688/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "688/375",
   "seq": 132,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "46/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "48/25",
   "seq": 133,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/125",
   "seq": 134,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "704/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "704/375",
   "seq": 135,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "47/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "46/25",
   "seq": 136,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "712/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "712/375",
   "seq": 137,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "48/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "47/25",
   "seq": 138,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "48/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "48/25",
   "seq": 139,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "728/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "728/375",
   "seq": 140,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "49/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "51/25",
   "seq": 141,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "736/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "736/375",
   "seq": 142,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/125",
   "seq": 143,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "2/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "49/25",
   "seq": 144,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "752/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "752/375",
   "seq": 145,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "152/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "152/75",
   "seq": 146,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "51/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/1",
   "seq": 147,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/125",
   "seq": 148,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "776/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "776/375",
   "seq": 149,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "52/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "54/25",
   "seq": 150,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "784/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "784/375",
   "seq": 151,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "264/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "264/125",
   "seq": 152,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "53/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "52/25",
   "seq": 153,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "32/15",
   "seq": 154,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "808/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "808/375",
   "seq": 155,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "54/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "53/25",
   "seq": 156,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "272/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/125",
   "seq": 157,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "824/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "824/375",
   "seq": 158,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "11/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "57/25",
   "seq": 159,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "832/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "832/375",
   "seq": 160,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "56/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/5",
   "seq": 161,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/25",
   "seq": 162,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "848/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "848/375",
   "seq": 163,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "57/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "56/25",
   "seq": 164,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "856/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "856/375",
   "seq": 165,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "288/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "288/125",
   "seq": 166,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "58/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/5",
   "seq": 167,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "872/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "872/375",
   "seq": 168,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "176/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "176/75",
   "seq": 169,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "59/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "58/25",
   "seq": 170,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "296/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "296/125",
   "seq": 171,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "896/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "896/375",
   "seq": 172,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "12/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "59/25",
   "seq": 173,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "904/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "904/375",
   "seq": 174,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "304/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "304/125",
   "seq": 175,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "61/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "63/25",
   "seq": 176,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "184/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "184/75",
   "seq": 177,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "928/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "928/375",
   "seq": 178,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "62/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "61/25",
   "seq": 179,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "312/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "312/125",
   "seq": 180,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "944/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "944/375",
   "seq": 181,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "63/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "62/25",
   "seq": 182,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "952/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "952/375",
   "seq": 183,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "64/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "66/25",
   "seq": 184,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "64/25",
   "seq": 185,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "968/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "968/375",
   "seq": 186,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "13/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "64/25",
   "seq": 187,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "976/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "976/375",
   "seq": 188,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "328/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "328/125",
   "seq": 189,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "66/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/5",
   "seq": 190,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "992/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "992/375",
   "seq": 191,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "8/3",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "8/3",
   "seq": 192,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "67/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "69/25",
   "seq": 193,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "336/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "336/125",
   "seq": 194,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1016/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1016/375",
   "seq": 195,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "68/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "67/25",
   "seq": 196,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1024/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1024/375",
   "seq": 197,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "344/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "344/125",
   "seq": 198,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "69/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "68/25",
   "seq": 199,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "208/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "208/75",
   "seq": 200,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1048/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1048/375",
   "seq": 201,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "14/5",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "72/25",
   "seq": 202,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "352/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "352/125",
   "seq": 203,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1064/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1064/375",
   "seq": 204,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "71/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "14/5",
   "seq": 205,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1072/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1072/375",
   "seq": 206,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "72/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "71/25",
   "seq": 207,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "72/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "72/25",
   "seq": 208,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1088/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1088/375",
   "seq": 209,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "73/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/1",
   "seq": 210,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1096/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1096/375",
   "seq": 211,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "368/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "368/125",
   "seq": 212,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "74/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "73/25",
   "seq": 213,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1112/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1112/375",
   "seq": 214,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "224/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "224/75",
   "seq": 215,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "3/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "74/25",
   "seq": 216,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "376/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "376/125",
   "seq": 217,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1136/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1136/375",
   "seq": 218,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "76/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "78/25",
   "seq": 219,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1144/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1144/375",
   "seq": 220,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "384/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "384/125",
   "seq": 221,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "77/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "76/25",
   "seq": 222,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "232/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "232/75",
   "seq": 223,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1168/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1168/375",
   "seq": 224,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "78/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "77/25",
   "seq": 225,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "392/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "392/125",
   "seq": 226,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1184/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1184/375",
   "seq": 227,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "79/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "81/25",
   "seq": 228,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1192/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1192/375",
   "seq": 229,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "16/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "79/25",
   "seq": 230,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/5",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "16/5",
   "seq": 231,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1208/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1208/375",
   "seq": 232,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "81/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/5",
   "seq": 233,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1216/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1216/375",
   "seq": 234,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "408/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "408/125",
   "seq": 235,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "82/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "84/25",
   "seq": 236,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1232/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1232/375",
   "seq": 237,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "248/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "248/75",
   "seq": 238,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "83/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "82/25",
   "seq": 239,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "416/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "416/125",
   "seq": 240,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1256/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1256/375",
   "seq": 241,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "84/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "83/25",
   "seq": 242,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1264/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1264/375",
   "seq": 243,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "424/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "424/125",
   "seq": 244,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "17/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "87/25",
   "seq": 245,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "256/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "256/75",
   "seq": 246,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1288/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1288/375",
   "seq": 247,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "86/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/5",
   "seq": 248,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "432/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "432/125",
   "seq": 249,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1304/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1304/375",
   "seq": 250,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "87/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "86/25",
   "seq": 251,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1312/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1312/375",
   "seq": 252,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "88/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/5",
   "seq": 253,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "88/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "88/25",
   "seq": 254,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1328/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1328/375",
   "seq": 255,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "89/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "88/25",
   "seq": 256,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1336/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1336/375",
   "seq": 257,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "448/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "448/125",
   "seq": 258,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "18/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "89/25",
   "seq": 259,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1352/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1352/375",
   "seq": 260,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "272/75",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "272/75",
   "seq": 261,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "91/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "93/25",
   "seq": 262,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "456/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "456/125",
   "seq": 263,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1376/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1376/375",
   "seq": 264,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "92/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "91/25",
   "seq": 265,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1384/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1384/375",
   "seq": 266,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "464/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "464/125",
   "seq": 267,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "93/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "92/25",
   "seq": 268,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/15",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "56/15",
   "seq": 269,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1408/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1408/375",
   "seq": 270,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "94/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "96/25",
   "seq": 271,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "472/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "472/125",
   "seq": 272,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1424/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1424/375",
   "seq": 273,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "19/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "94/25",
   "seq": 274,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1432/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1432/375",
   "seq": 275,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "96/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/5",
   "seq": 276,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "96/25",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "96/25",
   "seq": 277,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "1448/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1448/375",
   "seq": 278,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "97/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "99/25",
   "seq": 279,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1456/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1456/375",
   "seq": 280,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "488/125",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "488/125",
   "seq": 281,
   "track": 1
  },
  {
   "corrupt": false,
   "dts": "98/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "97/25",
   "seq": 282,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1472/375",
   "dur": "8/375",
   "frame_type": "A",
   "pts": "1472/375",
   "seq": 283,
   "track": 1
  },
  {
   "corrupt": true,
   "dts": null,
   "dur": null,
   "frame_type": "A",
   "pts": null,
   "seq": 284,
   "track": 1
  },
  {
   "corrupt": true,
   "dts": null,
   "dur": null,
   "frame_type": "B",
   "pts": null,
   "seq": 285,
   "track": 0
  },
  {
   "corrupt": true,
   "dts": null,
   "dur": null,
   "frame_type": "A",
   "pts": null,
   "seq": 286,
   "track": 1
  },
  {
   "corrupt": true,
   "dts": null,
   "dur": null,
   "frame_type": "A",
   "pts": null,
   "seq": 287,
   "track": 1
  }
 ],
 "params": {
  "audio": {
   "codec": "aac-like",
   "frame": "1024/48000 s",
   "note": "final partial frame lands the track exactly on the stream duration"
  },
  "corrupt_tail": "last 4 emitted packets truncated: timestamps stripped, corrupt flag set",
  "video": {
   "bframes": 2,
   "codec": "h264-like",
   "fps": 25,
   "gop": 24,
   "timebase": "1/25"
  }
 },
 "schema": "demux-goldens/v2",
 "stream_id": "synthetic-corrupt-tail",
 "tracks": [
  {
   "frames": 100,
   "index": 0,
   "kind": "video"
  },
  {
   "frames": 188,
   "index": 1,
   "kind": "audio"
  }
 ]
}

```

```text id=rf10
{
 "class": "no-timestamps",
 "packets": [
  {
   "corrupt": false,
   "dts": "0/1",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "0/1",
   "seq": 0,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/25",
   "seq": 1,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "2/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/25",
   "seq": 2,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "3/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/25",
   "seq": 3,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "4/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/25",
   "seq": 4,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/5",
   "seq": 5,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "6/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/25",
   "seq": 6,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "7/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 7,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/25",
   "seq": 8,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "9/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/25",
   "seq": 9,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "2/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/5",
   "seq": 10,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "11/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/25",
   "seq": 11,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "12/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/25",
   "seq": 12,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "13/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/25",
   "seq": 13,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "14/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 14,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "3/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/5",
   "seq": 15,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/25",
   "seq": 16,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "17/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/25",
   "seq": 17,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "18/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/25",
   "seq": 18,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "19/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/25",
   "seq": 19,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "4/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "4/5",
   "seq": 20,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "21/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": null,
   "seq": 21,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "22/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "22/25",
   "seq": 22,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "23/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "23/25",
   "seq": 23,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "24/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "24/25",
   "seq": 24,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "1/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "1/1",
   "seq": 25,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "26/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "26/25",
   "seq": 26,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "27/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "27/25",
   "seq": 27,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "28/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 28,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "29/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "29/25",
   "seq": 29,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "6/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "6/5",
   "seq": 30,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "31/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "31/25",
   "seq": 31,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "32/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "32/25",
   "seq": 32,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "33/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "33/25",
   "seq": 33,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "34/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "34/25",
   "seq": 34,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "7/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 35,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "36/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "36/25",
   "seq": 36,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "37/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "37/25",
   "seq": 37,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "38/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "38/25",
   "seq": 38,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "39/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "39/25",
   "seq": 39,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "8/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "8/5",
   "seq": 40,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "41/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "41/25",
   "seq": 41,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "42/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": null,
   "seq": 42,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "43/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "43/25",
   "seq": 43,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "44/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "44/25",
   "seq": 44,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "9/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "9/5",
   "seq": 45,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "46/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "46/25",
   "seq": 46,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "47/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "47/25",
   "seq": 47,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "48/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "48/25",
   "seq": 48,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "49/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 49,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "2/1",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "2/1",
   "seq": 50,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "51/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "51/25",
   "seq": 51,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "52/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "52/25",
   "seq": 52,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "53/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "53/25",
   "seq": 53,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "54/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "54/25",
   "seq": 54,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "11/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "11/5",
   "seq": 55,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "56/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 56,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "57/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "57/25",
   "seq": 57,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "58/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "58/25",
   "seq": 58,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "59/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "59/25",
   "seq": 59,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "12/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "12/5",
   "seq": 60,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "61/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "61/25",
   "seq": 61,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "62/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "62/25",
   "seq": 62,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "63/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": null,
   "seq": 63,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "64/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "64/25",
   "seq": 64,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "13/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "13/5",
   "seq": 65,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "66/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "66/25",
   "seq": 66,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "67/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "67/25",
   "seq": 67,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "68/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "68/25",
   "seq": 68,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "69/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "69/25",
   "seq": 69,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "14/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 70,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "71/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "71/25",
   "seq": 71,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "72/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "72/25",
   "seq": 72,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "73/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "73/25",
   "seq": 73,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "74/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "74/25",
   "seq": 74,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "3/1",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "3/1",
   "seq": 75,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "76/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "76/25",
   "seq": 76,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "77/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 77,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "78/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "78/25",
   "seq": 78,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "79/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "79/25",
   "seq": 79,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "16/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "16/5",
   "seq": 80,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "81/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "81/25",
   "seq": 81,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "82/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "82/25",
   "seq": 82,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "83/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "83/25",
   "seq": 83,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "84/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": null,
   "seq": 84,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "17/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "17/5",
   "seq": 85,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "86/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "86/25",
   "seq": 86,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "87/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "87/25",
   "seq": 87,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "88/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "88/25",
   "seq": 88,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "89/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "89/25",
   "seq": 89,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "18/5",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "18/5",
   "seq": 90,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "91/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 91,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "92/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "92/25",
   "seq": 92,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "93/25",
   "dur": "1/25",
   "frame_type": "P",
   "pts": "93/25",
   "seq": 93,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "94/25",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "94/25",
   "seq": 94,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "19/5",
   "dur": "1/25",
   "frame_type": "B",
   "pts": "19/5",
   "seq": 95,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": "96/25",
   "dur": "1/25",
   "frame_type": "I",
   "pts": "96/25",
   "seq": 96,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": null,
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 97,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": null,
   "dur": "1/25",
   "frame_type": "B",
   "pts": null,
   "seq": 98,
   "track": 0
  },
  {
   "corrupt": false,
   "dts": null,
   "dur": "1/25",
   "frame_type": "P",
   "pts": null,
   "seq": 99,
   "track": 0
  }
 ],
 "params": {
  "missing": "pts nil on every 7th frame; pts+dts nil on final 3",
  "video": {
   "bframes": 0,
   "codec": "h264-like intra",
   "fps": 25,
   "gop": 1,
   "timebase": "1/25"
  }
 },
 "schema": "demux-goldens/v2",
 "stream_id": "synthetic-no-timestamps",
 "tracks": [
  {
   "frames": 100,
   "index": 0,
   "kind": "video"
  }
 ]
}

```

```text id=actual_run_log
negative-control permuted-order: expected FAIL, got FAIL (synthetic-bframe-reorder, 2 field mismatch(es), stream id asserted on every FAIL line)
negative-control nil-tail-permutation: expected FAIL, got FAIL (synthetic-corrupt-tail, 1 field mismatch(es))
negative-control tampered-golden: expected mismatch, got mismatch (goldens/synthetic-no-timestamps.digest.txt: bytes differ)
negative-control corrupt-tail-repair: expected FAIL, got FAIL (synthetic-corrupt-tail, 4 field mismatch(es))
demux-goldens: 3/3 golden digests byte-identical PASS
```
