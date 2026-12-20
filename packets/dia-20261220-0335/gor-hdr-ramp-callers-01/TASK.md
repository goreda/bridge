# gor-hdr-ramp-callers-01: what does the HDR apply write, what does it read, and where does it return early?

Cut 2026-12-20 03:35 (+03), revision 2. For: 1ns. Class: product card (real product slice; the lines are the
delivered tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## Why this is a second revision

The first card pinned the note above `HDR_STATE.apply` and the two callers, and all three questions came back
UNKNOWN: the pins did not enter the body, so nothing in the card could tell a reader what the body writes, what it
reads, or where it can return early. This revision pins the body itself, 5679 to 5821, and asks the same three
questions. A receipt on the first revision is not a receipt on this one.

## What this card is

`HDR_STATE.apply` is the write half of the HDR split: `update_hdr` decides on the 10 Hz timer, `apply` runs on
whichever clock called it, and the frame driver calls it again behind a cost gate. The body carries its own
coalescing (one write per frame), its own ramp bookkeeping, and the one mpv property it sets.

The three questions are the body's own shape:

1. **What does it write, in order, and which of those writes reaches mpv?** The pins mark every assignment in the
   body; two of them call `mp.set_property("target-peak", ...)`, one with a text value and one with an integer
   fallback.
2. **What does it read, and does it read anything it has not written?** The pins mark every read, including the
   reads of `SDR_STATE` and of the `HDR_STATE` fields the body writes earlier in the same call.
3. **Where can it return early, and what is left unwritten when it does?** The body has one early return; the card
   asks what the state looks like on the path that takes it, and what the frame driver's gate does when the body
   has returned without writing.

Pins, read off the delivered tree `55175f4fe` (`archive/gor/Resources/vendor/mpv/scripts/photon.lua`, 8348 lines).
The set names 55 lines; three of them appear under two headings (5683-5685 are both reads and the early-return
guard), so the table carries 52 distinct pins.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5683` | `    if HDR_STATE.last_apply_frame ~= nil` | response |
| `p2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5684` | `       and HDR_STATE.last_apply_frame == SDR_STATE.frame_id` | response |
| `p3` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5685` | `       and (now_hdr - (SDR_STATE.last_frame_t or now_hdr)) < 0.25 then` | response |
| `p4` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5686` | `        return` | target |
| `p5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5687` | `    end` | target |
| `p6` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5688` | `    HDR_STATE.last_apply_frame = SDR_STATE.frame_id` | target |
| `p7` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5689` | `    local dt_hdr = now_hdr - (HDR_STATE.last_step_t or now_hdr)` | response |
| `p8` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5690` | `    HDR_STATE.last_step_t = now_hdr` | target |
| `p9` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5697` | `    if not common.export_mode() and SDR_STATE.frame_dt and dt_step_hdr > SDR_STATE.frame_dt then` | response |
| `p10` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5700` | `    local floor_nit = SDR_STATE.sm.SETTLE_FLOOR_NIT` | response |
| `p11` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5701` | `    local hdr_settling = SDR_STATE.sm.settling(HDR_STATE.adapted_peak, raw_target, floor_nit,` | response |
| `p12` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5704` | `        HDR_STATE.moving = true` | target |
| `p13` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5706` | `        if HDR_STATE.moving then HDR_STATE.settled_target = raw_target end` | target |
| `p14` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5707` | `        HDR_STATE.moving = false` | target |
| `p15` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5709` | `    if raw_target ~= HDR_STATE.ramp_target then` | response |
| `p16` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5710` | `        HDR_STATE.ramp_target = raw_target` | target |
| `p17` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5711` | `        HDR_STATE.ramp_end    = nil` | target |
| `p18` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5712` | `        local hi = math.max(math.abs(HDR_STATE.adapted_peak), math.abs(raw_target))` | response |
| `p19` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5713` | `        local lo = math.min(math.abs(HDR_STATE.adapted_peak), math.abs(raw_target))` | response |
| `p20` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5718` | `            HDR_STATE.ramp_end = now_hdr + want` | target |
| `p21` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5721` | `    local r_end_hdr = HDR_STATE.ramp_end` | response |
| `p22` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5723` | `        HDR_STATE.adapted_peak = SDR_STATE.sm.settle_ramp(HDR_STATE.adapted_peak, raw_target,` | target |
| `p23` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5726` | `        HDR_STATE.adapted_peak = SDR_STATE.sm.settle_step(HDR_STATE.adapted_peak, raw_target,` | target |
| `p24` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5733` | `    local ramp_active = HDR_STATE.ramp_end ~= nil` | response |
| `p25` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5735` | `        and (math.abs(raw_target - HDR_STATE.adapted_peak) <= 1e-9 or now_hdr > HDR_STATE.ramp_end + 0.5)` | response |
| `p26` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5741` | `    local peak_write = HDR_STATE.adapted_peak` | response |
| `p27` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5749` | `    local band = hdr_settling` | response |
| `p28` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5758` | `    if math.abs(peak_write - HDR_STATE.last_peak_set) >= band then` | response |
| `p29` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5759` | `        local prev_written = HDR_STATE.last_peak_set` | response |
| `p30` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5765` | `        local writer = HDR_STATE.peak_writer` | response |
| `p31` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5770` | `            HDR_STATE.peak_writer = writer` | target |
| `p32` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5775` | `        mp.set_property("target-peak", want_text)` | target |
| `p33` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5782` | `            mp.set_property("target-peak", tostring(math.floor(peak_write + 0.5)))` | target |
| `p34` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5784` | `            if written ~= nil then HDR_STATE.peak_writer = "int"; writer = "int" end` | target |
| `p35` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5791` | `            HDR_STATE.last_peak_set = peak_write` | target |
| `p36` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5792` | `            HDR_STATE.last_write_d  = nil` | target |
| `p37` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5793` | `            HDR_STATE.read_fail_n   = (HDR_STATE.read_fail_n or 0) + 1` | target |
| `p38` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5798` | `            HDR_STATE.last_peak_set = written` | target |
| `p39` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5799` | `            HDR_STATE.last_write_d  = written - prev_written` | target |
| `p40` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5802` | `        HDR_STATE.write_ms_peak = math_max(write_ms, (HDR_STATE.write_ms_peak or 0) * 0.98)` | target |
| `p41` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5818` | `        HDR_STATE.settle_n = (HDR_STATE.settle_n or 0) + 1` | target |
| `p42` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5820` | `    if ramp_landed then HDR_STATE.ramp_end = nil end` | target |
| `p43` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5900` | `    --  second. The write lives in HDR_STATE.apply above: the decision stays on the` | measurement |
| `p44` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5901` | `    --  10 Hz timer, the application can run on the frame clock (see the gate).` | measurement |
| `p45` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5902` | `    HDR_STATE.target_nit = raw_target` | target |
| `p46` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5903` | `    HDR_STATE.apply(raw_target)` | caller |
| `p47` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5905` | `    --  Per-cut summary: one call per rendered frame, after this frame's write.` | measurement |
| `p48` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5906` | `    HDR_STATE.cut_note(HDR_STATE.adapted_peak, raw_target, HDR_STATE.last_write_d,` | measurement |
| `p49` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5956` | `    if not is_hdr or not HDR_STATE.moving then return end` | target |
| `p50` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5957` | `    local fdt = SDR_STATE.frame_dt or (1 / 24)` | target |
| `p51` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5958` | `    if HDR_STATE.write_ms_peak and HDR_STATE.write_ms_peak / fdt > 50 then return end` | target |
| `p52` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5959` | `    HDR_STATE.apply(HDR_STATE.target_nit)` | caller |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- For question 1: the writes in the order they happen in one call, each with the value it carried, and the two
  `mp.set_property` calls marked where they occur. The count of assignments and the count of mpv writes, as numbers.
- For question 2: the reads in order, each with the value read, and whether the value was written earlier in the
  same call, earlier in the same frame, or came from outside. A read of a field the body has not written is the
  answer the question is looking for; if there is none, print zero.
- For question 3: the call that took the early return, the state at that moment (the fields the body would have
  written), and what the next call sees. Then the frame driver's gate with its `write_ms_peak`, the `fdt` it was
  compared against, and whether the gate returned before or after the body wrote.
- One ramp that crosses the gate's threshold in both directions, so the early return and the gate are both shown
  happening rather than described.
- The line numbers you read, and whether each landed on its anchor. A row that does not is a pin error, reported
  with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 52 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number or line.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
