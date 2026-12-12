// AUTHORED NEW (2026-12-10, P30/E1-native-gate prep lane lane/gor/e1-native-prep).
// Portable implementation of gorav_e1_copy_audit.h. No Apple headers, no
// allocation per event, no I/O: it must compile and run anywhere a C compiler
// exists (that is the point - see the header).
#include "gorav_e1_copy_audit.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct gorav_e1_audit {
    int64_t copies[GORAV_E1_CP__COUNT];
    int64_t cpu_copies;   // sum of copies[] - kept so a reader cannot disagree
    int64_t vt_frames;
    int64_t iosurface_frames;
    int64_t conversions;
    int hwdec_active;
    int closed;
    int overflowed;
    char fallback[96];    // empty = none
};

static void saturating_add(int64_t *slot, int64_t n, int *overflowed) {
    if (n <= 0) return;
    if (*slot > INT64_MAX - n) {
        *slot = INT64_MAX;
        *overflowed = 1;
        return;
    }
    *slot += n;
}

gorav_e1_audit *gorav_e1_audit_create(void) {
    gorav_e1_audit *audit = (gorav_e1_audit *)calloc(1, sizeof(*audit));
    return audit;
}

void gorav_e1_audit_destroy(gorav_e1_audit *audit) { free(audit); }

void gorav_e1_audit_reset(gorav_e1_audit *audit) {
    if (audit == NULL) return;
    memset(audit, 0, sizeof(*audit));
}

void gorav_e1_audit_close(gorav_e1_audit *audit) {
    if (audit == NULL) return;
    audit->closed = 1;
}

void gorav_e1_audit_note_hwdec(gorav_e1_audit *audit, int active) {
    if (audit == NULL || audit->closed) return;
    audit->hwdec_active = active ? 1 : 0;
}

void gorav_e1_audit_note_fallback(gorav_e1_audit *audit, const char *reason) {
    if (audit == NULL || audit->closed) return;
    if (audit->fallback[0] != '\0') return; // first reason sticks
    if (reason == NULL || reason[0] == '\0') return;
    // Bounded copy: a reason is a HUD token, never a free-form paragraph.
    size_t cap = sizeof(audit->fallback) - 1;
    size_t n = strlen(reason);
    if (n > cap) n = cap;
    memcpy(audit->fallback, reason, n);
    audit->fallback[n] = '\0';
}

void gorav_e1_audit_record_copy(gorav_e1_audit *audit, gorav_e1_copy_point point, int32_t n) {
    if (audit == NULL || audit->closed) return;
    if (n <= 0) return;
    if ((int)point <= 0 || (int)point >= (int)GORAV_E1_CP__COUNT) return;
    saturating_add(&audit->copies[(int)point], (int64_t)n, &audit->overflowed);
    saturating_add(&audit->cpu_copies, (int64_t)n, &audit->overflowed);
}

void gorav_e1_audit_record_vt_passthrough(gorav_e1_audit *audit, int32_t n) {
    if (audit == NULL || audit->closed || n <= 0) return;
    saturating_add(&audit->vt_frames, (int64_t)n, &audit->overflowed);
}

void gorav_e1_audit_record_iosurface(gorav_e1_audit *audit, int32_t n) {
    if (audit == NULL || audit->closed || n <= 0) return;
    saturating_add(&audit->iosurface_frames, (int64_t)n, &audit->overflowed);
}

void gorav_e1_audit_record_conversion(gorav_e1_audit *audit, int32_t n) {
    if (audit == NULL || audit->closed || n <= 0) return;
    saturating_add(&audit->conversions, (int64_t)n, &audit->overflowed);
}

int64_t gorav_e1_audit_cpu_copies(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->cpu_copies;
}

int64_t gorav_e1_audit_copies_at(const gorav_e1_audit *audit, gorav_e1_copy_point point) {
    if (audit == NULL) return 0;
    if ((int)point <= 0 || (int)point >= (int)GORAV_E1_CP__COUNT) return 0;
    return audit->copies[(int)point];
}

int64_t gorav_e1_audit_vt_frames(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->vt_frames;
}

int64_t gorav_e1_audit_iosurface_frames(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->iosurface_frames;
}

int64_t gorav_e1_audit_conversions(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->conversions;
}

int gorav_e1_audit_hwdec_active(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->hwdec_active;
}

int gorav_e1_audit_is_closed(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->closed;
}

int gorav_e1_audit_overflowed(const gorav_e1_audit *audit) {
    return audit == NULL ? 0 : audit->overflowed;
}

const char *gorav_e1_audit_fallback_reason(const gorav_e1_audit *audit) {
    if (audit == NULL || audit->fallback[0] == '\0') return NULL;
    return audit->fallback;
}

const char *gorav_e1_codec_name(gorav_e1_codec codec) {
    switch (codec) {
    case GORAV_E1_CODEC_H264: return "h264";
    case GORAV_E1_CODEC_HEVC: return "hevc";
    case GORAV_E1_CODEC_HEVC10: return "hevc10";
    default: return "unknown";
    }
}

const char *gorav_e1_copy_point_name(gorav_e1_copy_point point) {
    switch (point) {
    case GORAV_E1_CP_HW_TRANSFER_FRAME: return "hwTransfer";
    case GORAV_E1_CP_HW_TRANSFER_DERIVED: return "hwTransferDerived";
    case GORAV_E1_CP_PRESENT_PLANE_LEASE: return "planeLease";
    case GORAV_E1_CP_PRESENT_PLANE_DERIVED: return "planeDerived";
    case GORAV_E1_CP_EXTERNAL_NOTE: return "external";
    default: return "invalid";
    }
}

static int format_into(char *buf, size_t cap, const char *fmt, ...) {
    if (buf == NULL || cap == 0) return -1;
    va_list args;
    va_start(args, fmt);
    int written = vsnprintf(buf, cap, fmt, args);
    va_end(args);
    if (written < 0 || (size_t)written >= cap) {
        buf[0] = '\0';
        return -1;
    }
    return written;
}

int gorav_e1_audit_line(const gorav_e1_audit *audit, char *buf, size_t cap) {
    if (audit == NULL) return -1;
    const char *fallback = gorav_e1_audit_fallback_reason(audit);
    return format_into(buf, cap,
                       "E1COPYAUDIT hwdec=%s vt=%lld iosurface=%lld cpuCopies=%lld cpuYUVtoRGB=%lld "
                       "copies{hwTransfer=%lld,hwTransferDerived=%lld,planeLease=%lld,planeDerived=%lld,external=%lld} "
                       "fallback=%s closed=%s",
                       audit->hwdec_active ? "videotoolbox" : "no",
                       (long long)audit->vt_frames,
                       (long long)audit->iosurface_frames,
                       (long long)audit->cpu_copies,
                       (long long)audit->conversions,
                       (long long)audit->copies[GORAV_E1_CP_HW_TRANSFER_FRAME],
                       (long long)audit->copies[GORAV_E1_CP_HW_TRANSFER_DERIVED],
                       (long long)audit->copies[GORAV_E1_CP_PRESENT_PLANE_LEASE],
                       (long long)audit->copies[GORAV_E1_CP_PRESENT_PLANE_DERIVED],
                       (long long)audit->copies[GORAV_E1_CP_EXTERNAL_NOTE],
                       fallback == NULL ? "-" : fallback,
                       audit->closed ? "yes" : "no");
}

// Reason bits in bit order, so the line is stable for ops greps.
static const struct {
    unsigned bit;
    const char *name;
} k_reason_names[] = {
    {GORAV_E1_R_CODEC_UNKNOWN, "codecUnknown"},
    {GORAV_E1_R_HWDEC_INACTIVE, "hwdecInactive"},
    {GORAV_E1_R_NO_FRAMES, "noFrames"},
    {GORAV_E1_R_FRAME_COUNT, "frameCount"},
    {GORAV_E1_R_CPU_COPIES, "cpuCopies"},
    {GORAV_E1_R_CPU_YUV2RGB, "cpuYUVtoRGB"},
    {GORAV_E1_R_IOSURFACE_ZERO, "iosurfaceZero"},
    {GORAV_E1_R_IOSURFACE_SHORT, "iosurfaceShort"},
    {GORAV_E1_R_FALLBACK_REASON, "fallbackReason"},
    {GORAV_E1_R_COUNTER_OVERFLOW, "counterOverflow"},
};

static int append_reason_names(unsigned reasons, char *buf, size_t cap) {
    size_t used = 0;
    int any = 0;
    size_t count = sizeof(k_reason_names) / sizeof(k_reason_names[0]);
    for (size_t i = 0; i < count; i++) {
        if ((reasons & k_reason_names[i].bit) == 0) continue;
        int n = snprintf(buf + used, cap - used, "%s%s", any ? "," : "", k_reason_names[i].name);
        if (n < 0 || (size_t)n >= cap - used) return -1;
        used += (size_t)n;
        any = 1;
    }
    if (!any) {
        if (cap < 2) return -1;
        buf[0] = '-';
        buf[1] = '\0';
    }
    return 0;
}

int gorav_e1_gate_evaluate(const gorav_e1_audit *audit, gorav_e1_codec codec,
                           int64_t frames_expected, unsigned *reasons,
                           char *line, size_t cap) {
    unsigned bits = 0;
    if (audit == NULL) {
        bits = GORAV_E1_R_NO_FRAMES;
    } else {
        if (codec != GORAV_E1_CODEC_H264 && codec != GORAV_E1_CODEC_HEVC &&
            codec != GORAV_E1_CODEC_HEVC10) {
            bits |= GORAV_E1_R_CODEC_UNKNOWN;
        }
        if (!audit->hwdec_active) bits |= GORAV_E1_R_HWDEC_INACTIVE;
        if (frames_expected <= 0 || audit->vt_frames <= 0) bits |= GORAV_E1_R_NO_FRAMES;
        else if (audit->vt_frames != frames_expected) bits |= GORAV_E1_R_FRAME_COUNT;
        if (audit->cpu_copies != 0) bits |= GORAV_E1_R_CPU_COPIES;
        if (audit->conversions != 0) bits |= GORAV_E1_R_CPU_YUV2RGB;
        if (audit->iosurface_frames <= 0) bits |= GORAV_E1_R_IOSURFACE_ZERO;
        else if (audit->iosurface_frames < audit->vt_frames) bits |= GORAV_E1_R_IOSURFACE_SHORT;
        if (gorav_e1_audit_fallback_reason(audit) != NULL) bits |= GORAV_E1_R_FALLBACK_REASON;
        if (audit->overflowed) bits |= GORAV_E1_R_COUNTER_OVERFLOW;
    }
    if (reasons != NULL) *reasons = bits;
    int pass = (bits == 0) ? 1 : 0;
    if (line != NULL && cap > 0) {
        char names[192];
        if (append_reason_names(bits, names, sizeof(names)) != 0) {
            line[0] = '\0';
        } else if (format_into(line, cap,
                               "E1GATE codec=%s frames=%lld verdict=%s reasons=%s "
                               "copies{hwTransfer=%lld,hwTransferDerived=%lld,planeLease=%lld,"
                               "planeDerived=%lld,external=%lld}",
                               gorav_e1_codec_name(codec), (long long)frames_expected,
                               pass ? "PASS" : "FAIL", names,
                               (long long)gorav_e1_audit_copies_at(audit, GORAV_E1_CP_HW_TRANSFER_FRAME),
                               (long long)gorav_e1_audit_copies_at(audit, GORAV_E1_CP_HW_TRANSFER_DERIVED),
                               (long long)gorav_e1_audit_copies_at(audit, GORAV_E1_CP_PRESENT_PLANE_LEASE),
                               (long long)gorav_e1_audit_copies_at(audit, GORAV_E1_CP_PRESENT_PLANE_DERIVED),
                               (long long)gorav_e1_audit_copies_at(audit, GORAV_E1_CP_EXTERNAL_NOTE)) < 0) {
            line[0] = '\0';
        }
    }
    return pass;
}
