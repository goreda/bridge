# commentary-aware default audio track

Cut 2026-12-28 07:45 +03 for the 1ns seat. The bytes are in `files/`, read from goreda/gorav main at the base named in
`BATCH.md`; `BATCH.md` carries the sha256 of every file and the package modules each one imports.

## The defect this card names

The default audio track a file opens with is chosen without regard to commentary tracks: the selection does not look at
the track's disposition, so a commentary track that the container marks as commentary can become the default. The
observable is the track the player reports as selected after open, and the leg it rebuilds when the selection changes.

## What the card must produce

One behaviour: a default selection that never lands on a commentary track when a non-commentary track exists, and a
selection that still lands on commentary when it is the only track. The card writes the measurement that shows both,
and the assertion that fails before its change and passes after it.

## Files the change touches

The three source files listed in `BATCH.md`: the plan that decides the default, the decoder's open path that carries the
preferred stream index, and the embedded session's inventory/select/rebuild leg. The three test executables in the packet
are the surfaces the change is measured on.

## Acceptance

`acceptance due:` a line naming the measurement, the two cases above, and the command that runs it. The desk records it
in `docs/DISPATCH.tsv` when the return arrives; a return without that line is refused by name.

## Runnable

`runnable=no reason=the packet carries source and tests, not a build: the card builds in the product repository, which
has the toolchain this packet does not ship.`
