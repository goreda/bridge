# 1ns-149: G-017 runbook steps 1-9, what each needs. Lab: 1ns.
Bridge main 1079bc9a. Read of returns/1ns-126/RUNBOOK-1ns-126.md plus a public-snapshot check for step 1. EXECUTED where marked; everything else NOT_RUN with the reason.

## Steps 1-9 and their needs
| step | capture | needs | here |
| 1 | FFmpeg version triple per lib from the product's bundled headers or build manifest | product tree read, any OS, no run | NOT_RUN: no product tree. The public LATEST/gorav snapshot carries only runtime accessors (CFFmpeg/shim.h:98-100 avformat/avcodec/avutil_version, :130-131 swscale/swresample_version), no pinned version triple or manifest, so even the snapshot cannot answer step 1. EXECUTED: this snapshot read. |
| 2 | P1 packet stream, both passes (FAD:872, :843, seek at :585, :592-593) | Mac + product decoder | NOT_RUN: Mac and product decoder |
| 3 | P5 head floor (FAD:513-515, :557, :859) | Mac + product decoder | NOT_RUN |
| 4 | P6 converter and codec freshness (L3SC:29, :44, FAD:598, :617-622, :629) | Mac + product decoder | NOT_RUN |
| 5 | P2 landing frame (FAD:693, :792-794) | Mac + product decoder | NOT_RUN |
| 6 | P3 first delivered event (FAD:670-671 in :657-672) | Mac + product decoder | NOT_RUN |
| 7 | P4 output anchor (FAD:746-750, :705-740) | Mac + product decoder | NOT_RUN |
| 8 | P7 tail drain (FAD:822-830, L3SC:104-111) | Mac + product decoder | NOT_RUN |
| 9 | first-differing-sample report + fresh-context control (whole-session PCM per file) | Mac + product decoder | NOT_RUN |

## Any step runnable with only ffmpeg text on Linux
None. Steps 2-9 are Mac product-decoder captures; step 1 is a product-tree file read. The only Linux/ffmpeg step of the runbook is step 0, already returned: 1ns-141 (build + manifest) and 1ns-147 (Cue entries). No step of 1-9 was run here, so there is nothing new to ship.

## Notes for whoever runs it
- The runbook's own footer agrees: "step 0 Linux, step 1 any OS, steps 2-9 Mac with the product decoder."
- Step 1's contradiction case matters for this lab's earlier reads: row 22's "flush == fresh decoder" for ac3 holds only on n8.1 (ac3_decode_flush, ac3dec.c:149-157); the product's bundled version decides which side it lands on. The lab box runs 8.1.3-instinct, but that says nothing about the product's bundle.
- Order rationale (steps in sequence, first differing capture point names the class) is in the runbook and needs no lab work.
No audio shipped. No decoder fix, none proposed. Product decoder NOT_RUN. No push, public files only.
