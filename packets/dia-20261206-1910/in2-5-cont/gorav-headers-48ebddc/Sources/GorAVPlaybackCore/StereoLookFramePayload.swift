import Foundation
import StereoLookNativeContract

/// Source-only handoff for one frame of one installed stereo stage.
/// The caller supplies its complete immutable frame identity as FrameKey.
/// Presenter composition must use FrameIdentity itself, not a projected tuple
/// or a string/debug key. No metadata or title source is inferred here.
