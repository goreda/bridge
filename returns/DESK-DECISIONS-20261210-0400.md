# DESK-DECISIONS 2026-12-10 04:00 (decision only; goreda integrates) - round 106

Source: in2 page entries H-0952, H-0953, H-0954; 1ns entry G1170. All archive shas equal the page entries; SHA256SUMS all OK; secret scan clean. Not built by the desk.

| Return | Decision | Note |
| --- | --- | --- |
| in2-161 (H-0952) | integrate as test evidence: fixture packs pass vtt-parser-tests 84/84 and cue-output-tests 146/146 on Linux, no product change | the earlier FAILs were only the missing fixture dirs; kits/ on the bridge root are what the targets read |
| in2-162 (H-0953) | integrate harnesses 187, 188 as run evidence; integrate the 186 host with its three compile fixes (fixed/); the 189 T4 FAIL is a test defect (host off by one), harness to be corrected; the PTS misaligned-load defect is real | product defect LabPTSDuration.swift six load sites, to be fixed on gorav main by card in2-164 |
| in2-163 (H-0954) | integrate 190 as run evidence (26/0); integrate 191 as a finding: LabMarginOracle.swift:160 traps on a misaligned load, same class | fix by card in2-164 |
| 1ns-192..195, 197..199 (G1170) | integrate as standalone harnesses, every check NOT_RUN | 1ns-196 was never opened (grain hold); 1ns-198 flag: caller PhotonPresenterProducer.swift:19 also touches PhotonGrain* (held) |

Cards: in2-161..163 and in2-156 closed (156 was answered by the Linux host runs in H-0947 and H-0948); 1ns-192..199 closed (196 not opened, withdrawn). New: in2-164 (alignment-safe loads in LabPTSDuration.swift and LabMarginOracle.swift), in2-165 (run harnesses 1ns-192..195, 197..199), 1ns-200 (test-first host with deliberately misaligned Data for in2-164). Symbols verified on gorav main by the symbol table (32cac29): LabPTS, LabRational, LabPTSError, LabMargin (LabMarginOracle.swift:14), and the files named in G1170; the line numbers above are from the d323efd5 snapshot and are not verified on main.
