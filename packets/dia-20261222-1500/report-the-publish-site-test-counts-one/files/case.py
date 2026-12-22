"""A synthetic observation surface and its publish sites: each property must have
exactly one product publish site. With CASE_MUTANT=second-site the chapter
property gains a second site. This is the case, not the product tree.
"""
import os

SURFACE = ("chapter", "sid", "aid", "speed", "pause")
MUTANT = os.environ.get("CASE_MUTANT", "")


def sites():
    table = {name: ["Sources/PLACEHOLDER.swift:1"] for name in SURFACE}
    if MUTANT == "second-site":
        table["chapter"] = table["chapter"] + ["Sources/PLACEHOLDER.swift:2"]
    return table


def rows():
    table = sites()
    for name in SURFACE:
        yield name, len(table.get(name, [])), 1


if __name__ == "__main__":
    import sys
    if "--dump" in sys.argv:
        for name, count, want in rows():
            print("%s publish_sites=%d" % (name, count))
    else:
        print("this file is the mechanism, not a test; run files/weak.py or run.sh")
