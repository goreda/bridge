#!/usr/bin/env python3
"""Behaviour test of the C bridge's in-memory encoder log ring (gor_export.c, between GOR_LOG_RING_BEGIN/END): extracts the ring block
and compiles it with the system C compiler (no FFmpeg needed): order, wrap, drop count, partial drain, NUL termination. Also pins the
callback shape (default callback first, level filter, ring second) and the Swift/ExportUI drain wiring by source. Skips the compile leg
when no C compiler exists (prints SKIP, rc 0): never a PASS for the behaviour leg then. Mutants (ring and wiring) must fail."""
import pathlib, re, subprocess, sys, tempfile, shutil
R = pathlib.Path(__file__).resolve().parents[2]
C = (R / 'Sources/gorencode/gor_export.c').read_text()
H = (R / 'Sources/gorencode/include/gor_export.h').read_text()
UI = (R / 'Sources/gor/Export/UI.swift').read_text()
BR = (R / 'Sources/gor/Export/Encoding.swift').read_text()
LB = BR

def block(c): return c[c.index('/* GOR_LOG_RING_BEGIN'):c.index('/* GOR_LOG_RING_END */')]
TEST = r'''
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <pthread.h>
#include <stdlib.h>
%s
int main(void) {
  static char b[100000]; memset(b, 'Z', sizeof b); int64_t d = -1;
  if (gor_export_log_drain(b, sizeof b, &d) != 0 || d != 0) return 1;                       /* empty */
  log_put("abc", 3); log_put("def", 3);
  if (gor_export_log_drain(b, sizeof b, &d) != 6 || strcmp(b, "abcdef") || d != 0) return 2; /* order */
  if (gor_export_log_drain(b, sizeof b, &d) != 0) return 3;                                  /* drained */
  char big[GOR_LOG_RING]; for (int i = 0; i < GOR_LOG_RING; i++) big[i] = 'a' + i %% 26;
  log_put("xy", 2); log_put(big, GOR_LOG_RING);                                              /* overwrite 2 oldest */
  int n = gor_export_log_drain(b, sizeof b, &d);
  if (n != GOR_LOG_RING || d != 2 || memcmp(b, big, GOR_LOG_RING)) return 4;
  log_put("12345678", 8); char s[5]; n = gor_export_log_drain(s, sizeof s, &d);               /* partial: cap-1 bytes */
  if (n != 4 || strcmp(s, "1234") || d != 0) return 5;
  n = gor_export_log_drain(s, sizeof s, &d); if (n != 4 || strcmp(s, "5678")) return 6;     /* rest, wrap-safe */
  char huge[GOR_LOG_RING + 10]; memset(huge, 'h', sizeof huge); log_put(huge, sizeof huge);   /* larger than the ring */
  n = gor_export_log_drain(b, sizeof b, &d); if (n != GOR_LOG_RING || d != 10) return 7;
  for (int i = 0; i < 1000; i++) { log_put("0123456789", 10); } n = gor_export_log_drain(b, sizeof b, &d);  /* many small, wraps */
  if (n != 10000 || d != 0 || memcmp(b + 9990, "0123456789", 10)) return 8;
  return 0;
}
'''
def run_c(c):
    cc = shutil.which('cc') or shutil.which('gcc')
    if not cc: return None
    with tempfile.TemporaryDirectory() as t:
        src = pathlib.Path(t) / 't.c'; src.write_text(TEST % block(c))
        r = subprocess.run([cc, '-Wall', '-Werror', '-O1', str(src), '-o', t + '/t', '-lpthread'], capture_output=True, text=True)
        if r.returncode: return 'compile: ' + r.stderr[:300]
        rc = subprocess.run([t + '/t']).returncode
        return None if rc == 0 else 'ring test rc=%d' % rc

def wiring(c, h, ui, br, lb):
    e = []
    if 'int  gor_export_log_drain(char *buf, int cap, int64_t *dropped);' not in h: e.append('header decl')
    cb = c[c.index('static void log_cb('):c.index('static void log_install')]
    if cb.index('av_log_default_callback') > cb.index('log_put'): e.append('default callback must run first')
    if 'level <= av_log_get_level()' not in cb: e.append('level filter')
    if 'pthread_once(&logonce, log_install);' not in c: e.append('install at open')
    if 'av_log_set_callback(log_cb)' not in c: e.append('install call')
    if 'gor_export_log_drain(&buf' not in lb or 'ExportLibavBackend.drainEncoderLog()' not in br: e.append('swift drain chain')
    if 'ExportRunConstruction.drainEncoderLog()' not in ui: e.append('ui drain')
    if 'logEncoderLog("terminal")' not in ui or 'logEncoderLog("after close")' not in ui or 'logEncoderLog("running")' not in ui: e.append('ui drain points')
    if '.global(qos: .utility).async { logEncoderLog("terminal") }' not in ui: e.append('terminal drain must be off main')
    return e

errs = []
r = run_c(C)
if r: errs.append(r)
errs += wiring(C, H, UI, BR, LB)
muts = [
 ('ring drop count', lambda: run_c(C.replace('logdrop += (int64_t)over;', ''))),
 ('ring no wrap', lambda: run_c(C.replace('loghead = (loghead + n) % GOR_LOG_RING;', 'loghead = loghead + n;'))),
 ('ring NUL', lambda: run_c(C.replace('buf[n] = 0; return (int)n;', 'return (int)n;'))),
 ('callback order', lambda: wiring(C.replace('  av_log_default_callback(avcl, level, fmt, vl);\n', '', 1).replace('    pthread_mutex_unlock(&logmu);\n  }\n  va_end(cp);', '    pthread_mutex_unlock(&logmu);\n  }\n  av_log_default_callback(avcl, level, fmt, vl);\n  va_end(cp);'), H, UI, BR, LB)),
 ('no install', lambda: wiring(C.replace('pthread_once(&logonce, log_install);', ''), H, UI, BR, LB)),
 ('terminal on main', lambda: wiring(C, H, UI.replace('.global(qos: .utility).async { logEncoderLog("terminal") }', 'logEncoderLog("terminal")'), BR, LB)),
]
if shutil.which('cc') or shutil.which('gcc'):
    for n, f in muts:
        if not f(): errs.append('mutant not caught: ' + n)
else:
    print('SKIP: no C compiler; behaviour leg NOT_RUN')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: ring behaviour + wiring pinned, %d mutants caught' % len(muts))
