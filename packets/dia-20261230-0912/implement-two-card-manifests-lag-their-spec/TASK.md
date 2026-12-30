# implement-two-card-manifests-lag-their-spec - two card manifests describe bytes that are not on disk

Block dia-20261230-0912, cut by the croupier on 2026-12-30 at 09:12 +03; card
`implement-two-card-manifests-lag-their-spec`. Module: bridge. Size S1. integrator: desk
target file: `packets/dia-20261220-0523/cards/gorav-playbackcore-blob/MANIFEST.tsv` and
`packets/dia-20261220-0523/cards/middots-main-sha-ref-binding/MANIFEST.tsv`
target tree: bridge
toolchain: python3 (standard library) and sha256sum; no product toolchain and no product tree
result line: `CARD_MANIFEST_OK cards=2 rows=11 mismatch=0`
runnable: yes - both card directories and their eleven files are in this tree at tip `405b45148`; the run
reads them and needs nothing outside the repository

**The one sentence this card exists for.** A card's `MANIFEST.tsv` is the only record of what that card's own
bytes are, and in these two directories it names bytes that are not there. The rows describe the files as they
were before `322fbd45d` (2026-12-26 09:09:54, "236 product blob identities substituted out of 90 public packet
files, 64 packets"), and nothing regenerated them afterwards.

## Measured at the cut, at bridge tip 405b45148

`packets/dia-20261220-0523/cards/gorav-playbackcore-blob` - the manifest carries five rows, two of them stale:

| path | manifest says | the file on disk |
| --- | --- | --- |
| `SPEC.md` | 1,246 B, `f72e804238b818526104309e785a189117ebd1c58c717b7dff0e8623d26038a7` | 1,226 B, `df1505f99823c55ffab2a1df16b7cf198a8c62a32a55b7a65cdb2c7358b274d1` |
| `files/pins.tsv` | 138 B, `8a1aecd539188524173ac9e072cec4dc5192b622ef375d6fa5bd6bc1043f235c` | 112 B, `14be25378701809cb11b25ac1be7c89d0ef0645ccede1181821e95ca1f92ce86` |
| `files/check-gorav-playbackcore-blob.py` | 970 B, `55c2d74ddbc2539e781a4e5c992785887b6a1e35e869bd436ed42cc2448fa574` | same |
| `files/check-pins.py` | 1,211 B, `d789ff1f350e39da586a495ee09489637549b8742904ea7fa569f9040e467e9b` | same |
| `run.sh` | 1,629 B, `a20e9f14f80743a12b94285f2ef8d314ada506620af27fb3d0d30042d6fef9db` | same |

`packets/dia-20261220-0523/cards/middots-main-sha-ref-binding` - the manifest carries five rows, two stale and
one file missing from it entirely:

| path | manifest says | the file on disk |
| --- | --- | --- |
| `SPEC.md` | 1,243 B, `d377bb041bdfc5a6fd6ff42ed4a3f7063ab92a877db77bc028058368ceb4d730` | 1,223 B, `0b8b4146b10440a97d7aa61336ffd88ceb37d233e5f848ddf0f0a0aa1ade7c8e` |
| `files/pins.tsv` | 138 B, `12e8516516de68b99881a3f1857fef78e8e450e3bac3de57a306797aea0b026d` | 112 B, `c765746fa5b06fe154a06e32309672b4bd5c7f372602e339a3371c3efc5806ca` |
| `LEDGER-NOTE.md` | no row at all | 190 B, `928c4496597ee0ea9abc3eaa7b83ea7af675767c8c0f4427166a498f4195c25c` |
| `files/check-middots-two-digests.py` | 1,069 B, `94725df372c691999908f85cba01846339e6851aa1840b5f3c654c5bf38fbd2e` | same |
| `files/check-pins.py` | 1,211 B, `d789ff1f350e39da586a495ee09489637549b8742904ea7fa569f9040e467e9b` | same |
| `run.sh` | 1,582 B, `7e5f085a62b650a96689afb8e6f15415eb95fb67cb9cca87da445418a130d6ea` | same |

The three unchanged rows are the ones `322fbd45d` did not touch; the stale rows are the ones it did. So the
manifest lag is one commit's worth of edits that were made to the files and never to the record beside them.

## How they were found, and why nothing caught them before

The tree sweep of 2026-12-30T07:08 counted four directories under `packets/` as `not_a_packet`, 13 lines, and
two of those lines are these two directories. The sweep named them and did not judge them; this card is that
judgment. `tools/check-packet-manifest.py` did not catch them either, because it takes a packet's manifest at
the packet root, and a card nested under a packet's `cards/` directory is not a scope it reads.

## What the card asks for

1. Both manifests are regenerated from the bytes in their own directories, one row per file, with a header the
   packet-manifest check accepts. The files are not edited; only the record of them is.
2. The lag is refused in the push that causes it, not found by a later sweep: a directory that carries
   `MANIFEST.tsv` together with `TASK.md` or `SPEC.md` under `packets/*/cards/*/` becomes a scope of
   `tools/check-packet-manifest.py`, so a stale row is red at prepush.

## Acceptance

`bash run.sh` in this packet prints `CARD_MANIFEST_OK cards=2 rows=11 mismatch=0`, and
`python3 tools/check-packet-manifest.py` run over the two directories prints no mismatch row for either. A row
that disagrees with its file is refused by name and by field, and a file with no row is refused by name.
