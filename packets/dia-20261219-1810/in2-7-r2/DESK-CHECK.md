# Desk check: the in2-7-r2 packet, measured 2026-12-19 18:10 (+03)

This is what the desk measured on the bytes it ships, and what it did not measure. The Swift shape carries no
`run.sh`: there is no Swift toolchain on this desk, so nothing here is a build or a run. The build and the run are
the lab's, and the card asks for both exit statuses.

## The payload, measured here

Eight files, 34,710 B in total, every sha256 taken from the shipped bytes rather than copied from the shipper's
list. Each digest is 64 lowercase hex characters.

| path | bytes | sha256 |
| --- | --- | --- |
| `Package.swift` | 965 | `33cf3f2f8cc50576599db6643ce3788456dd2e68c43f4e44f6106ca769ac3368` |
| `Sources/GorAVCAtomics/gorav_atomics.h` | 4,752 | `0619d60ed595b7a1d756027ef1fbce67e7d1d3ca58a8c77b53a03badc867bafe` |
| `Sources/GorAVCAtomics/gorav_atomics.c` | 164 | `403f68e06858ce16014dcb218e9b365065203e14ecc3dfddca988f74a4401644` |
| `Sources/GorAVCAtomics/module.modulemap` | 67 | `6e620ba9d22b555292786ba2435d2331970f7cbc922628ba9660aa7f403606ce` |
| `Sources/GorAVCore/AdmissionTable.swift` | 8,581 | `083ea6782839478ea89b67a56e948a4bb489e335b848b7572df979e5273628cc` |
| `Sources/GorAVCore/Boundary.swift` | 12,607 | `6a206697b39630237aad96d11526a320bfd144049183371be3ce340f9038e980` |
| `Sources/GorAVNativeProbeKit/DemuxerPolicy.swift` | 5,845 | `a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a` |
| `Sources/demuxer-policy-check/main.swift` | 1,729 | `97b44d1f42103a8a3e403e4340cc8341e88aa18c8d30307ca91dc875ceb9406c` |

## The closure, checked statically

- Every `import` in the payload is one of four names: `Foundation`, `GorAVCAtomics`, `GorAVCore`,
  `GorAVNativeProbeKit`. The manifest declares the C module and the two Swift targets, and the executable imports
  the two Swift targets. Nothing else is reached.
- `SourceDescriptor.Kind`, which the policy names at its guard, is declared at `Boundary.swift:54`, and that file
  is in the packet.
- The nine refusal `return .reject` statements sit at lines 39, 43, 45, 49, 56, 70, 81, 85 and 88 of the pinned
  `DemuxerPolicy.swift`. That count is the file's, read here by line number, not a claim about the product.
- The branch at `:39` is unreachable at this pin: the admitted set at `AdmissionTable.swift:48` holds all six
  cases of the type declared at `Boundary.swift:54`. The card asks the lab to confirm that from the same two
  lines rather than to invent an input for it.

## What the desk did not measure

- **No build and no run.** There is no Swift toolchain here. `swift build`'s exit status, the executable's three
  lines and the test's own counts are all the lab's measurements, and the card asks for each of them by name.
- **The two GorAVCore files are not confirmed current.** `DemuxerPolicy.swift` is confirmed at today's bytes: the
  same sha256 `a056bae2` is what the desk's 2026-12-19 audit packet carries, cut from the repository of record
  today. `AdmissionTable.swift` and `Boundary.swift` come from the 2026-12-15 packet and the desk has no reading
  of them at today's main, so if either moved since, this packet's copy is the older one. A difference the lab
  finds between the packet and the product at the current pin is a finding about this packet, and the desk wants
  it named rather than worked around.
- **The base commit is the architect's claim, not the desk's.** The desk cannot read `goreda/gorav`.
