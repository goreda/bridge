# in2-20 layer check as a report-only CI step: wrapper and exit-code tests. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Your in2-14 layer_check.py r3. Add ci/layer-check.sh (or one python file) that runs it with --report-only on a given Package.swift and LAYER-MAP.md, prints the FAIL and WARN lists, always exits 0, and exits 2 only when the script itself crashes or an input is missing. Tests: clean fixture, fixture with an upward edge (FAIL printed, exit 0), missing map (exit 2). No workflow file edits, no push.
Done = the three cases with exit codes printed, EXECUTED.
Command: python3 run_fixtures.py (state the commands in the README)
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-20/
