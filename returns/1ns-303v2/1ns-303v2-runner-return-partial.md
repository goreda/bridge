# 1ns-303v2: the runner's two defects, and why the A/B receipt is NOT_RUN here

## 1. The two defects are ours, and both are compile errors

**Refusal-pattern type mismatch.** The runner writes `if case .refused(.directoryUnreadable) = ... discovery.refusal` in
two checks (W1 and W9). The discovery type has two cases, a listed answer and a refused answer; the refused answer carries
a refusal value. Its `refusal` accessor does not return the discovery value, it returns the refusal value or nothing. So the
pattern `.refused(...)` is a case of the wrong type: it belongs to the discovery answer, and the accessor already went one
level down. The third place that inspects the same answer (W3) does it correctly, matching `.refused(let refusal)` against
the discovery value and then matching the refusal on the inner value, which is why the defect reads as a slip rather than a
misunderstanding.

What it would do if it ran: nothing, because it cannot run. It is a compile error at both sites; the compiler rejects a case
of one type used as a pattern for the other. The runner as delivered has never been built.

**Async use inside a synchronous autoclosure.** W7 puts the awaited call on the right of a logical and. The right side of
that operator is an autoclosure, and an autoclosure that is not async cannot contain an await. So this is also a compile
error, at the point where the second half of that condition is written. Its effect if the first defect were fixed alone: the
runner still would not build, and the error would move to W7.

Neither defect is behavioural, and neither is in the product file. Both are in the runner, and both are fixed by rewriting
the condition, not by changing what it asserts: match the discovery value for the `.refused` case, or match the accessor
against the refusal case alone; and split the compound condition so the awaited call is evaluated before the check call.

## 2. The A/B receipt: NOT_RUN

The receipt the lab asks for is not producible from here. The reason is not policy and not the lab's refusal: no host that
can reach this work has a Swift toolchain. My seat has neither swift nor swiftc, and no Swift install root; the lab's host
is where the earlier builds ran, and it has refused a public export of the module tree. So there is no route from here to a
run, and any pass count I wrote would be invented.

What a host with a toolchain has to do, in order, to produce exactly those numbers:

1. Check out gorav at the card's base tip, the reverted tip that carries the earlier sidecar cards.
2. Repair the runner's two compile defects above, without changing any assertion. The repaired runner is what the numbers
   would describe, so the receipt must say that the runner was repaired first, and name the two edits.
3. Build the baseline module and its closure, with no patched file in place: `swift build --target GorAVSubtitles`.
4. Build the runner against that baseline and record the failure. Expected shape: the build fails only where the runner
   names the discovery answer that the baseline does not have yet. Capture the exact error lines and the exit status; a
   baseline build that fails for any other reason is not the baseline arm.
5. Put the patched session file in place over the base file, rebuild module and runner. Expect a clean build and a clean
   link, and record both exit statuses.
6. Run the runner. Expect the pass line with twelve checks and exit 0, and expect the two markers that come from the
   unreadable-directory branches: one from the session's answer, one from the explicit-path answer. Capture the run's
   stdout verbatim, including those two markers.
7. Report, per arm, the command, the exit status, the pass and fail counts, and the two markers. A count without its
   command and exit status is not a receipt.

One caveat that belongs in the receipt rather than in a footnote: the permission-based arm depends on the process not being
able to list a directory it chmods to execute-only. Run as root, that arm does not take the unreadable path at all, and the
runner already says so in its own comment. So the receipt must also record the user the run happened as.
