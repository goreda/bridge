# The two re-cut markers that could not live inside their packets (2026-12-23)

`packets/dia-20261223-0557/implement-lease-acquire-refusal-names-its-reason` was replaced by
`packets/dia-20261223-0642/implement-lease-acquire-refusal-names-its-reason`, and
`packets/dia-20261223-0602/implement-scale-refusal-names-which-bound` by
`packets/dia-20261223-0643/implement-scale-refusal-names-which-bound`. Both older directories stay as the record of what
was sent, and neither carries a `SUPERSEDED.md` inside it: a marker was written for each, the pre-cut gate refused
both, and the refusal is the reason this note exists instead. The gate printed `UNLISTED SUPERSEDED.md` and then
`PACKET_MANIFEST_FAIL packets/dia-20261223-0557/... bad=1 rows=12` (and the same for 0602), because a packet's
identity is its `MANIFEST.tsv` - a file added inside a packet directory is not a marker beside the packet, it is a
change to the packet, and the manifest no longer names every file the directory carries. The gate was right and was
not edited; the replacement is recorded here, once, for both.
