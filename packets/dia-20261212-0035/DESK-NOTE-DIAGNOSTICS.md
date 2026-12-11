# Do not predict a diagnostic's text (2026-12-12 01:15)

Three packets in a row named the diagnostic the base run would print, and all three were partly wrong: 191 and 192 predicted two diagnostics and got one (the compiler stops at the first member error), and 193 predicted `cannot find 'SaturationSelection' in scope` when the type **does exist** in the product tree and the real line was `has no member 'select'` - wrong in the direction that matters, because the prediction assumed absence.

So a packet says **"at least one diagnostic"** and leaves the text for the run. After the run, the measured line goes into the card as evidence, not as an expectation to be met.
