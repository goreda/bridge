# implement-a-backend-refusal-keeps-its-code

A card for in2: the catch at `LabSwrConverter.swift:101` turns every thrown backend error into `.unsupported`, so a backend's own code is lost. Base gorav 2ddfc14e (the file moved to GorAVPlaybackCore); the base file is not in this packet (rule 196).

Run `bash run.sh` for the synthetic capture, or `bash run.sh <capture>` for a capture the lab supplies.
