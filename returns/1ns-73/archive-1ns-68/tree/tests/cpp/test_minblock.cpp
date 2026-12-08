// 1ns-68: minBlockFrames interface (default 0) + create-time enforcement.
// Post-1ns-67 the frame grid locks to the stream, so hit_detect and
// transient_restore_hd keep minimum 0: blocks below the 128-sample hop are
// correct, not refused. What remains of the interim card is the interface,
// the plumbing, and these semantics.
#include "hushu/hushu.h"
#include <cstdio>
#include <initializer_list>
int main() {
    const int sr = 44100, ch = 2;
    if (hushu_chain_create("hit_detect;transient_restore_hd", sr, ch, 31) != nullptr) { fprintf(stderr, "31 accepted\n"); return 1; }
    for (int b : {32, 100, 127, 128, 129, 441, 1000}) {
        hushu_chain_t* c = hushu_chain_create("hit_detect;transient_restore_hd", sr, ch, b);
        if (!c) { fprintf(stderr, "block %d rejected post-carry\n", b); return 1; }
        hushu_chain_destroy(c);
    }
    hushu_chain_t* c = hushu_chain_create("v7", sr, ch, 32);
    if (!c) { fprintf(stderr, "v7 at 32 rejected\n"); return 1; }
    hushu_chain_destroy(c);
    printf("minblock: floor 32 holds; 32..1000 accepted for hit_detect/TR (stream-locked since 1ns-67); v7-only at 32 accepted\n");
    return 0;
}
