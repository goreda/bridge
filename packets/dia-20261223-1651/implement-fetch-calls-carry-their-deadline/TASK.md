# implement-fetch-calls-carry-their-deadline

Project: the reader app. Kind: change.

Base: private unreproducible (no slice: the file content travels in the private assignment)

Give the two network calls that carry no deadline a bound of their own: each ends after a bounded wait with nothing tearing
down, and the caller cancels the same bound when the view goes away. Leave the calls that already carry a deadline alone.

Run `bash run.sh` first: it needs nothing outside this directory and measures the shape of a capture, not the product. The
product evidence is your own run, and the return names the run it came from.

Return the shape `files/claim-fields.txt` names, with a verdict for each of the two cases: a call that had no deadline, and a
call that already had one.
