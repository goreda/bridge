# implement-s2-exempts-the-engine-it-declares

Project: gor. Kind: rule patch.
Base: gor c63ca1be5

The ruling, written into the rule: a file that declares the engine it uses is not in breach for using that engine, the exemption is per engine, and an unreadable declaration is not an exemption. `files/check-structure-s2A.diff` is that change against the gate the newer snapshot ships, and this packet runs it.

## The rule

    -            if MPV_RE.search(code):
    -                viol(f'S2: mpv reference outside Engine: {f}')
    -            if GORAV_IMP.search(code):
    -                viol(f'S2: GorAV import outside Engine: {f}')
    +            declared = m4.group(1) if (hdr_ok and m4 is not None) else None
    +            exempt_mpv = declared in ('mpv', 'both')
    +            exempt_gorav = declared in ('gorav', 'both')
    +            if MPV_RE.search(code) and not exempt_mpv:
    +                viol(f'S2: mpv reference outside Engine: {f}')
    +            if GORAV_IMP.search(code) and not exempt_gorav:
    +                viol(f'S2: GorAV import outside Engine: {f}')

## Four fixtures, before and after

| fixture | before | after | why |
| --- | --- | --- | --- |
| declares `Engine: both`, speaks mpv | fires | silent | the declaration covers what the file does |
| declares `Engine: gorav`, speaks mpv | fires | fires | per engine: `gorav` does not cover mpv. This is the case that separates A from B |
| no header at all, speaks mpv | fires | fires | an unreadable declaration is not an exemption |
| declares `Engine: none`, speaks mpv | fires | fires | declaring none and using one is a breach |

Four Swift fixture roots, and all four exercise the mpv reference (`MPVCommand` in `the product file`); there is no separate GorAV-import fixture - the `Engine: gorav` fixture speaks mpv too, which is the case that separates the two readings. Corrected 2026-12-21 20:05: an earlier desk message said six fixtures; the packet has always carried four, and `files/` holds two text lists beside them.

## On the real tree: 23 findings become 11, and the edge the ruling leaves open

Run against the 20 files that carry S2 today: 23 findings before. After, under this patch, 11 remain - the 8 files with no readable header, plus 3 findings on 2 files whose `Engine: both` line parses but whose 4-line header fails for another reason (`App/AppDelegate-Menu.swift`, `Controller/PPController-Crop.swift`).

A second reading of the sentence is possible: exempt on the Engine line alone, whether or not the rest of the header is valid. `files/check-structure-s2A-declaration-only.diff` is that variant, and it leaves 8.

The card recommends the header-gated one, on the principle that settled A over B: when two readings cannot be told apart by what the tree does today, take the narrower one, because it is the one that is still right when the tree changes. A file with a broken header does not get an exemption from a second rule until its header is fixed, and the two files above stay on the page in the meantime - which is the same treatment the 8 headerless files get.

## What this patch does not do

It does not touch the snapshot, does not decide whether the 11 remaining findings are real product problems, and does not change the header rule. It is one rule, changed as ruled, with the case that separates it from the alternative measured rather than argued.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `before`, `after`, `leaves`, `hdr_ok`, `differ` - and `files/check.py` reads each of them out of the two gate runs.

**What the nine checks are.** `files/check.py` asserts the gate's `VIOLATION S2` output lines, not its exit status: `run()` captures `returncode` and no check reads it, so the green run is a line-claim analysis over the recorded outputs rather than an exit-status gate.

**Deliverable.** One patch, `implement-s2-exempts-the-engine-it-declares.patch`, carrying `files/check-structure-s2A.diff` applicable to the gate the gor tree `c63ca1be5` ships, the acceptance tests named above, and exactly one LEDGER row.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the gate at `c63ca1be5`, the acceptance tests named above, and one LEDGER row.
