| space | leading | "Hi" | "Hi" |same|
| space | trailing | "Hi" | "Hi" |same|
| space | only | refused: missingText | refused: missingText |same|
| tab | leading | "Hi" | "Hi" |same|
| tab | trailing | "Hi" | "Hi" |same|
| tab | only | refused: missingText | refused: missingText |same|
| NBSP U+00A0 | leading | "Hi" | "U+A0Hi" |CHANGED|
| NBSP U+00A0 | trailing | "Hi" | "Hi" |same|
| NBSP U+00A0 | only | refused: missingText | refused: missingText |same|
| U+3000 | leading | "Hi" | "U+3000Hi" |CHANGED|
| U+3000 | trailing | "Hi" | "Hi" |same|
| U+3000 | only | refused: missingText | refused: missingText |same|
| U+2003 | leading | "Hi" | "U+2003Hi" |CHANGED|
| U+2003 | trailing | "Hi" | "Hi" |same|
| U+2003 | only | refused: missingText | refused: missingText |same|
| backslash-h | leading | "Hi" | "U+A0Hi" |CHANGED|
| backslash-h | trailing | "Hi" | "HiU+A0" |CHANGED|
| backslash-h | only | refused: missingText | "U+A0" |CHANGED|
