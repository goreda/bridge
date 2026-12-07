# 1ns-33 TREE-INVENTORY

Row: inventory of the bridge tree by top-level directory. Lab 1ns. Base: bridge HEAD 13c3804b5843c50f9c3ec99aaea3d5a571d055b2, fresh clone.

Labels: EXECUTED on Linux = git ls-files -z -s, lstat sizes, and a NUL-byte test (python, whole file read for the NUL check only, nothing printed). Categories are my reading of directory names and the REACH/QUEUE text (read-only), not a content review. No contents opened, no deletion proposals.

## Table

| Top-level dir | Tracked files | Bytes (not-held files) | Category | Held files (path-count only) |
| --- | ---: | ---: | --- | ---: |
| (root files) | 25 | 2685730 | other (queues, inboxes, guides, fixtures b64, one tgz) | 0 |
| 199ef | 20 | 2093371 | packet (199eb cards, code files) | 0 |
| artifacts | 22 | 708882 | evidence | 0 |
| docs | 1 | 8009 | other | 0 |
| evidence | 28 | 1035330 | evidence | 0 |
| fixtures | 40 | 2975436 | other (test fixtures) | 0 |
| inputs | 106 | 12189246 | other (inputs to lab work) | 1 |
| kits | 22 | 4298380 | other (check kits) | 0 |
| lanes | 6 | 3757 | other | 0 |
| native | 8014 | 878555461 | native build output | 0 |
| notes | 1 | 2834 | other | 0 |
| packets | 2268 | 87928808 | packet | 7 |
| receipts | 228 | 2943933 | evidence (receipts) | 0 |
| relays | 1 | 248 | other | 0 |
| replies | 10 | 21563 | other (desk replies) | 0 |
| returns | 396 | 6311049 | lab return | 0 |
| scripts | 2 | 12353 | other | 0 |
| snapshots | 14792 | 483365839 | snapshot | 100 |
| src | 20 | 1160163 | snapshot (source copy) | 1 |
| tools | 3 | 25724 | other | 0 |

Total tracked files: 26005 (git ls-files | wc -l = 26005). Total bytes of not-held, non-symlink files: 1486326116. Held files counted by path only: 109. Symlinks (11, all under snapshots/): counted, not sized.

Bytes exclude the held files and symlinks, so they are a lower bound for inputs, packets, snapshots and src. Bytes are file sizes (lstat), not disk usage; du -s of the clone without .git is 1.5G (EXECUTED).

## native/build* (build output)

Binary = contains at least one NUL byte (EXECUTED). Not-binary = no NUL byte, i.e. text by this test. No file in native/ is held.

| Dir | Files | Bytes | Binary | Not binary |
| --- | ---: | ---: | ---: | ---: |
| native/build13 | 10 | 896168 | 3 | 7 |
| native/build14 | 113 | 6129721 | 28 | 85 |
| native/build15 | 39 | 1462883 | 15 | 24 |
| native/build17 | 14 | 994771 | 4 | 10 |
| native/build18 | 7 | 811525 | 0 | 7 |
| native/build19 | 10 | 118383 | 1 | 9 |
| native/build20 | 14 | 810994 | 0 | 14 |
| native/build21 | 23 | 835259 | 0 | 23 |
| native/build22 | 32 | 125828 | 0 | 32 |
| native/build23 | 32 | 131655 | 0 | 32 |
| native/build24 | 5 | 25483 | 0 | 5 |
| native/build25 | 15 | 80806 | 0 | 15 |
| native/build26 | 26 | 241118 | 0 | 26 |
| native/build27 | 57 | 324170 | 25 | 32 |
| native/build28 | 39 | 228965 | 5 | 34 |
| native/build29 | 118 | 1730200 | 35 | 83 |
| native/build30 | 922 | 166572917 | 799 | 123 |
| native/build31 | 1062 | 179942252 | 803 | 259 |
| native/build32 | 2651 | 234958738 | 2298 | 353 |
| native/build33 | 2773 | 281986291 | 2407 | 366 |
| native/build34 | 26 | 73604 | 1 | 25 |
| native/build35 | 26 | 73730 | 1 | 25 |
| total native/build* | 8014 | 878555461 | 6425 | 1589 |

All 8014 tracked files under native/ sit in build13..build35 directories (22 of them; no build16 in the tree).

## Held files, counted by path only

Matched by file name or path, never opened, hashed, sized or printed. Fonts: extensions ttf, otf, woff, woff2, ttc, eot. I also treated PhotonGrain*.swift and Tests/GrainReliability paths as held, per the general lab rule, though the row names only the first four.

| Kind | Count | Where |
| --- | ---: | --- |
| font files | 30 | snapshots 30 |
| Sensing.swift | 7 | snapshots 6, packets 1 |
| Eyes.swift | 1 | packets 1 |
| photon-grain.lua | 11 | snapshots 6, inputs 1, packets 3, src 1 |
| PhotonGrain*.swift | 18 | snapshots 16, packets 2 |
| Tests/GrainReliability paths | 42 | snapshots 42 |
| total | 109 | inputs 1, packets 7, snapshots 100, src 1 |

The per-directory held column adds to 109, matching this line.

## Not done / not measured

- file(1) was not run (the row says NUL test only); binary means NUL byte present, not a file type.
- Sizes of held files and symlinks not measured.
- Packets under packets/ that are TASK text were not categorised one by one; category is per top-level directory.
- Categories are judgment from names, not from contents.
- Nothing from the Mac, nothing run on Darwin.
- The clone was not scanned for credentials (not asked); this file holds only counts and directory names.
