#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>
#include <cmath>
typedef void chain_t;
struct Lib { void* dl; chain_t* (*create)(const char*,int,int,int); void (*destroy)(chain_t*);
  void (*process)(chain_t*,float*,int64_t); int (*off)(chain_t*,const float*,float*,int64_t); };
int main(int argc,char**argv){
  Lib L; L.dl=dlopen(argv[1],RTLD_NOW|RTLD_LOCAL);
  L.create=(decltype(L.create))dlsym(L.dl,"hushu_chain_create"); L.destroy=(decltype(L.destroy))dlsym(L.dl,"hushu_chain_destroy");
  L.process=(decltype(L.process))dlsym(L.dl,"hushu_chain_process"); L.off=(decltype(L.off))dlsym(L.dl,"hushu_chain_process_offline");
  int sr=44100; int64_t frames=132300;
  std::vector<float> sig(frames); uint64_t s=12345;
  for(auto&v:sig){ s=s*6364136223846793005ULL+1442695040888963407ULL; v=(float)((s>>33)*(1.0/2147483648.0)*0.05-0.025); }
  chain_t* h=L.create("hit_detect;transient_restore_hd",sr,1,441);
  std::vector<float> live(frames,0.f);
  for(int64_t p=0;p<frames;p+=441){ int64_t n=std::min<int64_t>(441,frames-p);
    std::vector<float> b(n); memcpy(b.data(),sig.data()+p,4*n); L.process(h,b.data(),n); memcpy(live.data()+p,b.data(),4*n);}    
  std::vector<float> off(frames,0.f); L.off(h,sig.data(),off.data(),frames);
  int64_t sh=4096; int64_t last=-1, cnt=0; double mx=0;
  for(int64_t i=0;i+sh<frames;i++) if(memcmp(&live[i+sh],&off[i],4)!=0){cnt++; last=i; double d=fabs((double)live[i+sh]-off[i]); if(d>mx)mx=d;}
  printf("mismatches=%lld last=%lld (of %lld) max=%g -> all before sample %lld\n",(long long)cnt,(long long)last,(long long)(frames-sh),mx,(long long)(last+sh));
  return 0;
}
