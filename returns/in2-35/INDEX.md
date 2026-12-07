# in2-35 index: in2 returns still missing from the bridge by bytes, tip fede8b5c, read 2026-12-07 14:12 UTC

Method: sha256 of every file in each already-sent archive (/tmp/work/<row>-return.tar.gz, bytes unchanged, no rerun) against every file under returns/ at the tip (build.py from in2-29 r2, rerun).
Result: 39 of 44 in2 return archives are fully on the bridge by bytes. in2-4, 5, 6, 7, 8, 9, 10..17, 1-r3, 2-v2, P1-r2, P2-r2 and the partly mirrored rows are now complete (desk round 9, DESK-DECISIONS-20261207-1715). No whole-file folder is needed for them.
The 5 not on the bridge are the newest returns, sent to the parent for publication, not older gaps:

| row | on bridge / files | missing by bytes |
|---|---|---|
| in2-30 | 4/8 | README.md;TEST-LOG.txt;WireLogCollector.swift;main.swift |
| in2-31 | 2/6 | README.md;StampQuads.swift;TEST-LOG.txt;main.swift |
| in2-32 | 1/7 | in2-32/ExactElapsed.swift;in2-32/README.md;in2-32/SHA256SUMS;in2-32/SeekLandingStateMachine.swift;in2-32/TEST-LOG.txt;in2-32/main.swift |
| in2-33 | 0/5 | in2-33/README.md;in2-33/SHA256SUMS;in2-33/TEST-LOG.txt;in2-33/Wire90Frames.swift;in2-33/main.swift |
| in2-34 | 1/7 | in2-34/FaceHoldMachine.swift;in2-34/FaceHoldMachineR1Reference.swift;in2-34/README.md;in2-34/SHA256SUMS;in2-34/TEST-LOG.txt;in2-34/main.swift |

These are in the archives already sent: /tmp/work/in2-30..34-return.tar.gz (whole files, sha256s inside each SHA256SUMS or README).
The unchanged input copies inside them (FaceHold, HandInputChoice, EyeRectResolver, FaceHoldMachine in2-30; WireGlyphRun, WireStroker in2-31; SeekTagAdapter in2-32) already match bridge bytes.
