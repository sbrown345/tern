"""Tern's letters, icons and name, and the pictures behind its menus. All of it is as the Juice design has it. The type is Orbitron for headings and figures and Roboto Mono for all else, both under the SIL Open Font License in `fonts`.

uv run --with pillow --with numpy --with segno game/art/letters.py
"""
import math
import string
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
TEXT = string.ascii_letters + string.digits + ".,:!?'-+/%()"
# Its file, weight, size, least line height, what goes between two letters, and the letters it has. Those that say only a few things leave out the rest, which saves memory.
FONTS = {
    "Body": ("RobotoMono", 400, 24, 29, -0.5, TEXT),
    "Strong": ("RobotoMono", 700, 24, 29, 0, TEXT),
    "Row": ("RobotoMono", 700, 26, 30, 0, "".join(sorted(set("PlayLoadLevelsControlsAboutDemodone")))),
    "Plate": ("Orbitron", 400, 24, 26, 3, string.ascii_uppercase + string.digits + "'"),
    "Head": ("Orbitron", 400, 28, 35, 0, TEXT),
    "Big": ("Orbitron", 400, 34, 39, 1.5, "".join(sorted(set("No pulse.Good night.End of the line.") - {" "}))),
    "Figures": ("Orbitron", 600, 26, 26, 2, string.digits),
}
WIDEST = 256
FINE = 8
NAME, NAME_WEIGHT, NAME_SIZE, NAME_APART = "TERN", 600, 36, 6
BIRD_HIGH, BIRD_OVER = 52, 10
# Half of the bird, from its beak round its wing to its tail: right and up.
BIRD = [(0, 0.95), (0.12, 0.62), (0.20, 0.36), (0.95, 0.74), (1.55, 0.60), (3.05, -0.30), (1.60, 0.16), (0.95, 0.14), (0.27, -0.12), (0.17, -0.50), (0.46, -1.45), (0.0, -0.72)]
ICON, STROKE = 24, 1.75
# What each letter of the icons' font draws, in a square of ICON.
ICONS = {
    "p": [("box", 2, 7, 22, 17, 4), ("line", 7, 10, 7, 14), ("line", 5, 12, 9, 12), ("dot", 15.5, 11, 1.4), ("dot", 18, 13, 1.4)],
    "l": [("box", 4, 4, 20, 20, 2), ("line", 8, 4, 8, 10), ("line", 16, 4, 16, 10), ("line", 8, 10, 16, 10), ("line", 8, 15, 16, 15)],
    "v": [("line", 8, 5, 8, 19), ("line", 16, 5, 16, 19)],
    "s": [("line", 11, 5, 6, 9, 3, 9, 3, 15, 6, 15, 11, 19, 11, 5), ("arc", 12, 12, 5, -45, 45), ("arc", 12, 12, 9.2, -45, 45)],
    "m": [("line", 11, 5, 6, 9, 3, 9, 3, 15, 6, 15, 11, 19, 11, 5), ("line", 16, 9, 22, 15), ("line", 22, 9, 16, 15)],
    "o": [("ring", 12, 12, 9), ("fill", 10, 8, 16, 12, 10, 16)],
    "q": [("ring", 12, 12, 9), ("arc", 12, 9.5, 2.8, 180, 450), ("line", 12, 12.3, 12, 13.8), ("dot", 12, 16.8, 1.1)],
    "i": [("ring", 12, 12, 9), ("dot", 12, 8, 1.2), ("line", 12, 11.5, 12, 16.5)],
    "h": [("ring", 12, 12, 7), ("dot", 12, 12, 2.5)],
    "t": [("fill", 8, 5, 19, 12, 8, 19)],
}
# The repositories that About links to, each as a code for a phone, with so many pixels to a square.
CODES = {"tern": "https://github.com/sbrown345/tern", "monkeyjump": "https://github.com/sbrown345/monkeyjump"}
CODE_SQUARE = 5
WIDE = 466
# Half as wide, as it is shown while the graphics pool also holds a level. The watch smooths it.
HALVES = ("lost",)
# Each picture's wash: how far down its middle is, then how far out each colour is and how much of it there.
WASHES = {
    "front": (0.52, [(0, (16, 21, 23, 0.72)), (0.55, (16, 21, 23, 0.45)), (1, (10, 14, 16, 0.75))]),
    "levels": (0.5, [(0, (21, 27, 30, 0.84)), (1, (16, 21, 23, 0.90))]),
    "lost": (None, [(0, (111, 146, 191, 0.28)), (0.45, (60, 86, 122, 0.32)), (1, (16, 21, 23, 0.72))]),
}


def face(name, weight, size):
    made = ImageFont.truetype(str(HERE / "fonts" / f"{name}.ttf"), size, layout_engine=ImageFont.Layout.BASIC)
    made.set_variation_by_axes([weight])
    return made


def font(name, folder):
    family, weight, size, line, apart, letters = FONTS[name]
    f = face(family, weight, size)
    cap = -f.getbbox("H", anchor="ls")[1]
    # Capitals stand in the middle of the line, so that a row's words stand in the middle of its pill. The watch cuts off what hangs below a line.
    foot = max(f.getbbox(c, anchor="ls")[3] for c in letters)
    line = max(line, cap + 2 * foot)
    base = round((line + cap) / 2)
    x = y = tall = 0
    places, pictures = [], []
    for c in letters:
        left, top, right, under = f.getbbox(c, anchor="ls")
        wide, high = right - left, under - top
        if x + wide + 1 > WIDEST:
            x, y, tall = 0, y + tall + 1, 0
        pictures.append((c, x - left, y - top))
        places.append(f"char id={ord(c)} x={x} y={y} width={wide} height={high} xoffset={left} yoffset={base + top} xadvance={round(f.getlength(c) + apart)} page=0 chnl=15")
        x, tall = x + wide + 1, max(tall, high)
    sheet = Image.new("L", (WIDEST, y + tall))
    draw = ImageDraw.Draw(sheet)
    for c, across, down in pictures:
        draw.text((across, down), c, font=f, fill=255, anchor="ls")
    lines = [f'info face="Tern{name}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0',
             f"common lineHeight={line} base={base} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
             f'page id=0 file="{name.lower()}.png"', f"chars count={len(places) + 1}",
             f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={round(f.getlength(' ') + apart)} page=0 chnl=15", *places]
    sheet.convert("RGB").save(folder / f"{name.lower()}.png", optimize=True)
    (folder / f"{name.lower()}.fnt").write_text("\n".join(lines) + "\n")


def logo(path):
    """The bird over the name it gave the station."""
    f = face("Orbitron", NAME_WEIGHT, NAME_SIZE * FINE)
    cap = -f.getbbox("H", anchor="ls")[1]
    wide = math.ceil(sum(f.getlength(c) + NAME_APART * FINE for c in NAME))
    unit = BIRD_HIGH * FINE / (max(y for _, y in BIRD) - min(y for _, y in BIRD))
    big = Image.new("L", (wide, (BIRD_HIGH + BIRD_OVER) * FINE + cap))
    draw = ImageDraw.Draw(big)
    top = max(y for _, y in BIRD)
    draw.polygon([(wide / 2 + s * x * unit, (top - y) * unit) for s, half in ((1, BIRD), (-1, BIRD[::-1])) for x, y in half], fill=255)
    x = NAME_APART * FINE / 2
    for c in NAME:
        draw.text((x, big.height), c, font=f, fill=255, anchor="ls")
        x += f.getlength(c) + NAME_APART * FINE
    small = big.resize((round(big.width / FINE), round(big.height / FINE)), Image.BOX)
    white = Image.new("L", small.size, 255)
    Image.merge("RGBA", (white, white, white, small)).save(path, optimize=True)


def icon(what):
    big = Image.new("L", (ICON * FINE, ICON * FINE))
    draw = ImageDraw.Draw(big)
    half = STROKE * FINE / 2

    def stroke(points):
        points = [(x * FINE, y * FINE) for x, y in points]
        draw.line(points, fill=255, width=round(2 * half))
        for x, y in points:
            draw.ellipse((x - half, y - half, x + half, y + half), fill=255)

    def around(x, y, r, start, end):
        return [(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in np.linspace(start, end, 49)]

    for kind, *at in what:
        pairs = list(zip(at[::2], at[1::2]))
        if kind == "line":
            stroke(pairs)
        elif kind == "fill":
            draw.polygon([(x * FINE, y * FINE) for x, y in pairs], fill=255)
        elif kind == "box":
            left, top, right, under, r = at
            stroke(around(right - r, under - r, r, 0, 90) + around(left + r, under - r, r, 90, 180) + around(left + r, top + r, r, 180, 270) + around(right - r, top + r, r, 270, 360) + [(right, under - r)])
        elif kind == "dot":
            x, y, r = (n * FINE for n in at)
            draw.ellipse((x - r, y - r, x + r, y + r), fill=255)
        else:
            stroke(around(*at) if kind == "arc" else around(*at, 0, 360))
    return big.resize((ICON, ICON), Image.BOX)


def icons(folder):
    sheet = Image.new("L", (len(ICONS) * ICON, ICON))
    lines = ['info face="TernIcons" size=24 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0',
             f"common lineHeight={ICON} base={ICON} scaleW={sheet.width} scaleH={ICON} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
             'page id=0 file="icons.png"', f"chars count={len(ICONS)}"]
    for i, (c, what) in enumerate(ICONS.items()):
        sheet.paste(icon(what), (i * ICON, 0))
        lines.append(f"char id={ord(c)} x={i * ICON} y=0 width={ICON} height={ICON} xoffset=0 yoffset=0 xadvance={ICON} page=0 chnl=15")
    sheet.convert("RGB").save(folder / "icons.png", optimize=True)
    (folder / "icons.fnt").write_text("\n".join(lines) + "\n")


def washed(name, path):
    """One of the design's pictures under its wash, as text stands on it."""
    middle, stops = WASHES[name]
    a = np.asarray(Image.open(HERE / "ui" / f"{name}.jpg").convert("RGB").resize((WIDE, WIDE), Image.LANCZOS)).astype(np.float32)
    y, x = (np.mgrid[:WIDE, :WIDE] + 0.5) / WIDE
    # As CSS has them: a circle that reaches the farthest corner, or a line from the upper left to the lower right.
    out = (x + y) / 2 if middle is None else np.hypot(x - 0.5, y - middle) / math.hypot(0.5, max(middle, 1 - middle))
    at = [s for s, _ in stops]
    r, g, b, much = (np.interp(out, at, [c[i] for _, c in stops])[..., None] for i in range(4))
    a = a * (1 - much) + np.concatenate([r, g, b], 2) * much
    made = Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8))
    if name in HALVES:
        made = made.resize((WIDE // 2, WIDE // 2), Image.LANCZOS)
    made.save(path, optimize=True)


def main(resources):
    # Only here, as other scripts take their letters from this one.
    import segno

    folder = resources / "fonts"
    folder.mkdir(parents=True, exist_ok=True)
    for name in FONTS:
        font(name, folder)
    icons(folder)
    (folder / "fonts.xml").write_text("<fonts>\n" + "".join(f'    <font id="{name}" filename="{name.lower()}.fnt" antialias="true"/>\n' for name in [*FONTS, "Icons"]) + "</fonts>\n")
    logo(resources / "kit" / "logo.png")
    for name, link in CODES.items():
        segno.make(link, version=3, error="m", micro=False).save(str(resources / "kit" / f"code-{name}.png"), scale=CODE_SQUARE, border=4)
    for name in WASHES:
        washed(name, resources / "kit" / f"{name}.png")


if __name__ == "__main__":
    main(HERE.parent / "resources")
