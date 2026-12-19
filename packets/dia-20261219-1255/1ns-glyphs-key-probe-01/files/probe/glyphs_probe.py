#!/usr/bin/env python3
"""Which keys sit at the font header of a .glyphs document, and is the key the KNI-side
report names among them?

Own parser. The format is the OpenStep ASCII property list described by the Glyphs file
format specification, version 3. This file imports sys, os and ast only: no engine code,
no KNI code, no third-party package. A result here is not the engine agreeing with itself.
"""
import ast
import os
import sys

WS = " \t\r\n"
UNQ_FIRST = set("$+./:ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz")
UNQ_REST = UNQ_FIRST | set("0123456789-")

STEM_KEY = "stems"
DOC_KEYS = ("familyName", "fontMaster", "glyphs", "unitsPerEm")

# The document-level keys the Glyphs file format specification, version 3, defines.
# Source: GlyphsSDK, GlyphsFileFormat/GlyphsFileFormatv3.md, section "Document".
# A key outside this list is undocumented, and a reader refusing an undocumented key is a
# different finding from a reader refusing a key the format itself defines.
SPEC_DOCUMENT_KEYS = frozenset((
    ".appVersion", ".formatVersion", "DisplayStrings", "axes", "classes",
    "customParameters", "date", "familyName", "featurePrefixes", "features",
    "fontMaster", "glyphs", "instances", "kerningLTR", "kerningRTL",
    "kerningVertical", "metrics", "note", "numbers", "properties", "settings",
    "stems", "unitsPerEm", "userData", "versionMajor", "versionMinor",
))


class ParseError(Exception):
    def __init__(self, message, line):
        Exception.__init__(self, message)
        self.message = message
        self.line = line


class Parser(object):
    def __init__(self, text):
        self.s = text
        self.i = 0
        self.n = len(text)

    def line(self, at=None):
        at = self.i if at is None else at
        return self.s.count("\n", 0, at) + 1

    def fail(self, message, at=None):
        raise ParseError(message, self.line(at))

    def skip(self):
        while self.i < self.n and self.s[self.i] in WS:
            self.i += 1

    def parse(self):
        self.skip()
        value = self.value()
        self.skip()
        if self.i != self.n:
            self.fail("trailing data")
        return value

    def value(self):
        self.skip()
        if self.i >= self.n:
            self.fail("unexpected end of file")
        c = self.s[self.i]
        if c == "{":
            return self.dictionary()
        if c == "(":
            return self.array()
        if c == '"':
            return self.quoted()
        if c == "<":
            return self.data()
        return self.unquoted()

    def dictionary(self):
        self.i += 1
        out = {}
        while True:
            self.skip()
            if self.i >= self.n:
                self.fail("unterminated dictionary")
            if self.s[self.i] == "}":
                self.i += 1
                return out
            key = self.value()
            if not isinstance(key, str):
                self.fail("dictionary key is not a string")
            self.skip()
            if self.i >= self.n or self.s[self.i] != "=":
                self.fail("expected = after key %s" % key)
            self.i += 1
            out[key] = self.value()
            self.skip()
            if self.i >= self.n or self.s[self.i] != ";":
                self.fail("expected ; after the value of %s" % key)
            self.i += 1

    def array(self):
        self.i += 1
        out = []
        while True:
            self.skip()
            if self.i >= self.n:
                self.fail("unterminated array")
            if self.s[self.i] == ")":
                self.i += 1
                return out
            out.append(self.value())
            self.skip()
            if self.i < self.n and self.s[self.i] == ",":
                self.i += 1
            elif self.i < self.n and self.s[self.i] == ")":
                continue
            else:
                self.fail("expected , or ) in array")

    def quoted(self):
        self.i += 1
        chars = []
        escapes = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b",
                   "f": "\f", "v": "\v", '"': '"', "\\": "\\"}
        while True:
            if self.i >= self.n:
                self.fail("unterminated string")
            c = self.s[self.i]
            if c == '"':
                self.i += 1
                return "".join(chars)
            if c != "\\":
                chars.append(c)
                self.i += 1
                continue
            self.i += 1
            if self.i >= self.n:
                self.fail("unterminated escape")
            e = self.s[self.i]
            if e in escapes:
                chars.append(escapes[e])
                self.i += 1
            elif e in "01234567":
                j = self.i
                while j < self.n and j < self.i + 3 and self.s[j] in "01234567":
                    j += 1
                chars.append(chr(int(self.s[self.i:j], 8)))
                self.i = j
            elif e == "U":
                chars.append(chr(int(self.s[self.i + 1:self.i + 5], 16)))
                self.i += 5
            else:
                chars.append(e)
                self.i += 1

    def data(self):
        self.i += 1
        start = self.i
        while self.i < self.n and self.s[self.i] != ">":
            self.i += 1
        if self.i >= self.n:
            self.fail("unterminated data")
        body = self.s[start:self.i].strip()
        self.i += 1
        return ("data", body)

    def unquoted(self):
        c = self.s[self.i]
        if c in "-0123456789":
            start = self.i
            self.i += 1
            while self.i < self.n and self.s[self.i] in "0123456789.":
                self.i += 1
            return self.s[start:self.i]
        if c not in UNQ_FIRST:
            self.fail("unexpected character %s" % repr(c))
        start = self.i
        self.i += 1
        while self.i < self.n and self.s[self.i] in UNQ_REST:
            self.i += 1
        return self.s[start:self.i]


def analyse(text):
    """One classification of one document. Every printed line comes from this dict."""
    out = {"bytes": len(text.encode("utf-8"))}
    try:
        root = Parser(text).parse()
    except ParseError as err:
        out.update({"parsed": False, "fail_line": err.line, "fail_reason": err.message,
                    "verdict": "parse-failed line=%d" % err.line})
        return out
    if not isinstance(root, dict):
        out.update({"parsed": False, "fail_line": 1,
                    "fail_reason": "the document is not a dictionary",
                    "verdict": "parse-failed line=1"})
        return out
    keys = list(root.keys())
    out.update({"parsed": True, "keys": keys, "version": root.get(".formatVersion", 1),
                "ordered": keys == sorted(keys),
                "missing_document_keys": [k for k in DOC_KEYS if k not in keys],
                "stems": STEM_KEY in keys})
    undocumented = [k for k in keys if k not in SPEC_DOCUMENT_KEYS]
    out["undocumented"] = undocumented
    out["before_stems"] = [k for k in keys if k < STEM_KEY]
    if STEM_KEY in keys:
        out["stems_index"] = keys.index(STEM_KEY)
        out["rejected_key"] = STEM_KEY
        out["rejected_documented"] = True
        out["verdict"] = "rejected key=%s at=font-header spec=documented" % STEM_KEY
    elif undocumented:
        out["rejected_key"] = undocumented[0]
        out["rejected_documented"] = False
        out["verdict"] = ("rejected key=%s at=font-header spec=undocumented"
                          % undocumented[0])
    else:
        out["verdict"] = "opens"
    return out


def emit(path):
    with open(path, "r", encoding="utf-8") as handle:
        text = handle.read()
    got = analyse(text)
    print("DOCUMENT file=%s bytes=%d" % (os.path.basename(path), got["bytes"]))
    if not got["parsed"]:
        print("PARSE fail line=%d reason=%s" % (got["fail_line"], got["fail_reason"]))
        print("VERDICT %s" % got["verdict"])
        return 1
    keys = got["keys"]
    print("PARSE ok")
    print("FORMAT version=%s" % got["version"])
    print("ORDER alphabetical %s keys=%d" % ("yes" if got["ordered"] else "no", len(keys)))
    print("KEYS %s" % " ".join(keys))
    if got["missing_document_keys"]:
        print("DOCUMENT_KEYS missing=%s" % " ".join(got["missing_document_keys"]))
    else:
        print("DOCUMENT_KEYS present=%s" % " ".join(DOC_KEYS))
    if got["stems"]:
        print("STEMS present index=%d of=%d" % (got["stems_index"], len(keys)))
        print("BEFORE_STEMS %s" % " ".join(got["before_stems"]))
    else:
        print("STEMS absent")
        print("BEFORE_STEMS %s" % " ".join(got["before_stems"]))
    if got["undocumented"]:
        print("UNDOCUMENTED %s" % " ".join(got["undocumented"]))
    else:
        print("UNDOCUMENTED none")
    if got.get("rejected_key"):
        print("SPEC key=%s documented=%s section=Document"
              % (got["rejected_key"], "yes" if got["rejected_documented"] else "no"))
    print("VERDICT %s" % got["verdict"])
    return 0


def selfcheck(directory):
    """Four cases. Two documents must classify, two must fail in the way the card states."""
    cases = [
        ("external-v3.glyphs", {"parsed": True, "version": "3", "ordered": True,
                                "stems": True, "stems_index": 5, "undocumented": [],
                                "verdict": "rejected key=stems at=font-header spec=documented"}),
        ("control-v3-nostems.glyphs", {"parsed": True, "version": "3", "ordered": True,
                                       "stems": False, "undocumented": [],
                                       "verdict": "opens"}),
        ("undocumented-key-v3.glyphs", {"parsed": True, "stems": False,
                                        "undocumented": ["zzProbeKey"],
                                        "verdict": "rejected key=zzProbeKey at=font-header spec=undocumented"}),
        ("unsorted-v3.glyphs", {"parsed": True, "ordered": False,
                                "verdict": "rejected key=stems at=font-header spec=documented"}),
        ("broken-v3.glyphs", {"parsed": False}),
    ]
    failed = []
    for name, want in cases:
        path = os.path.join(directory, name)
        if not os.path.isfile(path):
            failed.append("%s:missing" % name)
            continue
        with open(path, "r", encoding="utf-8") as handle:
            got = analyse(handle.read())
        for key, value in want.items():
            if got.get(key) != value:
                failed.append("%s:%s got=%r want=%r" % (name, key, got.get(key), value))
    stray = []
    for base, _dirs, files in os.walk(os.path.dirname(os.path.abspath(__file__))):
        for name in files:
            if name.endswith(".pyc") or "__pycache__" in base:
                stray.append(os.path.join(base, name))
    if stray:
        failed.append("fixture carries bytecode: %s" % stray[0])
    if failed:
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    print("SELFTEST_OK n=%d" % (len(cases) * 2))
    return 0


def imports():
    with open(os.path.abspath(__file__), "r", encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                names.add(alias.name.split(".")[0])
        elif isinstance(node, ast.ImportFrom):
            if node.module:
                names.add(node.module.split(".")[0])
    print("IMPORTS %s" % " ".join(sorted(names)))
    return 0


def main(argv):
    if len(argv) == 2 and argv[1] == "--self-check":
        return selfcheck(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures"))
    if len(argv) == 2 and argv[1] == "--imports":
        return imports()
    if len(argv) == 3 and argv[1] == "--report":
        return emit(argv[2])
    print("usage: glyphs_probe.py --self-check | --imports | --report <file.glyphs>")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
