# a SPEC whose absolute names its own exception

Project: test. Kind: change.
Base: test 0123456

**The rule.** Every failure keeps the status the service sent, with the 404 answer named below as the one exception.

| shape | what the caller gets |
| --- | --- |
| 404 + `{exists:false}` | `unknown:true`, no status - the exception named above |
