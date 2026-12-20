#!/usr/bin/env python3
# build.sh's whisper.cpp pin: four assignments, the sha check and its exit before the tarball is opened, and the guarded insertion.
import os, re, sys
tree = sys.argv[1]
p = os.path.join(tree, "archive/gor/build.sh")
if not os.path.isfile(p):
    print("SCOPE missing %s" % p); sys.exit(1)
lines = open(p, encoding="utf-8").read().split("\n")
text = "\n".join(lines)
findings = 0
checks = 0
PINS = {
    "whisper_pin_version": 'v1.9.6',
    "whisper_pin_sha256": '7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445',
    "whisper_pin_root": '$project_root/.gor-whisper',
    "whisper_src_dir": '$whisper_pin_root/whisper.cpp-${whisper_pin_version#v}',
}
pins = 0
for name, want in PINS.items():
    m = re.search(r'^%s="([^"]*)"\s*$' % re.escape(name), text, re.M)
    got = m.group(1) if m else "<absent>"
    checks += 1
    if got == want:
        pins += 1
    else:
        print("PIN_VALUE %s %s" % (name, got)); findings += 1
sha_line = [n for n, l in enumerate(lines, 1) if "shasum -a 256 -c -" in l and "whisper_pin_sha256" in l]
tar_line = [n for n, l in enumerate(lines, 1) if re.search(r'tar -xzf "\$whisper_tar"', l)]
checks += 1
if not sha_line or not tar_line:
    print("SHA_OR_TAR missing sha=%s tar=%s" % (bool(sha_line), bool(tar_line))); findings += 1
else:
    arm = "\n".join(lines[sha_line[0] - 1:sha_line[0] + 1])
    if sha_line[0] < tar_line[0] and "exit 1" in arm:
        pass
    else:
        print("SHA_BEFORE_TAR sha=%d tar=%d exit_arm=%s" % (sha_line[0], tar_line[0], "exit 1" in arm)); findings += 1
checks += 1
guard = re.search(r"grep -q 'add_subdirectory\(whisper-live\)'", text)
insert = re.search(r"sed -i '' '/add_subdirectory\(deprecation-warning\)/i\\\n\s*add_subdirectory\(whisper-live\)", text)
if guard and insert:
    pass
else:
    print("INSERT_RULE guard=%s insert=%s" % (bool(guard), bool(insert))); findings += 1
print("WHISPER_PIN %s pins=%d checks=%d" % ("OK" if findings == 0 else "FAIL", pins, checks))
sys.exit(0 if findings == 0 else 1)
