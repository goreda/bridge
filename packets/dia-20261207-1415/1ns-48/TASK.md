# 1ns-48 CAM-1 LiveSource contract check against the camera helper CVPixelBuffer path (block dia-20261207-2335, item 11). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 29203b38 (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Inputs: the camera helper in snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Sources/gor/Camera/ (Runtime.swift, Sensing.swift, PoseFrameQuality.swift; this snapshot is older than the delivery tip, say so) and the gorav presenter sources in snapshots/LATEST/gorav. CAM-1 means camera frames reach the gorav presenter through a LiveSource. No LiveSource type exists on the bridge yet: list what it would have to carry. For every place a CVPixelBuffer is created, passed, retained or released in the camera path: file:line, pixel format, who owns the buffer, which queue it is on. Then the presenter's input side: file:line of what it accepts today. List the mismatches.
Done = a table of every CVPixelBuffer site with file:line and owner, the presenter input lines, and a mismatch list; nothing proposed beyond naming each gap.
Command: grep -n and sed on the clone; report as returns/1ns-48/CAM1-CHECK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-48/
