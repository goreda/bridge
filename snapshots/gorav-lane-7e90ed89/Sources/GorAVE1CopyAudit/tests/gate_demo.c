/* Fake-frame flow for the E1 gate, no Mac, no Swift, no decoder:
   drives the same C core the Swift gate binary reads, and prints the
   E1GATE verdict line for each scenario. */
#include <stdio.h>
#include <string.h>
#include "gorav_e1_copy_audit.h"

static void run(const char *name, gorav_e1_codec codec, int64_t frames,
                int vt_frames, int hwdec, gorav_e1_copy_point point, int copies) {
    gorav_e1_audit *a = gorav_e1_audit_create();
    gorav_e1_audit_note_hwdec(a, hwdec);
    for (int i = 0; i < vt_frames; i++) {
        gorav_e1_audit_record_vt_passthrough(a, 1);
        gorav_e1_audit_record_iosurface(a, 1);
    }
    if (copies > 0) gorav_e1_audit_record_copy(a, point, copies);
    unsigned reasons = 0;
    char line[GORAV_E1_LINE_CAP];
    int pass = gorav_e1_gate_evaluate(a, codec, frames, &reasons, line, sizeof line);
    char audit[256];
    gorav_e1_audit_line(a, audit, sizeof audit);
    printf("[%s]\n  %s\n  %s\n  -> gate returns %d\n", name, audit, line, pass);
    gorav_e1_audit_destroy(a);
}

int main(void) {
    run("A clean zero-copy run", GORAV_E1_CODEC_H264, 300, 300, 1, 0, 0);
    run("B zero frames (empty run is not a pass)", GORAV_E1_CODEC_HEVC, 300, 0, 1, 0, 0);
    run("C present-path plane copies (3)", GORAV_E1_CODEC_HEVC10, 300, 300, 1,
        GORAV_E1_CP_PRESENT_PLANE_LEASE, 3);
    run("D hw transfer frame copies (1)", GORAV_E1_CODEC_HEVC, 300, 300, 1,
        GORAV_E1_CP_HW_TRANSFER_FRAME, 1);
    run("E derived plane copies (2)", GORAV_E1_CODEC_HEVC10, 300, 300, 1,
        GORAV_E1_CP_PRESENT_PLANE_DERIVED, 2);
    run("F external note (tap plane copy, 3)", GORAV_E1_CODEC_H264, 300, 300, 1,
        GORAV_E1_CP_EXTERNAL_NOTE, 3);
    run("G hwdec not videotoolbox", GORAV_E1_CODEC_H264, 300, 300, 0, 0, 0);
    run("H codec unnamed", GORAV_E1_CODEC_UNKNOWN, 300, 300, 1, 0, 0);
    return 0;
}
