# implement-an-outage-is-not-a-missing-flow

Project: the app service tree. Kind: change.

Base: private unreproducible (no slice: the two file contents travel in the private assignment)

Make the route answer two different things for the two different situations: the install has no such flow, and a request
inside the route threw. The first answer does not change; the second stops pretending to be the first. The routes that
already answer specifically are left alone.

Run `bash run.sh` first: it needs nothing outside this directory and measures the shape of a capture, not the product. The
product evidence is your own run, and the return names the run it came from.

Return the shape `files/claim-fields.txt` names, with a verdict for each of the two cases.
