// HLSCacheBudget: gorav's pinned HLS VOD preparation budget (SUPPORT only).
// Row: GORAV-CACHE-PARITY. HLS in gorav is a download-then-open-local model:
// HLSVODSource.prepare fetches whole segments into a caller-owned private
// directory and the decoder opens the prepared files as LOCAL sources, so
// the mpv-shaped CacheTuningPolicy for .hlsVOD stays at the launch baseline
// (the decode open is a local open) and HLS's per-source cache substance
// lives HERE, at prepare time, in these budget constants.
// Every value is GOR-PINNED from gorav main c1431906
// Sources/GorAVPlaybackCore/HLSVODSource.swift: playlist fetch cap 1 MiB
// (:45 master, :55 variant), init-segment cap min(total, 4 MiB) (:76),
// segment cap min(total, 16 MiB) (:80), total budget default 64 MiB (:37),
// request timeout 10 s / resource timeout 20 s (:108), URLSession cache and
// cookie storage explicitly disabled (:109). Immutable value; no I/O here.
import Foundation

