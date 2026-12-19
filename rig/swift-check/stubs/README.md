# stubs

One module per Apple framework, declaring only the signatures the product uses.

**this proves signatures and types, not Apple behaviour.**

A file that passes `-typecheck` against these stubs is proved to compile against those declarations;
nothing here shows what AppKit, AVFoundation, VideoToolbox, CoreVideo or Metal do at run time. A
missing declaration here is a gap in this directory, not a product defect, until the signature is
checked against Apple's documentation.
