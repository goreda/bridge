// Lab PTS/duration oracle (G0730 / 195a-N04, lab: 1nstinct), additive consumer
// seam: line-faithful Swift port of kits/n4-ptsdur/src/oracle.py - exact
// rational timestamp inventory over saved ffprobe packets/frames JSON plus an
// independent BMFF mvhd/mdhd/tkhd/elst v0/v1 parser. Read-only reference: no
// player verdict, no demuxer/decoder, no best-effort substitution for missing
// PTS. Python<->Swift parity harness in kit: scenario digest diff.
// Mac/Metal NOT_TESTED.

