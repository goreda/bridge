#!/usr/bin/env python3
"""G-064 arm C, as a gate: the Swift port against the C reference, byte for byte.

WHY THIS GATE EXISTS
Arm C is the only arm that can catch the Swift decoder drifting from the C one on the same fixture. It was run twice by
hand (1ns, and in2 on Swift 6.0.3), and a hand run leaves nothing behind that can go red later. This gate runs the arm
itself, from the packet's own bytes, and refuses to call anything a pass that it did not run.

WHAT IT DOES NOT CARRY
The public bridge carries no product source (owner, 2026-12-25). So the gate pins the packet's files by sha256 and byte
size and reads their bytes from a packet directory the caller supplies; it never carries them. A clone that has no packet
prints NOT_MEASURED, which is the truth about that clone.

THE THREE ANSWERS
  PASS          every input matched its pin, swiftc built the port, and its stdout is byte-identical to the reference
  RED           an input does not match its pin, or the stdout differs from the reference (the first differing byte is named)
  NOT_MEASURED  there is no packet here, or no swiftc here. A gate that cannot run is never green.

THE SCOPE, PRINTED ON EVERY RUN
Parse and CLEAR only; the composed bitmap and palette are not covered. The fixture's two display sets carry no
composition object, so a decoder that composed nothing and a decoder that composed correctly print the same line.

Usage: check-g064-arm-c.py [--packet DIR] [--self-test]
       packet directory from $G064_PACKET when --packet is not given
"""
import argparse
import hashlib
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

SCOPE_PHRASE = "not covered:"
SCOPE = ("G064_ARM_C_SCOPE parse and CLEAR only; not covered: the composed bitmap and the palette - the fixture's "
         "display sets carry no composition object, so this line is true even when the arm is green")


def scope_declared(text):
    """A green line that does not say what it does not cover is the defect this gate exists to refuse.

    The sentence is a condition of passing, not a courtesy note: if the scope text ever loses the phrase, the run is red
    rather than quietly green (2027-01-02, main).
    """
    return SCOPE_PHRASE in text

# The packet's payload, pinned by identity. EXPECTED-c-parity.txt is deliberately NOT pinned: it is the reference the
# comparison is against, and pinning it would turn the negative control (one byte changed in the reference) into an
# input-mismatch instead of a comparison failure, which is a weaker thing to have measured.
PINNED = {
    "pgs.c":               (18266, "0e5b10fbc20282a4945d75c9f1ee3cd583ebde223a44380e8b1bfbb6c849c015"),
    "pgs.h":               (2774,  "a684259c17675c8a3c1d4d1825080a4aa94819c942f37bc1de653cc4f243d174"),
    "tests.c":             (10974, "5918f7be80d2ff9c2ad239531ab73d95bcff8363070b5112b2851d048379856b"),
    "sample.sup":          (474,   "55d5a3b32be5393d2864e6e270cfcf635147fae1ad1d25d28c8240c45e55d96f"),
    "pgs-hello.sup":       (601,   "6750edc6429f8eaba324d4abd67f8eb2186cec3fd187d64d0366f1f20a2ea4eb"),
    "main.swift":          (768,   "5908e53159900f1e1a2f049147df5d15db045026cd0be99cab001a5b262fbf22"),
    "pgs_parity.c":        (1156,  "6eafedc52c87fe6c6cbbdd0283a2a05d87cff38f71dd1d3a7556f0c8890f3acc"),
    "LabPGSDecoder.swift": (18240, "1aca739f857c426ac1e5af1c12d0082d41c5e45efa5718a3332bbbed542cc897"),
}
REFERENCE = "EXPECTED-c-parity.txt"


def first_diff(a, b):
    n = min(len(a), len(b))
    for i in range(n):
        if a[i] != b[i]:
            return i, a[i], b[i]
    if len(a) != len(b):
        return n, (a[n:n + 1] or b"<eof>"), (b[n:n + 1] or b"<eof>")
    return None


def compare(packet):
    """The comparison arm, separated so --self-test can exercise it without a compiler."""
    ref_path = os.path.join(packet, REFERENCE)
    if not os.path.exists(ref_path):
        return "RED", "reference_missing %s" % REFERENCE
    return "READY", open(ref_path, "rb").read()


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--packet", default=os.environ.get("G064_PACKET") or "")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args(argv)
    print(SCOPE)
    if not scope_declared(SCOPE):
        print("G064_ARM_C_RED reason=scope_not_declared - a green line that does not say what it does not cover is the "
              "defect this gate exists to refuse")
        return 1

    if a.self_test:
        with tempfile.TemporaryDirectory() as t:
            ref = b"evt type=2 pts90k=90000 ptsms=1000 rects=0 isum=0 psum=0\n"
            open(os.path.join(t, REFERENCE), "wb").write(ref)
            st, got = compare(t)
            assert st == "READY" and got == ref, "self-test: reference round trip"
            flipped = bytearray(ref); flipped[10] ^= 0x01
            d = first_diff(bytes(flipped), ref)
            assert d and d[0] == 10 and d[1] != d[2], "self-test: one changed byte must be found at its offset"
            assert first_diff(ref, ref) is None, "self-test: equal bytes must compare equal"
            short = ref[:-1]
            assert first_diff(short, ref)[0] == len(short), "self-test: a truncation is a difference at its end"
            assert scope_declared(SCOPE), "self-test: the scope text must declare what it does not cover"
            assert not scope_declared("parse and CLEAR only, all good"), "self-test: a scope text without the phrase must be refused"
        print("G064_ARM_C_SELFTEST_OK checks=6 - the comparator finds one changed byte, its offset and a truncation, and the scope text must declare what it does not cover")
        return 0

    packet = a.packet
    if not packet or not os.path.isdir(packet):
        print("G064_ARM_C_NOT_MEASURED reason=no_packet - pass --packet or set G064_PACKET; a clone that holds no packet "
              "cannot say anything about this arm, and this is not a pass")
        return 3

    missing = [n for n in list(PINNED) + [REFERENCE] if not os.path.exists(os.path.join(packet, n))]
    if missing:
        print("G064_ARM_C_RED reason=input_missing files=%s" % ",".join(sorted(missing)))
        return 1

    for name, (size, digest) in PINNED.items():
        b = open(os.path.join(packet, name), "rb").read()
        if len(b) != size or hashlib.sha256(b).hexdigest() != digest:
            print("G064_ARM_C_RED reason=input_mismatch file=%s bytes=%d expected_bytes=%d sha256=%s expected=%s"
                  % (name, len(b), size, hashlib.sha256(b).hexdigest(), digest))
            return 1

    swiftc = shutil.which("swiftc")
    if not swiftc:
        print("G064_ARM_C_NOT_MEASURED reason=no_swiftc - the inputs matched their pins, and there is no Swift compiler "
              "here to build the port with; this is not a pass")
        return 3

    st, ref = compare(packet)
    if st != "READY":
        print("G064_ARM_C_RED reason=%s" % ref)
        return 1

    with tempfile.TemporaryDirectory() as t:
        exe = os.path.join(t, "pgs_parity_swift")
        build = subprocess.run([swiftc, os.path.join(packet, "main.swift"),
                                os.path.join(packet, "LabPGSDecoder.swift"), "-o", exe],
                               capture_output=True, text=True)
        if build.returncode != 0:
            print("G064_ARM_C_RED reason=build_failed rc=%d stderr=%s"
                  % (build.returncode, (build.stderr or "").strip().splitlines()[-1:] or ""))
            return 1
        run = subprocess.run([exe, os.path.join(packet, "pgs-hello.sup")], capture_output=True)
        if run.returncode != 0:
            print("G064_ARM_C_RED reason=run_failed rc=%d" % run.returncode)
            return 1
        d = first_diff(run.stdout, ref)
        if d is not None:
            off, got, want = d
            print("G064_ARM_C_RED reason=output_differs offset=%d got=%r expected=%r" % (off, got, want))
            return 1
        print("G064_ARM_C_PASS bytes=%d sha256=%s reference=%s swiftc=%s not_covered=composed-bitmap-and-palette - the port's stdout is byte-identical to the "
              "reference the C arm produced" % (len(run.stdout), hashlib.sha256(run.stdout).hexdigest(), REFERENCE,
                                                os.path.basename(swiftc)))
        return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
