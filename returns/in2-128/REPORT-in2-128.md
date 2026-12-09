# in2-128 REPORT: second read of the Mac run sheet 1ns-153. Bridge last read 09:44 UTC Dec 9 (tip 776c52a8)
Reading only, nothing run (NOT_RUN: no Mac, no product tree, no product decoder). Compared returns/1ns-153/RUNSHEET-1ns-153.md with returns/in2-102/CHECKLIST-in2-102.md (M1 to M6), returns/in2-126 and returns/1ns-149 (the other statement of the same steps).

## (a) Against in2-102 M1 to M6
The two sheets cover different work. in2-102 M1 to M6 are the subtitle and presenter checks (AppKit cellSize, MetalPresenterView, setSubtitlePosition, the hunk, the shell with a .vtt, the Darwin build). 1ns-153 is G-017 audio runbook steps 2 to 9 (FFmpegSoftwareAudioDecoder, L3SampleConvert). No step name, command or expected output of 1ns-153 matches an M-step, and none should: in2-126 lists them as separate items (10 and 11, "separate runbook", needs the product decoder or tree). Nothing from M1 to M6 is missing from 1ns-153, and nothing from 1ns-153 is missing from in2-102, because the scopes do not overlap. The only shared item is a Mac with Xcode.
Against 1ns-149 (same steps, step list 1 to 9): the step numbers, capture points (P1, P5, P6, P2, P3, P4, P7) and every cited line (FAD:843, 872, 585, 592-593, 513-515, 557, 859, 598, 617-622, 629, 693, 792-794, 670-671, 746-750, 705-740, 822-830; L3SC:29, 44, 104-111) match 1ns-153 one to one. Their agreement is only between the two texts; the lines were not checked against a product tree (NOT_RUN: needs the tree).

## Mismatches
1. Rows list at the end of 1ns-153 ("settled rows 1, 2, 6, 8, 10, 15-23") does not match its own steps. Step 5 settles rows 1, 3, 4, 22, but the end list leaves out rows 3 and 4. It includes row 6, which only step 9 re-measures ("re-measures rows 1, 6"). Rows 9 to 14 are not named anywhere. Steps 2 to 4 and 6 name 8, 10, 16, 17, 21, 18, 19, 2, 20, 15 and step 9 names 23, so 15-23 are covered.
2. Save-location and note rules differ. in2-102 says: one plain-text file per step under returns-from-mac/ and note the macOS and Xcode versions. 1ns-153 says one tgz with g017-*.txt files and does not ask for the macOS, Xcode or FFmpeg build details (step 1 asks for FFmpeg versions only). Not wrong, but a person running both sheets gets two layouts.
3. Step 1 sits in "Before any step" and is not a numbered step, while 1ns-149 and in2-126 count it as step 1. Same content, different structure.

## (b) Steps a person on a Mac could not follow as written
1. No step has a command. Every [PD] line says "capture" but not how: nothing says where to add logging or a hook in the product decoder, or how to run "open + seek(0)". The file set is "rebuilt with the 1ns-141 commands" and the 10 files, which are in another return, not on this sheet.
2. "map names per 1ns-109 header" and "the in2-73 log shape (1ns-109 (d))" (step 9) point to other returns. The shape is not in the sheet, so step 9 cannot be followed from it alone.
3. "Confirm the capture lines exist at the cited numbers" needs the product source in front of the person; if the lines moved, g017-linemap.txt is the only guidance, with no format given.
4. Step 9's "classification ID / H+n / DIFF" has no definition in the sheet; "steady-state shift" and "max abs diff LSB" likewise.
5. Step 4 and step 7 ask for "instance identity" and "reinitCount" values; reading them needs access to private state of the decoder. Whether that is possible without a patch is not said (the card says no decoder fix is proposed).
6. "Seeks to t > 0 stay out of scope" is stated once at the end; the per-step captures say "seek(0)" in step 2 only.

Result: not "no mismatch": 3 mismatches in (a), 6 points in (b). No file or step was changed. NOT_RUN: everything above needs a Mac and the product decoder.
