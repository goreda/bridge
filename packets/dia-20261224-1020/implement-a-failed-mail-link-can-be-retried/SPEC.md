# implement-a-failed-mail-link-can-be-retried

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196).

Integrator: the middots seat. Target tree: goreda/middots main.

**What is being changed.** A mailed sign-in link whose consume fails cannot be tried again from inside the page: the key is
taken out of the URL before the call and the effect that calls it runs once, so the only way back is the mail and a second
click. This card gives the page a second attempt of its own, with the key held in memory and the failure word unchanged.

## The question this card answers

after a failed consume, can the person try again from inside the page without a reload and without a second mail click,
and does the second attempt leave the page at all?

## Requirement

A mailed sign-in link whose consume fails can be tried again from inside the page, without going back to the mail and
clicking the link a second time.

## Base

The base revision, the two files it holds and their byte counts and hashes travel in the private assignment. They are not
in this packet and not in this repository.

## Why it is unmet at that base

1. The consume runs once, from a page-mount effect that depends on nothing, and nothing re-runs it: it has exactly one caller.
2. The key is taken out of the URL before the call, on purpose, so neither a re-render nor a page reload can retry it - it
   survives only in memory for the length of that call.
3. The panel has one word for the failure and no way to trigger another attempt: the failure answer carries no control.

## What would have to exist for the requirement to be met

- the key held in memory after the URL is cleared, so a second attempt has something to send;
- an entry point that re-runs a failed consume with that held key (not a page reload, not a second mail click);
- a word or control in the panel that triggers it, shown only on a failed consume.

## Acceptance, written one by one

1. Simulate a failure on the consume (a network error, or a 503 from the consume endpoint) on a page loaded from a valid
   link, then trigger a second attempt from the page. The run passes only if a second consume request with the same key
   appears in the request log and its outcome is one of: success, the session adopted (token installed, recovery rescoped,
   profile joined) and the failure word cleared; or a different reason than the first, e.g. the registry refuses the
   now-consumed link and the panel says the link word, which is a true statement about a link the first call consumed.
2. It fails if the second attempt never leaves the page, if the page still shows the same network-failure word without a
   request, if it needs a reload or a second mail click, or if the panel goes blank.

## What must not change

- The key still leaves the URL before the first network call, and a retry never writes it back into the URL or into history.
- A failed consume still shows the user the same failure word for the same cause: a network failure reads as the failure
  word, not a blank panel and not a new word.
- The retry is the person's, one press one request: no timer, no loop. The registry consumes a link once, so a silent
  automatic retry would either double-consume the link or hide the first failure.
- A failed consume never claims the profile is joined, and never clears or overwrites what is already on the device.

## Exclusion

This requirement is unmet at the base the private assignment names, and that assignment carries the measurement. Do not cut
it again as work already done, and do not close it against an older base: two cards in this family already landed and
neither of them touches this path. This card is the only open item in the family.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM additions=retry-entry-point site=consume-path key-stays-out-of-url=yes` line, and
one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The mail transport, the registry's server side, the page's other panels and the storage layer are not exercised: this card
is about one retry path, and the two cards that already landed in this family own their own paths.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the two files named in the private assignment, in the lab's own clone: the key held after the URL is cleared, a
retry entry point that re-runs a failed consume with it, and a control shown only on a failed consume. Nothing else in
either file changes.

## Out of scope

Whether the change is the right one for the product, and behaviour beyond the question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`. `bash run.sh` measures the shape capture green
and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns the patch with its own run and `ALL_CHECKS_PASS n=5`; the change carries one LEDGER row recording the behaviour.
