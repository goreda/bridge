# 1ns-64 why does hit_detect miss one hit at 88200 Hz (diagnosis only, follow-up of returns/1ns-62). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 57efb6b (public clone).
Files here, whole: none (inputs: returns/1ns-62/REPORT-1ns-62.md, returns/1ns-62/measurement/signal_58_sr.hpp, probe_pre_ms_sr.cpp, sr88200_hits.csv, and your own package hushu-v8-bridge-rev7.tgz sha256 41362d4f21ee8607e4c7aa2fa36cf72d5a9d91f40d5b6e684cc4874881759f7a).
Item: Your 1ns-62 report says that on the ghost class at 88200 Hz one hit (hit 6, onset 441784) is never detected at any pre_ms or block, while the same signal gives 8 of 8 at 44100 and 96000 Hz. The desk read sr88200_cells.csv: 28 cells undetected, all ghost.
(a) Reproduce with hit_detect alone (no transient_restore_hd), on rev7, at 88200 Hz, blocks 128, 441, 1024, 8192. Then try 82000, 84000, 90000, 92000 and 96000 Hz and 44100, 48000 with the same signal scaling. Table: rates where the hit is lost.
(b) Find the cause from the source with file:line: which gate rejects the frame at the hit (the adaptive threshold from the TrailQ median and IQR, the 25 ms minimum gap in samples, the 2 s window length, the burn-in, or a sample-rate constant that is truncated). Print the statistic and the threshold at the missed hit and at a detected neighbour.
(c) Say whether the cause is the signal (a hit placed near the min-gap or burn-in edge at this rate, so a legitimate non-detection) or the detector (a rate-dependent constant). Give the smallest fix you would propose as text only. No src/ change.
Done = REPORT-1ns-64.md with the tables, the harness source, the CSV, the executed log. Linux g++ -std=c++17 -O2. Swift and macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-64/ plus the executed log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio files, no held files, no credentials.
Return: returns/1ns-64/
