# in2-5 r2: the gorav layer check, re-issued on main today

Issued by the gorav architect 2026-12-15 18:45 +03. Supersedes the 2026-12-06 issue (`lanes/in2-5.md`), whose packet is
`packets/dia-20261206-1910/in2-5/`. Base: **goreda/gorav main `935c5c1a`** (today's tip). Owner of the module: in2tinct.
Return: **`returns/in2-5-r2/`** on goreda/bridge. Claim time: the lab records it in its first line; this desk cannot claim
for the lab.

Why it is re-issued rather than continued: the 12-06 card was cut on main `48ebddc`, and the tree has moved since. The
script it asks for is pure Linux work and it gates every later landing, so it should not be measured against a stale base.

## The rule, unchanged from 12-06

Layers: L0 core (pure value types) | L1 media (demux, decode, convert) | L2 playback (clock, scheduler, seek, tracks,
subtitles) | L3 render (Metal presenter) | L4 output (AudioUnit sink, a CAMetalLayer in a view) | L5 host. Dependencies
point down only. Every source file carries a header `// Uses: ...` and `// Layer: Lx`.

## What to build

One script, Python 3, standard library only, that runs on Linux:

1. maps each package target to a layer from a table at the top of the script, derived from the `// Layer:` headers and
   reported as part of the output;
2. fails on any upward edge in `Package.swift` target dependencies, and on any file whose `// Uses:` names a type that
   belongs to a higher layer;
3. lists files with no `// Layer:` header as WARN, never as FAIL;
4. prints a count per layer and every offending edge as `file:line`.

A fixture tree with one deliberate upward edge must make the script exit 1, and that run's log ships with the return.

## Expected output format

So the log can be compared across runs without reading it as prose, print exactly these line shapes:

    LAYER <name> targets=<n> files=<n>
    EDGE FAIL <from-target> -> <to-target> (L<a> -> L<b>) package.swift:<line>
    EDGE FAIL <file>:<line> uses <type> from L<b> (file is L<a>)
    WARN no-layer-header <file>
    LAYER_CHECK files=<n> targets=<n> fail=<n> warn=<n> exit=<0|1>

`fail=0` means the tree is clean; `warn` is reported and never changes the exit code. No line may be summarised into
another: the counts must equal the lines printed.

## Done means

Executed on `935c5c1a`, with the real edge list, the FAIL and WARN counts, and the fixture run's exit 1. Do not fix any
violation; list them. Label every claim EXECUTED or NOT_RUN, and if a step could not run say which and why.

## Out of scope

No edits to product files, no Package.swift changes, no fixes. The script and its fixture only.
