# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""Bakes parts that were added at the end of plan.py's names, and the levels given, without the renders of everything else. A part that has its pictures keeps them.

uv run game/art/more.py part,part tag,tag
"""
import json
import re
import sys
from concurrent.futures import ProcessPoolExecutor

import bake
import plan
import trim

tools, K = bake.tools, bake.plan
if __name__ == "__main__":
    parts, tags = (a.split(",") for a in sys.argv[1:3])
    with ProcessPoolExecutor(3) as pool:
        shaped = pool.map(tools.shape, [p for p in parts if not (tools.APP / "resources" / "kit" / f"{p}-10.png").exists()])
        for n in range(len(K.LEVELS)):
            if K.tag(n) in tags:
                print(tools.bake(n, pool))
        list(shaped)
    names = lambda size: [f"{p}-{size}{s}" for p in parts for s in range(3) if tools.has(p, size)]
    path = tools.APP / "resources" / "kit.xml"
    text = path.read_text()
    lines = [f'    <bitmap id="{n.replace("-", "_")}" filename="kit/{n}.png" dithering="none" automaticPalette="true"/>' for size in range(3) for n in names(size)]
    text = text.replace("</drawables>", "\n".join([line for line in lines if line not in text] + ["</drawables>"]))
    path.write_text(text)

    path = tools.APP / "source" / "Baked.mc"
    text = path.read_text()
    for name, value in (("TALLNESS", [float(K.height(p)) for p in tools.NAMES]), ("SHEET_TALL", [[K.tall(p, h) for p in tools.NAMES] for _, h in K.SIZES]), ("LIT_TALL", [K.tall(p, K.LIT_SIZE[1]) for p in tools.NAMES])):
        text, many = re.subn(rf"(const {name} = ).*?( as Array)", lambda m: m[1] + json.dumps(value) + m[2], text, count=1)
        assert many == 1, name
    for name in ("FLOOR_EDGES", "YARD_EDGES", "CEILING_EDGES", "HIGH_EDGES"):
        text = re.sub(rf"(const {name} = ).*?( as Array)", lambda m: m[1] + json.dumps([round(e, 4) for e in getattr(tools, name)]) + m[2], text, count=1)
    ref = lambda n: f"Rez.Drawables.{n.replace('-', '_')}"
    rows = [", ".join(ref(f"{p}-{size}{s}") if tools.has(p, size) else "null" for s in range(3)) for size in range(3) for p in tools.NAMES]
    pieces = [",\n    ".join(rows[i:i + 60]) for i in range(0, len(rows), 60)]
    more = "".join(f"    all.addAll(sheets{i}());\n" for i in range(1, len(pieces)))
    sheets = f"function sheets() as Array<ResourceId?> {{\n    var all = sheets0();\n{more}    return all;\n}}\n" + "".join(f"\n(:extendedCode)\nfunction sheets{i}() as Array<ResourceId?> {{\n    return [\n    {piece}\n    ] as Array<ResourceId?>;\n}}\n" for i, piece in enumerate(pieces))
    start, end = text.index("function sheets()"), text.index("// For each part, what light from the left catches")
    text = text[:start] + sheets + "\n" + text[end:]
    shone = ", ".join(ref(f"{p}-lit") if tools.has(p, 0) else "null" for p in tools.NAMES)
    text = re.sub(r"(function litSheets\(\)[^\[]*?\{\n    return \[).*?(\] as)", lambda m: m[1] + shone + m[2], text, count=1, flags=re.S)
    path.write_text(text)
    trim.main()
