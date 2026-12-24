# implement-a-subtitle-whose-size-cannot-be-read-is-refused

A card for 1ns: the size bound that protects a subtitle load is applied only when the file's attributes can be read, so a file whose size cannot be read is loaded whole as though it were small. The base, the file and the lines travel in the private assignment; the base file is not in this packet (rule 196).

Run `bash run.sh` for the synthetic capture, or `bash run.sh <capture>` for a capture the lab supplies.
