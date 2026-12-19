# Desk record: the two stamps a placed row carries, and why they differ

Bridge desk, 2026-12-19 18:12 (+03). One row of `docs/CROUPIER.tsv` carries two times that are about 90 seconds
apart, and they are not a mismatch. Recorded once here so no future reader has to work it out from the numbers.

| stamp | what it is | where it comes from |
| --- | --- | --- |
| `cut_ts` | the row's identity: the time the card was cut | the row itself, with `post_sha256` beside it |
| `placed_at` | when the bytes landed on `origin/main` | the landing commit's own time, carried in the same row |
| packet commit | the commit that carries the packet | the same row |

Worked example, `in2-7-r2`: `cut_ts 2026-12-19T18:10:00+0300`, `post_sha256 5ad2f2b8` (the packet MANIFEST),
`placed_at 18:08:28`, packet commit `6779ad00`, croupier row commit `679d192b`.

The cut time is the identity because it is what the row is keyed by; the placed time is later evidence about the
same row and can sit either side of it, since a cut is written before the patch is applied. Read the pair as
"cut at 18:10, landed at 18:08:28" and nothing follows from the order beyond that.

What to quote to a lab: `cut_ts` and `post_sha256`, because that pair names the row. What to quote as "placed":
`placed_at` with the packet commit. Neither is a correction of the other and neither is re-derived here.
