# W-gdb-073 per-codec decode-to-checksum fixtures (full-codec provider)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-073

```packet-json
{
  "packet_id": "W-gdb-073",
  "writer": "gdb",
  "code_owner": "gdb gorav integrator (decoder lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVSeekComposition/SeekComposition.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "open(source:session:) async throws; seekDescriptor(session:) async -> AudioSeekDescriptor?; seek(binding:videoRelativeTarget:correlation:) async -> AudioSeekResult; BoundAudioPump.run(decoder:session:binding:correlation:sink:) async -> BoundPumpOutcome; AudioSinkControlling.push([UInt8])",
    "types": "AudioSeekDescriptor { binding, seekable, audioTimebase, referenceOrigin }; BoundPumpOutcome { pushed, fencedStale, terminal }; AudioSeekResult { nativeReady(binding,correlation,commonTarget,seekTicks), refused, closeRequired }; PCM pushed as packed s16le bytes (product L3SampleConverter path)",
    "ownership_lifetime": "one decoder per row leg; PCM bytes owned by the sink; no state shared across rows",
    "caller": "codec-decode-matrix-tests runner (packet-authored, reviewer-runnable)",
    "callee": "FFmpegSoftwareAudioDecoder open/nextBoundEvent/seek via BoundAudioPump -> CollectingSink bytes"
  },
  "test": {
    "command": "swift run codec-decode-matrix-tests kits/codec-decode-matrix/matrix.json; rc1=$?; swift run codec-decode-matrix-tests kits/codec-decode-matrix/matrix.json --negative-control; rc2=$?; echo base-exit=$rc1 control-exit=$rc2; test $rc1 -eq 1 -a $rc2 -eq 0",
    "expected": "v4 (G0834): the control now runs INSIDE the same receipt (the v3 && compound short-circuited it out). Overall exit 0 iff the exact architect-held pattern reproduces: base run prints per-row d1/d2/d3 digests (D1==D2 positively visible), summary 'codec-matrix: 15 codecs, 10 pass, 5 fail' with failures exactly aac/mp3/opus/ac3/eac3 on the D3 (seek(0) re-decode) leg - the architect-held priming-codec finding, not weakened - and exits 1; the control prints 'negative-control: flipped D3 expectation for flac -> correctly FAILED with codec id' and exits 0; final line 'base-exit=1 control-exit=0'. The 6 expected-refusal rows pass with the typed 'admission:' refusal. Per-row digest/bytes values are attested in the run receipt (they exist only on the lane's pinned full-codec 7.1 provider).",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/codec-decode-matrix-tests/",
      "kits/codec-decode-matrix/"
    ],
    "return_form": "module"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
    "command": "swift run codec-decode-matrix-tests kits/codec-decode-matrix/matrix.json; rc1=$?; swift run codec-decode-matrix-tests kits/codec-decode-matrix/matrix.json --negative-control; rc2=$?; echo base-exit=$rc1 control-exit=$rc2; test $rc1 -eq 1 -a $rc2 -eq 0",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-16T02:01:24.537208+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "base-exit=1 control-exit=0",
    "inline_files": [
      {
        "path": "Sources/codec-decode-matrix-tests/main.swift",
        "block": "file1",
        "sha256": "bd254f11375eeac386330fcbb914d46877cc6ab76e6bfa9c10367c5b064b1526"
      },
      {
        "path": "kits/codec-decode-matrix/matrix.json",
        "block": "fixtures1",
        "sha256": "3ede4cd76a02e49dfe2bcdbe72f301802cd4e21859dfdccbc740b011f3f95d90"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "720ef69ccd5f79c1fbc69f44cef6a4a3d4af485e23e1a452e735d969e7cbfcca",
    "last_5_lines": [
      "pcm_u8\tpcm_u8\trefusal=rejected(\"admission: container=wav audio=1 video=0 other=0 subtitles=0 codec=pcm_u8 videoCodec=none\")\tPASS",
      "pcm_alaw\tpcm_alaw\trefusal=rejected(\"admission: container=wav audio=1 video=0 other=0 subtitles=0 codec=pcm_alaw videoCodec=none\")\tPASS",
      "pcm_mulaw\tpcm_mulaw\trefusal=rejected(\"admission: container=wav audio=1 video=0 other=0 subtitles=0 codec=pcm_mulaw videoCodec=none\")\tPASS",
      "negative-control: flipped D3 expectation for flac -> correctly FAILED with codec id",
      "base-exit=1 control-exit=0"
    ],
    "receipt_sha256": "f6eae12b274a667ea12a1f2b18e2000e44006f289891042a53bdff974b136d44"
  }
}
```

## problem (what fails for the user)

gorav's full-codec provider (kits/ffmpeg-configure-diff/full-codec-provider-7.1-recipe.txt)
admitss 14 audio codec families, but no fixture proves each codec actually
decodes through the product path (FFmpegSoftwareAudioDecoder open -> bound
pump -> L3SampleConverter -> packed s16le). A codec silently broken in the
provider build (missing decoder, wrong sample format routing) reaches the
user as a file that will not play, discovered by hand.

## reproducer

New packet-authored runner target `codec-decode-matrix-tests` (file1) +
matrix `kits/codec-decode-matrix/matrix.json` (fixtures1). Fixtures are 15
generated 1s 48kHz stereo files, one per codec, delivered as the packet
attachment codec-fixtures-w073.tar.gz and attested in fixtures2; the lane
unpacks them under `fixtures/`.

## expected behaviour

Per decode row (9): D1 full-decode digest; D2 re-decode equals D1
(determinism); D3 seek(0) then decode equals D1 (seek-reset cleanliness).
Per expected-refusal row (6): open fails with the typed
`AudioOpenError.rejected("admission: ...")` and the reason is printed for
the receipt. Summary `codec-matrix: 15 codecs, 10 pass, 5 fail` (base exit 1): the five
priming-codec rows (aac/mp3/opus/ac3/eac3) fail D3 by real product
behaviour - the architect-held finding from lane b run v2, attested, not
weakened. Every decode row prints its d1/d2/d3 digests so D1==D2 is
positively visible in the log (v4, G0834). The negative control runs
unconditionally in the same receipt and flips the D3-clean flac row's D3
expectation; the receipt exits 0 iff base-exit=1 and control-exit=0. A refusal row that OPENS is a
product-behaviour finding (admission widened), reported, not patched
green.

## exact call site and interface

Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift (open + seek +
bound event stream; the arch-196t item 4 conversion decision at lines
440-452 routes every non-pcm_s16le codec through L3SampleConverter) and
Sources/GorAVSeekComposition/SeekComposition.swift (BoundAudioPump, lines
47-80). Digests are FNV-1a 64 over the packed s16le bytes (digest precedent:
kits/demux-goldens, no Crypto dependency on Linux).

## pinned excerpts (gorav @ 8786bfe3e5482a891dda15248b107e50fab52463)

### Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift (sha256 e01d398f, lines 440-452 of 854)

```swift id=source1
                    // d13: aac always converts (existing M1 path); a source whose
                    // native rate/layout differs from the open-time contract is
                    // routed through the same sink-side converter.
                    // arch-196t item 4 (real-media audio matrix): every non-PCM
                    // codec converts - decoded DTS/AC3/EAC3/Opus/FLAC/TrueHD/MP3
                    // frames are typically fltp planar; without the converter a
                    // native-44.1k-stereo compressed stream would feed planar
                    // floats to the packed-s16 sink unreadably.
                    let nativeRate = Int(cc.pointee.sample_rate)
                    let nativeChannels = Int(cc.pointee.ch_layout.nb_channels)
                    let mismatch = nativeRate != format.rate || nativeChannels != format.channels
                    self.m1Converter = (codecName != "pcm_s16le" || mismatch) ? L3SampleConverter() : nil
                    self.m1TailDrained = false; self.m1OutputCursor = nil; self.m1InputCursor = nil
```

### Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, lines 47-80 of 312)

```swift id=source2
[product source removed 2026-12-25: 33 lines of product code; BLOCK 2536(a)]
```

## roles and state

All state is packet-authored (runner + matrix + generated fixtures) except
the two pinned product files above; the product tree is unchanged. Fixture
bytes are NEW generated media (deterministic aevalsrc signal, recipe in
fixtures2), no user data, no licensed content.

## repair note (arch-196x item 4)

v4 (2026-11-16 04:5x, lab G0834): the v3 `base && control` compound
short-circuited the control out of the receipt; the command now runs both
unconditionally and normalizes (exit 0 iff base-exit=1 AND control-exit=0).
Per-row d1/d2/d3 digests printed so D1==D2 is positively shown. Fixtures
unchanged (v3 tar stands).

v3 (2026-11-16 04:4x, after lane b run v2: 10/15, D3 divergence on the
five priming codecs published architect-held): negative control moved to
the D3-clean flac row; tar reconciled with the packet (runner is
packet-authored file1, removed from the tar; matrix.json byte-identical to
fixtures1).

v2 (2026-11-16 04:2x, after lane b run 1 RED + coordinator rework
instruction): bare audio files conflated decoder availability with
open-time admission. Rows rebuilt through admission-accepted shapes
(AdmissionTable.swift lines 13-30 at pin); admission-refused codecs stay
as expected-refusal rows (typed refusal asserted, printed, reported).

Pin refreshed to 8786bfe3 with the prose bullets. New deliverable =
packet-authored target + matrix + fixtures; on-main files are excerpted
byte-exact, never edited. Video codecs (h264/hevc/av1/vp9/mpeg2video/mpeg4)
are a NAMED follow-up: no Linux product video-decode runner exists at this
pin (e1-headless legs are Darwin-gated/UNRUN), and this packet does not
invent one.

## how to run

Package wiring (lane): add target `codec-decode-matrix-tests` with deps
GorAVCore, GorAVPlaybackCore, GorAVNativeProbeKit, GorAVFFmpegAdapter,
GorAVSeekComposition (all five are imported by file1); unpack
codec-fixtures-w073.tar.gz so the media files land in `fixtures/`. Then:
`swift run codec-decode-matrix-tests kits/codec-decode-matrix/matrix.json`
then the same command with `--negative-control`.

### file1: packet-authored runner (`Sources/codec-decode-matrix-tests/main.swift`)

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

### fixtures1: matrix (`kits/codec-decode-matrix/matrix.json`)

```json id=fixtures1
{
 "schema": "codec-decode-matrix/v2",
 "rows": [
  {
   "id": "aac",
   "file": "mux-aac.mkv",
   "codec": "aac",
   "sha256": "c76db177b69caca35ceae4200a222be715e7f8e4b74531c1a8109989bc2c6fd0",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "mp3",
   "file": "mux-mp3.mkv",
   "codec": "mp3",
   "sha256": "d38e56306bcef9e1cff5035fbe91088578daaa00599008a7e8f6ae9a33660b37",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "opus",
   "file": "mux-opus.mkv",
   "codec": "opus",
   "sha256": "405d1acf0eae2a9a5ced44b1d5cbedad74cac03bd7985676920ecd07fcfb110b",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "flac",
   "file": "mux-flac.mkv",
   "codec": "flac",
   "sha256": "6a12092e8ebcd84cbd5d377030c79355b6ad7ba9e9f755fb846170e0c9f08234",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "ac3",
   "file": "mux-ac3.mkv",
   "codec": "ac3",
   "sha256": "2f4ba79bd09bc46c023af66f06e9ca742c0ef3b7c7215a49aceb089f00d7f84e",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "eac3",
   "file": "mux-eac3.mkv",
   "codec": "eac3",
   "sha256": "74948237501b260f121cc0e0e638431c16f59c78fe2ba125f9f243f4a1cf534b",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "dts",
   "file": "mux-dts.mkv",
   "codec": "dts",
   "sha256": "f18b30e822503d649814495f0736c8346629832c30a0cbe9dd2db1e1b52dd48b",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "truehd",
   "file": "mux-truehd.mkv",
   "codec": "truehd",
   "sha256": "b4cbf298ec45353823da621af8b6d9b277e216df81d9bc531f4b8bd1da27d34f",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "pcm_s16le",
   "file": "pcm-s16le.wav",
   "codec": "pcm_s16le",
   "sha256": "d6db50dbdbfd507ed2810cc0bfab56fa02bbb5a8acc0c80d86055fdc186cea7a",
   "channels": 2,
   "minBytes": 150000,
   "kind": "decode"
  },
  {
   "id": "vorbis",
   "file": "vorbis.ogg",
   "codec": "vorbis",
   "sha256": "b52f942e4b2d44bdbc726dfab4940bc1f6b70cf63981ca84376e7c2aab607b00",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  },
  {
   "id": "pcm_s24le",
   "file": "pcm-s24le.wav",
   "codec": "pcm_s24le",
   "sha256": "15ad1723e9fa44f7abb47976d2c431f5cb60c66d4ccf55f2651e407b688c6010",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  },
  {
   "id": "pcm_f32le",
   "file": "pcm-f32le.wav",
   "codec": "pcm_f32le",
   "sha256": "20e6b69fb6fc33456a8f2e3bba154d0e432b7f040edef2188a9a279a810e21f9",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  },
  {
   "id": "pcm_u8",
   "file": "pcm-u8.wav",
   "codec": "pcm_u8",
   "sha256": "6b5514915a878ef25b5599d7cd3b0a7f2b73bd1af2ee967ef2408de6e407231b",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  },
  {
   "id": "pcm_alaw",
   "file": "pcm-alaw.wav",
   "codec": "pcm_alaw",
   "sha256": "0c9776eaf01434481e4755caef85797440c9ec3272fe582e2dfd0a636639f797",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  },
  {
   "id": "pcm_mulaw",
   "file": "pcm-mulaw.wav",
   "codec": "pcm_mulaw",
   "sha256": "c1eb13cf8fff75a37dfa694d353e8f2a6ea4c417a414dcf839320135c922c6d9",
   "channels": 2,
   "minBytes": 0,
   "kind": "expectedRefusal"
  }
 ]
}
```

```text id=fixtures2
fixture generation v2 (workspace ffmpeg 4.4.2; decode side is the pinned 7.1 provider):
  v2 rework after lane b run 1 (bare files failed product admission): decode
  rows run through admission-accepted shapes - pcm-s16le.wav unchanged (audio-
  only wav profile) plus 8 matroska files, each muxing one admitted video
  track (h264, libx264 ultrafast, 64x64@10fps testsrc2, 1s) with the row's
  audio codec (sine 440Hz, 48kHz, 1s). Expected-refusal rows keep the v1
  bare files (vorbis.ogg, pcm-{s24le,f32le,u8,alaw,mulaw}.wav): the product
  admission guard refuses them and the row asserts the typed refusal.
  recipe: -f lavfi -i testsrc2=size=64x64:rate=10:duration=1 -f lavfi -i
    sine=frequency=440:sample_rate=48000:duration=1 -c:v libx264 -pix_fmt
    yuv420p -preset ultrafast -c:a <codec> -shortest mux-<codec>.mkv
per-file sha256 (bytes in codec-fixtures-w073-v3.tar.gz; the runner is
  packet-authored file1, not shipped in the tar):
mux-aac.mkv  c76db177b69caca35ceae4200a222be715e7f8e4b74531c1a8109989bc2c6fd0
mux-mp3.mkv  d38e56306bcef9e1cff5035fbe91088578daaa00599008a7e8f6ae9a33660b37
mux-opus.mkv  405d1acf0eae2a9a5ced44b1d5cbedad74cac03bd7985676920ecd07fcfb110b
mux-flac.mkv  6a12092e8ebcd84cbd5d377030c79355b6ad7ba9e9f755fb846170e0c9f08234
mux-ac3.mkv  2f4ba79bd09bc46c023af66f06e9ca742c0ef3b7c7215a49aceb089f00d7f84e
mux-eac3.mkv  74948237501b260f121cc0e0e638431c16f59c78fe2ba125f9f243f4a1cf534b
mux-dts.mkv  f18b30e822503d649814495f0736c8346629832c30a0cbe9dd2db1e1b52dd48b
mux-truehd.mkv  b4cbf298ec45353823da621af8b6d9b277e216df81d9bc531f4b8bd1da27d34f
pcm-s16le.wav  d6db50dbdbfd507ed2810cc0bfab56fa02bbb5a8acc0c80d86055fdc186cea7a
vorbis.ogg  b52f942e4b2d44bdbc726dfab4940bc1f6b70cf63981ca84376e7c2aab607b00
pcm-s24le.wav  15ad1723e9fa44f7abb47976d2c431f5cb60c66d4ccf55f2651e407b688c6010
pcm-f32le.wav  20e6b69fb6fc33456a8f2e3bba154d0e432b7f040edef2188a9a279a810e21f9
pcm-u8.wav  6b5514915a878ef25b5599d7cd3b0a7f2b73bd1af2ee967ef2408de6e407231b
pcm-alaw.wav  0c9776eaf01434481e4755caef85797440c9ec3272fe582e2dfd0a636639f797
pcm-mulaw.wav  c1eb13cf8fff75a37dfa694d353e8f2a6ea4c417a414dcf839320135c922c6d9
```

```text id=actual_run_log
[product source removed 2026-12-25: 2332 lines of product code; BLOCK 2536(a)]
```
