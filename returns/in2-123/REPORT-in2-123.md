# in2-123 D5 decision sheet, all options side by side. Bridge last read 08:40 UTC Dec 9 (tip 93f97f67). No pick.
Every id and test result below is copied from the return in the "src" column; nothing was re-measured except the "files" column, counted now from the throwaway module copies (changed lines in the copy, comments included). Swift 6.0.3, Linux, stack 2 base, same two cues "A","B"; "with" = align:start on cue 1. Never run for any row: Darwin, the presenter, a consumer of the settings, a real .vtt corpus (Track.load does not route .vtt, so every VTT row is a hand-built Track).
Base ids: SRT fd7ba76017ddb8c7, ASS 2f2766dbfbfafcaa, VTT none 3c06d188688acc2b.

## 1. Options N to E3b
| opt | what | files (lines) | SRT | ASS | VTT none | VTT with | src |
|---|---|---|---|---|---|---|---|
| N | nothing | none | base | base | base | base (same id) | 107 |
| E1a | new SubtitleCue field, not hashed | SubtitleCue, VTTParser (7) | base | base | base | base (same id) | 107 |
| E1b | field, hashed when non-nil | SubtitleCue, SubtitlePlan, VTTParser (8) | base | base | base | 9dc8bb4d2cbdd8f9 (align:end 721025d5def256d4) | 107 |
| E1c | field, presence flag always hashed | same 3 (8) | 44c8d7f06104ca8f | 523fdda9de2b24de | 4c8acce1ea196473 | 6d1213e033008654 | 107 |
| E2a | side table on Track, not hashed | SubtitleTrack (6) | base | base | base | base (same id) | 107 |
| E2b | table, hashed when non-empty | SubtitleController, SubtitlePlan, SubtitleTrack (14) | base | base | 51dbdb26bfe15357 (empty table, other probe) | f3a63b4ff54fc434 (other probe, not comparable to the VTT columns) | 107 |
| E3a | drop, report, count always hashed | VTTParser, SubtitleTrack, SubtitlePlan, SubtitleController (44) | 96d62f488dc0fa25 | 1af071cd2b7b54de | 8a6235c9a3d8ed11 | 73c3e3819f799fb8 | 110 |
| E3b | drop, report, hashed when non-empty | same 4 (44) | base | base | base | 73c3e3819f799fb8 | 110 |
Tests (EXECUTED): every option builds all programs; in2-83 0 differences; in2-89 42 PASS 0 fail; track 24, ctl 22, plan 44, srt and ass pass (107 for N, E1, E2; 110 for E3). E1a: cue == cue is false when only settings differ. E3a changes every id, SRT and ASS included; no test holds a hex id.

## 2. E3c (E3b plus REGION blocks reported) and its variants
| opt | change against E3c | files (lines) | R0 no region | R1 r1 | R3 cue uses r1 | R5 r1 unused + align | O2 r2 then r1 | src |
|---|---|---|---|---|---|---|---|---|
| E3c | region ids hashed, file order, only when non-empty; line and values not hashed | E3b files (63) | base | 20b080ab7ae9c9f9 | 689178e16bbe1e8 | 96140426d2d5128e | ab258285251bdde | 113, 118 |
| R1L | also hash REGION line | SubtitlePlan (2 vs E3c) | base | 75b49d61db4233ce | d6d4f170a140e251 | d9159af8400e8597 | 83dfa6666e7dd7bb | 116, 118 (R3, R5 from the 116 out files) |
| R1V | also hash region values (width, lines, scroll, anchors) | SubtitlePlan, VTTParser (12) | base | 1492eb81ab0cb8f8 | d70a23992c429178 | c17ed1325e895b7a | not run | 116 (R3, R5 from out files) |
| S1 | ids sorted before hashing | SubtitlePlan (2) | base | 20b080ab7ae9c9f9 | not run | not run | a9741b30a77d6940 (= O1) | 121 |
| D1 | block only (drop the "region" setting name) | VTTParser (1) | base | 20b080ab7ae9c9f9 | 20b080ab7ae9c9f9 | 96140426d2d5128e | not run | 120 |
| D2 | name only (blocks not reported) | VTTParser (1) | base | base | 7b21238ac6d2fd82 | 73c3e3819f799fb8 | not run | 120 |
| C1 | block only when no cue names it | VTTParser (3) | base | 20b080ab7ae9c9f9 | 7b21238ac6d2fd82 | 96140426d2d5128e | not run | 122 |
SRT and ASS ids equal base in all of E3c, R1L, R1V, S1, D1, D2, C1; in2-83 0 differences, in2-89 42 PASS in each (113, 116, 120, 121, 122). R2 (r1 and r2) in E3c, S1 = a9741b30a77d6940; R1L 62f24ed00e75379b; R1V 28af31a3e470e4ec (113, 116, 121). Variants are single-change copies of E3c; none was combined with another (not run).

## 3. What a viewer loses, open risks
| opt | viewer still loses | open risks |
|---|---|---|
| N | all settings and regions: vertical, line, position, size, align, region (107 table) | nothing reported, nothing in the id; a settings-only edit keeps the id |
| E1 | nothing at load; the field reaches the presenter without an API change (read only, NOT_RUN) | touches the cue type used by all parsers (48 call sites, default argument kept them compiling); E1c changes every stored id |
| E2 | nothing at load; the presenter and consumer get only SubtitleCue, so they need a lookup or API change (read, NOT_RUN) | needs a .vtt branch in Track.load that does not exist; 3 compute call sites |
| E3a/b/c | everything above is still dropped, only reported as a finding (names per cue, and blocks in E3c) | E3a changes every id; names are hashed, values are not (align:start = align:end, 110); E3 does not give the viewer anything |
| E3c | same as E3b | order of REGION blocks moves the id (118); a cue that names a region gets two findings (113, 120) |
| R1L / R1V | same | R1L: adding a NOTE before a REGION changes the id (116); R1V: editing a region value changes the id even if no cue uses it (116); R1V anchor and scroll hashing is not shown by any row (1ns-154) |
| S1 | same | ids of files with two or more regions in non-sorted order differ from E3c (121); finding list stays in file order |
| D1 / D2 / C1 | same | D1: a used (R3) and an unused (R1) block share an id; D2: blocks invisible, R1 = R0; C1: id changes when a cue starts or stops naming a region (120, 122) |

## Notes
1. Cells marked "not run" and "other probe" are the only gaps; every other cell has a return behind it. The E2b probe (e2b.swift) builds its own cues, so its VTT ids are not comparable to the other rows.
2. The in2-100 expectation rows, the Swift 5 copy and the sidecar plan tests (in2-112, 115, 117, 119) do not depend on any option here.
3. The REGION line number appears in the E3c finding but is not hashed except in R1L.
