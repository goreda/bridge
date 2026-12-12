#!/usr/bin/env python3
"""Compile exact production timing declarations against fixed parity vectors.

No package changes, FFmpeg, network, account or native device is needed.
"""
import argparse
import hashlib
from pathlib import Path
import subprocess
import tempfile

# Pin moved 584f22a0 -> bf5e709b on 2026-12-11. PlaybackCore.swift changed in c9388078
# (seek gate stalePulls counter) and 5d90e4a7 (subtitle visibility start state). The four
# extracted declarations are byte-identical before and after both commits, and the 24 + 5
# corpus vectors pass against this file. A later change to the file still needs this review.
SOURCE_SHA256 = 'bf5e709bcf79be5f02a0800c3f56589f18b04088788e88a9d6585f4140ef5c77'
DECLARATIONS = ('public enum FrameDecision:', 'public struct MediaWallAnchor:',
                'public enum SyncMaster:', 'public struct AVSyncDecider:')

def extract(source, marker):
    # These four declarations have balanced braces and no brace-bearing strings.
    start = source.index(marker)
    brace = source.index('{', start)
    depth = 1
    end = brace + 1
    while depth:
        if source[end] == '{': depth += 1
        elif source[end] == '}': depth -= 1
        end += 1
    return source[start:end]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--swiftc', default='swiftc')
    args = parser.parse_args()
    raw = args.source.read_bytes()
    actual = hashlib.sha256(raw).hexdigest()
    if actual != SOURCE_SHA256:
        raise SystemExit('source pin mismatch: expected ' + SOURCE_SHA256 + ' actual ' + actual)
    root = Path(__file__).resolve().parents[2]
    text = raw.decode('utf-8')
    declarations = '\n\n'.join(extract(text, m) for m in DECLARATIONS)
    with tempfile.TemporaryDirectory(prefix='clock-parity-') as scratch:
        scratch = Path(scratch)
        extracted = scratch / 'TimingDeclarations.swift'
        binary = scratch / 'clock-parity'
        extracted.write_text(declarations + '\n')
        subprocess.run([args.swiftc, '-parse-as-library', str(extracted),
                        str(root / 'Tests/parity/ClockParity.swift'), '-o', str(binary)], check=True, timeout=60)
        corpus = root / 'fixtures/corpus/clock-parity.json'
        if not corpus.is_file():
            corpus = root / 'archive/fixtures/corpus/clock-parity.json'
        if not corpus.is_file():
            raise SystemExit('clock parity corpus missing: no fixtures/corpus/clock-parity.json and no archive/fixtures/corpus/clock-parity.json')
        print('corpus ' + str(corpus.relative_to(root)))
        subprocess.run([str(binary), str(corpus)], check=True, timeout=10)
    print('SOURCE_SHA256 ' + actual)
    print('Scope: extracted production timing declarations; not FramePump, native display, audio, HDR or full-package parity.')

if __name__ == '__main__':
    main()
