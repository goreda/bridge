# implement-s2-exempts-the-engine-it-declares

Project: gor. Kind: rule patch.
Base: gor c63ca1be5

The S2 rule changes: a file that declares the engine it uses is not in breach for using it, the exemption is per engine, and an unreadable declaration is not an exemption. The packet carries the two readings as diffs, runs the gate before and after on four fixtures and on the 20 real files that carry S2 today, and recommends the header-gated reading: 23 findings become 11, and the two files that separate the readings are named.

Checks: 9, all green (`bash run.sh` prints `CHECKS s2-rule-a checks=9 pass=9 fail=0` and the receipt line). No pins: the packet carries the gate, the diffs and the fixtures it runs.

Fields the claim turns on: `before`, `after`, `leaves`, `hdr_ok`, `differ` - `files/claim-fields.txt`, read by `files/check.py`.
