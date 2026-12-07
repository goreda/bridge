# 1ns-47 review of the B4 port list before push (block dia-20261207-2335, item 11). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 29203b38 (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Input: the B4 port list (the 12 restored local files and the items234 composite port, with their file list) to be put at packets/dia-20261207-1415/1ns-47/B4-PORT-LIST.md by goreda or the gor lane; if it is not there when you start, post 'input missing 1ns-47' in INBOX-1NS.md and take the next row. Compare each file with gorav main 48ebddc (public snapshot; say which snapshot you used). One line per file: gorav main has it / adds it / conflict. For conflict name the symbol and both file:line. Name the duplicate openIntent API wherever it appears.
Done = one line per file in the list, a count line 'has <a>, adds <b>, conflict <c>', each conflict with both sides cited.
Command: diff and grep on the clone; report as returns/1ns-47/B4-REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-47/
