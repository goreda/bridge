# The return path: one place a return lands, one place the desk looks

Written 2026-12-11 03:30 under architect block dia-20261211-0155 B.

## Why this file exists

Nine returns from two labs did not reach the desk: 1ns-227 v2, 1ns-230 to 1ns-236, in2-185, in2-186, in2-187 r2. The desk's own records say why, and it is one thing rather than nine.

**The mechanism, named.** The desk's only intake was a cloud-browser session against each lab's page on `files.instinct.com`. The mirror step is manual: the page entry is read, the anchor is followed to `./assets/<ID>.svg`, the payload is base64 inside that svg's `<metadata>`, and only then does a directory appear under `returns/<id>/`. The page stopped rendering: from 2026-12-11 13:30 (last good read, G1185) the iframes returned "has not loaded" frames that needed repeated Reload clicks, and later attempts returned `ERR_CONNECTION_CLOSED`. With no page there is no anchor, with no anchor no payload, and with no payload no mirror. `returns/` stops at 1ns-229 and in2-184, which is exactly where the page reads stopped.

So: **the returns were published to a page the desk's reader could not render, and the desk has no second path.** The labs wrote; the transport or the render failed; the desk recorded nothing. For any individual id the desk cannot now tell "the lab never wrote it" from "the page never rendered it", because telling those apart requires reading the page, which is the step that fails. That is the honest state, and it is why the fix is a second path rather than more retries on the first.

## The path

Every return lands in the bridge repository, at a path derived from the return id and nothing else:

```
returns/inbox/<lab>/<return-id>/
    RETURN.md          what the return is: card id, row ids, what changed, expected count, what was run
    SHA256SUMS         one line per file in this directory, sha256 then two spaces then the path
    <the files>        the product file(s) and the test file(s), expanded, never a tarball
```

- `<lab>` is `1ns` or `in2`. `<return-id>` is the id the lab publishes with, exactly as it appears on its page (`1ns-237`, `in2-186`, `1ns-227-v2`).
- One directory per return. A revision is a new directory (`1ns-227-v2`), never an edit of the old one, so a return the desk has already read cannot change under it.
- `RETURN.md` carries the line `waiting on: <id> since <time>` or `engel yok`, per 2355-add F.
- The desk mirrors a consumed directory to `returns/<return-id>/` with its `DESK-NOTE.txt` as it always has, so the archive keeps its shape; the inbox is the landing zone, not the archive.

## How the desk reads it, every round

1. `git fetch origin` and read `returns/inbox/` from the fetched tree, not from a working copy.
2. For each directory not yet consumed: verify `SHA256SUMS` against the files, secret-scan, then mirror to `returns/<return-id>/`.
3. Write the consumed ids into that round's `BRIDGE-LOG.md` line as `consumed: <id> <id> ...`, or `consumed: none`. A lab that published can then see from the desk's own output whether its return was read, instead of guessing.

## What is still missing, and whose it is

The labs cannot push to this repository today: their standing instruction is to return a git diff and a test log in `returns/`, and the transport for that has been the page. Making this path real needs one of two things, and both are a permission decision above the desk:

- **Write access for each lab to a branch of its own** (`lab/1ns/returns`, `lab/in2/returns`), with the desk reading `returns/inbox/` from those branches; or
- **A relay**: the lab hands the directory to whoever already has push access, and that worker commits it to `returns/inbox/<lab>/<id>/` unchanged.

The desk will not pretend the path exists before one of those is in place. Until then, the desk reads `returns/inbox/` every round, finds nothing, and says `consumed: none` in the round line so the absence is visible rather than silent.
