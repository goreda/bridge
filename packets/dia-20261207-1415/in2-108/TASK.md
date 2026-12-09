# in2-108 dead error cases in the stacked subtitle module. Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 74 (public clone).
Inputs: returns/in2-105 (dead case VTTError.missingText), returns/in2-94 stack2, snapshots/LATEST/gorav/Sources/GorAVSubtitles. Check card (parent ruling: not counted by C9). No patch to a product file.
Item: (a) For every error enum case in the 14 stacked files list whether any code line throws it, and whether any code line or test switches on it. (b) Say which cases are declared but never thrown and what removing each would touch. (c) No removal diff.
Done = one table and short notes, at most 60 lines.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-108/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-108/
