# W-gdb-199au-in2tinct-05 - SRTParser parses and validates the SRT coordinate tail instead of silently ignoring it
state: OPEN / unclaimed
lab: in2tinct
row: GORAV-SUBTITLE-FORMATS (A4)

Patch + tests authored by gdb (Ops, leg A) under arch-199au item 6; in2tinct verifies and ingests per the leg/lab rules. Real production change plus semantic Linux tests, both executed against the pin before publication (run proof below). Support-only: no native/UI/playback/Darwin claims, no gorav main ref change, no paid CI; integration lands on the target lane branch only after lab verification and integrator review.

PROBLEM. The SRT coordinate tail (X1:a X2:b Y1:c Y2:d after the end timestamp) is the only positional data the SRT format carries, and it was silently ignored: positions were lost and malformed tails passed as if valid, against the parser's documented no-guessing stance.

DECISION. Parse the tail as data only (pixel meaning and layout stay renderer-side; the position-bounds policy row is explicitly out of scope). Present-but-malformed tails now refuse typed (badCoordinateTail, whole-document, exact line) - a stated strictness change from silent ignoring. New parseWithCoordinates(_:) returns cues plus a parallel coordinate array; parse(_:) keeps its signature and cue results. Scoped under SUBTITLE-FORMATS; SUBTITLE-POSITION-BOUNDS has its own active row and is not claimed here.

Scope boundaries: this packet touches only the listed files. It does not touch the returned/conflicting paths ABLoopPolicy.swift, SubtitleSelectionPolicy.swift, ASSParser.swift or the CacheAccounting.swift chain, and does not re-open their rows. No generic tooling, no label-only work, no fabricated evidence: every check below ran on this exact patch against the exact pin.

Repo goreda/gorav main pin 087c15cc068daf1e74112d436e63f07b3d254be4. Test toolchain: official Swift 6.2.3 (ubuntu22.04) on PATH, -swift-version 6 strict concurrency. Return full files on target branch lane/199au/srt-coordinate-tail; the patch against the pin is derivable from the inline sources. Keep .build out of git.

```packet-json
{
  "packet_id": "W-gdb-199au-in2tinct-05",
  "lab": "in2tinct",
  "writer": "gdb",
  "code_owner": "gdb (Ops leg A) authored the patch and tests; goreda owns the gorav trunk integration decision; in2tinct verifies and ingests the listed files only",
  "product_repo": "goreda/gorav",
  "product_sha": "087c15cc068daf1e74112d436e63f07b3d254be4",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SRTParser.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "SRTParser.CueCoordinates (new value type); SRTParser.parseWithCoordinates(_:) throws -> (cues: [SubtitleCue], coordinates: [CueCoordinates?]); ParseError.badCoordinateTail(line:) (new case); SRTParser.parse(_:) unchanged signature",
    "types": "SRTParser, SubtitleCue (pinned dependency, unmodified)",
    "ownership_lifetime": "Owned production path Sources/GorAVSubtitles/SRTParser.swift only.",
    "caller": "SubtitleTrack.load(path:) SRT branch and any direct SRT consumer; loader unchanged in this packet.",
    "callee": "SubtitleCue value construction (unchanged type)."
  },
  "scope": "product",
  "test": {
    "command": "swiftc -swift-version 6 -o /tmp/wgdb199au05 Sources/GorAVSubtitles/SRTParser.swift Sources/GorAVSubtitles/SubtitleCue.swift kits/199au/in2tinct-05/main.swift && /tmp/wgdb199au05",
    "expected": "exit 0; log ends 'SEMANTIC_PASS W-gdb-199au-in2tinct-05 16 checks'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/199au/srt-coordinate-tail",
    "paths": [
      "Sources/GorAVSubtitles/SRTParser.swift",
      "Sources/GorAVSubtitles/SubtitleCue.swift",
      "kits/199au/in2tinct-05/main.swift"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source1"
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source0"
      },
      {
        "path": "kits/199au/in2tinct-05/main.swift",
        "block": "fixtures1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "087c15cc068daf1e74112d436e63f07b3d254be4",
    "command": "swiftc -swift-version 6 -o /tmp/wgdb199au05 Sources/GorAVSubtitles/SRTParser.swift Sources/GorAVSubtitles/SubtitleCue.swift kits/199au/in2tinct-05/main.swift && /tmp/wgdb199au05",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-20T20:39:46.361004+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "SEMANTIC_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source1",
        "sha256": "07078e3a034ccd37bfa978d61360cac65e4c69ccae58b0b3c3072400756c7de2"
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source0",
        "sha256": "a161f038540bddb463b01a4420c757a0aaecedcecac879d21c71444ac315eddc"
      },
      {
        "path": "kits/199au/in2tinct-05/main.swift",
        "block": "fixtures1",
        "sha256": "8fcb120a1bcdad61b902ae502bfddc7d7f216c5b9050de931e128036a0536ede"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "f5f6d45bda2c422a79e2d4779308977adddf371ee8426a4823ac17943d17cf6f",
    "last_5_lines": [
      "PASS K2 missing text still refuses typed",
      "PASS K3 empty document still refuses typed",
      "PASS K4 BOM and CRLF tolerated, zero coordinates parse",
      "PASS K5 end-before-start still refuses before any tail use",
      "SEMANTIC_PASS W-gdb-199au-in2tinct-05 16 checks"
    ],
    "receipt_sha256": "df61131d8e35aa2fa3b5bb7fde9a2a8623537b47bc7d27ab49c4c29282f8d67c"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source0
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

```swift id=fixtures1
[product source removed 2026-12-25: 83 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
PASS C1 three cues in file order
PASS C2 parallel coordinate array
PASS C3 tail values parsed exactly
PASS C4 cues without a tail carry nil
PASS C5 cue timing/text unchanged by a tail
PASS B1 three-field tail refuses typed
PASS B2 five-field tail refuses typed
PASS B3 lowercase keys refuse typed
PASS B4 negative coordinate refuses typed
PASS B5 non-integer coordinate refuses typed
PASS B6 double space inside tail refuses typed
PASS K1 parse(_:) still drops positions but keeps cues
PASS K2 missing text still refuses typed
PASS K3 empty document still refuses typed
PASS K4 BOM and CRLF tolerated, zero coordinates parse
PASS K5 end-before-start still refuses before any tail use
SEMANTIC_PASS W-gdb-199au-in2tinct-05 16 checks
```
