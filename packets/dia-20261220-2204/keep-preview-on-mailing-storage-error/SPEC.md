# keep-preview-on-mailing-storage-error

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Make a failed stored-selection read fall back to Preview without silently choosing a different mailing document.

The target is the middots product file; its sha, size and ref travel on the private channel. It is named there by file sha plus byte size, never by a line number alone: a line moves, a sha does not. The target row is `files/target.tsv`. The bridge cannot verify it, because the product tree is not in this repository; the receiving seat verifies it there. The launcher's bridge copy does not verify the target row at all, and that is deliberate: a check that cannot see the value must not read as one that saw it. The intake seat's 2026-12-25 filtered package carries an older copy of the target file; the base bytes travel with this card, do not cut against your local copy.

The baseline behaviour comes from the previously reviewed bridge packet `mailing-default-switches-on-storage-failure`. Its source slice is `packets/dia-20261220-1824/mailing-default-switches-on-storage-failure/files/slices/admin.js`: 951 bytes, sha256 `bde71948ec843e8741b2107289dc27038e44bc5914bf229737443cd92a767cdd`, first line 510. A slice is an excerpt, not the product file, so it is not a base for anything. Its bytes travel with this card on the private channel; only its sha and size stay here. `files/pins.tsv` pins the slice at the commit that carries those bytes, and `files/anchors.tsv` pins three line hashes inside it.

This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Use the same Preview fallback for missing storage and failed reads; keep a valid existing Preview or Copy selection unchanged.
- Distinguish a failed read in the existing local status channel without including raw exception, storage value or user data.
- Do not change the send path, perform any actual send, or write repaired state as part of a failed read.

## Product acceptance (NOT_RUN)

- With stubbed storage: missing selects Preview, valid Copy selects Copy, thrown read selects Preview and records read failure.
- The missing case must not claim a storage failure; none of these cases sends or writes anything.
- A control restoring the Copy-on-error fallback fails the thrown-read assertion.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the slice bytes and the named line hashes against the pin commit: not the product file, not implementation, not runtime. The slice pin survives a later purge of the working tree only because the pin names the commit that introduced the bytes, so a rewritten history would break it.
