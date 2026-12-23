# implement-seek-leg-does-not-mute-on-a-teardown-nil

Project: gorav. Kind: change - one seek leg.

Base: unreproducible for recipients (private coordinates withheld)

The base, the file the change sits in and the lines it touches travel in the private assignment; the public half states the
question and the shape of a return, and nothing about where the change goes (rule 196).

The ask: a seek that ends with the frame-0 gate reporting a TEARDOWN while frames have already entered the pipeline is not
a timeout. Today that case is classified as one and the audio is muted. It must instead re-arm through the supported
nil-anchor shape and end in a landed frame, with the audio left alone. A GENUINE timeout - the gate never produced a
frame and the window elapsed with nothing in flight - still ends in a timeout and still mutes the audio.

The two cases are the whole card:

1. teardown-nil with frames in flight: the gate reports tornDown with a non-zero submitted count and no refusals, the
   machine re-arms, the first accepted frame lands, and the audio is NOT muted. The observable outcome is a landed frame.
2. genuine timeout with nothing in flight: the gate produced no frame, the submitted count is zero, the window elapsed,
   and the seek ends in a timeout with the audio muted. The observable outcome is a timeout.

A change that makes case 1 land by making case 2 stop timing out has not done the work: both cases are measured, and each
one's own outcome is what is checked.

## What the capture must carry

One `EVIDENCE n=` line, the `CLAIM` fields `files/claim-fields.txt` names, and one `CHECK name=<name> result=PASS` line per
check the return ran. The two cases above are the capture's two rows; the values in this packet are invented and state the
shape of a return, not a measurement.

## Out of scope

Repairing the gate itself, and deciding how long a window should be. The card is about which outcome the leg takes when
the gate reports a teardown with frames in flight, and what that outcome does to the audio.

## What the return delivers

A patch that adds the classification to the seek leg in the gorav package in the private assignment's base - the same gate observation
shape, answering the two cases - and one LEDGER row.

## What the packet carries

`files/claim-fields.txt`, `files/check.py`, `files/fixtures/`, `files/arms.tsv`, `files/mutate.py`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the fixture capture green and each arm red on its own check alone, and the return is a patch that changes the leg's classification plus one LEDGER row.
