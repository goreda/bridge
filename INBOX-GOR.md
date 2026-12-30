Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# INBOX-GOR: the gor lane's box

Cards cut for the gor lane, newest last. Each entry names the card, its packet and what it asks for; the return
rule is the card's own line.

## 2026-12-19 22:25 +03 - six pinned cards: HUD grain state, SDR gamma write, F8/F9 toggles, cut gamma/NIT, q clamp, export speed

`gor-hud-grain-state-01` (`packets/dia-20261219-2225/`): the HUD asks for the grain state and something must
publish it back. Pins the request line, the file-loaded handler that fires it, and the publisher on the grain
side, so the answer traces from the key to the line it prints.

`gor-sdr-gamma-write-01` (`packets/dia-20261219-2225/`): four call sites and a settle-ramp call reach one writer.
Pins the writer, the ramp call and every caller, so the receipt shows which caller produced the written value and
that the ramp path and the direct path agree.

`gor-toggle-keys-01` (`packets/dia-20261219-2225/`): the key claim enum and its route function decide whether a
key is a toggle, and the mpv key name bridges to the lua side. Pins all four plus both toggle bodies.

`gor-cut-gamma-nit-01` (`packets/dia-20261219-2225/`): the HDR path already emits a cut note. Pins the note, its
emitter, the apply function and its callers, and asks for a cut measurement carrying the gamma and the NIT it was
measured under, SDR side as well as HDR.

`gor-q-clamp-01` (`packets/dia-20261219-2225/`): the quantiser is set on one line and applied on the next. Pins
the set, the application and the writer that reaches them, and asks for the clamp boundary shown from both sides.

`gor-export-speed-01` (`packets/dia-20261219-2225/`): two lines print the render cost per frame, one function
frames the job and one C entry sends the frame to the encoder. Pins all of them so a speed receipt names the line
each number came from and the call that produced it.

## 2026-12-19 22:45 +03 - the five pinned gor cards re-cut: the anchor is the line's own text

`gor-hud-grain-state-01`, `gor-sdr-gamma-write-01`, `gor-toggle-keys-01`, `gor-cut-gamma-nit-01` and
`gor-q-clamp-01` are re-cut at `packets/dia-20261219-2245/`. Each pin now carries the line's own text and
`check_pins.py --tree` refuses a pin whose text is not on the line (`ANCHOR_NOT_ON_LINE`), so a receipt that says a
pin moved has the refusal to show for it. The 22:25 packets stay where they are; the DISPATCH row names the re-cut
as the live packet and the 22:25 one as superseded.

## 2026-12-19 22:30 +03 - `gor-export-speed-01` re-cut: both cost lines pinned verbatim

`gor-export-speed-01` is re-cut at `packets/dia-20261219-2230/`. Both render-cost lines are pinned as their own
text, and the encoder entry point with them, so a speed receipt names the line each number came from and the call
that produced it. The 22:25 packet stays; the DISPATCH row names the 22:30 re-cut as live and the 22:25 one as
superseded.

## 2026-12-19 22:40 +03 - three pinned gor cards, and the four synthetic cards withdrawn

`gor-sdr-gamma-smoothness-01`, `gor-bright-fade-01` and `gor-aul12-retention-proof-01` are cut at
`packets/dia-20261219-2240/`, each with the line's own text as its anchor and `check_pins.py --tree` to refuse a
pin that is not on its line.

`syn-4k-frame-cost-01`, `syn-grain-proxy-calib-01`, `syn-grain-bar-detector-01` and `syn-aul12-release-proof-01`
are withdrawn: they measured the harness's own cost, not the product path. The owner's 2026-12-19 22:42:14
message bans the synthetic card outright, so no exception is left - a synthetic card does not exist for any
reason. No packet exists for any of the four, no lab holds one, the card text was removed from the bridge, and
their DISPATCH rows read `withdrawn`.
