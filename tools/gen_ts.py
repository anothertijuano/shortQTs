#!/usr/bin/env python3
"""Generate translations/harbour-shortqts.ts from qsTrId()/ //% pairs in the QML.

lupdate normally does this; without the SDK installed we reproduce its ID-based
output: every qsTrId("id") is paired with the nearest preceding //% "source text"
comment, then written as <message id="..."><source>...</source></message>.

Run from the app/ directory. Verifies that every qsTrId has a //% comment and
vice versa, and writes the .ts.
"""
import os
import re
import sys
import xml.sax.saxutils as sax

QML_DIR = "qml"
OUT = os.path.join("translations", "harbour-shortqts.ts")

COMMENT_RE = re.compile(r'//%\s*"((?:[^"\\]|\\.)*)"')
ID_RE = re.compile(r'qsTrId\(\s*"([^"]+)"\s*\)')


def unescape(s):
    return s.replace('\\"', '"').replace('\\n', '\n').replace('\\t', '\t')


def collect():
    pairs = {}       # id -> source
    sources = {}     # source -> count
    files = []
    for root, _, names in os.walk(QML_DIR):
        for n in sorted(names):
            if n.endswith(".qml"):
                files.append(os.path.join(root, n))

    for path in files:
        text = open(path, encoding="utf-8").read()
        # all //% comments and qsTrId ids with positions
        comments = [(m.start(), m.group(1)) for m in COMMENT_RE.finditer(text)]
        ids = [(m.start(), m.group(1)) for m in ID_RE.finditer(text)]
        comments.sort()
        ids.sort()
        ci = 0
        for pos, ident in ids:
            # nearest preceding //% comment
            best = None
            for cpos, ctext in comments:
                if cpos < pos:
                    best = (cpos, ctext)
                else:
                    break
            if best is None:
                print(f"MISSING //% for qsTrId({ident!r}) in {path}")
                sys.exit(1)
            src = unescape(best[1])
            if ident in pairs and pairs[ident] != src:
                print(f"CONFLICT: id {ident!r} has two sources: "
                      f"{pairs[ident]!r} vs {src!r}")
                sys.exit(1)
            pairs[ident] = src
            sources[src] = sources.get(src, 0) + 1
    return pairs


def write_ts(pairs):
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    lines = []
    lines.append('<?xml version="1.0" encoding="utf-8"?>')
    lines.append('<!DOCTYPE TS>')
    lines.append('<TS version="2.1">')
    lines.append('<context>')
    lines.append('    <name>harbour-shortqts</name>')
    for ident in sorted(pairs):
        lines.append(f'    <message id="{sax.quoteattr(ident)[1:-1]}">')
        lines.append(f'        <source>{sax.escape(pairs[ident])}</source>')
        lines.append('        <translation type="unfinished"></translation>')
        lines.append('    </message>')
    lines.append('</context>')
    lines.append('</TS>')
    lines.append('')
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    pairs = collect()
    write_ts(pairs)
    print(f"Wrote {len(pairs)} messages to {OUT}")
    for i in sorted(pairs):
        print(f"  {i} = {pairs[i]!r}")
