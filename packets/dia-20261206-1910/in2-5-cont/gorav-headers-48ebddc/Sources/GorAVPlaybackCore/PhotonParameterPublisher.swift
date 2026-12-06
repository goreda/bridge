import Foundation

/// Mirrors photon-common.lua push_params numeric formatting and five-decimal
/// deduplication. Feed it raw owner Double values. Do not upload the owner's
/// raw parameters directly: the mpv path actually receives six-decimal text.
