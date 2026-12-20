#!/usr/bin/env python3
"""Tests for the provider probe build (Linux analogue; native macOS clang and Darwin SDK headers are NOT run here).

1. prologue: the first lines of gor_export.c (everything before the first #include) are compiled against a shim that hides st_mtimespec and mkdtemp
   unless _DARWIN_C_SOURCE is set, with __APPLE__ forced, -std=c11 -Wall -Werror. Removing the _DARWIN_C_SOURCE define must make it fail (mutant).
   A second compile on the real libc without __APPLE__ proves the non-Apple branch still builds under strict POSIX.
2. diag: a failed probe build prints the command line and the first 2000 and last 2000 chars of stderr, bounded.
Usage: python3 tools/test_export_provider_probe.py"""
import importlib.util, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
C = os.path.join(ROOT, "Sources/gorencode/gor_export.c")
CC = os.environ.get("CC", "cc")

SHIM = """#include <stdint.h>
#include <stddef.h>
struct gor_ts { long tv_sec; long tv_nsec; };
struct stat {
#ifdef _DARWIN_C_SOURCE
  struct gor_ts st_mtimespec;
#else
  long st_mtime; long st_mtimensec;
#endif
  int st_dev;
};
#ifdef _DARWIN_C_SOURCE
char *mkdtemp(char *);
#endif
"""
USE = """
int64_t f(struct stat *s) { return GOR_MTIME_NS(s); }
#ifdef __APPLE__
char *g(char *t) { return mkdtemp(t); }
#endif
"""
REAL = """#include <sys/stat.h>
#include <stdlib.h>
#include <stdint.h>
int64_t f(struct stat *s) { return GOR_MTIME_NS(s); }
char *g(char *t) { return mkdtemp(t); }
"""

def prologue(text):
    out = []
    for line in text.split("\n"):
        if line.startswith("#include"): break
        out.append(line)
    return "\n".join(out) + "\n"

def compile_c(src, flags):
    with tempfile.TemporaryDirectory() as d:
        p = os.path.join(d, "t.c"); open(p, "w").write(src)
        r = subprocess.run([CC, "-std=c11", "-Wall", "-Werror", "-c", p, "-o", os.path.join(d, "t.o")] + flags, capture_output=True, text=True)
        return r.returncode, r.stderr

def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + ((" :: " + detail) if detail and not ok else ""))
    return ok

def main():
    text = open(C).read(); pro = prologue(text); good = True
    first_inc = text.find("#include"); dpos = text.find("#define _DARWIN_C_SOURCE")
    good &= check("define precedes the first include", 0 <= text.find("#define _POSIX_C_SOURCE") < dpos < first_inc)
    rc, err = compile_c(pro + SHIM + USE, ["-D__APPLE__"]); good &= check("apple shim, prologue as shipped", rc == 0, err[:300])
    mut = pro.replace("#define _DARWIN_C_SOURCE 1", "")
    rc, err = compile_c(mut + SHIM + USE, ["-D__APPLE__"]); good &= check("mutant without the define must FAIL", rc != 0 and ("st_mtimespec" in err), err[:200])
    rc, err = compile_c(pro + REAL, []); good &= check("real libc, no __APPLE__, strict POSIX", rc == 0, err[:300])
    spec = importlib.util.spec_from_file_location("ers", os.path.join(HERE, "export_render_stack.py")); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    with tempfile.TemporaryDirectory() as d:
        stub = os.path.join(d, "cc")
        open(stub, "w").write("#!/bin/sh\n{ printf 'FIRSTMARK'; head -c 20000 /dev/zero | tr '\\000' x; printf 'LASTMARK'; } >&2\nexit 1\n"); os.chmod(stub, 0o755)
        try:
            m.probe("/nonexistent-prefix", "-lfoo", stub); msg = ""
        except SystemExit as e:
            msg = str(e)
    good &= check("diag: failed build exits with a message", msg.startswith("probe build failed (rc 1)"), msg[:120])
    good &= check("diag: command line present", "command: " + stub in msg or "command: " in msg and "-lfoo" in msg)
    good &= check("diag: first and last chars kept", "FIRSTMARK" in msg and msg.rstrip().endswith("LASTMARK"))
    good &= check("diag: bounded", len(msg) < 2000 + 2000 + 2000 + 600, str(len(msg)))
    good &= check("bounded(): short text unchanged, tail=0 drops the tail", m.bounded("abc") == "abc" and m.bounded("x" * 5000, 10, 0).endswith("omitted ...]\n"))
    print("NOT_RUN: native macOS clang, Darwin SDK headers, the real provider link")
    return 0 if good else 1

if __name__ == "__main__": sys.exit(main())
