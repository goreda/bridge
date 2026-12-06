import Foundation

/// Shared values produced by current photon.lua's photon_publish_scene_feed.
/// Consume only for the currently admitted source generation; the host owns
/// that source/reset fence and must discard retired asynchronous samples.
/// Field meanings preserve the Lua wire contract, including omitted optionals.
