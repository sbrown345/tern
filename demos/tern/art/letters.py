"""Tern's own letters, whose corners are cut like its walls' panels. `bake.py` runs this to make the watch's fonts, and `logo.py` builds the name from the same strokes."""
import math

try:
    from PIL import Image, ImageDraw
except ModuleNotFoundError:
    # Blender's own Python, which only needs the strokes.
    Image = None

TALL = 6
WEIGHT = 1.05
APART = 1.55
FINE = 12
# Their capitals' height in pixels.
SIZES = {"Small": 18, "Middle": 24, "Large": 33}
O = [(1.1, 0), (2.9, 0), (4, 1.1), (4, 4.9), (2.9, 6), (1.1, 6), (0, 4.9), (0, 1.1), (1.1, 0)]
P = [(0, 6), (0, 0), (2.9, 0), (4, 1.1), (4, 2.4), (2.9, 3.5), (0, 3.5)]
# Strokes from the top left corner, x to the right and y down.
LETTERS = {
    "A": [[(0, 6), (0, 1.3), (1.3, 0), (2.7, 0), (4, 1.3), (4, 6)], [(0, 3.9), (4, 3.9)]],
    "B": [[(0, 0), (2.8, 0), (3.8, 1), (3.8, 1.9), (2.8, 2.9), (0, 2.9)], [(2.8, 2.9), (4, 4), (4, 4.9), (2.9, 6), (0, 6), (0, 0)]],
    "C": [[(4, 1.5), (4, 1.1), (2.9, 0), (1.1, 0), (0, 1.1), (0, 4.9), (1.1, 6), (2.9, 6), (4, 4.9), (4, 4.5)]],
    "D": [[(0, 0), (2.7, 0), (4, 1.3), (4, 4.7), (2.7, 6), (0, 6), (0, 0)]],
    "E": [[(3.8, 0), (0, 0), (0, 6), (3.8, 6)], [(0, 3), (3.1, 3)]],
    "F": [[(3.8, 0), (0, 0), (0, 6)], [(0, 3), (3.1, 3)]],
    "G": [[(4, 1.5), (4, 1.1), (2.9, 0), (1.1, 0), (0, 1.1), (0, 4.9), (1.1, 6), (2.9, 6), (4, 4.9), (4, 3.2), (2.3, 3.2)]],
    "H": [[(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]],
    "I": [[(0, 0), (0, 6)]],
    "J": [[(3.4, 0), (3.4, 4.9), (2.3, 6), (1.1, 6), (0, 4.9), (0, 4.4)]],
    "K": [[(0, 0), (0, 6)], [(0, 3.2), (1.1, 3.2), (4, 0)], [(1.1, 3.2), (4, 6)]],
    "L": [[(0, 0), (0, 6), (3.6, 6)]],
    "M": [[(0, 6), (0, 0), (0.4, 0), (2.5, 2.6), (4.6, 0), (5, 0), (5, 6)]],
    "N": [[(0, 6), (0, 0), (0.4, 0), (3.8, 6), (4.2, 6), (4.2, 0)]],
    "O": [O],
    "P": [P],
    "Q": [O, [(2.5, 4.3), (4.2, 6.2)]],
    "R": [P, [(1.9, 3.5), (4, 6)]],
    "S": [[(4, 1.4), (4, 1.1), (2.9, 0), (1.1, 0), (0, 1.1), (0, 1.9), (1.1, 3), (2.9, 3), (4, 4.1), (4, 4.9), (2.9, 6), (1.1, 6), (0, 4.9), (0, 4.6)]],
    "T": [[(0, 0), (4, 0)], [(2, 0), (2, 6)]],
    "U": [[(0, 0), (0, 4.9), (1.1, 6), (2.9, 6), (4, 4.9), (4, 0)]],
    "V": [[(0, 0), (0, 2.6), (2, 6), (4, 2.6), (4, 0)]],
    "W": [[(0, 0), (0, 4.9), (1.1, 6), (1.7, 6), (2.8, 4.9), (3.9, 6), (4.5, 6), (5.6, 4.9), (5.6, 0)], [(2.8, 4.9), (2.8, 1.8)]],
    "X": [[(0, 0), (4, 6)], [(4, 0), (0, 6)]],
    "Y": [[(0, 0), (0, 1.4), (2, 3.4), (4, 1.4), (4, 0)], [(2, 3.4), (2, 6)]],
    "Z": [[(0, 0), (4, 0), (4, 0.4), (0, 5.6), (0, 6), (4, 6)]],
    "0": [O, [(2, 2.6), (2, 3.4)]],
    "1": [[(0.8, 1.2), (2, 0), (2, 6)], [(0.6, 6), (3.4, 6)]],
    "2": [[(0, 1.4), (0, 1.1), (1.1, 0), (2.9, 0), (4, 1.1), (4, 2.2), (0, 5.7), (0, 6), (4, 6)]],
    "3": [[(0, 1.1), (1.1, 0), (2.9, 0), (4, 1.1), (4, 1.9), (2.9, 2.95), (1.5, 2.95)], [(2.9, 2.95), (4, 4), (4, 4.9), (2.9, 6), (1.1, 6), (0, 4.9)]],
    "4": [[(2.6, 0), (0, 3.9), (0, 4.4), (4.1, 4.4)], [(3.1, 2.6), (3.1, 6)]],
    "5": [[(3.8, 0), (0.2, 0), (0.2, 2.6), (2.9, 2.6), (4, 3.7), (4, 4.9), (2.9, 6), (1.1, 6), (0, 5)]],
    "6": [[(3.6, 0), (1.9, 0), (0, 1.9), (0, 4.9), (1.1, 6), (2.9, 6), (4, 4.9), (4, 3.8), (2.9, 2.7), (0, 2.7)]],
    "7": [[(0, 0), (4, 0), (4, 0.8), (1.5, 6)]],
    "8": [[(1.1, 0), (2.9, 0), (3.8, 1), (3.8, 1.9), (2.8, 2.9), (1.2, 2.9), (0.2, 1.9), (0.2, 1), (1.1, 0)], [(1.2, 2.9), (0, 4), (0, 4.9), (1.1, 6), (2.9, 6), (4, 4.9), (4, 4), (2.8, 2.9)]],
    "9": [[(0.4, 6), (2.1, 6), (4, 4.1), (4, 1.1), (2.9, 0), (1.1, 0), (0, 1.1), (0, 2.2), (1.1, 3.3), (4, 3.3)]],
    ".": [[(0, 5.9), (0, 6)]],
    ",": [[(0.5, 5.9), (0, 7)]],
    ":": [[(0, 1.9), (0, 2)], [(0, 4.9), (0, 5)]],
    "/": [[(2.8, -0.3), (0, 6.3)]],
    "-": [[(0, 3.1), (2.2, 3.1)]],
    "'": [[(0, 0), (0, 1.2)]],
    "!": [[(0, 0), (0, 3.8)], [(0, 5.9), (0, 6)]],
    "?": [[(0, 1.2), (0, 1.1), (1.1, 0), (2.7, 0), (3.8, 1.1), (3.8, 2), (1.9, 3.4), (1.9, 4)], [(1.9, 5.9), (1.9, 6)]],
    "%": [[(4, 0), (0, 6)], [(0.4, 0.5), (0.4, 1.2)], [(3.6, 4.8), (3.6, 5.5)]],
    "+": [[(0, 3.1), (3.4, 3.1)], [(1.7, 1.4), (1.7, 4.8)]],
    "(": [[(1.2, 0), (0, 1.2), (0, 4.8), (1.2, 6)]],
    ")": [[(0, 0), (1.2, 1.2), (1.2, 4.8), (0, 6)]],
}


def wide(letter):
    return max(x for stroke in LETTERS[letter] for x, _ in stroke)


def outlines(stroke, weight=WEIGHT):
    """The four corners of each straight piece of a stroke, and a cut square over each joint."""
    half, out = weight / 2, []
    for (x0, y0), (x1, y1) in zip(stroke, stroke[1:]):
        long = math.hypot(x1 - x0, y1 - y0)
        u, v = (x1 - x0) / long * half, (y1 - y0) / long * half
        out.append([(x0 + v, y0 - u), (x1 + v, y1 - u), (x1 - v, y1 + u), (x0 - v, y0 + u)])
    c = half * math.tan(math.pi / 8)
    for (xa, ya), (x, y), (xb, yb) in joints(stroke):
        square = (xa == x or ya == y) and (xb == x or yb == y)
        k = half if square else c
        out.append([(x - half, y - k), (x - k, y - half), (x + k, y - half), (x + half, y - k), (x + half, y + k), (x + k, y + half), (x - k, y + half), (x - half, y + k)])
    return out


def joints(stroke):
    """Each corner between two pieces, with the points before and after it. An end counts as a square corner."""
    round_ = stroke[0] == stroke[-1]
    before = [stroke[-2] if round_ else stroke[0], *stroke[:-1]]
    after = [*stroke[1:], stroke[1] if round_ else stroke[-1]]
    return list(zip(before, stroke, after))


def picture(letter, cap):
    """A letter for capitals of so many pixels, and how far it moves the pen."""
    unit = cap / (TALL + WEIGHT)
    pad = 2
    size = math.ceil((wide(letter) + WEIGHT) * unit) + 2 * pad, math.ceil(cap * 1.35) + 2 * pad
    big = Image.new("L", (size[0] * FINE, size[1] * FINE))
    draw = ImageDraw.Draw(big)
    for stroke in LETTERS[letter]:
        for shape in outlines(stroke):
            draw.polygon([(((x + WEIGHT / 2) * unit + pad) * FINE, ((y + WEIGHT / 2) * unit + pad) * FINE) for x, y in shape], fill=255)
    return big.resize(size, Image.BOX), pad, round((wide(letter) + APART + WEIGHT * 0.45) * unit)


def font(name, cap, folder):
    line, top = round(cap * 1.5), round(cap * 0.22)
    made = {c: picture(c, cap) for c in LETTERS}
    widest = 256
    x = y = tall = 0
    places = {}
    for c, (a, _, _) in made.items():
        if x + a.width > widest:
            x, y, tall = 0, y + tall, 0
        places[c] = x, y
        x, tall = x + a.width, max(tall, a.height)
    sheet = Image.new("L", (widest, y + tall))
    lines = [f'info face="Tern{name}" size={cap} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0',
             f"common lineHeight={line} base={top + cap} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
             f'page id=0 file="{name.lower()}.png"', f"chars count={len(made) + 1}",
             f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={round(cap * 0.45)} page=0 chnl=15"]
    for c, (a, pad, on) in made.items():
        sheet.paste(a, places[c])
        lines.append(f"char id={ord(c)} x={places[c][0]} y={places[c][1]} width={a.width} height={a.height} xoffset={-pad} yoffset={top - pad} xadvance={on} page=0 chnl=15")
    sheet.convert("RGB").save(folder / f"{name.lower()}.png", optimize=True)
    (folder / f"{name.lower()}.fnt").write_text("\n".join(lines) + "\n")


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    for name, cap in SIZES.items():
        font(name, cap, folder)
    (folder / "fonts.xml").write_text("<fonts>\n" + "".join(f'    <font id="{name}" filename="{name.lower()}.fnt" antialias="true"/>\n' for name in SIZES) + "</fonts>\n")
