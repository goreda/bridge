# in2-P1r2 pip geometry CameraPipLayout, revision 2 (changes from the 1ns audit of H-0760). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Whole file CameraPipLayout.swift (your P1 return) is attached. Desk decision: revise. Changes: (1) delete import Foundation (line 20); the target imports AppKit and QuartzCore only. (2) clamp maxH and the safeArea fullscreen height to at least 0 (lines 40 and 62). (3) test.log must carry one line per check. Keep the pasted-in form: the file must compile where PipLayer.swift lives.
Done = the three changes, EXECUTED log with per-check lines.
Command: swiftc CameraPipLayout.swift main.swift && ./a.out, print per-check lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-P1r2/
