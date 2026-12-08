# in2-48 one-module build of 20 product files (LAB-BOARD last read 17:24 UTC, tip 29203b38)
Files: the 18 in2-43/product files, in2-41/WireDrawList.swift, in2-45/WireDefaults.swift. No file edited. FILE-LIST.md has name, sha256, source row, and whether the bytes equal the source row's file (20 of 20 yes).
EXECUTED (Linux swiftc 6.0.3), run in the directory holding the 20 files:
- `swiftc -parse-as-library -emit-module -module-name In2Product -emit-module-path In2Product.swiftmodule *.swift` exit 0, no output (build-emit-module.txt).
- `swiftc -parse-as-library -c -wmo -module-name In2Product -o In2Product.o *.swift` exit 0, no output (build-c-wmo.txt).
Name collisions: none (no redeclaration error in either build).
in2-45 main.swift against the 20 files: `swiftc -o t45 product/*.swift run/main.swift && ./t45 product` (main.swift must sit in its own directory next to the module files): exit 0, 18 PASS, ALL PASS, 24-row table. `diff in2-45/test.log test45.log`: no difference (table-diff-vs-in2-45.txt is empty), so the table is unchanged, including the file:line column.
NOT_RUN: Darwin, test targets.
