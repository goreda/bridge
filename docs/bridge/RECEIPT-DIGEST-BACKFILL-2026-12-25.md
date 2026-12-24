# Receipt digest backfill, 2026-12-25

## What was done

52 packet-backed receipt rows in `RETURNS-IN2TINCT.md` carried no `PACKET_MANIFEST` digest. The gate
`tools/check-receipt-manifests.py` did not show that, because its baseline
(`docs/bridge/receipt-manifest-baseline.txt`, 51 rows) absorbed them. On 2026-12-25 the digests were
written for every one of them by `tools/write-receipt-digest.py --write`, which computes sha256 of
`packets/<packet>/MANIFEST.tsv` from the packet as it exists in this tree.

Before: `RECEIPT_MANIFEST_OK mode=tree receipts=59 fail=0 packets_resolved=8 baselined=51 withheld=1`
(the pass rested on a column that was mostly empty).
After:  `RECEIPT_MANIFEST_OK mode=tree receipts=59 fail=0 packets_resolved=58 baselined=1 withheld=1`.

## What a backfilled digest proves, and what it does not

It proves which packet image the row is about, now: the digest is the sha256 of that packet's
MANIFEST.tsv as this tree carries it on 2026-12-25.

It does **not** prove that the original run measured those bytes. A digest written today says nothing
about what the receipt's author verified on the day the row was written, and it must not be read as
that. Where a row's own text records a different image, the gate's history check is what settles it; the
backfill does not overwrite anyone's claim, it fills a cell that was empty.

## What changes from today

The baseline is history only. A packet-backed receipt line added from 2026-12-25 onward gets no baseline
exemption: `tools/write-receipt-digest.py --check` fails any such line that carries neither a labelled
`MANIFEST sha256` nor the marker `digest withheld (private packet)`, and it prints how many rows are
grandfathered next to the pass count, so an OK over history cannot be read as an OK over new claims.
