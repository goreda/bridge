// GorAVLogLines.swift (in2-15, M1a; in2-19 r2: placeholder parameter and basename helper). Pure, Foundation only. No logger, no
// AppKit, no gorav types. Three one-line formatters plus a rolling 10 s p95
// window. Placement of the three lines: returns/1ns-6/M1A-PLACEMENT.md.
//
// Lines:
//   [gorav] open [<basename>]
//   [gorav] decode vt zero-copy=<yes|no> reason=<token|none>
//   [gorav] present p95=<ms> over 10 s
//
// p95 rule: NEAREST-RANK on the samples inside the window. Sort ascending,
// n samples, rank = ceil(0.95 * n) computed in integers as (95 * n + 99) / 100,
// value = sorted[rank - 1]. n = 1 gives that sample; n = 10 gives the maximum;
// n = 100 gives the 95th smallest. No interpolation.
//
// Window rule: a sample is in the window when  now - 10 < timestamp <= now
// (seconds). A sample whose age is EXACTLY 10 s is expired (excluded); age
// 9.999 s is still in. A sample stamped after `now` is not counted at that
// query (and is not pruned, so a later query counts it).
//
// Units: timestamps and durations are seconds (Double). The line prints
// milliseconds with one decimal.
//
// Dropped samples: non-finite timestamp, non-finite duration, and (my call,
// the packet named only non-finite) a negative duration.
