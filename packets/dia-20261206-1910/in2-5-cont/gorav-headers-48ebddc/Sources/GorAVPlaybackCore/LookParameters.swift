import Foundation

// P22 (arch-195b; queue item 198a-5b): the typed Swift representation of the full live
// look-parameter universe - one parameter block, one uniform-buffer upload per frame,
// value changes without shader recompile. Measured against the live declarations in
// goreda/instinct c54467887 archive/gor/Resources/vendor/mpv/scripts (68 vr180 base
// declarations + 5 pack-injected + photon chrome3/grain29/negativ3/sharp19 = 127).
// Nine vrBase defaults are Lua-computed in the source; their measured current values
// ride here with the source expression named in computedDefault. This file is a typed
// parameter model: no Metal upload, no pixel claim, Mac NOT_RUN.

