# 1ns-213 CONF-global-sub-font (PROP/CONF cut, 2026-12-10)

Files (whole, byte-verified after every write):
- ASSParser.swift (module file; base = packet export; the only product change)
- ASSTests.swift (full test file)
- base-ASSParser.swift (byte-identical packet export, for the diff)

Product change (small): `FontFamilyResolution` (family + reason: matched /
fallbackAbsent / fallbackEmptyConfig) and `resolveFontFamily(configured:available:default:)`
on the module's parser. Pure name resolution: an exact case-insensitive match
wins (returning the available entry's own casing); otherwise the default family
is used, with the reason recorded. Empty configuration falls back with its own
reason (fallbackEmptyConfig). No font file, no font bytes, no download.

Tests F213-1..5 added to the ASS suite (no existing case touched):
- exact match wins; case-insensitive match keeps the available casing;
  absent family falls back with reason recorded; empty config falls back with
  its own reason; the result always names the family that will be used.
- Test data: the row's own value "Ackerhof-Book" (mpv.conf [global]
  sub-font, mpv.conf:63 / LEDGER CONF-global-sub-font) and a made-up name.

Chain note: 1ns-214 and 1ns-215 build on THIS file (one colour type is added
by 214, reused by 215). Apply 213 first, or take 215's whole file once it lands.

EXECUTED here: file construction, independent expectation check (no arithmetic
involved, name matching only). NOT_RUN here: swift build + swift run
subtitle-ass-tests (no toolchain); prerequisite: Linux Swift 6.0.3; goreda or
in2 runs it.

secret scan: clean (originals preserved at /tmp/secret-scan-1ns-213.txt).
No private tree paths; module/symbol names only. Not pushed.
