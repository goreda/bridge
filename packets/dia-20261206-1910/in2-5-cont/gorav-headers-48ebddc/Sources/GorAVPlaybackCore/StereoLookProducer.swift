import Foundation
import StereoLookNativeContract

// P29-STEREO-LOOK v2 (lane: stereo/photon): the gorav-side value producer
// for the 33 stereoProjection lanes of LookParameterTable. This is a pure
// value-type port of the AUTHORITATIVE vr180-look.lua uniform push
// (vr_push_uniforms payload construction, pin c455d945 lines 631-680, plus
// the state/constants at lines 11-64) - the same re-expression pattern as
// LiveControlActuator (DR-0021). Foundation only, no mpv API: every
// host-side fact (media geometry, display metrics, face distance) is a
// typed input. No default is invented: every constant below carries its
// Lua line value, and every host-derived quantity (effective eye aspect,
// source crop, applied IPD base) is supplied by the caller.
//
// INERT until the gor lane's LuaJIT witness passes: the Lua stays
// authoritative. This file produces VALUES only; stage install, renderer
// wiring and App registration are owned elsewhere (Ops).
//
// Coverage: exactly the 33 lanes whose LookParameterTable stage is
// .stereoProjection (LookParameters.swift pin 466f5f0f33). Uniforms the
// Lua pushes that belong to OTHER stages (surface/output/crop/blink/tune
// vignette/...) are NOT written here.
//
// UPLOAD SEMANTICS (v2, Ops review): the authority does not upload model
// doubles - it SERIALIZES each lane with its own printf precision
// (%.6f / %.4f / %.1f, pin c455d945 ll.654-676) and the GPU receives the
// Float32 of the parsed decimal. Produced values below are therefore
// QUANTIZED through the same per-lane format before they are returned:
// f32(stored) == f32(parse(format_lua(d))) exactly. Comparison against
// the authority must happen on these quantized values, never on raw
// model doubles with a tolerance.
// VALIDATION: emitted values (yaw+manualYaw, the roll sum and final
// clamped pitch/fov results) are checked finite before quantization;
// every quantized value must parse finite AND fit Float32
// (Float(v).isFinite) or the whole push refuses typed
// (.notRepresentable). apply() writes a WORKING COPY of the block and
// commits only when all 33 sets succeed - a refused push leaves the
// caller's block bit-identical (values and revision).

/// Refusals of the producer (typed; no clamping into validity, no
/// invented fallback).
