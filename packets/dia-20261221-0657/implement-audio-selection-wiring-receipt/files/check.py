#!/usr/bin/env python3
"""implement-audio-selection-wiring-receipt: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
A = (root / 'AudioLegPlan.swift').read_text(encoding='utf-8').split('\n')
D = (root / 'FFmpegSoftwareAudioDecoder.swift').read_text(encoding='utf-8').split('\n')
S = (root / 'GorAVEmbeddedSession.swift').read_text(encoding='utf-8').split('\n')
T = (root / 'admission-tests-main.swift').read_text(encoding='utf-8').split('\n')
def a(n): return A[n - first].strip()
def d(n): return D[n - first].strip()
def s(n): return S[n - first].strip()
def t(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-status-invariant', a(39) == 'public var status: String? { outcome == .live ? nil : AudioLegPlan.videoOnlyStatus }', 'AudioLegPlan:39 %r' % a(39))
check('the-single-token', a(22) == 'public static let videoOnlyStatus = "audio unavailable: video-only"', 'AudioLegPlan:22 %r' % a(22))
check('the-session-uses-that-token', s(325) == 'public static let videoOnlyStatus = AudioLegPlan.videoOnlyStatus', 'session:325 %r' % s(325))
check('the-fallback-is-written-once', d(517) == 'self.audioAdmissionFallback = audioChoice.fallbackNote', 'adapter:517 %r' % d(517))
check('the-fallback-has-no-reader-in-the-session', 'audioAdmissionFallback' not in '\n'.join(S), 'occurrences in the session: %d' % '\n'.join(S).count('audioAdmissionFallback'))
check('the-local-open-passes-a-preference', 'preferredAudioStreamIndex: audioPreferred' in s(1033), 'session:1033 %r' % s(1033))
check('the-local-failure-becomes-video-only', s(1037) == 'audioUnavailableStatus = Self.videoOnlyStatus', 'session:1037 %r' % s(1037))
check('the-track-switch-passes-the-choice', 'preferredAudioStreamIndex: Int32(choice.index)' in s(1308), 'session:1308 %r' % s(1308))
check('the-remote-path-mirrors-it', 'preferredAudioStreamIndex: remoteAudioPreferred' in s(1495) and s(1499) == 'audioUnavailableStatus = Self.videoOnlyStatus', 'session:1495/1499 %r %r' % (s(1495), s(1499)))
check('the-surface-publisher', s(538).startswith('private func publishTrackSurface(videoStreamIndex: Int32?, audioStreamIndex: Int32?)'), 'session:538 %r' % s(538))
check('the-tests-stop-at-A5f', 'A5f' in t(571), 'tests:571 %r' % t(571))
sys.exit(1 if fails else 0)
