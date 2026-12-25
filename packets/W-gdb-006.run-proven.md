# W-gdb-006 FFmpeg http/tcp configure-diff kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-006

```packet-json
[product source removed 2026-12-25: 213 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the pinned FFmpeg mirror is configured file-protocol-only, so four native harness rows (54/61/62/64) cannot run - remote-source behavior has no honest native witness. the protocol add is approved, but there is no kit proving a given build actually carries the required protocols (and nothing else unexpected).

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: .github/workflows/engine-macos.yml (sha256 5a16a065, 2269B) - the pinned configure line; scripts/ci/native-harness-map-195b.md (same pin) - the gap note "blocks 54/61/62/64 natively".
- real test command: the kit runs standalone (python3 stdlib + shell); no FFmpeg build required.

## expected behaviour
a kit that reads a build's recorded configure line and protocol list and diffs them against a required capability set (case in scope: file-only baseline vs file+http+tcp target), printing typed PASS/FAIL per capability plus a machine-readable receipt; synthetic transcripts cover exact match, missing protocol, extra protocols, reordered flags, unknown flag.

## exact call site and interface
the workflow's configure block (pinned file) is the baseline input; the kit's receipt schema is the deliverable interface the CI step adopts.

## behaviour that must not change
the pinned FFmpeg revision and the shipped provider pin; no network access in the kit; no built binaries or license text shipped.

## acceptance test (from the product repo)
kit PASSes a file+http+tcp transcript and FAILs the file-only one with the missing capabilities named; negative control (dropped flag) shown in the returned log.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### .github/workflows/engine-macos.yml (sha256 5a16a065, lines 1-42 of 42)
```yaml id=source1
name: GorAV engine macOS baseline
run-name: GorAV full-package and G3 native tests
on:
  push:
    branches: [gorav/engine, lane/goreda-g3]
    paths: ['Sources/**', 'Tests/**', 'Package.swift', '.github/workflows/engine-macos.yml']
permissions:
  contents: read
concurrency:
  group: gorav-engine-macos
  cancel-in-progress: false
jobs:
  native-baseline:
    runs-on: macos-15
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v4
      - name: Record exact trunk and toolchain
        run: |
          git rev-parse HEAD
          swift --version
          sw_vers
      - name: G3 actual AppKit view regression
        run: Tests/presenter/run-native.sh
      - name: Configure and build bundled FFmpeg
        shell: bash
        run: |
          set -euo pipefail
          tar -xf ffmpeg-894da5ca-refetch.tar.xz -C "$RUNNER_TEMP"
          FF="$RUNNER_TEMP/FFmpeg-894da5ca7d742e4429ffb2af534fcda0103ef593"
          cd "$FF"
          ./configure --disable-programs --disable-doc --disable-everything --disable-avfilter --disable-avdevice --disable-x86asm --disable-asm --disable-debug --disable-bzlib --disable-lzma --disable-iconv --disable-securetransport --disable-audiotoolbox --disable-coreimage --disable-appkit --disable-avfoundation --disable-metal --enable-zlib --enable-protocol=file --enable-demuxer=mov --enable-demuxer=matroska --enable-demuxer=wav --enable-demuxer=image_ppm_pipe --enable-decoder=mpeg4 --enable-decoder=h264 --enable-decoder=hevc --enable-decoder=aac --enable-decoder=pcm_s16le --enable-decoder=ppm --enable-parser=h264 --enable-parser=hevc --enable-parser=aac --enable-parser=mpeg4video --enable-hwaccel=h264_videotoolbox --enable-hwaccel=hevc_videotoolbox --cc=clang
          make -j3
          echo "FF=$FF" >> "$GITHUB_ENV"
      - name: Native embedded presenter build and bounded core tests
        shell: bash
        run: |
          set -euo pipefail
          FLAGS=(-Xcc "-I$FF" -Xlinker "-L$FF/libavformat" -Xlinker "-L$FF/libavcodec" -Xlinker "-L$FF/libavutil" -Xlinker "-L$FF/libswscale" -Xlinker "-L$FF/libswresample" -Xlinker -framework -Xlinker VideoToolbox)
          swift build --build-tests "${FLAGS[@]}"
          swift test "${FLAGS[@]}"
          swift run "${FLAGS[@]}" subtitle-srt-tests
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"required":["file","http","tcp"],"transcripts":{"file+http+tcp":"--enable-protocol=file --enable-protocol=http --enable-protocol=tcp","file-only":"--enable-protocol=file"},"expect":{"file+http+tcp":"PASS","file-only":"FAIL missing: http,tcp"}}
```

```text id=rf1
# ffmpeg-configure-diff

Typed capability receipt for recorded FFmpeg configure lines. Stdlib Python 3 +
shell only; no FFmpeg build; no network. Bridges W-gdb-006.

## usage

    python3 kits/ffmpeg-configure-diff/check.py kits/ffmpeg-configure-diff/transcripts/
    python3 kits/ffmpeg-configure-diff/check.py DIR [--required file,http,tcp]
                                                     [--receipt receipt.json]
                                                     [--strict]

Each file in DIR is one transcript. A transcript holds configure flags plus,
optionally, a recorded protocol list. Rules:

- protocol flags: --enable-protocol=NAME[,NAME...] / --disable-protocol=NAME[,NAME...]
  (comma forms are split), --enable-protocols / --disable-protocols, in order.
- optional recorded protocol list. Preferred normalized form, one line:
  `protocols: file,http,tcp` (comma or space separated). Raw
  'Supported file protocols:' Input:/Output: blocks (ffmpeg -protocols style)
  are also parsed: required coverage is checked against the Input: set and
  flag/list agreement against Input+Output. Either way, disagreement with the
  flags FAILs as mismatch / list-missing.
- '#' starts a shell-style comment (full-line or inline); comments are never
  scored as flags.
- text shlex cannot tokenize (e.g. an unmatched quote) is a parse error and
  typed-FAILs; bad shell text never becomes a PASS.

A bare --enable-protocols / --enable-everything can never PASS unless a later
--disable-protocols / --disable-everything narrows it: extras cannot be
enumerated, so it FAILs as typed-unverifiable. Flags apply in order
(configure's sequential semantics), so '--enable-protocols
--disable-everything --enable-protocol=file,http,tcp' resolves to the explicit
list and PASSes. Non-protocol flags, including unknown ones, are ignored:
real configure lines carry dozens of them.

## output

One typed line per transcript, then a machine-readable JSON receipt:

    PASS file+http+tcp
    FAIL file-only missing: http,tcp
    {"required": ["file","http","tcp"], "perTranscript": {"file+http+tcp": "PASS", ...}}

receipt values follow the packet schema: PASS | 'FAIL missing: [...]',
extended with typed reasons: ' extra: [...]' (unexpected protocols, honouring
the packet's "nothing else unexpected" clause), ' unverifiable: [enable-all]',
' list-missing: [...]', ' mismatch: [...]', ' parse-error: [...]'. The
receipt document also carries an evidence block: configureFlags CHECKED,
compiledProtocolList NOT_RUN - the kit attests the requested configuration
only; full compiled capability proof is out of scope.

Exit status: 0 whenever receipts were produced (even with per-transcript
FAILs - the CI step consumes the typed receipt, not the exit code); 2 on
usage/IO errors; 1 under --strict when any transcript FAILs.

## transcripts shipped

- file+http+tcp.txt      exact match (packet fixture)            -> PASS
- file-only.txt          missing http,tcp (packet fixture)       -> FAIL missing: http,tcp
- workflow-pinned.txt    verbatim configure line from
                         .github/workflows/engine-macos.yml      -> FAIL missing: http,tcp
- reordered.txt          same set, different flag order          -> PASS
- extra-protocols.txt    adds https                              -> FAIL extra: https
- unknown-flag.txt       bogus non-protocol flag present         -> PASS (ignored)
- comma-form.txt         --enable-protocol=file,http,tcp          -> PASS
- comment-lines.txt      '# --enable-protocol=https' comment      -> PASS (comment ignored)
- flags-and-list-agree.txt  flags + matching recorded list        -> PASS
- enable-all-unverifiable.txt  bare --enable-protocols            -> FAIL unverifiable: enable-all
- flags-vs-list-mismatch.txt flags enable http,tcp; list=file only -> FAIL list-missing + mismatch
- raw-output-mismatch.txt flags file,http,tcp + raw Input/Output=file -> FAIL list-missing + mismatch
- raw-output-agree.txt   flags + raw block carrying file,http,tcp     -> PASS
- unterminated-quote.txt trailing unmatched quote                    -> FAIL parse-error
- disable-everything-ordering.txt enable-all then disable-everything -> PASS (sequential semantics)

```

```text id=rf2
[product source removed 2026-12-25: 279 lines of product code; BLOCK 2536(a)]
```

```text id=rf3
--enable-protocol=file,http,tcp

```

```text id=rf4
# recorded configure line; the https line below was tried and reverted
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp
# --enable-protocol=https

```

```text id=rf5
--enable-protocols --disable-everything --enable-protocol=file --enable-protocol=http --enable-protocol=tcp

```

```text id=rf6
--enable-protocols --enable-protocol=file --enable-protocol=http --enable-protocol=tcp

```

```text id=rf7
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp --enable-protocol=https

```

```text id=rf8
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp

```

```text id=rf9
--enable-protocol=file

```

```text id=rf10
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp
protocols: file,http,tcp

```

```text id=rf11
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp
protocols: file

```

```text id=rf12
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp
Supported file protocols:
Input:
 file
 http
 tcp
Output:
 file
 http

```

```text id=rf13
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp
Supported file protocols:
Input:
 file
Output:
 file

```

```text id=rf14
--enable-protocol=tcp --enable-protocol=file --enable-protocol=http

```

```text id=rf15
--disable-programs --enable-protocol=file --enable-frobnicate --enable-protocol=http --cc=clang --enable-protocol=tcp

```

```text id=rf16
--enable-protocol=file --enable-protocol=http --enable-protocol=tcp --cc='clang

```

```text id=rf17
./configure --disable-programs --disable-doc --disable-everything --disable-avfilter --disable-avdevice --disable-x86asm --disable-asm --disable-debug --disable-bzlib --disable-lzma --disable-iconv --disable-securetransport --disable-audiotoolbox --disable-coreimage --disable-appkit --disable-avfoundation --disable-metal --enable-zlib --enable-protocol=file --enable-demuxer=mov --enable-demuxer=matroska --enable-demuxer=wav --enable-demuxer=image_ppm_pipe --enable-decoder=mpeg4 --enable-decoder=h264 --enable-decoder=hevc --enable-decoder=aac --enable-decoder=pcm_s16le --enable-decoder=ppm --enable-parser=h264 --enable-parser=hevc --enable-parser=aac --enable-parser=mpeg4video --enable-hwaccel=h264_videotoolbox --enable-hwaccel=hevc_videotoolbox --cc=clang

```

```text id=actual_run_log
PASS comma-form
PASS comment-lines
PASS disable-everything-ordering
FAIL enable-all-unverifiable unverifiable: enable-all (extras cannot be enumerated)
FAIL extra-protocols extra: https
PASS file+http+tcp
FAIL file-only missing: http,tcp
PASS flags-and-list-agree
FAIL flags-vs-list-mismatch list-missing: http,tcp mismatch: flags-not-in-list: http,tcp
PASS raw-output-agree
FAIL raw-output-mismatch list-missing: http,tcp mismatch: flags-not-in-list: http,tcp
PASS reordered
PASS unknown-flag
FAIL unterminated-quote parse-error: No closing quotation
FAIL workflow-pinned missing: http,tcp
{
  "details": {
    "comma-form": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "comment-lines": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "disable-everything-ordering": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "enable-all-unverifiable": {
      "configureFlags": "enable-all",
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "extra-protocols": {
      "configureFlags": [
        "file",
        "http",
        "https",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "file+http+tcp": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "file-only": {
      "configureFlags": [
        "file"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "flags-and-list-agree": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags+recorded-protocol-list",
      "parseErrors": null,
      "protocolList": [
        "file",
        "http",
        "tcp"
      ],
      "rawProtocols": null
    },
    "flags-vs-list-mismatch": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags+recorded-protocol-list",
      "parseErrors": null,
      "protocolList": [
        "file"
      ],
      "rawProtocols": null
    },
    "raw-output-agree": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags+ffmpeg-protocols-output",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": {
        "input": [
          "file",
          "http",
          "tcp"
        ],
        "output": [
          "file",
          "http"
        ]
      }
    },
    "raw-output-mismatch": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags+ffmpeg-protocols-output",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": {
        "input": [
          "file"
        ],
        "output": [
          "file"
        ]
      }
    },
    "reordered": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "unknown-flag": {
      "configureFlags": [
        "file",
        "http",
        "tcp"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    },
    "unterminated-quote": {
      "configureFlags": null,
      "evidence": "parse-error",
      "parseErrors": [
        "No closing quotation"
      ],
      "protocolList": null,
      "rawProtocols": null
    },
    "workflow-pinned": {
      "configureFlags": [
        "file"
      ],
      "evidence": "configure-flags",
      "parseErrors": null,
      "protocolList": null,
      "rawProtocols": null
    }
  },
  "evidence": {
    "compiledProtocolList": "NOT_RUN",
    "configureFlags": "CHECKED",
    "scope": "configure-flag configuration; recorded protocol lists cross-checked where supplied (normalized 'protocols:' lines preferred, raw 'Supported file protocols:' Input/Output blocks parsed)"
  },
  "perTranscript": {
    "comma-form": "PASS",
    "comment-lines": "PASS",
    "disable-everything-ordering": "PASS",
    "enable-all-unverifiable": "FAIL unverifiable: [enable-all]",
    "extra-protocols": "FAIL extra: [https]",
    "file+http+tcp": "PASS",
    "file-only": "FAIL missing: [http,tcp]",
    "flags-and-list-agree": "PASS",
    "flags-vs-list-mismatch": "FAIL list-missing: [http,tcp] mismatch: [flags-not-in-list: http,tcp]",
    "raw-output-agree": "PASS",
    "raw-output-mismatch": "FAIL list-missing: [http,tcp] mismatch: [flags-not-in-list: http,tcp]",
    "reordered": "PASS",
    "unknown-flag": "PASS",
    "unterminated-quote": "FAIL parse-error: [No closing quotation]",
    "workflow-pinned": "FAIL missing: [http,tcp]"
  },
  "required": [
    "file",
    "http",
    "tcp"
  ]
}
```
