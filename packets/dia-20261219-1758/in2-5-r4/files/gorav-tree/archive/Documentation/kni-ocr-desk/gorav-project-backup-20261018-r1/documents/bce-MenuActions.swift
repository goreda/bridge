// ================================================================
//  MenuActions.swift - main menu action handlers (AppDelegate extension)
//  Owns: all @objc menu* handlers, about panel, URL input panel,
//  aspect/VR mode state (currentAspectPreset, currentVRMode), playMedia
//  Contract: aspect actions always send `set` on video-aspect-override,
//  never add/cycle-values (mpv-player/mpv#13362)
// ================================================================
