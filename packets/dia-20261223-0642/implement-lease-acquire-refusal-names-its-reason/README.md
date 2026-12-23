# implement-lease-acquire-refusal-names-its-reason

A card for 1ns: `LeaseTable.acquire` refuses with one `Bool` for three different conditions, so the answer does not say
why. Base gorav 052d96f6f7af; the base file is not in this packet (rule 196).

The shape is the owner's decision: the public surface does not change, `acquire` stays a `Bool` and becomes a wrapper
over one internal typed path. This is the 06:42 re-cut of the 05:57 packet of the same name, which carried the earlier
acceptance; the earlier packet says so in its own `SUPERSEDED.md`.

Run `bash run.sh` for the synthetic capture, or `bash run.sh <capture>` for a capture the lab supplies.
