// 1ns-63(a) spot check: rev6 live vs offline differ only by the delay trim.
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>
#include <cmath>
typedef void chain_t;
struct Lib { void* dl; chain_t* (*create)(const char*,int,int,int); void (*destroy)(chain_t*);
  void (*process)(chain_t*,float*,int64_t); int (*off)(chain_t*,const float*,float*,int64_t);
  bool load(const char* p){ dl=dlopen(p,RTLD_NOW|RTLD_LOCAL); if(!dl) return false;
    create=(decltype(create))dlsym(dl,"hushu_chain_create"); destroy=(decltype(destroy))dlsym(dl,"hushu_chain_destroy");
    process=(decltype(process))dlsym(dl,"hushu_chain_process"); off=(decltype(off))dlsym(dl,"hushu_chain_process_offline");
    return create&&destroy&&process&&off; } };
int main(int argc,char**argv){
  Lib L; if(!L.load(argv[1])) return 2;
  const char* chains[2]={"hit_detect","hit_detect;transient_restore_hd"};
  int shifts[2]={2048,4096};
  for(int ci=0;ci<2;ci++){
    int sr=44100; int64_t frames=132300;
    std::vector<float> sig(frames);
    uint64_t s=12345; // simple LCG hiss
    for(auto&v:sig){ s=s*6364136223846793005ULL+1442695040888963407ULL; v=(float)((s>>33)*(1.0/2147483648.0)*0.05-0.025); }
    chain_t* h=L.create(chains[ci],sr,1,441);
    std::vector<float> live(frames,0.f);
    for(int64_t p=0;p<frames;p+=441){ int64_t n=std::min<int64_t>(441,frames-p);
      std::vector<float> b(n); memcpy(b.data(),sig.data()+p,4*n); L.process(h,b.data(),n); memcpy(live.data()+p,b.data(),4*n);}    
    std::vector<float> off(frames,0.f); L.off(h,sig.data(),off.data(),frames);
    L.destroy(h);
    int64_t sh=shifts[ci], bad=0, first=-1;
    for(int64_t i=0;i+sh<frames;i++) if(memcmp(&live[i+sh],&off[i],4)!=0){bad++; if(first<0)first=i;}
    printf("%s: shifted(%lld) live vs offline mismatches=%lld first=%lld (of %lld)\n",chains[ci],(long long)sh,(long long)bad,(long long)first,(long long)(frames-sh));
  }
  return 0;
}
