# 1ns-55 open v8 rows from 1ns-52 and 1ns-53 (checks and wording, no code change to the core). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 942d276 plus the round 19 mirror (public clone).
Files here, whole: none (inputs: returns/1ns-52/FIXES.md rows 8 and 9, returns/1ns-53/RT-RULE-REVIEW.md sites 39, 40, 41, and your own package hushu-v8-bridge-rev1.tgz sha256 dcaeececd910308c834a0332c476c3883b70781f2c16f4b94073193a81b9145f).
Item: Read and test only; edit docs in your package copy.
(a) FIXES row 8: the v8 README says it reproduces the oracle bench table exactly; pirniyakan e20 is -1.64 in the oracle table and -1.6 in the core csv. Make the README say which cells match exactly and which match to the printed precision, from the two files.
(b) FIXES row 9: core rows show 33-40% of one core against 15-19% for the Python chain on the same box. Add one README paragraph with both numbers, the box and what each measures; do not change a number.
(c) RT-RULE-REVIEW site 41: with hit_detect and transient_restore_hd in one chain, TR gets a reference that is not delayed by 2048 while the chain input to TR already is. Write a small test that builds that chain on a synthetic signal and reports whether (ref - out) is aligned (compare to the single-stage case). Report the result as EXECUTED; do not fix it.
(d) sites 39 and 40: write two small tests: pre_ms above 11.4 ms (does the bump start fall in samples already emitted), and block sizes that are not a multiple of 128 (does the detection list change with block size on the same signal). Report both as EXECUTED with the logs; do not fix.
Done = the edited README, the three test files, the logs, and a table of verdicts per site (CONFIRMED, NOT CONFIRMED, NOT_RUN with the prerequisite).
Command: g++ -std=c++17 -O2 on the unpacked package.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-55/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio, no held files, no credentials.
Return: returns/1ns-55/
