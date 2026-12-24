# cand-1ns-012 killed: the premise is false at the base it names

Measured 2026-12-24 06:07 +03 by the desk, against `vendored:gor@bea7bd8d` (the tree the product builds), on
`Sources/GorAVSubtitles/ASSParser.swift`.

The miner's gap is "absence is indistinguishable from failure" at `:341`, the `parseFontSize` guard. The premise a card
would need is that a value which fails that guard is then answered with a plausible default. It is not:

- `:341` returns nil for a malformed fontsize, and the only caller, `:320`, turns that nil into a recorded refusal:
  `guard let size = parseFontSize(values[si]) else { return .skipped(reason: "bad fontsize") }`.
- A style whose fontsize is absent or malformed is therefore skipped with a reason the caller carries, not defaulted.

So there is no behaviour change to ask for, and a card cut on this line would be a card with no product gap. The line is
left in the pool as judged; nothing is cut from it.

What a real candidate in this file would need: a value that fails a parse and is then *used* as though it had passed, or a
refusal whose reason cannot be told apart from another refusal at the caller. Neither is at `:341`.
