# in2-7 r3: the four report items the H-0982 return left out

Report-only re-ask, 2026-12-17 15:35 +03. **No source byte changed**: every file below is byte-identical to
`packets/dia-20261216-0635/in2-7-demuxer-policy-closure-r2/`, checked by sha256 when this packet was cut. The card asks for
no new vectors, no new code and no change to the policy; it asks for four things the card's own "Done means" required and
the return did not carry.

Return: the lab's channel, under the dated identity `returns/in2-7-r3/`. Never `returns/in2-7/`, which holds the 7 December
FaceHold return.

## Files, measured on this host

| path | bytes | lines | sha256 | state |
|---|---|---|---|---|
| `Package.swift` | 965 | 17 | `33cf3f2f8cc50576599db6643ce3788456dd2e68c43f4e44f6106ca769ac3368` | identical to r2 |
| `Sources/GorAVCAtomics/gorav_atomics.c` | 164 | 3 | `403f68e06858ce16014dcb218e9b365065203e14ecc3dfddca988f74a4401644` | identical to r2 |
| `Sources/GorAVCAtomics/gorav_atomics.h` | 4752 | 94 | `0619d60ed595b7a1d756027ef1fbce67e7d1d3ca58a8c77b53a03badc867bafe` | identical to r2 |
| `Sources/GorAVCAtomics/module.modulemap` | 67 | 4 | `6e620ba9d22b555292786ba2435d2331970f7cbc922628ba9660aa7f403606ce` | identical to r2 |
| `Sources/GorAVCore/AdmissionTable.swift` | 8581 | 131 | `083ea6782839478ea89b67a56e948a4bb489e335b848b7572df979e5273628cc` | identical to r2 |
| `Sources/GorAVCore/Boundary.swift` | 12607 | 272 | `6a206697b39630237aad96d11526a320bfd144049183371be3ce340f9038e980` | identical to r2 |
| `Sources/GorAVNativeProbeKit/DemuxerPolicy.swift` | 5845 | 92 | `a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a` | identical to r2 |
| `Sources/demuxer-policy-check/main.swift` | 1729 | 34 | `97b44d1f42103a8a3e403e4340cc8341e88aa18c8d30307ca91dc875ceb9406c` | identical to r2 |

## Why this card exists

H-0982 reports the build, the smoke run and six passing vectors, and says the refusal strings were checked verbatim. It does
not print: one line per vector, the `ADMISSION pass=<n> fail=<n>` trailer, any refusal rule string, or the `swift --version`
output. Acceptance cannot rest on a summary of a measurement, so the four items are re-asked here against the same bytes.
