#include <dlfcn.h>
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <vector>
typedef void chain_t;
struct Lib {
    void* dl; 
    chain_t* (*create)(const char*,int,int,int);
    void (*destroy)(chain_t*);
    int (*process)(chain_t*,float*,int64_t);
    bool load(const char* p){ dl=dlopen(p,RTLD_NOW|RTLD_LOCAL); if(!dl) return false;
        create=(decltype(create))dlsym(dl,"hushu_chain_create");
        destroy=(decltype(destroy))dlsym(dl,"hushu_chain_destroy");
        process=(decltype(process))dlsym(dl,"hushu_chain_process");
        return create&&destroy&&process; }
};
int main(int argc, char** argv) {
    Lib L; if(!L.load(argv[1])) return 2;
    // 1) create with block above the stage limit (16384 > 8192/10554)
    chain_t* big = L.create("hit_detect;transient_restore_hd", 44100, 1, 16384);
    printf("create_block_16384: %s\n", big ? "CREATED" : "NULL");
    if (big) L.destroy(big);
    // 2) oversize process: create block=128, process 256
    chain_t* c = L.create("hit_detect", 44100, 1, 128);
    if (!c) { printf("create128 failed\n"); return 1; }
    std::vector<float> buf(256, 0.25f);
    int rc = -999;
    try { rc = L.process(c, buf.data(), 256); }
    catch (...) { printf("process_256_of_128: EXCEPTION crossed C boundary\n"); L.destroy(c); return 0; }
    printf("process_256_of_128: rc=%d buffer_untouched=%d\n", rc, buf[0]==0.25f && buf[255]==0.25f);
    L.destroy(c);
    return 0;
}
