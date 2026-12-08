# in2-82 fix card for in2-79 F2 (empty converter output skips input accounting) with a probe. Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 63 (public clone), snapshots/2ddfc14e. Fix card for a real finding of returns/in2-79 (standing parent ruling: real findings may get fix cards, not counted by C9). This is not a decoder fix for G-017 (parent item 15): it only concerns the sample converter witness.
Item: (a) Patch L3SampleConvert.swift so that the accounting at :75-79 also counts input samples for frames whose converted output is empty (the early return at :66-68). (b) Rerun the in2-79 rows V05, V06, V13 and V22 and the whole probe set with the patch; list every row whose output changes. (c) State plainly what the invented 32-sample resampler model can and cannot show (NOT_RUN libswresample). (d) FIXES.diff with forward and reverse patch and cmp; Swift 6 and 5.
Done = patch whole, before and after outputs, one short report (at most 60 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-82/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-82/
