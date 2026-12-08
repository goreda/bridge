#include <cstdio>
#include <initializer_list>
#include "hushu/hushu.h"
int main() {
    const char* chains[3] = {"hit_detect", "transient_restore_hd", "hit_detect;transient_restore_hd"};
    for (int sr : {44100, 48000, 96000})
        for (auto ch : chains) {
            hushu_chain_t* c = hushu_chain_create(ch, sr, 1, 512);
            printf("%s sr=%d delay=%lld\n", ch, sr, c ? (long long)hushu_chain_delay_frames(c) : -1LL);
            if (c) hushu_chain_destroy(c);
        }
    return 0;
}
