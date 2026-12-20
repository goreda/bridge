# fence-refusal-aborts

Project: gor. Kind: measure.

One claim: `GenerationFence.init()` cannot refuse. `TimingLedger.swift:312` declares `public init() {` with no `throws`, and
`:315-317` guards the two C-owned atomic cells with an `else` whose only statement is `fatalError` at `:316`, so a refused
allocation is a process abort and no caller can see it coming or handle it. The class's own comment at `:313-314` says the
choice was deliberate ("at bring-up the only honest failure is a loud one"), which is why the card asks for the refusal path
and not for a fix to a typo.

| what | value |
| --- | --- |
| the constructor | `:312` `public init() {` |
| the refusal site | `:316` `fatalError("GenerationFence: C atomic cell allocation refused")` |
| fallback assignments inside the refusal | 0 (lines `:316-317`) |
| `init` declarations in this file carrying `throws` | 0 |
| `fatalError` sites in the 146-file snapshot at `4b651d8d` | 1 |

The question: what should a caller of `GenerationFence()` get when the cell allocation is refused, and does the shipped
answer (an abort) survive the product path that constructs it?

## What this card does not say

It does not say the abort is wrong in a bring-up harness: `:313-314` argues the opposite for bring-up. It does not claim any
caller is currently broken, and it does not measure whether the allocation can fail in practice. It reports that the refusal
has exactly one answer, that the answer ends the process, and that the signature gives a caller no way to ask first.

The scan is desk-run over the 146-file snapshot at `4b651d8d` and ships as `files/slices/scan.tsv`; the file ships whole.
Reverse arms named in `files/arms.tsv`: `arm1` makes the constructor throwing and throws at the refusal, `arm2` replaces the
abort with a fallback assignment.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
