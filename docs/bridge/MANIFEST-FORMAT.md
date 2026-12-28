# The packet manifest: one row per file the packet carries

`MANIFEST.tsv` sits at the packet directory and is tab separated. The header is one of:

```
path	bytes	sha256	role
path	bytes	sha256	role	state
path	bytes	sha256	role	state	removed_by
```

`path` is relative to the packet directory. `bytes` and `sha256` are the file's own numbers, and the digest rule is that
those bytes must exist as a blob in this repository - a row whose digest is not an object never entered the repo, so the
manifest itself proves the defect (`tools/check-packet-manifest.py`).

## `state`

| value | means |
| --- | --- |
| `present` | the packet holds the file, at that path, with those bytes |
| `removed` | the file was taken off this tree after the packet carried it; `removed_by` says by which commit |
| `never_carried` | the row records a file the packet never held; the row stays so the history is not lost |
| `unclassified` | kept, not explained yet - the one state that is a debt and is counted as one |

The state of a row whose bytes are recorded is computed from the tree and from history, not chosen by the reader
(`tools/regen-packet-manifest.py`), and a row the card does not mention is not dropped.

## `removed_by` carries a bare commit sha, and nothing else

Rule for new rows (2026-12-25, main, settled with the croupier): `removed_by` holds the abbreviated commit sha alone -
`e81f5b034` - with no qualifier, no reason and no prose after it.

The reason is a join, not a preference: this cell is read as a value and compared against commit ids, and a cell that
sometimes carries a note cannot be joined on. A reader who wants to know why a file was removed follows the sha; the
packet-level `removal_note` carries the sentence, and it is written once for the packet rather than once per row.

Two older rows in this tree carry a qualified form. They are not being rewritten - history is not rewritten to tidy a
cell - but every new row is a bare sha.
