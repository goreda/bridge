import Foundation

/// P29-ADMISSION (DR-0018): typed Swift re-expression of photon-admission.lua
/// (instinct main archive/gor/Resources/vendor/mpv/scripts/photon-admission.lua,
/// SHA256 c485661b006fbc1aa7e6bbcc144cd3cbe358785179e72eecbb2f38e08f7c6943).
/// Protocol semantics mirror the source exactly: same limits, fences, receipt
/// fields, rejection reasons, HOLD behaviour and persistence codec. No Lua
/// runtime is introduced. The player's sole open authority is preserved: this
/// type never opens media and never writes a parameter itself - the host binds
/// `apply`, and receipts assert host parameter acceptance, never GPU or
/// physical user identity.
