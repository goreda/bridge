// AUTHORED NEW (2026-12-10, P30/E1-native-gate prep lane lane/gor/e1-native-prep).
//
// Host-independent test for the E1 CPU-frame-copy audit. It runs on Linux with
// nothing but a C compiler (tests/run-portable.sh), because the gate's claim
// ("cpuCopies=0 on the hwdec=videotoolbox path") must be provable without a
// Mac and without Swift.
//
// WHAT IT PROVES, AND WHY IT IS NOT A DECORATION TEST
//   The fake pipeline below does the copying ITSELF: every fake plane copy is a
//   real memcpy into a real buffer, and the test keeps its OWN witness counters
//   (witness_copies / witness_conversions) that the audit cannot see. The
//   assertions then compare the audit's numbers with the witness's numbers. A
//   counter that is incremented somewhere else, or not at all, cannot agree
//   with an independent count of the memcpys that actually ran. Both directions
//   are checked: the zero-copy flow must show 0 while frames are presented, and
//   the fallback flow must show exactly the copies that ran.
#include "../include/gorav_e1_copy_audit.h"

#include <stdio.h>
#include <string.h>

static int checks = 0;
static int failures = 0;

static void check(int cond, const char *what) {
    checks++;
    if (!cond) {
        failures++;
        printf("FAIL %s\n", what);
    }
}

// ---------------------------------------------------------------------------
// Fake frame flow. Geometry is deliberately tiny; the point is the accounting,
// not pixels. Planes: Y 4x4, U 2x2, V 2x2 (4:2:0).
// ---------------------------------------------------------------------------
#define Y_BYTES 16
#define C_BYTES 4

typedef struct {
    unsigned char y[Y_BYTES];
    unsigned char u[C_BYTES];
    unsigned char v[C_BYTES];
    int is_vt;      // decoded by the hardware path (VT pixel format)
    long long pts;
} fake_frame;

typedef struct {
    fake_frame frame;
    unsigned char dst_y[Y_BYTES];
    unsigned char dst_u[C_BYTES];
    unsigned char dst_v[C_BYTES];
    unsigned char rgba[Y_BYTES * 4];
} fake_pipeline;

// Witness counters: the test's own record of the work it performed.
static long long witness_copies = 0;
static long long witness_conversions = 0;

// The ONE place the fake pipeline copies a plane. It both does the work and
// bumps the witness, exactly as the product does at its copy points.
static void fake_plane_copy(unsigned char *dst, const unsigned char *src, size_t n) {
    memcpy(dst, src, n);
    witness_copies++;
}

// The fake av_hwframe_transfer_data: it copies a WHOLE frame (three planes) and
// is witnessed as ONE frame copy, because that is the unit the receipt counts
// at GORAV_E1_CP_HW_TRANSFER_FRAME.
static void fake_frame_transfer(fake_pipeline *p) {
    memcpy(p->dst_y, p->frame.y, Y_BYTES);
    memcpy(p->dst_u, p->frame.u, C_BYTES);
    memcpy(p->dst_v, p->frame.v, C_BYTES);
    witness_copies++;
}

// The ONE place the fake pipeline converts YUV->RGB on the CPU.
static void fake_yuv_to_rgb(fake_pipeline *p) {
    for (int i = 0; i < Y_BYTES; i++) {
        p->rgba[i * 4 + 0] = p->dst_y[i];
        p->rgba[i * 4 + 1] = p->dst_u[i % C_BYTES];
        p->rgba[i * 4 + 2] = p->dst_v[i % C_BYTES];
        p->rgba[i * 4 + 3] = 255;
    }
    witness_conversions++;
}

static void fake_fill(fake_frame *f, long long pts, int is_vt) {
    memset(f->y, (int)(pts & 0xff), sizeof(f->y));
    memset(f->u, 128, sizeof(f->u));
    memset(f->v, 64, sizeof(f->v));
    f->pts = pts;
    f->is_vt = is_vt;
}

// Receive step, mirroring L3HardwareSession:
//   zero-copy armed + VT frame  -> processReceivedFrameZeroCopy (no transfer)
//   otherwise a VT frame        -> processReceivedFrame (av_hwframe_transfer_data)
//   software frame              -> untouched on both variants
static void fake_receive(gorav_e1_audit *audit, fake_pipeline *p, int zero_copy_armed) {
    if (!p->frame.is_vt) return; // software frames pass through uncounted
    if (zero_copy_armed) {
        gorav_e1_audit_record_vt_passthrough(audit, 1);
        return;
    }
    fake_frame_transfer(p);
    gorav_e1_audit_record_copy(audit, GORAV_E1_CP_HW_TRANSFER_FRAME, 1);
}

// Present step, mirroring ShellFrameSource:
//   VT lease payload  -> IOSurface-backed present, no CPU bytes touched
//   leased/derived    -> borrow.planeCopy per plane + YUV->RGB on the CPU
static void fake_present(gorav_e1_audit *audit, fake_pipeline *p, int zero_copy_armed) {
    if (p->frame.is_vt && zero_copy_armed) {
        gorav_e1_audit_record_iosurface(audit, 1);
        return;
    }
    fake_plane_copy(p->dst_y, p->frame.y, Y_BYTES);
    fake_plane_copy(p->dst_u, p->frame.u, C_BYTES);
    fake_plane_copy(p->dst_v, p->frame.v, C_BYTES);
    gorav_e1_audit_record_copy(audit, GORAV_E1_CP_PRESENT_PLANE_LEASE, 3);
    fake_yuv_to_rgb(p);
    gorav_e1_audit_record_conversion(audit, 1);
}

static void fake_run(gorav_e1_audit *audit, int frames, int is_vt, int zero_copy_armed) {
    fake_pipeline p;
    for (int i = 0; i < frames; i++) {
        memset(&p, 0, sizeof(p));
        fake_fill(&p.frame, i, is_vt);
        fake_receive(audit, &p, zero_copy_armed);
        fake_present(audit, &p, zero_copy_armed);
    }
}

static void reset_witness(void) {
    witness_copies = 0;
    witness_conversions = 0;
}

// ---------------------------------------------------------------------------
// Scenarios
// ---------------------------------------------------------------------------
static void test_defaults_and_empty_gate(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    check(a != NULL, "create returns a session");
    check(gorav_e1_audit_cpu_copies(a) == 0, "default cpuCopies is 0");
    check(gorav_e1_audit_vt_frames(a) == 0, "default vt frames is 0");
    check(gorav_e1_audit_iosurface_frames(a) == 0, "default iosurface is 0");
    check(gorav_e1_audit_conversions(a) == 0, "default conversions is 0");
    check(gorav_e1_audit_hwdec_active(a) == 0, "default hwdec is inactive");
    check(gorav_e1_audit_fallback_reason(a) == NULL, "default fallback is none");
    check(gorav_e1_audit_is_closed(a) == 0, "default is open");
    // An empty audit can never pass: nothing was presented.
    unsigned reasons = 0;
    char line[GORAV_E1_LINE_CAP];
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_H264, 30, &reasons, line, sizeof(line)) == 0,
          "empty audit fails the gate");
    check((reasons & GORAV_E1_R_HWDEC_INACTIVE) != 0, "empty audit fails on hwdec");
    check((reasons & GORAV_E1_R_NO_FRAMES) != 0, "empty audit fails on frames");
    check(strstr(line, "verdict=FAIL") != NULL &&
          strstr(line, "copies{hwTransfer=0,hwTransferDerived=0,planeLease=0,planeDerived=0,external=0}") != NULL,
          "empty gate line says FAIL and still prints every bucket");
    gorav_e1_audit_destroy(a);
}

static void test_zero_copy_flow_all_codecs(void) {
    const gorav_e1_codec codecs[3] = {GORAV_E1_CODEC_H264, GORAV_E1_CODEC_HEVC, GORAV_E1_CODEC_HEVC10};
    const char *names[3] = {"h264", "hevc", "hevc10"};
    for (int c = 0; c < 3; c++) {
        gorav_e1_audit *a = gorav_e1_audit_create();
        reset_witness();
        gorav_e1_audit_note_hwdec(a, 1);
        fake_run(a, 75, 1, 1);
        unsigned reasons = 0;
        char line[GORAV_E1_LINE_CAP];
        int pass = gorav_e1_gate_evaluate(a, codecs[c], 75, &reasons, line, sizeof(line));
        char what[160];
        snprintf(what, sizeof(what), "%s zero-copy flow passes the gate", names[c]);
        check(pass == 1, what);
        snprintf(what, sizeof(what), "%s zero-copy flow has no reasons", names[c]);
        check(reasons == 0, what);
        snprintf(what, sizeof(what), "%s zero-copy: cpuCopies 0 with 75 frames presented", names[c]);
        check(gorav_e1_audit_cpu_copies(a) == 0 && gorav_e1_audit_vt_frames(a) == 75, what);
        snprintf(what, sizeof(what), "%s zero-copy: every VT frame came from an IOSurface", names[c]);
        check(gorav_e1_audit_iosurface_frames(a) == 75, what);
        snprintf(what, sizeof(what), "%s zero-copy: no CPU YUV->RGB", names[c]);
        check(gorav_e1_audit_conversions(a) == 0, what);
        // The witness did no copying either: the claim and the work agree.
        snprintf(what, sizeof(what), "%s zero-copy flow performed zero plane copies", names[c]);
        check(witness_copies == 0 && witness_conversions == 0, what);
        gorav_e1_audit_destroy(a);
    }
}

static void test_fallback_flow_counts_real_copies(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    reset_witness();
    gorav_e1_audit_note_hwdec(a, 1);
    // Armed for zero-copy, but every frame takes the typed derived fallback:
    // 3 plane copies + 1 conversion per frame on the present path.
    fake_pipeline p;
    for (int i = 0; i < 30; i++) {
        memset(&p, 0, sizeof(p));
        fake_fill(&p.frame, i, 1);
        gorav_e1_audit_record_vt_passthrough(a, 1); // receive stayed zero-copy
        gorav_e1_audit_record_iosurface(a, 1);
        fake_plane_copy(p.dst_y, p.frame.y, Y_BYTES);
        fake_plane_copy(p.dst_u, p.frame.u, C_BYTES);
        fake_plane_copy(p.dst_v, p.frame.v, C_BYTES);
        gorav_e1_audit_record_copy(a, GORAV_E1_CP_PRESENT_PLANE_LEASE, 3);
        fake_yuv_to_rgb(&p);
        gorav_e1_audit_record_conversion(a, 1);
    }
    check(gorav_e1_audit_cpu_copies(a) == 90, "fallback: 3 plane copies x 30 frames = 90");
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_PRESENT_PLANE_LEASE) == 90,
          "fallback: the copies are attributed to the lease plane point");
    check(gorav_e1_audit_conversions(a) == 30, "fallback: 30 CPU YUV->RGB conversions");
    // The counter and the work agree in the failing direction too.
    check(witness_copies == gorav_e1_audit_cpu_copies(a),
          "fallback: audit cpuCopies equals the memcpys the pipeline ran");
    check(witness_conversions == gorav_e1_audit_conversions(a),
          "fallback: audit conversions equals the conversions the pipeline ran");
    unsigned reasons = 0;
    char line[GORAV_E1_LINE_CAP];
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 30, &reasons, line, sizeof(line)) == 0,
          "fallback: gate FAILS even though every frame was VT-decoded");
    check((reasons & GORAV_E1_R_CPU_COPIES) != 0, "fallback: reason names cpuCopies");
    check((reasons & GORAV_E1_R_CPU_YUV2RGB) != 0, "fallback: reason names cpuYUVtoRGB");
    check(strstr(line, "reasons=cpuCopies,cpuYUVtoRGB") != NULL, "fallback: reason names in bit order");
    gorav_e1_audit_destroy(a);
}

static void test_one_copy_in_300_frames_still_fails(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 300, 1, 1);
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_EXTERNAL_NOTE, 1);
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC10, 300, &reasons, NULL, 0) == 0,
          "one copy in 300 frames fails the gate");
    check((reasons & GORAV_E1_R_CPU_COPIES) != 0, "single copy is still a cpuCopies reason");
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_EXTERNAL_NOTE) == 1,
          "the unattributed hook is counted, not forgiven");
    gorav_e1_audit_destroy(a);
}

static void test_hw_transfer_variant_counts(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    reset_witness();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 10, 1, 0); // unarmed: receive transfers each VT frame
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_HW_TRANSFER_FRAME) == 10,
          "unarmed receive: one counted transfer per VT frame");
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_PRESENT_PLANE_LEASE) == 30,
          "unarmed present: three counted plane copies per frame");
    check(gorav_e1_audit_cpu_copies(a) == 40, "unarmed: 10 transfers + 30 plane copies");
    check(gorav_e1_audit_vt_frames(a) == 0, "unarmed: no zero-copy passthrough counted");
    check(witness_copies == gorav_e1_audit_cpu_copies(a), "unarmed: audit equals witnessed memcpys");
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_H264, 10, &reasons, NULL, 0) == 0,
          "unarmed path fails the zero-copy gate");
    check((reasons & GORAV_E1_R_NO_FRAMES) != 0, "unarmed path has no vt frames");
    gorav_e1_audit_destroy(a);
}

static void test_derived_transfer_attribution(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    // transferToSoftwareCopy: the derived-copy transfer, counted separately so a
    // report can say which fallback ran.
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_HW_TRANSFER_DERIVED, 1);
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_PRESENT_PLANE_DERIVED, 3);
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_HW_TRANSFER_DERIVED) == 1,
          "derived transfer is attributed to its own point");
    check(gorav_e1_audit_copies_at(a, GORAV_E1_CP_PRESENT_PLANE_DERIVED) == 3,
          "derived plane copies are attributed to their own point");
    check(gorav_e1_audit_cpu_copies(a) == 4, "derived points roll up into cpuCopies");
    char line[GORAV_E1_LINE_CAP];
    gorav_e1_audit_line(a, line, sizeof(line));
    check(strstr(line, "hwTransferDerived=1") != NULL && strstr(line, "planeDerived=3") != NULL,
          "audit line names the per-point counts");
    gorav_e1_audit_destroy(a);
}

static void test_failed_transfer_is_not_a_copy(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    // A transfer that FAILS copies nothing, so nothing may be recorded. The
    // product's contract (l4-hwdecode-tests W2) is the same: a failed
    // av_hwframe_transfer_data is an error, never a counted CPU copy.
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_HW_TRANSFER_FRAME, 0);
    check(gorav_e1_audit_cpu_copies(a) == 0, "a zero-count record adds nothing");
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_HW_TRANSFER_FRAME, -3);
    check(gorav_e1_audit_cpu_copies(a) == 0, "a negative count is refused, never subtracted");
    gorav_e1_audit_destroy(a);
}

static void test_reason_and_mode_facts(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    gorav_e1_audit_note_fallback(a, "vt-frame-transfer-failed");
    gorav_e1_audit_note_fallback(a, "second-reason");
    check(strcmp(gorav_e1_audit_fallback_reason(a), "vt-frame-transfer-failed") == 0,
          "first fallback reason sticks");
    fake_run(a, 5, 1, 1);
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 5, &reasons, NULL, 0) == 0,
          "a session that took a fallback fails even with clean counters");
    check((reasons & GORAV_E1_R_FALLBACK_REASON) != 0, "fallback is its own reason");
    gorav_e1_audit_note_hwdec(a, 0); // software reopen
    check(gorav_e1_audit_hwdec_active(a) == 0, "detach clears the current decode mode");
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 5, &reasons, NULL, 0) == 0,
          "hwdec=no fails the gate");
    check((reasons & GORAV_E1_R_HWDEC_INACTIVE) != 0, "hwdec reason is named");
    gorav_e1_audit_destroy(a);
}

static void test_iosurface_rules(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 10, 1, 1);
    gorav_e1_audit *b = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(b, 1);
    // Frames passed through as VT but never proven IOSurface-backed.
    gorav_e1_audit_record_vt_passthrough(b, 10);
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(b, GORAV_E1_CODEC_HEVC, 10, &reasons, NULL, 0) == 0,
          "VT frames with no IOSurface proof fail");
    check((reasons & GORAV_E1_R_IOSURFACE_ZERO) != 0, "zero IOSurface is its own reason");
    // Partial: 9 of 10 presented from the surface lease.
    gorav_e1_audit *c = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(c, 1);
    gorav_e1_audit_record_vt_passthrough(c, 10);
    gorav_e1_audit_record_iosurface(c, 9);
    check(gorav_e1_gate_evaluate(c, GORAV_E1_CODEC_HEVC, 10, &reasons, NULL, 0) == 0,
          "a short IOSurface count fails");
    check((reasons & GORAV_E1_R_IOSURFACE_SHORT) != 0, "short IOSurface is its own reason");
    gorav_e1_audit_destroy(a);
    gorav_e1_audit_destroy(b);
    gorav_e1_audit_destroy(c);
}

static void test_frame_count_and_codec_rules(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 20, 1, 1);
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 21, &reasons, NULL, 0) == 0,
          "a frame-count mismatch fails (20 counted, 21 expected)");
    check((reasons & GORAV_E1_R_FRAME_COUNT) != 0, "frame-count mismatch is its own reason");
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_UNKNOWN, 20, &reasons, NULL, 0) == 0,
          "an unnamed codec fails: the matrix is h264/hevc/hevc10 only");
    check((reasons & GORAV_E1_R_CODEC_UNKNOWN) != 0, "unknown codec is its own reason");
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 0, &reasons, NULL, 0) == 0,
          "zero expected frames fails");
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC, 20, &reasons, NULL, 0) == 1,
          "the same audit passes when the codec and count are right");
    gorav_e1_audit_destroy(a);
}

static void test_close_freezes_counters(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 12, 1, 1);
    gorav_e1_audit_close(a);
    check(gorav_e1_audit_is_closed(a) == 1, "close marks the session closed");
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_HW_TRANSFER_FRAME, 5);
    gorav_e1_audit_record_vt_passthrough(a, 5);
    gorav_e1_audit_record_iosurface(a, 5);
    gorav_e1_audit_record_conversion(a, 5);
    gorav_e1_audit_note_hwdec(a, 0);
    gorav_e1_audit_note_fallback(a, "late-reason");
    check(gorav_e1_audit_cpu_copies(a) == 0, "no copy recorded after close");
    check(gorav_e1_audit_vt_frames(a) == 12, "vt count frozen at close");
    check(gorav_e1_audit_iosurface_frames(a) == 12, "iosurface count frozen at close");
    check(gorav_e1_audit_conversions(a) == 0, "no conversion recorded after close");
    check(gorav_e1_audit_hwdec_active(a) == 1, "decode mode frozen at close");
    check(gorav_e1_audit_fallback_reason(a) == NULL, "no late fallback after close");
    unsigned reasons = 0;
    check(gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_H264, 12, &reasons, NULL, 0) == 1,
          "a closed, clean session still passes");
    gorav_e1_audit_close(a); // idempotent
    check(gorav_e1_audit_is_closed(a) == 1, "close is idempotent");
    gorav_e1_audit_destroy(a);
}

static void test_reset_and_monotonicity(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 4, 1, 1);
    gorav_e1_audit_record_copy(a, GORAV_E1_CP_PRESENT_PLANE_LEASE, 3);
    int64_t before = gorav_e1_audit_cpu_copies(a);
    fake_run(a, 4, 1, 1);
    check(gorav_e1_audit_cpu_copies(a) == before, "counters never move on a zero-copy pass");
    gorav_e1_audit_reset(a);
    check(gorav_e1_audit_cpu_copies(a) == 0 && gorav_e1_audit_vt_frames(a) == 0 &&
              gorav_e1_audit_hwdec_active(a) == 0 && gorav_e1_audit_is_closed(a) == 0,
          "reset clears counters, mode and the closed flag");
    gorav_e1_audit_close(a);
    gorav_e1_audit_reset(a);
    check(gorav_e1_audit_is_closed(a) == 0, "reset reopens a closed session for a new run");
    gorav_e1_audit_destroy(a);
}

static void test_line_format_is_stable(void) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, 1);
    fake_run(a, 300, 1, 1);
    char line[GORAV_E1_LINE_CAP];
    int n = gorav_e1_audit_line(a, line, sizeof(line));
    check(n > 0, "audit line writes");
    const char *expected =
        "E1COPYAUDIT hwdec=videotoolbox vt=300 iosurface=300 cpuCopies=0 cpuYUVtoRGB=0 "
        "copies{hwTransfer=0,hwTransferDerived=0,planeLease=0,planeDerived=0,external=0} "
        "fallback=- closed=no";
    if (strcmp(line, expected) != 0) printf("  audit line: %s\n", line);
    check(strcmp(line, expected) == 0, "audit line has the exact documented field order");
    char tiny[8];
    check(gorav_e1_audit_line(a, tiny, sizeof(tiny)) == -1, "a short buffer is refused, not truncated");
    check(gorav_e1_audit_line(NULL, line, sizeof(line)) == -1, "a NULL audit is refused");
    char gate[GORAV_E1_LINE_CAP];
    gorav_e1_gate_evaluate(a, GORAV_E1_CODEC_HEVC10, 300, NULL, gate, sizeof(gate));
    check(strcmp(gate,
                 "E1GATE codec=hevc10 frames=300 verdict=PASS reasons=- "
                 "copies{hwTransfer=0,hwTransferDerived=0,planeLease=0,planeDerived=0,external=0}") == 0,
          "gate line has the exact documented shape, per-bucket counts included");
    gorav_e1_audit_destroy(a);
}

static void test_names(void) {
    check(strcmp(gorav_e1_codec_name(GORAV_E1_CODEC_H264), "h264") == 0, "codec name h264");
    check(strcmp(gorav_e1_codec_name(GORAV_E1_CODEC_HEVC), "hevc") == 0, "codec name hevc");
    check(strcmp(gorav_e1_codec_name(GORAV_E1_CODEC_HEVC10), "hevc10") == 0, "codec name hevc10");
    check(strcmp(gorav_e1_codec_name(GORAV_E1_CODEC_UNKNOWN), "unknown") == 0, "codec name unknown");
    check(strcmp(gorav_e1_copy_point_name(GORAV_E1_CP_PRESENT_PLANE_LEASE), "planeLease") == 0,
          "copy point name planeLease");
    check(strcmp(gorav_e1_copy_point_name(GORAV_E1_CP_HW_TRANSFER_FRAME), "hwTransfer") == 0,
          "copy point name hwTransfer");
    check(strcmp(gorav_e1_copy_point_name(GORAV_E1_CP_EXTERNAL_NOTE), "external") == 0,
          "copy point name external");
}

int main(void) {
    test_defaults_and_empty_gate();
    test_zero_copy_flow_all_codecs();
    test_fallback_flow_counts_real_copies();
    test_one_copy_in_300_frames_still_fails();
    test_hw_transfer_variant_counts();
    test_derived_transfer_attribution();
    test_failed_transfer_is_not_a_copy();
    test_reason_and_mode_facts();
    test_iosurface_rules();
    test_frame_count_and_codec_rules();
    test_close_freezes_counters();
    test_reset_and_monotonicity();
    test_line_format_is_stable();
    test_names();

    if (failures > 0) {
        printf("E1_COPY_AUDIT FAIL checks=%d failures=%d\n", checks, failures);
        return 1;
    }
    printf("E1_COPY_AUDIT PASS checks=%d failures=0\n", checks);
    return 0;
}
