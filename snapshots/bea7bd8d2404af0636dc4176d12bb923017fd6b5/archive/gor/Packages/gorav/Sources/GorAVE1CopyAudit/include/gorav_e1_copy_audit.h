// AUTHORED NEW (2026-12-10, P30/E1-native-gate prep lane lane/gor/e1-native-prep).
//
// Portable CPU-frame-copy audit for the E1 native gate
// (LEDGER ENGINE-E1-native-gate: "Native E1 asserts hwdec=videotoolbox and
// CPU frame copies=0 for h264/hevc/hevc10"; ENGINE-E1-zero-copy: VT ->
// IOSurface CVPixelBuffer -> CVMetalTextureCache -> Metal, zero CPU frame
// copies / zero CPU YUV-RGB).
//
// WHY THIS EXISTS AS C: the counters and the gate verdict must be provable
// without a Mac. The same core is imported by L3HardwareSession (the single
// writer of the receipt's P30 counters) and compiled standalone by
// Sources/GorAVE1CopyAudit/tests/run-portable.sh, which drives FAKE frame
// flows through it on any host with a C compiler. A counter that the Swift
// side increments on its own is decoration; here the numbers come from this
// file, so the tested behaviour is the shipped behaviour.
//
// RULES THIS FILE ENFORCES
//   1. A copy is counted at the operation that copies bytes, never inferred
//      from a configure line, a codec name or an "armed" flag.
//   2. Every copy point has a name (gorav_e1_copy_point) and its own bucket,
//      so a gate failure can say WHERE the copy happened.
//   3. The verdict is binary and zero-tolerant: one CPU copy in 300 frames
//      still fails the gate.
//   4. After gorav_e1_audit_close() nothing is recorded any more: counters
//      cannot drift after the session they describe has ended.
//
// THREADING: single writer. The product calls every entry point on the
// decoder's L3 queue (FFmpegSoftwareDecoder.l3OnQueue); this core has no
// internal locking by design, so a caller that breaks that rule breaks the
// counters.
#ifndef GORAV_E1_COPY_AUDIT_H
#define GORAV_E1_COPY_AUDIT_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Opaque session handle. Deliberately forward-declared: Swift imports it as
// OpaquePointer, so no layout can be mirrored by hand.
typedef struct gorav_e1_audit gorav_e1_audit;

// Every place in the product that copies frame bytes on the CPU.
typedef enum {
    // L3HardwareSession.processReceivedFrame: av_hwframe_transfer_data on a
    // VT frame (the non-zero-copy receive variant).
    GORAV_E1_CP_HW_TRANSFER_FRAME = 1,
    // L3HardwareSession.transferToSoftwareCopy: the zero-copy lane's typed
    // fallback transfer.
    GORAV_E1_CP_HW_TRANSFER_DERIVED = 2,
    // ShellFrameSource.leasedYUV420: borrow.planeCopy(index:) - ONE PLANE per
    // count. Three counts per 4:2:0 frame.
    GORAV_E1_CP_PRESENT_PLANE_LEASE = 3,
    // ShellFrameSource.derivedYUV420: decoder.framePlaneCopyDerived planes -
    // ONE PLANE per count.
    GORAV_E1_CP_PRESENT_PLANE_DERIVED = 4,
    // L3HardwareSession.noteCPUFrameCopies: the un-attributed caller hook.
    // It exists so a future out-of-class copy site has a typed bucket, and it
    // is counted like any other copy (the gate does not forgive it).
    GORAV_E1_CP_EXTERNAL_NOTE = 5,
    GORAV_E1_CP__COUNT = 6
} gorav_e1_copy_point;

// The codec matrix the gate covers. Named by the caller (the fixture), never
// inferred from a decode path: hevc vs hevc10 is a bit-depth fact of the file.
typedef enum {
    GORAV_E1_CODEC_UNKNOWN = 0,
    GORAV_E1_CODEC_H264 = 1,
    GORAV_E1_CODEC_HEVC = 2,
    GORAV_E1_CODEC_HEVC10 = 3
} gorav_e1_codec;

// Verdict reason bits. A gate failure names every reason that holds.
enum {
    GORAV_E1_R_CODEC_UNKNOWN = 1u << 0,
    GORAV_E1_R_HWDEC_INACTIVE = 1u << 1, // hwdec != videotoolbox at verdict time
    GORAV_E1_R_NO_FRAMES = 1u << 2,      // frames_expected <= 0 or vt == 0
    GORAV_E1_R_FRAME_COUNT = 1u << 3,    // vt frames != frames_expected
    GORAV_E1_R_CPU_COPIES = 1u << 4,     // any counted CPU frame copy
    GORAV_E1_R_CPU_YUV2RGB = 1u << 5,    // any CPU YUV->RGB conversion
    GORAV_E1_R_IOSURFACE_ZERO = 1u << 6, // no IOSurface-backed presented frame
    GORAV_E1_R_IOSURFACE_SHORT = 1u << 7,// fewer IOSurface frames than VT frames
    GORAV_E1_R_FALLBACK_REASON = 1u << 8,// the session took a typed fallback
    GORAV_E1_R_COUNTER_OVERFLOW = 1u << 9
};

#define GORAV_E1_LINE_CAP 512

// Lifecycle. create() returns NULL only on allocation failure.
gorav_e1_audit *gorav_e1_audit_create(void);
void gorav_e1_audit_destroy(gorav_e1_audit *audit);
// Zeroes every counter and clears closed/overflow/hwdec/fallback.
void gorav_e1_audit_reset(gorav_e1_audit *audit);
// Freezes the session: every later record/note call is ignored. Idempotent.
void gorav_e1_audit_close(gorav_e1_audit *audit);

// Decode-mode facts. note_hwdec(1) on a successful VT attach, (0) on detach or
// a confirmed software reopen. The gate reads the CURRENT mode, matching
// Receipt.activeCurrent.
void gorav_e1_audit_note_hwdec(gorav_e1_audit *audit, int active);
// First reason wins; later reasons never overwrite it (Receipt.fallbackReason
// stickiness, same contract as L3HardwareSession.noteFallbackReason).
void gorav_e1_audit_note_fallback(gorav_e1_audit *audit, const char *reason);

// Records. n <= 0 is ignored (a negative count is never accepted). All of them
// are no-ops once the audit is closed.
void gorav_e1_audit_record_copy(gorav_e1_audit *audit, gorav_e1_copy_point point, int32_t n);
void gorav_e1_audit_record_vt_passthrough(gorav_e1_audit *audit, int32_t n);
void gorav_e1_audit_record_iosurface(gorav_e1_audit *audit, int32_t n);
void gorav_e1_audit_record_conversion(gorav_e1_audit *audit, int32_t n);

// Readers (0 / NULL on a NULL audit).
int64_t gorav_e1_audit_cpu_copies(const gorav_e1_audit *audit);
int64_t gorav_e1_audit_copies_at(const gorav_e1_audit *audit, gorav_e1_copy_point point);
int64_t gorav_e1_audit_vt_frames(const gorav_e1_audit *audit);
int64_t gorav_e1_audit_iosurface_frames(const gorav_e1_audit *audit);
int64_t gorav_e1_audit_conversions(const gorav_e1_audit *audit);
int gorav_e1_audit_hwdec_active(const gorav_e1_audit *audit);
int gorav_e1_audit_is_closed(const gorav_e1_audit *audit);
int gorav_e1_audit_overflowed(const gorav_e1_audit *audit);
// NULL when no fallback reason was recorded.
const char *gorav_e1_audit_fallback_reason(const gorav_e1_audit *audit);

// One-line run report for ops. Deterministic field order, -1 on a NULL audit
// or a too-small buffer, otherwise the written length.
//   E1COPYAUDIT hwdec=videotoolbox vt=300 iosurface=300 cpuCopies=0
//   cpuYUVtoRGB=0 copies{hwTransfer=0,hwTransferDerived=0,planeLease=0,
//   planeDerived=0,external=0} fallback=- closed=no
int gorav_e1_audit_line(const gorav_e1_audit *audit, char *buf, size_t cap);

// The gate. Returns 1 when the audit passes for `codec` over
// `frames_expected` frames, 0 otherwise. `reasons` (optional) receives the
// OR of the GORAV_E1_R_* bits that hold; `line` (optional) receives
//   E1GATE codec=hevc10 frames=300 verdict=PASS reasons=- copies{hwTransfer=0,
//   hwTransferDerived=0,planeLease=0,planeDerived=0,external=0}
// or verdict=FAIL reasons=cpuCopies,frameCount (reason names in bit order). The
// per-bucket counts are on EVERY gate line, so a FAIL names the bucket that
// fed it instead of showing one flat cpuCopies total.
int gorav_e1_gate_evaluate(const gorav_e1_audit *audit, gorav_e1_codec codec,
                           int64_t frames_expected, unsigned *reasons,
                           char *line, size_t cap);

const char *gorav_e1_codec_name(gorav_e1_codec codec);
const char *gorav_e1_copy_point_name(gorav_e1_copy_point point);

#ifdef __cplusplus
}
#endif

#endif // GORAV_E1_COPY_AUDIT_H
