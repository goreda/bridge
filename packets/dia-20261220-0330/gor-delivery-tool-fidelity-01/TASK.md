# gor-delivery-tool-fidelity-01: does the delivery tool place a packet byte-exact, and refuse one that does not match?

Cut 2026-12-20 03:32 (+03). For: 1ns. Class: product card (real product slice; the lines are the delivered
tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

`archive/gor/tools/land_records.py` writes the records that say a packet landed: the manifest counts (`p1`), the
delivery rows (`p2`), the ledger rows (`p3`), the inventory records (`p4`), driven by the step loop at `p5`. The
question is whether those records are a faithful copy of what the packet actually is: the paths, the byte sizes and
the digests, with nothing normalised away and nothing invented.

A tool that reports a landing it did not verify is worse than no tool: it turns a wrong packet into a record that
says it was right. The card asks for the two directions: a packet that matches, where every recorded field equals
the packet's own, and a packet that does not, where the tool refuses and says which field disagreed.

The tool's own delivery row is `archive/gor/architecture/delivery.tsv:2995`; the receipt prints that row as the
tool sees it, and the reanchor note `archive/gor/Tests/PlayerBackend/mpv-surface-reanchor.json` is where the tool's
`moved_by` cells land. Neither is pinned: the desk holds the line numbers, not their text, and does not invent it.

Pins, read off the delivered tree `55175f4fe` (`archive/gor/tools/land_records.py`):

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/tools/land_records.py:74` | `def manifest_counts(names):` | target |
| `p2` | `archive/gor/tools/land_records.py:91` | `def delivery_rows():` | target |
| `p3` | `archive/gor/tools/land_records.py:109` | `def ledger_rows(names):` | target |
| `p4` | `archive/gor/tools/land_records.py:138` | `def inventory_records():` | target |
| `p5` | `archive/gor/tools/land_records.py:203` | `    for step in range(4):` | caller |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- A matching packet: the four record sets the tool writes, each field beside the packet's own value, with the count
  of fields compared and the count that differed. Zero differing is the answer and has to be printed as zero.
- A packet with one byte changed: the tool's refusal, its exit status and the field it names, with the line that
  produced the refusal.
- A packet whose manifest lists a file that is absent, and one whose manifest omits a file that is present: the
  same three things for each.
- The tool's own row at `delivery.tsv:2995`, printed as the tool reads it, and whether a re-run over the same
  packet is idempotent: the count of rows before and after.
- The line numbers you read, and whether each landed on its anchor. A row that does not is a pin error, reported
  with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 5 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number, line or exit status.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
