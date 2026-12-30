# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""Makes the pictures fit the store: leaves out the wall pictures that no level loads and the slants that `Kit.load` never copies, picks 256 colours for each, and leaves out of the PNGs what 16 bits a pixel don't show. bake.py and more.py run it last. Run it after any other script here that makes pictures.

uv run game/art/trim.py
"""
import json
import re
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

APP = Path(__file__).resolve().parents[1]
RESOURCES, BAKED, KIT_XML = APP / "resources", APP / "source" / "Baked.mc", APP / "resources" / "kit.xml"
PARTS, CLOSE, LANTERN = 1, 15, 18
LARGE, MIDDLE, SMALL = range(3)
SHEETS = 3
COLOURS, SPARE_COLOURS, ROUNDS = 255, 16, 8
WALL_PICTURE = re.compile(r'    <bitmap id="(\w+_(?:[0-2]{2}|lit))" filename="kit/[\w-]+-(?:[0-2]{2}|lit)\.png".*\n')


def number(name, *files):
    return next(int(m[1]) for f in files if (m := re.search(rf"^const {name} = (\d+);", (APP / f).read_text(), re.M)))


def body(text, name):
    start = text.index(f"function {name}()")
    return text[start:text.index("\n}\n", start)]


def rows(text, name):
    return re.findall(r"Rez\.Drawables\.(\w+)|\b(?:null)\b", body(text, name).split("return [", 1)[1])


def shown(fives):
    """Red, green and blue as the watch's 16 bits hold them, in 0 to 255."""
    return np.stack([fives[:, 0] << 3 | fives[:, 0] >> 2, fives[:, 1] << 2 | fives[:, 1] >> 4, fives[:, 2] << 3 | fives[:, 2] >> 2], 1)


def written(fives):
    """The colours that Garmin's compiler turns into just those. Left to itself it picks a palette that is up to 7 of 255 too bright, as it rounds red and blue by (v + 3) >> 3."""
    return fives * [8, 4, 8]


def nearest(colours):
    return np.rint(colours * [31 / 255, 63 / 255, 31 / 255]).astype(int)


def palette(colours, many):
    """The best colours of 16 bits for some pixels, by k-means from a median cut."""
    found, counts = np.unique(colours, axis=0, return_counts=True)
    fives = np.unique(nearest(found), axis=0)
    if len(fives) <= many:
        return fives
    first = Image.fromarray(colours[None].astype(np.uint8)).quantize(many, Image.Quantize.MEDIANCUT)
    middles = np.array(first.getpalette()).reshape(-1, 3)[:len(first.getcolors())].astype(float)
    for _ in range(ROUNDS):
        which = cKDTree(middles).query(found)[1]
        weights = np.bincount(which, counts, len(middles))
        sums = np.stack([np.bincount(which, counts * found[:, c], len(middles)) for c in range(3)], 1)
        middles = np.where(weights[:, None] > 0, sums / np.maximum(weights, 1)[:, None], middles)
    return np.unique(nearest(middles), axis=0)


def coloured(path):
    """Gives a picture at most 255 colours and none, if it has more than those. Returns whether it did."""
    a = np.asarray(Image.open(path).convert("RGBA"))
    solid = a[..., 3] > 127
    colours = a[solid][:, :3].astype(int)
    # The compiler drops a palette, at 2 bytes a colour, that takes as much room as it saves, and rounds a picture without one in another way.
    many = min(COLOURS, a.shape[0] * a.shape[1] // 2 - SPARE_COLOURS)
    if not len(colours) or many < 1 or not (colours % [8, 4, 8]).any() and len(np.unique(colours, axis=0)) <= many:
        return False
    fives = palette(colours, many)
    out = np.zeros_like(a)
    out[solid] = np.concatenate([written(fives[cKDTree(shown(fives)).query(colours)[1]]), np.full((len(colours), 1), 255)], 1)
    Image.fromarray(out).save(path, optimize=True)
    return True


def plain(path):
    """Moves each colour to the middle of those that the watch's 16 bits show alike, as the bits they drop are most of what a PNG takes. Black stays black. Returns whether it changed any."""
    a = np.array(Image.open(path).convert("RGBA"))
    colours = a[..., :3]
    out = np.where((colours < [8, 4, 8]).all(-1, keepdims=True), 0, colours // [8, 4, 8] * [8, 4, 8] + [3, 1, 3])
    out[a[..., 3] == 0] = 0
    if (out == colours).all():
        return False
    a[..., :3] = out
    Image.fromarray(a).save(path, optimize=True)
    return True


def main():
    levels = [json.loads(f.read_text()) for f in sorted(RESOURCES.glob("level*.json"))]
    used = {p for l in levels for p in l[PARTS]}
    close = {p for l in levels for p in l[CLOSE]}
    # As `Kit.want` has it.
    steep = close | {p for l in levels if l[LANTERN] for p in l[PARTS]}
    most, middle = number("MOST", "source/Baked.mc"), number("MIDDLE_MOST", "source/Tuning.mc")

    text = BAKED.read_text()
    wide = json.loads(re.search(r"const SHEET_WIDE = (\[.*?\])", text)[1])
    parts = len(json.loads(re.search(r"const TALLNESS = (\[.*?\])", text)[1]))
    pieces = [n for n in ("sheets0", *re.findall(r"all\.addAll\((\w+)\(\)\)", text))]
    sheets = [s for piece in pieces for s in rows(text, piece)]
    lit = rows(text, "litSheets")
    assert len(sheets) == SHEETS * len(wide) * parts and len(lit) == parts, f"{len(sheets)} sheets and {len(lit)} of light for {parts} parts"

    needed, unused, cut = set(), set(), 0
    for i, name in enumerate(sheets):
        size, part, sheet = i // SHEETS // parts, i // SHEETS % parts, i % SHEETS
        if part not in (close if size == LARGE else used) or size == SMALL:
            unused.add(name)
            continue
        assert name or size == LARGE or not any(sheets[i - sheet:i - sheet + SHEETS]), f"part {part} lacks a sheet of size {size}"
        if not name:
            continue
        needed.add(name)
        if size == LARGE or sheet == 1:
            continue
        slants = (2 * most + 1) // SHEETS
        held = slants - most + (most if part in steep else middle)
        path = RESOURCES / "kit" / f"{name[:-3]}-{name[-2:]}.png"
        picture = Image.open(path)
        has = picture.width // wide[size]
        assert has >= held, f"{path.name} has {has} slants and a level now needs {held}: bake its part again, or take the picture from before it was trimmed out of Git"
        if has > held:
            left = picture.width - held * wide[size] if sheet == 0 else 0
            picture.crop((left, 0, left + held * wide[size], picture.height)).save(path, optimize=True)
            cut += 1
    for part, name in enumerate(lit):
        (needed if part in close else unused).add(name)
    unused -= {"", None}
    needed -= {"", None}

    BAKED.write_text(re.sub(r"Rez\.Drawables\.(\w+)", lambda m: "null" if m[1] in unused else m[0], text))
    xml = KIT_XML.read_text()
    listed = {m[1] for m in WALL_PICTURE.finditer(xml)}
    assert needed <= listed, f"kit.xml lacks {sorted(needed - listed)}: run bake.py"
    # bake.py, which other apps use too, leaves the palettes to this.
    KIT_XML.write_text(WALL_PICTURE.sub(lambda m: m[0] if m[1] in needed else "", xml).replace('dithering="none" automaticPalette="false"/>', 'dithering="none" automaticPalette="true"/>'))
    files = re.findall(r'filename="(kit/[^"]+)" dithering="none" automaticPalette="true"', KIT_XML.read_text())
    with ProcessPoolExecutor(6) as pool:
        many = sum(pool.map(coloured, [RESOURCES / f for f in files]))
        pngs = [f.parent / name for f in sorted(RESOURCES.rglob("*.xml")) for name in re.findall(r'filename="([^"]+)"[^>]*packingFormat="png"', f.read_text())]
        plainer = sum(pool.map(plain, pngs, chunksize=20))
    print(f"{len(needed)} wall pictures, {len(listed - needed)} left out, {cut} cut, {many} given their colours, {plainer} PNGs plainer")


if __name__ == "__main__":
    main()
