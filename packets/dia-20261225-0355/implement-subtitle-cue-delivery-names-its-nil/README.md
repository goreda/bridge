# implement-subtitle-cue-delivery-names-its-nil

A card for 1ns: the producer that delivers subtitle cues answers one empty answer for several different situations - it has
been closed, the caller is reading a stale session or a stale generation, the film time is not a number, or there is simply
nothing to show at that instant - so a caller cannot tell a refusal from a quiet moment. This card gives the refusal a name
and leaves the quiet case, the delivered batch and the three operations beside it as they are. The base and the private
coordinates travel in the private assignment; the base file is not in this packet (rule 196).

Run `bash run.sh` for the synthetic capture, or `bash run.sh <capture>` for a capture the lab supplies.
