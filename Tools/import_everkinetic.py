#!/usr/bin/env python3
"""Copies Everkinetic exercise drawings into the asset catalog.

Source: https://github.com/everkinetic/data (CC BY-SA 4.0, Greg Priday / Everkinetic).
Change made: the white background group is removed and the line colour is set to
black so the drawing can be tinted (template rendering) for light and dark mode.
The changed drawings stay under CC BY-SA 4.0.

Usage: python3 -I Tools/import_everkinetic.py <folder with NNNN-relaxation.svg / NNNN-tension.svg>
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "Overload" / "Assets.xcassets" / "Exercises"
WHITE = re.compile(r'<g fill="#(?:fff|FFF|ffffff|FFFFFF)">.*?</g>', re.S)
DARK = re.compile(r'<g fill="#[0-9a-fA-F]{3,6}">')

src = pathlib.Path(sys.argv[1])
count = 0
for svg in sorted(src.glob("*-*.svg")):
    number, phase = svg.stem.split("-")
    frame = "a" if phase == "relaxation" else "b"
    text = WHITE.sub("", svg.read_text())
    text = DARK.sub('<g fill="#000">', text)
    name = f"ek-{number}-{frame}"
    folder = OUT / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.svg").write_text(text)
    (folder / "Contents.json").write_text(json.dumps({
        "images": [{"filename": f"{name}.svg", "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
        "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"},
    }, indent=2))
    count += 1
print(f"{count} drawings written to {OUT}")
