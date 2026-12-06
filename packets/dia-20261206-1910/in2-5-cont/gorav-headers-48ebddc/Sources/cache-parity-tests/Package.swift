// swift-tools-version: 5.9
// Local package for the GORAV-CACHE-PARITY row (root Package.swift stays
// unchanged this round, per Main's ruling). The policy source enters through
// the relative symlink Sources/cache-parity-tests/CacheTuningPolicy.swift ->
// ../../../GorAVPlaybackCore/CacheParity/CacheTuningPolicy.swift, so the test
// builds standalone without dragging in GorAVPlaybackCore's dependencies.
import PackageDescription
