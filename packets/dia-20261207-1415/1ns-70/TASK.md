# 1ns-70 header-contract audit of hushu v8 rev9: each documented promise against a test (read-heavy second reader). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 83d9510 (public clone).
Files here, whole: none (inputs: your own package hushu-v8-bridge-rev9.tgz sha256 5d5908b28ddb758a749e05541556d74a0a737cf5bb3f1ee038cc91d62cf69497; the desk copy rev9-desk1 differs only in one comment line of the wrapper).
Item: include/hushu/hushu.h, README.md and wrappers/gorav/hushu_gorav.hpp make promises (return codes -1, -2 and -3, block limits 32 and 8192, no allocation after create, no lock, thread rules for hushu_chain_detections, delay_frames, offline versus live, the 4096 detection cap, create returns null, pre_ms limits). The package has 12 ctest cases.
(a) Table: one row per promise in those three files (quote the sentence, file:line), the test that covers it (name and line) or NONE, and for each NONE row a one-line probe that you run and its result (EXECUTED).
(b) Contradictions: any sentence that no longer matches the code after rev6 to rev9 (for example the 8192 limit text next to the sample-rate formula in maxBlockFrames, the "block below the hop" wording, README numbers). List them with the line and the correct value.
(c) Do not edit anything. Text only: the smallest list of header and README edits that would make the promises true.
Done = REPORT-1ns-70.md, probe sources, executed log. Linux g++ -std=c++17 -O2. Swift and macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-70/ plus the executed log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio files, no held files, no credentials.
Return: returns/1ns-70/
