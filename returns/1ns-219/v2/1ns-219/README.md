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

REVISION 2 (desk run 2026-12-11 00:45, 30 PASS 3 FAIL rc=1): the three reds,
what they were, and the fixes.

- D5 (windows-1254 Turkish): root cause platform dependence. The decode
  routed windows-1254 through String(data:encoding:), which the Linux
  run environment refused. Fix: the card now carries its own windows-1254
  high-half table (generated from the cp1254 codec definition, verified
  against the card's fixture bytes in Python: 0x49 0xFE 0xFD 0x6B 0x6C
  0x61 0x72 -> "Is-ikasi" with s-cedilla U+015F and dotless-i U+0131) and
  decodes through it; undefined bytes (0x81, 0x8D, 0x8E, 0x8F, 0x90, 0x9D,
  0x9E) refuse the decode. Platform encoding support is no longer in the
  path. New D5b pins the undefined-byte refusal.
- D6b (BOM then codepage): root cause platform leniency. The Linux
  String(data:encoding:.utf16LittleEndian) accepted a 1-byte body, so the
  codepage fallback never ran. Fix: the product now refuses UTF-16 BOM
  bodies with an odd byte count before consulting Foundation, which is
  deterministic on every platform.
- D8 (utf-8 fixture identity): the card's own ordering bug, nothing to do
  with the codepage: the D block ran AFTER the test file's cleanup
  (removeItem), so the fixture was gone. The desk's note ("a missing
  codepage cannot explain D8") was right. Fix: the test block is inserted
  before the cleanup. Product untouched for D8.

BASE-RUN STATEMENT (asked by the desk): decode is a NEW API on the changed
tree, so the test file cannot compile against the base tree by
construction; there is no base run and no red-to-green leg for the D
checks. The regression leg is the pre-existing checks 1-10 and 2b, which
run unchanged on both trees. The test file is now the MIRRORED MAIN-TIP
file (packets/dia-20261211-0040/main-tip-tests/SubtitleTrackTests.swift,
sha256 69b292108c6c7c1c..., desk-verified) plus the revised D block; the
snapshot-copy provenance flag is retired. The product base is unchanged
(byte-identical to the main tip, 85a87a25 per the desk's byte check).

Also fixed in passing: the revised D3/D4 fixtures use
String.data(using:.utf16LittleEndian/.utf16BigEndian) (the earlier draft
API form does not exist; caught pre-send).

Run command (desk convention): Linux Swift 6.0.3, module GorAVSubtitles
built alone, `swiftc -parse-as-library -I <module dir> -L <module dir>
-lGorAVSubtitles SubtitleTrackTests.swift -o tracktests && ./tracktests`;
prints ALL_CHECKS_PASS and exits 0 on success, FAILURES=n and exits 1
otherwise. NOT_RUN on this seat (no toolchain); ops batch route.
