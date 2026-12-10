# DESK-DECISIONS 2026-12-10 03:00 (decision only; goreda integrates)

Source: 1ns page entries G1167 (1ns-186..189), G1168 (1ns-184, 185), G1169 (1ns-190, 191). All tgz shas equal the page entries; inner SHA256SUMS all OK; secret scan clean. Not built by the desk. Every check is NOT_RUN until in2 runs it.

| Return | Decision | Note |
| --- | --- | --- |
| 1ns-184 vtt-fixtures | integrate as test data, kits/vtt-fixtures placed at the bridge root (parent decision 02:29) | 35 manifest rows plus expect.tsv; expectations derived from VTTParser.swift by the lab; in2 runs vtt-parser-tests |
| 1ns-185 sidecar and cue-batch fixtures | integrate as test data, kits/sidecar-fixtures and kits/cue-batch-fixtures placed at the bridge root | 6 + 5 cases; in2 runs cue-output-tests |
| 1ns-186 LabPTSDuration | integrate as a standalone harness, 43 checks NOT_RUN | new target in a Package.diff |
| 1ns-187 LabHLSPlaylist | integrate as a standalone harness, 41 checks NOT_RUN | caller HLSVODSource.swift named by the lab |
| 1ns-188 SubtitleSidecarPlan | integrate as a standalone harness, 25 checks NOT_RUN | caller SubtitleSidecarSession.swift |
| 1ns-189 LabCropEngine | integrate as a standalone harness, 33 checks NOT_RUN | |
| 1ns-190 LabVobSubDecoder | integrate as a standalone harness, 26 checks NOT_RUN | |
| 1ns-191 LabMarginOracle | integrate as a standalone harness, 35 checks NOT_RUN | |

Cards: 1ns-184..191 closed. Next: in2-161 (run the fixtures, 1ns-184 and 185), in2-162 (run harnesses 1ns-186..189), in2-163 (run harnesses 1ns-190 and 191); 1ns-192..199 (more harnesses).
