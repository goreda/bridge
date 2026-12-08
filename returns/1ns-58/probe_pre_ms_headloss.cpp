// 1ns-58: pre_ms head-loss matrix for transient_restore_hd (measurement only).
// Drives the stage directly (internal access via private->public to read the
// applied weight wh_), reference = hiss+hits, processed input = hiss only, so
// the stage's correction d = bandpass(hit) exactly and the applied correction
// is w*d. Nothing is listened to; no audio is written.
#include <vector>
#include <complex>
#include <memory>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <algorithm>
#include <map>
#include <string>
#include <cstdint>
#include <iostream>
#include <sstream>
#include <fstream>
#define private public
#define protected public
#include "../w/hushu-v8/src/stages/transient_restore_hd.cpp"
#undef private
#undef protected
using namespace std;
using namespace hushu;
static const int SR = 44100;
struct Rng { uint64_t s; float u() { float a=0; for(int k=0;k<12;k++){ s=s*6364136223846793005ull+1442695040888963407ull; a+=(float)((s>>33)&0xFFFFFF)/8388608.0f-1.0f;} return a/3.464f; } };
int main(int argc, char** argv) {
    const char* csvpath = argc > 1 ? argv[1] : "matrix_cells.csv";
    const char* hitspath = argc > 2 ? argv[2] : "matrix_hits.csv";
    const char* detpath = argc > 3 ? argv[3] : "detections.csv";
    vector<double> pres = {5,10,15,20,25,30,40}; if (const char* pe_ = getenv("PRES")) { pres.clear(); stringstream ss_(pe_); string t_; while (getline(ss_, t_, ',')) pres.push_back(atof(t_.c_str())); }
    const int blks[] = {128,441,1024};
    const char* cname[] = {"ghost","medium","deep"};
    // amplitude per intended class (calibrated against the stage's own classifier, see log)
    double amp_env[3] = {0.0,0.0,1.0};
    if (const char* e = getenv("AMP_GHOST")) amp_env[0] = atof(e); else amp_env[0] = 0.04;
    if (const char* e = getenv("AMP_MED")) amp_env[1] = atof(e); else amp_env[1] = 0.25;
    const int offs[] = {0,18,37,55,73,92,110,127};
    const int NH = 8;
    const int N = 8 * SR;
    const int64_t PRIME = 44160, BASE = 88320, SPACE = 26496; // multiples of 128
    const int HITLEN = (int)(0.05*SR);
    const int BUMPWIN = (int)(0.018*SR); // fixed "bump energy" window: 18 ms from onset (hold 8 + rel 10 default)
    FILE* fc = fopen(csvpath, "w"); FILE* fh = fopen(hitspath, "w"); FILE* fd = fopen(detpath, "w");
    fprintf(fc, "class,block,pre_ms,pre_samples,hits,detected,hits_lost_head,worst_lost_samples,worst_lost_energy_db_of_bump,max_abs_peak_diff,max_peak_diff_frac_of_input_peak,wrong_class_hits\n");
    fprintf(fh, "class,block,pre_ms,hit,onset_abs,onset_mod128,detected,t_on_minus_onset,det_class,lost_samples,lost_energy_db,peak_out,peak_expected,peak_diff_abs,peak_diff_frac_input_peak\n");
    fprintf(fd, "class,block,pre_ms,time_s,strength_db,klass,is_prime\n");
    for (int cls = 0; cls < 3; cls++) {
        double amp = cls==2 ? 1.0 : amp_env[cls];
        double lo_s = 1.0, hi_s = amp; if (cls<2) { lo_s = cls==0 ? 0.0 : 0.07; hi_s = 0.3; const char* e = getenv(cls==0?"LO_G":"LO_M"); if (e) lo_s = atof(e); const char* e2 = getenv(cls==0?"HI_G":"HI_M"); if (e2) hi_s = atof(e2); } else { hi_s = 1.0; }
        // build signals
        vector<float> hiss(N), ref;
        Rng r{12345};
        for (auto& v : hiss) v = r.u() * 0.01f;
        ref = hiss;
        Rng hr{99};
        vector<int64_t> T; T.push_back(PRIME);
        for (int k=0;k<NH;k++) T.push_back(BASE + SPACE*k + offs[k]);
        for (size_t hi=0; hi<T.size(); hi++) {
            double a = 1.0, ls_ = 1.0, hs_ = 1.0; if (hi>0) { ls_ = lo_s; hs_ = hi_s; }
            for (int i=0;i<HITLEN;i++){ double t=i/(double)SR; int64_t idx=T[hi]+i; if(idx<N) ref[idx] += (float)(a*(0.15*ls_*sin(2*M_PI*80*t)*exp(-t/0.06)+0.08*hs_*hr.u()*exp(-t/0.02))); }
        }
        // ideal correction d = bandpass(ref - hiss), same filter design and state
        auto sos = dsp::butter_bandpass(4, 2000.0, 8000.0, SR);
        dsp::SosFilter f1(sos), f2(sos);
        vector<float> dd(N), tmp(N), hh(N);
        for (int i=0;i<N;i++) hh[i]=ref[i]-hiss[i];
        // match stage arithmetic: d = bp(ref)-bp(proc)
        vector<float> bref(N), bproc(N);
        f1.process_block(ref.data(), bref.data(), N); f2.process_block(hiss.data(), bproc.data(), N);
        for (int i=0;i<N;i++) dd[i]=bref[i]-bproc[i];
        for (double pre : pres) for (int blk : blks) {
            if (getenv("ONE") && !(pre==10 && blk==441)) continue;
            auto st = stages::make_transient_restore_hd(2000.0, 8000.0, pre, 8.0, 10.0);
            st->init(SR, 1);
            st->prepare(blk);
            auto* tr = static_cast<stages::TransientRestoreHD*>(st.get());
            vector<float> y(N, 0.0f), w(N, 0.0f); // abs-indexed
            vector<char> have(N, 0);
            for (int p = 0; p < N; p += blk) {
                int n = min(blk, N - p);
                vector<vector<float>> ch(1, vector<float>(hiss.begin()+p, hiss.begin()+p+n));
                vector<vector<float>> rb(1, vector<float>(ref.begin()+p, ref.begin()+p+n));
                BlockContext ctx; ctx.sr=SR; ctx.channels=1; ctx.reference=&rb;
                int64_t clock0 = tr->clock_;
                tr->process_block(ch, ctx);
                int64_t e0 = clock0 - 2048;
                int64_t je = e0 - tr->t0_;
                for (int i=0;i<n;i++) { int64_t a = e0 + i; if (a >= 0 && a < N) { y[a]=ch[0][i]; have[a]=1; if (je+i>=0) w[a]=tr->wh_[je+i]; } }
            }
            // detections
            auto& dets = tr->detections();
            for (auto& d : dets) { bool prime = fabs(d.time_s*SR - PRIME) < 3000; fprintf(fd,"%s,%d,%g,%.6f,%.3f,%d,%d\n",cname[cls],blk,pre,d.time_s,d.strength_db,d.klass,prime?1:0); }
            int nd=0, nlh=0, wrongc=0; int worst_ls=0; double worst_e=-1e9, maxpk=0, maxpkfrac=0;
            for (int hi=1; hi<=NH; hi++) {
                int64_t t0 = T[hi];
                // match detection
                bool det=false; double ton_off=0; int dc=-1;
                for (auto& d : dets) { double ts=d.time_s*SR; if (ts >= t0-1600 && ts <= t0+3000) { det=true; ton_off=ts-t0; dc=d.klass; break; } }
                if (det) { nd++; if (dc != cls) wrongc++; }
                // lost head samples: from onset until w first >= 0.999; undetected: whole hit window
                int ls = 0;
                if (!det) ls = HITLEN; else { int64_t t=t0; while (t < t0+HITLEN && w[t] < 0.999f) { t++; } ls = (int)(t - t0); }
                double Eb=0, El=0;
                for (int i=0;i<BUMPWIN;i++) { double dv=dd[t0+i]; Eb+=dv*dv; if (i < ls) El += (1.0-w[t0+i])*(1.0-w[t0+i])*dv*dv; }
                double edb = El>0 ? 10*log10(El/Eb) : -999.0;
                // peaks over [t0-1500, t0+HITLEN)
                double py=0, pe=0, pin=0;
                for (int64_t t=t0-1500; t<t0+HITLEN; t++) { py=max(py,(double)fabs(y[t])); pe=max(pe,(double)fabs(hiss[t]+dd[t])); pin=max(pin,(double)fabs(ref[t])); }
                double pd = fabs(py-pe);
                fprintf(fh,"%s,%d,%g,%d,%lld,%lld,%d,%.0f,%d,%d,%.2f,%.6f,%.6f,%.6f,%.6f\n",cname[cls],blk,pre,hi,(long long)t0,(long long)(t0%128),det?1:0,ton_off,dc,ls,edb,py,pe,pd,pd/pin);
                if (ls>0) nlh++;
                worst_ls=max(worst_ls,ls); worst_e=max(worst_e,edb); maxpk=max(maxpk,pd); maxpkfrac=max(maxpkfrac,pd/pin);
            }
            fprintf(fc,"%s,%d,%g,%d,%d,%d,%d,%d,%.2f,%.6f,%.6f,%d\n",cname[cls],blk,pre,(int)(pre/1000.0*SR),NH,nd,nlh,worst_ls,worst_e,maxpk,maxpkfrac,wrongc);
        }
    }
    fclose(fc); fclose(fh); fclose(fd);
    return 0;
}
