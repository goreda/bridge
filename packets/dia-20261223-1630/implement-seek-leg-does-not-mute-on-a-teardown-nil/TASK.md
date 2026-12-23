# implement-seek-leg-does-not-mute-on-a-teardown-nil

Project: gorav (the gor tree as vendored in goreda/instinct, `archive/gor`). Kind: change.

Base: goreda/instinct 4482418fbd

Make the seek leg treat a frame-0 gate teardown with frames already in flight as something to re-arm through, not as a
timeout, and leave the audio alone in that case. A genuine timeout, with nothing in flight and the window elapsed, keeps
its current outcome and still mutes.

Run `bash run.sh` first: it needs nothing outside this directory. It measures the shape of a capture, not the product; the
product evidence is your own run and its log, and the return must name the run.

Return the shape `files/claim-fields.txt` names: one `EVIDENCE n=` line, the `CLAIM` fields, one `CHECK name=... result=`
line per check you ran, and a verdict that names which of the two cases your change is measured on.
