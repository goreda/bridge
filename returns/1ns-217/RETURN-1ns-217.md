# 1ns-217 return: callerless triage table (read-only)

Deliverable: docs/gorav/callerless-triage.tsv (new file; docs/ exists on the bridge with TASKS.tsv, no triage directory convention found, so the card's named path is used). sha256 7360c9e9ef8ba45439faea23f7231103b7d97d8fdc8b26597d9667ba399f18a2. No product code touched, no branch, no push, no network writes.

Re-derivation (EXECUTED): REACH.md at bridge abb9d0d0 has 19 rows with an integrated sha on delivery branch mac-source-sync-20261103 (gor lane). Minus in2-26 and in2-27 (wired per block dia-20261207-2335): 17, the same ids as returns/1ns-200/TRIAGE-1ns-200.md. No count or id change to report.

EXECUTED (public bridge clone at abb9d0d0):
- All 17 module files located in the mirrored returns/in2-4..in2-39 (file names in the module_path cells).
- Symbol grep for every module across the three public gorav trees (snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a, snapshots/LATEST/gorav, src/gorav@4dbed5f4): 0 hits each; control symbols GorAVEmbeddedSession/SubtitleController/FFmpegSoftwareDecoder hit 38/25/78 files. SeekLegDriver itself is absent from the public trees (0), consistent with the desk contract being written against gorav main 32cac29.
- Desk-evidence greps for the three file:line caller claims in docs/run5-seek-contract.md: each exactly 1 match (pasted in VERIFICATION.txt).
- Secret scan and attribution guard on the tsv: 0 and 0 (pasted).

Desk records used (read, not re-verified): REACH.md rows; docs/run5-seek-contract.md (against gorav main 32cac29); desk decisions 20261207-1715, 20261207-1745, 20261207-1815, 20261210-0130, 20261210-0200, 20261210-0230; D3/D6/D9 = subtitle text / hls / audio-only per packets/dia-20261210-0100/1ns-200/TASK.md.

NOT_RUN, with prerequisites:
- Every caller claim about gorav main (base 3bfae06) and the delivery branch: prerequisite a clone of goreda/gorav main or the delivery branch (git ls-remote requests credentials; github returns 404). The public trees lag main, so 0-hit greps prove callerless only on those trees.
- All five drop-row superseding shas: git cat-file -t against the bridge clone returns "Not a valid object name" for all five (pasted); the shas are desk-recorded delivery-branch commits. Existence NOT_RUN, same prerequisite.
- in2-4 and in2-6 verbatim-fixture claims and their gor callers (Sensing.swift HeadTracker.OneEuro, Eyes.swift blink): held files under grain hold 338421ea, bodies not opened or grepped; prerequisite gor main clone after the hold lifts.
- in2-34's Wireframe.swift site: patch base is the Dec-6 packet copies, not a branch tip (desk note).

Disposition counts: 7 caller-row, 5 park, 5 drop. Reconciliation with the desk's "6 parked": the desk's T3 is the in2-39 seek half, which lives inside the in2-39 row (its full-row disposition is caller-row for the wire half).

Held files were not opened: Sensing.swift, Eyes.swift, PhotonGrain*, Tests/GrainReliability. Absence was not inferred from missing access anywhere above; each such cell says NOT_RUN with its prerequisite.
