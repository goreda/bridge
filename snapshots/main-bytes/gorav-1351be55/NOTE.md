# gorav main-bytes snapshot at 1351be55, seam-scoped

Refreshed 2026-12-11 03:40 +03 because `AspectFit.fit` changed signature on gorav main: it returned `AspectFit` behind a `precondition` on four positive dimensions, and it now returns `Result<AspectFit, AspectFitRefusal>` with a typed refusal naming the field (drawable width, drawable height, frame width, frame height) and the value it received. A card cut against the old shape would not compile, so the desk refreshes before cutting on this seam rather than patching after.

Scope, stated so nobody reads it as a full snapshot: six files, every file in the tree at this ref that mentions `AspectFit` (`FILES.tsv` carries each path, byte count and sha256). The rest of the desk's main-bytes material remains `snapshots/main-bytes/gorav-0c01c0c7/`, which is four merges behind this ref. A card on any other seam still reads 0c01c0c7 and says so.

What moved, measured against 0c01c0c7:

| File | 0c01c0c7 bytes | 1351be55 bytes | sha256 at 1351be55 |
| --- | --- | --- | --- |
| `Sources/GorAVMetalPresenter/core/AspectFit.swift` | 2,437 | 3,552 | `ab801e88906ef010ed3b92cf7e3603a012a2076e8f869edfa37c9023d005f467` |
| `Sources/GorAVMetalPresenter/cli/MetalCheck.swift` | 33,604 | 33,751 | `3b70c50dd72e9be0be2e3e0ed96506e3e4c8f59f00be7c69edab82decc0598f3` |

The one call site in this tree is `MetalCheck.swift:371`, now `guard case .success(let fit) = AspectFit.fit(...) else { fail("C", "aspect fit refused ...") }`. No other file in the tree calls `fit(`.

No open card sits on this seam. The only `AspectFit.fit(` in a card-shaped packet is `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/`, which is a mirror of a delivered tree, not a card. Cards 1ns-247, 1ns-248 and 1ns-249 carry `HostTransform.swift`, which names `AspectFit.scaleX/scaleY` in a doc comment and calls nothing, so they are unaffected by the signature move.
