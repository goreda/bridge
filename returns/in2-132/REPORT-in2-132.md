# in2-132 REPORT: second read of the revised Mac run sheet 1ns-159. Bridge last read 10:45 UTC Dec 9 (tip 0aa3c499)
Reading only (NOT_RUN: no Mac, no product tree). Compared returns/1ns-159/RUNSHEET-1ns-159.md with returns/in2-128 (3 mismatches M1 to M3, 6 points P1 to P6 of its part (b)) and returns/1ns-153. Spot read of returns/1ns-141 (manifest) and returns/1ns-109 (capture plan) for the file count.

## (a) in2-128 items against 1ns-159
| item (in2-128) | fixed in 1ns-159? | where | what is left |
|---|---|---|---|
| M1 rows list omitted rows 3 and 4, wrongly had row 6 | yes | "Row coverage" paragraph under "What to send back" | settles 1, 2, 3, 4, 8, 10, 15 to 23; re-measures 1 and 6 (step 9); rows 5, 7, 9 to 14 named with reasons |
| M2 save layout and versions differ from in2-102 | yes, mostly | "Save layout (same as in2-102)" and environment.txt | macOS and Xcode go in environment.txt, as in2-102 asks. in2-102 says one file per step; 1ns-159 names one file per step per capture file (g017-stepN-...-<file>.txt) and a tgz only when sending. Small difference, stated, not a conflict |
| M3 step 1 unnumbered | yes | "## Step 1" heading, "run it first" | none |
| P1 no commands, how to capture unsaid | partly | "How to capture" paragraph | now says the capture method and how to drive open + seek(0) are product-tree decisions. Still no commands. The sheet states the gap instead of leaving it open. The file build still points at the 1ns-141 commands, with the recipe in outline (encoder, 44100 Hz stereo sine, one encode per file, -c copy remuxes) but not as commands |
| P2 step 9 log shape, classes and file set live in other returns | partly | step 9 text; "File set" paragraph | the log fields and the ID / H+n / DIFF classes are now in the sheet, with max abs diff in LSB and steady-state shift defined. Still by reference: map names (1ns-109 header), the file build commands (1ns-141) |
| P3 line map format unspecified | yes | "Line map" paragraph | format and an example line given |
| P4 undefined ID / H+n / DIFF, steady-state shift, LSB | yes | step 9, "Classification" | none |
| P5 private state (reinitCount, identity, currentInputDelay) | marked, not solved | "Private state (steps 4 and 7)" paragraph; notes under steps 4 and 7 | says it needs the product tree and depends on access level there; cannot be decided from the public snapshot |
| P6 seek scope said once at the end | yes | "Scope:" paragraph near the top | says seek(0) in every step |

## (b) In 1ns-153 and lost in 1ns-159
Nothing lost that I found. Checked kept: the PC/PD legend, steps 2 to 9 lines and cited line numbers (equal to 1ns-153 and 1ns-149), the first-differing-step STOP rule in step 2, m1Converter, the "does not replace" control, the ac3 and aac note, the no-audio rule, the "settles rows" lists per step.
Changed, not lost:
1. "the 1ns-141 ten files" is now "10-12 files": 1ns-141's manifest says 10 files, as built; 1ns-109 lists eac3 as optional (11 or 12). I did not check where "12" comes from; the plan allows more than 10, the manifest has 10.
2. "Confirm the capture lines exist at the cited numbers" became "Map names and lines onto the product tree before capturing", with the public snapshot 2ddfc14e named as the source of the numbers. Same intent; 1ns-153 did not name the snapshot.
3. The send-back list now includes environment.txt (new).

## Result
Of the 9 items: 6 fixed (M1, M2 with the small layout difference, M3, P3, P4, P6); 2 partly (P1 and P2 keep references to 1ns-141 and 1ns-109); 1 (P5) marked as a product-tree question, not solved. NOT_RUN: everything in the sheet; prerequisite a Mac and the product decoder.
