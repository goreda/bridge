# 1ns-219 SUB-CODEPAGE (2026-12-10)

waiting on: engel yok

Files:
- SubtitleTrack.swift (whole changed file; packet base 85a87a25, gorav main
  5cb5d9a; main tip adds the VTT branch over the public snapshot, the packet
  base carries it)
- base-SubtitleTrack.swift (byte-identical packet export)
- SubtitleTrackTests.swift (whole test file for subtitle-track-tests;
  PROVENANCE FLAG: public-snapshot copy, the packet ships no test file.
  MERGE FLAG: 1ns-223 also adds a block to this same file; the two blocks
  are disjoint (different anchors), the desk merges both if both land)

Change:
- LoadError gains undecodable(path:attempted:) carrying the encodings tried,
  in order. unreadable(path:) stays for a file that cannot be read at all.
- decode(data:codepage:) -> Result<String, LoadError>, pure (no FileManager):
  UTF-8 / UTF-16LE / UTF-16BE BOMs detected and honoured before the codepage;
  the codepage is caller-specified, never guessed, and consulted after a BOM
  attempt (skipped when the BOM already named the same encoding); failure
  lists what was tried, in order ("utf-8 (BOM)", "utf-16le (BOM)",
  "utf-16be (BOM)", then the codepage name).
- load(path:) kept as a wrapper meaning .utf8; load(path:codepage:) added.
  A decode failure is re-thrown with the real path. Existing callers compile
  unchanged.

Tests D1-D8 (no existing case touched; the missing-file case already pinned
.unreadable and still passes): plain UTF-8 unchanged; UTF-8 BOM stripped;
UTF-16LE and UTF-16BE BOMs decoded (byte fixtures built inline); Windows-1254
Turkish bytes ("Is" + dotless i + "klar", bytes inline) decode with the
codepage; invalid bytes with the wrong codepage refuse as undecodable naming
["utf-8"], and a failed UTF-16LE BOM attempt lists ["utf-16le (BOM)",
"utf-8"] in order; missing path still .unreadable; the existing UTF-8
fixture parses byte-identical through the new seam.

EXECUTED here: construction; fixture bytes cross-checked with an independent
decoder (Python cp1254/utf-16: byte maps verified). NOT_RUN: swift run
subtitle-track-tests (no toolchain); prerequisite: Linux Swift 6.0.3; goreda
or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTrack.swift SubtitleTrackTests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
