# Desk decision, in2-131 (H-0926), in2-132 (H-0925), 1ns-160 (G1154). Decision only; goreda integrates.
Mirror: returns/in2-131, in2-132, 1ns-160. 1ns-160 bytes and sha256 equal the page text (2,878 B 12bbbe8b...). The in2 returns give no archive sha on the page entries (see each DESK-NOTE.txt); SHA256SUMS by the desk: all OK. 1ns-152 and 1ns-155 have not returned yet.

| Row | Decision | Notes |
| --- | --- | --- |
| in2-131 (M1 to M4 code vs public AppKit docs) | INTEGRATE as a review; REVISE in2-130 | No mismatch with the public docs for the APIs it could read; 7 items unverified (pages loaded as titles only). One real defect: the gorav presenter copy has no subtitleVideoRect, subtitleLayoutRefused or setSubtitlePosition, so M2 and M3 compile only against the archive copy; the gorav copy needs another probe. Not compiled by anyone. |
| in2-132 (second reader of 1ns-159) | INTEGRATE as a review | 6 of the 9 in2-128 items fixed, 2 partly (no commands for the file build and capture, by reference to 1ns-141 and 1ns-109), 1 (private decoder state) marked as a product-tree question. No decoder fix proposed. |
| 1ns-160 (second reader of in2-127, 129, 130) | INTEGRATE as a review; wording fixes only | All SUPERSEDED-in2-129 cells check. Defects: in2-127 row 1 cites the BOM drop at :213 (the reader says :214; the desk finds :213 in returns/in2-94/stack2/VTTParser.swift, so the line depends on which copy: unsettled), row 13 misreads the CR/LF replacement, in2-129 footer miscounts cells, in2-130 M5 cites the archive-copy line without naming the copy. in2-130 M0 NOT_RUN there (no Swift), ids agree with in2-123. |

Cards: in2-133 (reissue in2-130 with the in2-131 defect and the M5 copy name), in2-134 (fix the wording defects in in2-127 and the in2-129 footer; settle the BOM line per copy); 1ns-161 (read the 7 unverified AppKit items of in2-131 on other public pages). Open: in2 2 of 3 (the third slot is empty at 14:12: no queue row fits, no invented counted row), 1ns 3 of 3 (152, 155, 161).
Not run by the desk: Swift, macOS, PyAV, ffmpeg.
