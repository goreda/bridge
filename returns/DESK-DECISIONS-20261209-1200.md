# Desk decision, in2-121 (H-0915), in2-122 (H-0916), in2-123 (H-0917), 1ns-156 (G1150). Decision only; goreda integrates.
Mirror: returns/in2-121, in2-122, in2-123, 1ns-156. 1ns-156 bytes and sha256 equal the page text (1,983 B e3b4cdf3...). The in2 returns give no archive sha on the page entries (returns/in2-123/DESK-NOTE.txt); SHA256SUMS by the desk: all OK. 1ns-152 and 1ns-155 have not returned yet.

| Row | Decision | Notes |
| --- | --- | --- |
| in2-121 (E3c with sorted region ids) | INTEGRATE as an options result, no pick (D5) | Sorting removes the order sensitivity (O2 = O1, O4 = O3). Files with at most one region keep their E3c ids; files with two or more regions in unsorted order change. Sorted by Swift String order, so r10 sorts before r2. Not re-run by the desk. |
| in2-122 (report a block only when no cue names it) | INTEGRATE as an options result, no pick (D5) | C1 gives one finding for a used region and keeps unused blocks visible; its cost is that the id changes when a cue starts or stops naming a region. Table covers E3c, block only, name only and C1 on R0, R1, R3, R5, R6, R7. Not re-run by the desk. |
| in2-123 (D5 decision sheet) | INTEGRATE as the D5 decision sheet for goreda, no pick | One page, every option N, E1a to E3c and variants: files touched, ids, what a viewer still loses, open risks; each cell cites its return. Ids are copied from the returns, only the files column was recounted. Never run for any row: Darwin, the presenter, a consumer, a real corpus. Checked by the 1ns lab next (card 1ns-157). Read for consistency by the desk against in2-107, 110, 113, 116, 120, 121, 122, no contradiction found; not re-run. |
| 1ns-156 (second reader in2-118, 119, 120) | INTEGRATE as a review | All id tables and the Swift 5 diff verify. Small notes: O3 and O4 put r2 at line 7, so under the line-hashing variant O1 versus O3 differs by line, not value; D1 ids for R1b, R1c, R2 are inferable, not stated. |

Cards: in2-124 (plan: decision sheet for D1 to D4, D6, D7), in2-125 (plan: landing order sheet), in2-126 (plan: what is blocked on a Mac); 1ns-157 (second reader in2-121, 122, 123). Open: in2 3 of 3, 1ns 3 of 3 (152, 155, 157). Not counted by C9.
Not run by the desk: Swift, macOS, PyAV, ffmpeg.
