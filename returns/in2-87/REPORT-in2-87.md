# in2-87 report: worst shapes for the in2-83 sweep (returns/in2-83/after/SubtitleSchedule.swift)
Bridge last read: 01:58 UTC Dec 9 (tip 3b3b41bb). Swift 6.0.3, -O, -swift-version 6 and 5. Module = in2-83 after build (cmp-equal to the after file). Linux, 1 core, 1 GB RAM box. Darwin NOT_RUN.
Program: t87.swift (whole, in this archive). `t87 <shape> <n> <old|new> [issueLimit]`. "old" = verbatim copy of the old O(n^2) loop inside the program (not the before module); "new" = SubtitleSchedule(cues:) with the default cap 10000 unless a limit is given. Times are one run each, wall clock inside the program (Date), so small values (<0.01s) are coarse. Driver: run87.sh. Raw outputs: out/.

## Memory: how measured
getrusage(RUSAGE_SELF).ru_maxrss at the end of the run, inside the program (/usr/bin/time does not exist on this box). Runs under `ulimit -v 800000` (KB), so a run that needs more dies; it shows as OOM below (the process ends with "Illegal instruction", the Swift allocation-failure trap).
EXECUTED, all cues overlapping (allovl, every cue 0..100), out/mem-allovl*.txt:
| n | old peak RSS | new peak RSS (Swift 6 and 5) |
| 8000 | 799 MB, 31,996,000 issues (ran only with the limit lifted to 3 GB; at 800 MB virtual it crashes) | 17 MB, 10000 issues, truncated |
| 100000 | NOT completed: crashes at the 800 MB limit. NOT_RUN to the end. Computed, not measured: 4,999,950,000 issues x 24 bytes is about 120 GB | 23 MB, 10000 issues, truncated, 0.005s |
The 799 MB figure for old at 8000 is the process peak and sits near this box's RAM, so it may be inflated by array growth; read it as "about 0.8 GB".

## Times (EXECUTED), seconds at n = 10k / 40k / 100k
Shapes: zerolen = one long cue plus n-1 zero-length cues inside it. inverted = long cue plus inverted cues (end just before start, still after the long cue's start). invfail = long cue plus inverted cues ending before the long cue starts (predicate false, 0 pairs). nested = cue i is [i, 2n-i). nan = long cue plus NaN-start cues. alt = alternating long (1000 s) and short (0.5 s) cues. kNfail = N long cues overlapping each other, then n-N inverted cues ending far before (predicate false). kn2fail = n/2 long plus n/2 failing. late140fail = failing cues first in file, 140 long last. zerosame = long cue plus zero-length cues at the long cue's own start. allovl, disjoint as in in2-83.
shape | new 10k/40k/100k (Swift 6 | Swift 5) | old 10k/40k/100k (Swift 6 | Swift 5)
zerolen | 0.001s/0.003s/0.005s | 0.001s/0.003s/0.005s | 0.049s/0.874s/7.153s | 0.048s/0.897s/7.308s
inverted | 0.001s/0.003s/0.005s | 0.001s/0.003s/0.005s | 0.049s/0.916s/7.288s | 0.049s/0.884s/7.094s
invfail | 0.000s/0.002s/0.004s | 0.000s/0.002s/0.004s | 0.039s/0.742s/6.643s | 0.031s/0.704s/6.852s
nested | 0.001s/0.003s/0.005s | 0.001s/0.002s/0.005s | OOM/OOM/OOM | OOM/OOM/OOM
nan | 0.000s/0.001s/0.001s | 0.000s/0.001s/0.001s | 0.032s/0.725s/6.882s | 0.031s/0.706s/6.633s
alt | 0.001s/0.003s/0.005s | 0.001s/0.003s/0.005s | 0.204s/OOM/OOM | 0.203s/OOM/OOM
k140fail | 0.008s/0.031s/0.076s | 0.008s/0.031s/0.076s | 0.032s/0.682s/6.601s | 0.032s/0.683s/6.948s
k200fail | 0.004s/0.014s/0.034s | 0.004s/0.014s/0.035s | 0.032s/0.690s/6.950s | 0.032s/0.727s/6.772s
k1000fail | 0.002s/0.005s/0.010s | 0.002s/0.005s/0.010s | 0.043s/0.707s/6.783s | 0.042s/0.694s/6.569s
kn2fail | 0.001s/0.003s/0.005s | 0.001s/0.003s/0.005s | 0.399s/OOM/OOM | 0.386s/OOM/OOM
late140fail | 0.009s/0.034s/0.084s | 0.009s/0.034s/0.083s | 0.032s/0.706s/6.855s | 0.033s/0.698s/6.601s
zerosame | 0.000s/0.002s/0.004s | 0.000s/0.002s/0.004s | 0.031s/0.720s/6.946s | 0.031s/0.716s/6.803s
allovl | 0.001s/0.003s/0.005s | 0.001s/0.003s/0.005s | OOM/OOM/OOM | OOM/OOM/OOM
disjoint | 0.000s/0.001s/0.003s | 0.000s/0.001s/0.003s | 0.048s/0.895s/7.279s | 0.051s/0.944s/7.384s
OOM = old loop died on allocation under the 800 MB limit (output is O(n^2) issues). The 10 OOM cells are identical in Swift 6 and 5. Issue counts and truncated flags are identical between Swift 6 and 5, and wherever old finished, new reports min(old count, 10000) with truncated=yes above the cap (compared by eye on the issues= fields, not scripted).
In the new code, the output at the default cap is at most 10000 issues, so heavy-overlap shapes finish in about 0.005s at 100k.

## (c) Is any shape quadratic in the new code?
EXECUTED result: no shape I built is quadratic in n at the default cap. The in2-83 hypothesis (zero-length or inverted cues inside a long cue) is NOT confirmed: zerolen and inverted inside a long cue satisfy the predicate, so the cap stops them (0.005s at 100k). invfail, nan and zerosame cost one linear pass (0.001 to 0.004s).
What does cost more: candidates that start inside a long cue but fail the predicate (inverted cues ending before the long cue's start, or zero-length cues at its own start), scanned once per long cue that contains them. Those long cues contain a common start point, so they overlap each other, so they produce at least k(k-1)/2 real issues. That gives a bound of about m x sqrt(2 x issueLimit) candidate checks (m failing cues, k long cues). This is an ARGUMENT, not a proof, checked by the sweep below.
Sweep, n=100000, k1000fail, Swift 6 (out/limit-sweep-s6.txt): issueLimit 10000: 0.010s, 100000: 0.068s, 1000000: 0.550s (not truncated, 499,500 issues). k140fail (9730 issues, below cap): 0.076s. Peak RSS 22 to 47 MB.
So the cost grows with sqrt(issueLimit), and is linear in n for a fixed limit. Worst measured at the default cap: 0.084s (late140fail, 100k). A caller that passes a very large issueLimit and many overlapping cues pays for the output itself (O(issues)) in any implementation.
No diff proposal: nothing quadratic to fix. NOT applied, nothing changed.

## Limits
- One run per cell, 1 core box; values under 0.01s are coarse.
- Old OOM cells give no time for old; they show only that old cannot finish within 800 MB.
- Shapes are my inventions (INVENTED); real subtitle files rarely look like these.
- k-sweep covers k=140, 200, 1000, n/2 only; the sqrt bound is argued, not proven.
- Session code is not involved and not covered.
