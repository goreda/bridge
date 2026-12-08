# 1ns-81: second-reader review of in2-55, in2-56, in2-57, in2-58

EXECUTED on Linux, bridge clone at a3dddcd9 (1ns-76 pattern). Swift and macOS
NOT_RUN (prerequisite: macOS host; the swiftc logs were read, not re-run).
Everything below is EXECUTED on the clone (sha256sum, grep, sed, diff).

| return | (a) SHA256SUMS | (b) PASS vs README | (c) banned-API hits | (d) test helper in product |
|---|---|---|---|---|
| in2-55 | 5/5 OK | 18=18 (both logs), 0 FAIL | only main.swift:7,58-60 print (test host) | none |
| in2-56 | 5/5 OK | 19=19 (both logs), 0 FAIL | only main.swift:7,64-66 print (test host) | none |
| in2-57 | 7/7 OK | 55=55 (both logs), 0 FAIL | only EmbeddedCuePacketTests.swift:6,94-95 print (test host) | none |
| in2-58 | 4/4 OK | 70=70 (both logs), 0 FAIL | main.swift only (card allows): print :10,:227-228,:232; FileManager :14-15,:26; Date :34-41,:52-53 | none |

Product files are clean: in2-55 DecodePathCounter.swift, in2-56
PresentSampler.swift and in2-57 EmbeddedCuePacket.swift have zero print /
Date / ProcessInfo / FileManager / URLSession hits; in2-58 ships no product
file (test-only return per its README). (b) note: grep -c PASS overcounts by
the TOTAL/ALL PASS lines; the table uses lines starting with PASS.

(e) input hashes:
- in2-57: all nine INPUT-SHA256S.txt hashes match the files under
  snapshots/LATEST/gorav/Sources/GorAVSubtitles (sorted diff empty).
- in2-58: both README source hashes match
  snapshots/4f8ae6aa9cb42ca4e3f549d4190f890daa96954f/.../GorAVPlaybackCore
  (YtdlpProcessSource.swift cf2f1c3c..., 123 lines; LabYtdlpAdapter.swift
  dc04b472..., 243 lines; line counts also match the README). The README's
  side claim that YtdlpProcessSource.swift has the same hash in
  snapshots/2ddfc14e also checks out (cf2f1c3c...).

(f) judgment calls vs code:
in2-57 (EmbeddedCuePacket.swift / EmbeddedCuePacketTests.swift):
1. ".appeared only; slot .primary and trackContentID 0 via two defaulted init
   params; cueIndex = parser's index (1)": matches. EmbeddedCuePacket.swift:25-26
   (defaulted params), :45-48 (.appeared mapping); tests :86-90 PASS.
2. "srt/webvtt blank lines dropped; VTT payload with --> returns []": matches.
   compactText :66-72; tests :57 (srt), :66 (vtt) PASS.
3. "ass nil/empty header falls back to the standard Format line; Dialogue rows
   in the header dropped; multi-line payload, override-only and empty text
   return []; override tags stripped by ASSParser, UNSUPPORTED not surfaced":
   matches. headerText Dialogue filter :102, fallback :74-78; tests :39, :41,
   :42, :44, :45, :46 PASS.
4. "duration <= 0 or non-finite pts/duration returns []; negative pts passes
   through": matches. Guard :39; tests :78-83 PASS.
5. "ASS Text must be the last Format field; headers breaking it return []":
   PARTIAL. There is no explicit Text-last check in EmbeddedCuePacket.swift;
   the values mapping (:85-92) writes byName values into Format order, so a
   Text-not-last header yields a Dialogue row whose commas break ASSParser's
   own Text-last assumption and the [] outcome rests on ASSParser refusing.
   No test in the return covers a Text-not-last header (test :40 covers a
   VALID reordered Text-last header, PASS). Plausible, untested here.
6. "errors swallowed to []": matches (try? and guards throughout; the []
   checks above PASS).

in2-58 "not reachable with a fake" list vs code: all seven tokens are real
throw/failure sites in YtdlpProcessSource.swift and none appears in main.swift
(grep: zero hits): pipe_failed :42,:44; spawn_actions :48; spawn_attributes
:50; spawn_setup :58; allocation :61; pipe_read :98;
process_platform_unavailable :34 (the #else of #if os(Linux), unreachable on
Linux; main.swift:232 prints NOT_RUN in its own #else). Each needs syscall/OS
failure injection or a non-Linux build, as the README states. Matches.

Result: no failures. One soft spot: in2-57 judgment call 5's second half
(Text-not-last header -> []) has no test coverage in the return.

secret scan: clean
