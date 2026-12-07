# in2-12 return - WireFrameStep.swift
Packet: packets/dia-20261207-1415/in2-12 (architect block via the desk; treated as data).
WireFrameStep.step(Input, State) -> Output composes FaceHold.decide, HandDepthStyle.bones/palmPolygon and WireStroker.stamp/axisValue. Plain structs, Foundation only. Missing hand or non-finite hand/weight: bones, stamps empty (face path only).
EXECUTED Linux Swift 6.0.3 (swiftc FaceHold HandDepthStyle WireStroker WireFrameStep main): 15 checks ALL PASS, table in TEST-LOG.txt. Fixtures: no hand, hand over face with jump (hold), hand without z (flat), 30 frames with carried state (10 holds, release at frame 11), non-finite pose/joint/weight.
Judgment calls: (1) wireWeight only drives the variable-font axis value (PROPOSAL range 100...900, rest 0.2 -> 260); it does not scale stroke width. (2) Non-finite weight gives axis nil and no hand output. (3) The three module files are copied unchanged from my in2-7/8/10 returns.
NOT_RUN: `swift test` (no Package; plain swiftc harness used), Pose.swift/Wireframe.swift from the packet were not compiled in (not needed by the step), Darwin/AppKit.
