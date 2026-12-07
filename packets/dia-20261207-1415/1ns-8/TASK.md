# 1ns-8 corrected evidence cells for the LEDGER rows found by 1ns-4. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: snapshots/LATEST/gorav (manifest commit 07091c9c); main is not readable.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Your return 1ns-4 listed 26 rows with missing evidence and 9 with a type-name mismatch. Write a patch file (TSV: row id, old evidence cell, proposed evidence cell) that fixes only what the snapshot supports: wrong type names (EmbeddedSession -> GorAVEmbeddedSession, SubtitleSidecarSession.select), symbol-versus-file names (WindowModePlan). Rows whose target is only missing from the snapshot stay unchanged with a note 'check on main'. Do not touch state values.
Done = the TSV with one line per touched row, a line count, and the untouched rows listed with the reason.
Command: no code run; report as returns/1ns-8/LEDGER-PATCH.tsv and a short README.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-8/
