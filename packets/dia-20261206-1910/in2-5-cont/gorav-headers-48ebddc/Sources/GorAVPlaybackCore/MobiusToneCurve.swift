// in2-3 family 1: mobius tone curve + BT.1886 target EOTF.
// Carried line-faithful from the code in use today,
// src/gorav@4dbed5f4/Sources/GorAVPlaybackCore/LabColorCurves.swift
// (the lab's single source of truth; the curve ColorStage.plan policy
// selects: hdr-to-sdr -> mobius, hdr-to-hdr mobius iff sourcePeak >
// targetPeak). Pure Float, Foundation only, no new imports.

import Foundation

