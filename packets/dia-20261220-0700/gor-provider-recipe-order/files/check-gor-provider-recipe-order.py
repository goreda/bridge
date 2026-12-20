#!/usr/bin/env python3
# The one FFmpeg configure call: its flag count, where --disable-everything sits, and the two conditions the verify stage checks.
import os, re, sys
tree = sys.argv[1]
p = os.path.join(tree, "archive/gor/tools/build-export-provider-macos.sh")
if not os.path.isfile(p):
    print("SCOPE missing %s" % p); sys.exit(1)
lines = open(p, encoding="utf-8").read().split("\n")
start = [n for n, l in enumerate(lines) if "./configure" in l and "--disable-doc" in l]
findings = 0
if len(start) != 1:
    print("CONFIGURE_CALLS %d" % len(start)); sys.exit(1)
i = start[0]
chunk = [lines[i]]
while chunk[-1].rstrip().endswith("\\"):
    i += 1
    chunk.append(lines[i])
blob = " ".join(l.rstrip().rstrip("\\") for l in chunk).split("./configure", 1)[1]
toks = re.findall(r'(?:[^\s"\']+|"[^"]*"|\'[^\']*\')+', blob)
flags = [t for t in toks if t.startswith("--")]
n_disable = flags.index("--disable-everything") + 1 if "--disable-everything" in flags else 0
before = [f.split("=")[0] for f in flags[:n_disable - 1] if f.startswith("--enable-")]
after = len(flags) - n_disable
print("FLAGS %d disable_everything=%d enables_before=%d after=%d" % (len(flags), n_disable, len(before), after))
if len(flags) != 34:
    print("FLAG_COUNT %d" % len(flags)); findings += 1
if n_disable != 7:
    print("DISABLE_POSITION %d" % n_disable); findings += 1
if before != ["--enable-ffprobe"]:
    print("ENABLE_BEFORE %s" % ",".join(before)); findings += 1
if after != 27:
    print("AFTER_COUNT %d" % after); findings += 1
text = "\n".join(lines)
verify_enc = re.search(r"grep -q 'hevc_videotoolbox' \\\n\s*\|\| \{[^\n]*exit 1", text)
verify_asm = re.search(r"strings \"\$PREFIX/lib/libx265\.a\"[^\n]*grep -q 'noasm' \\\n\s*&& \{[^\n]*exit 1", text)
verify = int(bool(verify_enc)) + int(bool(verify_asm))
exits = verify
print("VERIFY enc=%d asm=%d exit_arms=%d" % (int(bool(verify_enc)), int(bool(verify_asm)), exits))
if verify != 2:
    print("VERIFY_CONDITIONS %d" % verify); findings += 1
if exits < 2:
    print("VERIFY_EXITS %d" % exits); findings += 1
print("RECIPE_%s flags=%d disable_everything=%d enables_before=%d after=%d verify=%d"
      % ("OK" if findings == 0 else "FAIL", len(flags), n_disable, len(before), after, verify))
sys.exit(0 if findings == 0 else 1)
