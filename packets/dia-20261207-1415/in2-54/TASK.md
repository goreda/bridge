# in2-54 SeekTarget: relative seek resolution (backlog row G-014, CMD-seek relative forms). Lab: in2.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main f8fa486 (public clone); gorav anchors at 58d81302.
Files here, whole: none (no inputs; new pure file).
Item: add Sources/GorAVCore/SeekTarget.swift as a whole file: `public enum SeekTarget { static func resolve(current: Double, delta: Double, duration: Double?) -> Double }`. The result is current plus delta, clamped to [0, duration]; with an unknown duration (nil) it clamps at 0 only; a non-finite current, delta or duration returns current. Make the function public.
Tests: a main.swift with cases: -20 at 5 s gives 0; +60 past the end gives duration; nil duration clamps only at 0; NaN delta gives current; also +inf, -inf, NaN current and NaN duration; a delta of 0; current already past duration. Each case prints a PASS line; give the total.
Integration note, lab does not do this: placing the file in the gorav tree and any Package.swift change.
Done = SeekTarget.swift, main.swift, the executed log with ALL PASS and the PASS count. Linux swiftc 6.0.3. macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/in2-54/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-54/
