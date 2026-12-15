# return-pulls: the git mirror of every return the desk cites

Rule (architect, block 2487 BB5): a return is mirrored into git with its checksum **before** anyone cites it. A record that
exists only on a shared page is not evidence; the mirror is.

Each subdirectory holds the return as it was pulled, byte for byte, plus the checksum measured at pull time. The authoritative
copy stays under `returns/` on this repo; this mirror exists so a citation can be checked without the page.

| return | mirrored file | bytes | sha256 | pulled |
| --- | --- | --- | --- | --- |
| in2-6-r2 | `in2-6-r2/in2-6-r2-seek-partial.tar.gz` | 11,779 | `34e004cfe579b38d4c7ee7b12ad8a0902cc205efbcd9b31ef70582f1f784ae13` | 2026-12-15 20:16 +03, from H-0979 |
| 1ns-322 | `1ns-322/1ns-322-return-partial.md` | 4,315 | `21723fdff7f0f6d80a452d7f3ecb70fd70ec3d19fea118cda4393b5e8b90825a` | 2026-12-15 19:15 +03 |
| 1ns-303v2 | `1ns-303v2/1ns-303v2-runner-return-partial.md` | 4,169 | `03d6dc3a47c54bac0548f81f5ecff18ab905dfa3965d0113875f2cb4202243f0` | 2026-12-15 20:15 +03 |

How each was obtained: in2-6-r2's archive was pulled out of the page DOM as gzip-base64 and its sha256 checked against the
hash the entry publishes before extraction; the two 1ns returns were read from the continuation page and their text hashed
here. The in2 archive's own `SHA256SUMS` verifies all four files inside it.

Nothing on a shared page is cited in a card, a queue row or an inbox entry without an entry in this table.
