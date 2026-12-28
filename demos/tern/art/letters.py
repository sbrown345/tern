"""Tern's letters and its name, for `bake.py`. The type is Roboto Condensed for headings and Arimo for all else, both under the SIL Open Font License in `fonts`.

uv run --with pillow --with fonttools demos/tern/art/letters.py
"""
import math
import string
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
TEXT = string.ascii_letters + string.digits + ".,:!?'-+/%()"
# Its file, size, least line height, tracking in pixels, and the letters it has. The largest only says how a game ended, as all its letters would take twice the memory.
FONTS = {
    "Body": ("Arimo", 24, 28, -0.5, TEXT),
    "Plate": ("RobotoCondensed", 34, 36, -0.8, TEXT),
    "Head": ("RobotoCondensed", 42, 44, -1.4, TEXT),
    "Big": ("RobotoCondensed", 52, 54, -1.5, "".join(sorted(set("NopulseGoodnightEndoftheline")))),
}
WIDEST = 256
FINE = 8
NAME, NAME_SIZE, NAME_APART = "TERN", 46, 3
BIRD_HIGH, BIRD_OVER = 36, 10
# Half of the bird, from its beak round its wing to its tail: right and up.
BIRD = [(0, 0.95), (0.12, 0.62), (0.20, 0.36), (0.95, 0.74), (1.55, 0.60), (3.05, -0.30), (1.60, 0.16), (0.95, 0.14), (0.27, -0.12), (0.17, -0.50), (0.46, -1.45), (0.0, -0.72)]


def face(name, size):
    made = ImageFont.truetype(str(HERE / "fonts" / f"{name}.ttf"), size, layout_engine=ImageFont.Layout.BASIC)
    made.set_variation_by_axes([400])
    return made


def font(name, folder):
    family, size, line, tracking, letters = FONTS[name]
    f = face(family, size)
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
        places.append(f"char id={ord(c)} x={x} y={y} width={wide} height={high} xoffset={left} yoffset={base + top} xadvance={round(f.getlength(c) + tracking)} page=0 chnl=15")
        x, tall = x + wide + 1, max(tall, high)
    sheet = Image.new("L", (WIDEST, y + tall))
    draw = ImageDraw.Draw(sheet)
    for c, across, down in pictures:
        draw.text((across, down), c, font=f, fill=255, anchor="ls")
    lines = [f'info face="Tern{name}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0',
             f"common lineHeight={line} base={base} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
             f'page id=0 file="{name.lower()}.png"', f"chars count={len(places) + 1}",
             f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={round(f.getlength(' ') + tracking)} page=0 chnl=15", *places]
    sheet.convert("RGB").save(folder / f"{name.lower()}.png", optimize=True)
    (folder / f"{name.lower()}.fnt").write_text("\n".join(lines) + "\n")


def logo(path):
    """The bird over the name it gave the station."""
    f = face("RobotoCondensed", NAME_SIZE * FINE)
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


def main(resources):
    folder = resources / "fonts"
    folder.mkdir(parents=True, exist_ok=True)
    for name in FONTS:
        font(name, folder)
    (folder / "fonts.xml").write_text("<fonts>\n" + "".join(f'    <font id="{name}" filename="{name.lower()}.fnt" antialias="true"/>\n' for name in FONTS) + "</fonts>\n")
    logo(resources / "kit" / "logo.png")


if __name__ == "__main__":
    main(HERE.parent / "resources")
