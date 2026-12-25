# 2026-12-25 - the ambiguity lines in MagnetDHT.lookup are a cascade of the Linux socket type

The per-file gate reported three diagnostics in `Media/Torrent.swift` (2894, 2896, 2899) as
`type of expression is ambiguous without a type annotation`. They are not defects of their own and they are not a
stub gap: they are downstream of one platform difference.

## The measurement

`probe-before.swift` is the socket block of `MagnetDHT.lookup` with the types it needs, and nothing else. Compiled
against the stub set:

    swiftc -typecheck probe-before.swift probe-deps.swift -I <stub-modules>

gives, in this order:

    probe-before.swift:9:34: error: cannot convert value of type '__socket_type' to expected argument type 'Int32'
    probe-before.swift:17:84: error: cannot assign value of type '__socket_type' to type 'Int32'
    probe-before.swift:49:51: error: type of expression is ambiguous without a type annotation
    probe-before.swift:51:49: error: type of expression is ambiguous without a type annotation
    probe-before.swift:54:51: error: type of expression is ambiguous without a type annotation

`probe-after.swift` is the same file with one change - `socket(AF_INET, Int32(SOCK_DGRAM.rawValue), 0)` - which is
the conversion Darwin does not need. The three ambiguity lines are gone; the second `__socket_type` line remains
because it is a second site of the same difference; nothing else moves.

Toolchain: Swift 6.0.3-RELEASE for Ubuntu 22.04, x86_64-unknown-linux-gnu.

## What the gate does with it

`perfile` treats an ambiguity in a file that carries a platform diagnostic as cascade, and prints every moved line
with the platform diagnostic it is attached to:

    perfile: cascade-after-platform Media/Torrent.swift:2894:51 - this file carries a platform diagnostic, so an
      ambiguity here is downstream of it: cannot convert value of type '__socket_type' ...

The summary keeps the two cascades apart. Measured on the five-file manifest run of 2026-12-25 05:24Z on tree
05f37acd05: `cascade=23 (of them ambiguity-after-platform=3)`. The same run on `Media/Torrent.swift` alone reports
`cascade=21 (of them ambiguity-after-platform=3)`, because the other four files carry two more cascades of their
own; both numbers are printed by a run, and neither is written down here without the run it came from.

## The two cases, measured on the delivery tree (05f37acd05)

| file | platform diagnostics | ambiguity lines | class |
|---|---|---|---|
| `Media/Torrent.swift` | 2 (`__socket_type`, :2854 and :2862) | 3 (:2894, :2896, :2899) | cascade-after-platform |
| `Media/Transfer.swift` | 0 | 1 (:2349) | stays real |

So the rule fires only where a platform diagnostic is present in the same file. Where one is present and the
ambiguity is unrelated, the rule still calls it cascade: that is the cost of a rule stated at file scope, and it is
written here rather than left to be discovered.
