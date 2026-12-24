# cand-1ns-419 killed: the failure is answered, not discarded

Measured 2026-12-24 06:11 +03 by the desk, against `vendored:gor@bea7bd8d` (the tree the product builds), on
`Sources/GorAVSubtitles/SubtitleAutoLoad.swift:111`.

The miner's seam is `discarded-throw` on the line `guard let entries = try? FileManager.default.contentsOfDirectory(atPath: listDir) else {`.
The failure is not discarded: the next line answers it as a typed refusal,
`return .refused(.directoryUnreadable(listDir))` (`:112`), and the type carries the directory it could not list. A caller
is told which directory failed to list, which is the opposite of the seam this candidate claims.

The miner fired because its pattern was `\btry\?` alone. That is fixed in `docs/feed/feed.py` the same day: a
`discarded-throw` line is skipped when the failure is answered as a typed refusal, `?? .refused`, `?? .failure`,
`.failure(` or a `throw` in the four lines from the seam. This candidate stays in the pool as judged; nothing is cut
from it.
