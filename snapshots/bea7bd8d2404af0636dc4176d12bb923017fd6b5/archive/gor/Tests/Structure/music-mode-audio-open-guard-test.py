#!/usr/bin/env python3
"""Source-shape guard for the music-mode auto-entry on audio opens (owner 2026-12-09: a .wav opened from
Finder stayed in video mode; opening an audio file must switch to music mode). NOT a behavior test (the
window ease and the mode toggle are AppKit/mpv runtime, NOT_RUN on Linux). Pinned: the audio extension set
is the audio subset of Files.swift playableExts; openMediaFileOnMPV skips the music-mode leave for an audio
open; the file-loaded arm enters music mode for a LOCAL audio path from any route (Finder, open dialog,
drag-drop, fresh-launch argv, playlist advance) and never for streams/URLs (leading-slash guard). Each
mutant below turns the checks RED."""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2]
SRC = (R / 'Sources/gor/Controller/PPController-Crop.swift').read_text()

AUDIO_EXTS = ["mp3", "flac", "wav", "aac", "ogg", "opus", "m4a", "aiff", "wma"]


def check(s):
    errs = []
    # The set is declared once, on PPController, with every supported audio type.
    anchor = 'static let audioOpenFileExtensions: Set<String> = ['
    if anchor not in s:
        errs.append('audioOpenFileExtensions set missing')
    else:
        decl = s[s.index(anchor):s.index(']', s.index(anchor))]
        for ext in AUDIO_EXTS:
            if f'"{ext}"' not in decl:
                errs.append('audio ext dropped from the set: ' + ext)
    # openMediaFileOnMPV: the leave is audio-aware, never unconditional.
    open_body_anchor = 'func openMediaFileOnMPV(_ path:String) {'
    if open_body_anchor not in s:
        errs.append('openMediaFileOnMPV missing')
    else:
        body = s[s.index(open_body_anchor):s.index('func openCameraStreamOnMPV', s.index(open_body_anchor))]
        for n in ['let audioOpen = Self.audioOpenFileExtensions.contains(URL(fileURLWithPath: path).pathExtension.lowercased())',
                  'if !audioOpen, musicModeController?.isMusicMode == true { musicModeController?.toggleMusicMode() }']:
            if n not in body:
                errs.append('audio-aware leave missing: ' + n[:60])
        if 'if musicModeController?.isMusicMode == true { musicModeController?.toggleMusicMode() }\n        if iptvModeController?' in body.replace('!audioOpen, ', ''):
            pass  # shape check covered by the pins above
    # The file-loaded arm: enter on a local audio path, from any route, never for streams/URLs.
    for n in ['if self.musicModeController?.isMusicMode == false,',
              'self.currentFilePath.hasPrefix("/"),',
              'Self.audioOpenFileExtensions.contains(URL(fileURLWithPath: self.currentFilePath).pathExtension.lowercased()) {',
              'self.musicModeController?.toggleMusicMode()']:
        if n not in s:
            errs.append('file-loaded arm missing: ' + n[:60])
    return errs


errs = check(SRC)
if errs:
    print('FAIL', errs)
    sys.exit(1)

muts = {
    'arm removed': ('self.musicModeController?.toggleMusicMode()\n                }\n                // gor 514 E1/v5',
                    '}\n                // gor 514 E1/v5'),
    'unconditional leave back': ('if !audioOpen, musicModeController?.isMusicMode == true',
                                 'if musicModeController?.isMusicMode == true'),
    'url guard dropped': ('self.currentFilePath.hasPrefix("/"),\n', ''),
    'enter polarity flipped': ('if self.musicModeController?.isMusicMode == false,',
                               'if self.musicModeController?.isMusicMode == true,'),
    'wav dropped': ('"wav", ', ''),
}
for name, (a, b) in muts.items():
    assert a in SRC, 'anchor missing for mutant: ' + name
    if not check(SRC.replace(a, b, 1)):
        print('FAIL mutant not caught:', name)
        sys.exit(1)
print('ok: music-mode audio-open guard pinned (9 audio exts, audio-aware leave, local-only file-loaded arm),',
      len(muts), 'mutants caught (Swift/AppKit runtime NOT_RUN)')
