// AUTHORED_R4 replacement, r5 source revision (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 17071B/8d1921fd...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: local software demux/decode adapter.
// Provider lock (P1): FFmpeg 8.0.1 @ 894da5ca, private-prefix headers/libs only.
// NOT_RUN: no compile/importer/native acceptance has run. FIXTURE-SPEC.json binds
// each finding (team2 D01-D16 + architect r4 REVISE points) to a NOT_RUN fixture.
// Header ABI (AVFrame/AVPacket field layout incl. flags (AV_FRAME_FLAG_KEY), AVPixFmtDescriptor
// fields) is pinned by the P1 provider header set and remains UNVERIFIED here.
//
// B6-STEREO-FFMPEG (2026-11-22, lane: stereo/photon; narrow shared-adapter
// ownership per Ops assignment): selected-stream stereo metadata/decode-time
// event boundary on the QUALIFIED v7 StereoStreamMetadataTransport vocabulary.
// TRACK observations real-parse the SELECTED stream's codecpar side data at
// open-commit (Matroska StereoMode / MP4 st3d + spherical). No CODEC-tier
// emission exists: FFmpeg n7.1 propagates container coded side data onto
// decoded frames (Z4C v9 evidence 62548b46), so frame-level side data cannot
// prove codec origin and is suppressed rather than falsely promoted.
// Every event carries the full binding context (sourceID + openGeneration +
// presentationEpoch + exact selection) for the transport's context-bound
// admission. Nothing is synthesized from generic title/format text; absence
// emits nothing; no 180/360 discrimination is derived (session authority).
// v9 (Z4C evidence 09629212): the pinned provider is FFmpeg n7.1, so the
// packet getter is the THREE-ARGUMENT array form
// av_packet_side_data_get(coded_side_data, nb_coded_side_data, type); the
// stereo3d/spherical headers export NO from_side_data helpers, so the two
// payloads are read with EXPLICIT SIZE CHECKS at their documented struct
// offsets (AVStereo3D: type@0, flags@4, both Int32; AVSphericalMapping:
// projection@0, Int32) via loadUnaligned. That struct layout is
// pinned-provider header ABI and remains UNVERIFIED here, exactly like the
// header-ABI note above. The enum-to-spmeta mapping is pure and Linux-tested
// (StereoSideDataMap; the stereo-transport-tests target that carried T37-T41 was retired 2026-12-10, see STATE.md).
//
// Threading honesty: nativeQueue is a serial DispatchQueue - NOT a pinned host
// thread and NOT G1 host-thread proof. It provides turn-serialization only.
