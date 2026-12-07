# 1ns-17 M1A-REVIEW: returns/1ns-12 patch against the M1a plan text

Lab: 1ns. Row 1ns-17 (packets/dia-20261207-1415/1ns-17/TASK.md). Read-only. No code compiled or run.
Bridge HEAD read: 6ecd8344c66c2a72173c763c6afc61f53d799a8b.
Inputs read: returns/1ns-12/M1A-PATCH.diff (75 lines), returns/1ns-12/README.md, returns/1ns-6/M1A-PLACEMENT.md, returns/DESK-DECISIONS-20261207-1600.md, packets/dia-20261207-1415/{1ns-17,in2-15,in2-19}/TASK.md. No hold file opened.
Labels: READ-ONLY = read from the files above. NOT_COMPILED = needs macOS AppKit/Metal, Linux Swift 6.0.3 cannot build these files. MOCKED = none used. EXECUTED on Linux = none in this row.
Limit: the in2-15 GorAVLogLines.swift bytes are not on the bridge (no copy under returns/). The in2-15 side below comes only from the in2-15 and in2-19 task text (nil reason prints "none", nearest-rank p95, empty window prints no line). Exact in2-15 output strings were not seen.

## Text the plan wants (from the packet; these are templates, not final strings)
1. `[gorav] open`
2. `[gorav] decode vt zero-copy=<yes/no> reason`
3. `[gorav] present p95=<ms> over 10 s`

## Differences table (READ-ONLY, NOT_COMPILED)
| Line | Wanted text | Patch text | Difference |
| --- | --- | --- | --- |
| open | `[gorav] open` | `[gorav] open path=<basename>` (GorAVEmbeddedSession.swift, after `onEvent?(.opened)`, `(path as NSString).lastPathComponent`) | Adds ` path=<basename>`. Plan has no field. Key=value with `=`, no quotes: a name with spaces runs into the line. Basename comes from the `path` parameter, not `openedPath`. Remote open (`open(url:)`, line 884 twin) not covered, so URL and torrent opens print nothing. Printed after the `.opened` event fires, so any handler output comes first. |
| decode | `[gorav] decode vt zero-copy=<yes/no> reason` | `[gorav] decode vt zero-copy=yes\|no reason=<token or ->` | Adds `reason=` key where the plan has a bare reason slot. Separator: single spaces, key=value, same as the plan for zero-copy. Placeholder for nil reason is `-`; in2-15 prints `none`. yes/no spelling matches the plan. When zero-copy=yes the reason is normally nil, so the common good line ends `reason=-`. Printed once per ShellFrameSource at the first pulled frame, not per open and not per frame. A later VT fallback mid-stream is never logged. The block is pasted at both pull sites (enveloped and legacy), gated by one private Bool. |
| present | `[gorav] present p95=<ms> over 10 s` | `[gorav] present p95=<%.2f> ms over 10 s` | Adds a unit word ` ms` after the number. The plan's `<ms>` is ambiguous (placeholder name or unit); the patch reads it as a placeholder and also prints the unit. Two decimals fixed. Everything else matches the plan text. |

## Other differences that change the printed value or when it prints
| Topic | Patch behaviour | Note |
| --- | --- | --- |
| Percentile rule | index `min(n-1, Int(Double(n)*0.95))`, i.e. floor(0.95 n) clamped | in2-15 states nearest-rank, index ceil(0.95 n)-1. They agree for n=1 and n=10 but differ whenever 0.95 n is a whole number, for example n=20 (patch index 19, nearest-rank 18) and n=100 (patch index 95, nearest-rank 94). The patch returns the next larger sample there. Whether Double(100)*0.95 is exactly 95.0 is not checked (NOT_RUN); if it rounds slightly under, it would match nearest-rank at that n. |
| "present" meaning | `(commitEnd - encodeEnd) * 1000` | Lab's assumption (README). Placement file said presentIssued-based stamps exist. Owner picks the definition. |
| Window | rows with `t0 >= now-10` read every 10th 1 Hz tick | Ticks come every 1 s plus loop time, so the gap is slightly over 10 s and the window slightly under what elapsed. Rows are chosen by start time `t0`, not commit time. Not a true rolling window. |
| Empty window | prints nothing when zero rows | Same as in2-15 rule. |
| Non-finite samples | not filtered | in2-15 drops them. Patch only drops nil encodeEnd/commitEnd. NaN in a sort is undefined order. |
| Logger | bare `print` to stdout | Same family as the existing `gorav play...` prints. No logger exists in these files. |

## Does the open line leak anything beyond the file name?
- By construction no directory is printed: `lastPathComponent` of the local path (READ-ONLY, NOT_COMPILED).
- The file name itself is user content: it often holds a title, release group, year, or a person's name, and the line goes to stdout, which a user may paste into a bug report. That is a leak of the name only, which is what the plan allows, but the owner has not said that the name is acceptable (desk decision lists it as an owner call).
- Edge cases not tested: empty path prints `path=`; trailing slash gives the last directory name; a path of only slashes gives `/` under NSString. The in2-19 pure basename helper (row in2-19) covers these by fixture, but this patch does not use it.
- Nothing else is printed: no size, hash, codec, duration, user name, or volume.
- Remote opens print nothing, so no URL leaks, but also no open line.

## What the present line does outside GORAV_D8_PROBES builds
- The print is inside `#if GORAV_D8_PROBES`, so it is compiled out. Nothing is printed, no D8Probes call, no String(format:), no sorting.
- Still compiled in: `var presentTick = 0` and `presentTick += 1` each second in the existing heartbeat Task. No output and no control-flow change. Compiler may warn the variable is written but never read (NOT_COMPILED, unverified).
- README: no Package.swift define for GORAV_D8_PROBES in the snapshot, so in a normal build this line never appears. The plan's third line is therefore absent from non-probe builds unless the owner turns the flag on or accepts a non-probe series (MetalPresenter.swift:361 per 1ns-6, not done).
- In probe builds: D8Probes rows are never pruned, and `snapshot()` sorts all rows every 10 s, so cost grows with run length.

## Owner decisions list
1. Open line: print the basename (owner call), print nothing but `[gorav] open`, or something else. Add a `path=` key or not.
2. Open line for remote/prepared opens: add the twin at line 884 or leave uncovered.
3. Nil-reason placeholder: `-` (patch) or `none` (in2-15 default; in2-19 makes it one parameter). Goreda picks.
4. Key=value form for decode: keep `reason=` or print the bare token as the plan text reads.
5. Present unit: print ` ms` or only the number.
6. Present definition: encodeEnd to commitEnd, presentIssued to commitEnd, or t0 to commitEnd.
7. Percentile rule: nearest-rank (in2-15) or floor index (patch). Pick one for both.
8. Present in non-probe builds: accept that it prints only with GORAV_D8_PROBES, define the flag in the build, or add an always-on timestamp series at MetalPresenter.swift:361.
9. Decode line: first frame only (patch) or also on a later fallback.
10. Rebase: patch was made on snapshot source_commit 07091c9c, not main 48ebddc. Context lines need a recheck on 48ebddc, and the patch needs a real compile on the Mac (goreda).
11. Whether to use the in2-15/in2-19 formatters instead of inline strings, which would settle items 3, 4, 5 and 7 in one place and give a single tested source of text.

## Status
Done: the table, leak answer, non-probe behaviour, owner decisions. Not done and not possible here: compile, run, check of in2-15 exact strings (bytes absent from the bridge), check of the patch on 48ebddc.
