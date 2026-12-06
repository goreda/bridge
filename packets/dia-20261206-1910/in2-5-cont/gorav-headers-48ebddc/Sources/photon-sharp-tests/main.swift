import Foundation
import GorAVPlaybackCore

// photon-sharp-tests (P23 photon-sharp ingest, DR-0022, lane c): byte-lock
// witness for PhotonSharpShaderGenerator. Emits both routes and compares
// BYTE-FOR-BYTE against the committed fixtures, which are the live-Lua
// captures from the pinned photon-sharp.lua (sha256 f9aeedb4...46d1;
// generator surface byte-identical on current instinct main 555a3318...).
// Fixture hashes (sha256):
//   fixtures/photon-sharp.glsl          bd88d888d9fb8cfd84c909e27438e00a8796ab965362c94975382eeda0f90761
//   fixtures/photon-sharp-temporal.glsl  e12441759cce0e7e271f663ac3aa2999a25ef6bc307016c01fade9a3643083bc

