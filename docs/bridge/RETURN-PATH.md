# RETURN-PATH moved to the private record, 2026-12-28

This guide instructs a reader to run or write a product file, so its filename is the instruction and it cannot be
served from a public surface without naming product files. It moved to the private record with the product source
(Block 2536: product source leaves the public bridge and travels over i2i, and the labs work from whole trees).

The file stays at this path so that the records that cite it still resolve. It carries no product file name and no
instruction: a reader who needs the guide needs the private record, not this page.

The custody step belongs to this path: a return that arrives in `returns/` is pushed to `goreda/returns-custody` in
the round it arrives, so that it does not depend on an agent workspace that dies with the agent.

The step is a command, and this is its name and its place (main, 2026-12-31 10:34):

    python3 tools/return-to-custody.py --card <card> [--lab <lab>] [--received-at YYYY-MM-DD]

It copies the return into `originals/<received-at>-<lab>/` of the custody repository under that repository's own
naming, appends one `CUSTODY.tsv` row per file carrying the file's sha256, commits, pushes, and reads the ref back.
A card the record already holds prints `CUSTODY_ALREADY_HELD` and pushes nothing; a card with no return directory
refuses with `CUSTODY_NO_RETURN`, because a step that reports success over nothing is the defect the step exists to
close. Its acceptance criterion is a command: `bash tools/test-return-to-custody.sh` -> `SELFTEST_OK`.

Why it is written down rather than remembered: on 2026-12-31 the weekly check measured 6 returns arriving in seven days
and 2 in custody. The four missing ones were not a broken path - the custody repository carries 8 commits, all of them
on 24 December 10:23-13:36 +03, and every return after that hour arrived with no step to push it. The step existed in
someone's hands and was never written down; these two commands are the writing down.
