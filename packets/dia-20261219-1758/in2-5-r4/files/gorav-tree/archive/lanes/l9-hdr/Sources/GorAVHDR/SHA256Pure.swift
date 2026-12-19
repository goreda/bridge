// GorAVHDR L5 r5 - pure-Swift SHA-256 (FIPS 180-4). hdr-score must hash real
// bytes on EVERY platform: the r4 CryptoKit-or-nothing fallback could PASS
// with a fake marker (architect finding 6). Deterministic, dependency-free;
// known-answer vectors verified in the checker (abc, empty, 56-byte boundary).
