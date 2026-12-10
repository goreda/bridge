# 1ns-201 call sites (gor, DESK COPY ONLY)

- `Camera/Wireframe.swift` (desk copy `returns/in2-148/Wireframe.swift`, 1324 lines): the cover/placement path is `WireGeometry.cover(aspect:in:)` at lines 258-260, whose own comment says "Assumes a centre crop; if the crop is tracked (crop-fit target_x/y) check after the next test"; `WireGeometry.fit` is at 247 and `WireGeometry.viewPoint(_:in:mirrored:)` at 271.

Base warning: the named base for this card is the gor delivery tip 55985e8, and the desk cannot read the gor tree. The file in files/ is the Dec-6 packet copy, not the tip. Goreda must check the diff against the tip before landing; if the tip differs, the desk re-cuts the card from the tip copy.
