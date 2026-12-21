# a SPEC that says every and then shows an exception

Project: test. Kind: change.
Base: test 0123456

**The rule.** Every failure keeps the status the service sent, and only a call that never answered is silence.

| shape | what the caller gets |
| --- | --- |
| 404 + `{exists:false}` | `unknown:true`, no status - unchanged |
