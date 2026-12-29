"""Makes the watch's pictures of the two shots in lines.py from farewell.py's slices. `hand.py` runs this."""
import json
import math

import numpy as np
from PIL import Image

import lines

# How solid a pixel is, of 255, to count.
SOLID = 5
# How many times as wide as the view a copy may be, as its edges come into view later.
ROOMY = 1.4
# Columns without anything that are worth a cut.
GAP = 24


class Piece:
    """A picture and its place: how many pixels its left and top are from the line, how large one of them is at a distance of 1, and how far along the line it stands."""

    def __init__(self, picture, left, top, grain, at):
        solid = np.asarray(picture)[..., 3] > SOLID
        down, across = np.nonzero(solid.any(1))[0], np.nonzero(solid.any(0))[0]
        self.picture = picture.crop((across[0], down[0], across[-1] + 1, down[-1] + 1))
        self.left, self.top, self.grain, self.at = left + across[0], top + down[0], grain, at

    def part(self, box):
        cut = self.picture.crop(box)
        return Piece(cut, self.left + box[0], self.top + box[1], self.grain, self.at) if (np.asarray(cut)[..., 3] > SOLID).any() else None

    def thinner(self, by):
        """With fewer pixels."""
        size = [max(2, round(k * by)) for k in self.picture.size]
        by = self.picture.width / size[0]
        return Piece(self.picture.resize(size, Image.LANCZOS), self.left / by, self.top / by, self.grain * by, self.at)

    def row(self):
        return [round(float(v), k) for v, k in ((self.left, 2), (self.top, 2), (self.grain, 5), (self.at, 4), (self.picture.width, 1), (self.picture.height, 1))]


def opened(raw, s):
    # With its colour times how solid it is, as nothing else can be resized.
    picture = Image.open(raw / f"slice-{s['name']}.png").convert("RGBA").convert("RGBa")
    return Piece(picture, -picture.width / 2, -picture.height / 2, lines.FOCAL * 2 * s["half"] / picture.width, s["at"])


def runs(piece):
    """Cut where nothing is for some columns, so that no memory goes on emptiness."""
    full = np.nonzero((np.asarray(piece.picture)[..., 3] > SOLID).any(0))[0]
    ends = [0, *(np.nonzero(np.diff(full) > GAP)[0] + 1), len(full)]
    return [p for a, b in zip(ends, ends[1:]) if (p := piece.part((full[a], 0, full[b - 1] + 1, piece.picture.height)))]


def hub(piece):
    """Above, at and below the solar panels, which are far wider than the rest."""
    wide = [np.ptp(np.nonzero(r)[0]) if r.any() else 0 for r in np.asarray(piece.picture)[..., 3] > SOLID]
    rows, (w, h) = np.nonzero(np.array(wide) > 0.7 * piece.picture.width)[0], piece.picture.size
    top, foot = max(0, rows.min() - 1), rows.max() + 2
    return [piece.part((0, 0, w, top + 2)), piece.part((0, top, w, foot)).thinner(0.8), piece.part((0, foot - 2, w, h))]


def seen(pieces, back, down):
    """The whole view from so far away, a part of a pixel lower, as the watch puts each slice between pixels too."""
    side = round(lines.PIXELS * ROOMY / 2) * 2
    out = np.zeros((side, side, 4), np.float32)
    for p in pieces:
        by = p.grain / (back - p.at)
        left, top = side / 2 + p.left * by, side / 2 + p.top * by + down
        over = np.asarray(p.picture.transform((side, side), Image.AFFINE, (1 / by, 0, -left / by, 0, 1 / by, -top / by), Image.BILINEAR)).astype(np.float32)
        out = out * (1 - over[..., 3:] / 255) + over
    return Image.fromarray(np.clip(out, 0, 255).round().astype(np.uint8), "RGBa")


def copies(pieces, back, sizes, down):
    whole, out = seen(pieces, back, down), []
    for size in sizes:
        wide = round(whole.width * size)
        small = whole.resize((wide, wide), Image.LANCZOS) if size < 1 else whole
        out.append(Piece(small, -wide / 2, -wide / 2 - down * size, back * whole.width / wide, 0))
    return out


def tern(raw):
    shot = lines.SHOTS["tern"]
    pieces = []
    for s in shot["slices"]:
        for p in runs(opened(raw, s)):
            if s["name"] == "tern3" and p.picture.height > 0.3 * lines.PIXELS and p.left < 0 < p.left + p.picture.width:
                pieces += hub(p)
            elif s["at"] > 0 and not (p.left < 0 < p.left + p.picture.width):
                # The ring's near sides soon pass out of view.
                pieces.append(p.thinner(130 / 230))
            else:
                pieces.append(p)
    return pieces


def petrel(raw):
    return [p for s in lines.SHOTS["petrel"]["slices"] for p in runs(opened(raw, s))]


def lamps():
    """Of each of the Petrel's lamps: how far across and down from the line it is at a distance of 1, and how far along the line."""
    point, way, lean = lines.SHOTS["petrel"]["axis"]
    way, turn, out = np.array(way), math.radians(lean), []
    right = np.cross((0, 0, 1), way)
    right /= np.linalg.norm(right)
    up = np.cross(way, right)
    right, up = right * math.cos(turn) + up * math.sin(turn), up * math.cos(turn) - right * math.sin(turn)
    for lamp in lines.FLOODS + lines.BEACONS:
        off = np.array(lamp) - point
        out.append([round(float(v), 3) for v in (lines.FOCAL * off @ right, -lines.FOCAL * off @ up, off @ way)])
    return out


def main(raw, kit):
    """Of each shot its slices, then the copies of all of it, each with how far off it is let go."""
    tables, counts = [], {}
    for name, made in (("tern", tern(raw)), ("petrel", petrel(raw))):
        for old in kit.glob(f"{name}*.png"):
            old.unlink()
        one, sizes = lines.SHOTS[name]["one"], lines.SHOTS[name]["copies"]
        far = [one / size for size in sizes[1:]] + [1e6]
        whole = copies(made, one, sizes, lines.SHOTS[name]["down"])
        for kind, pieces in ((name, made), (f"{name}far", whole)):
            for i, p in enumerate(pieces):
                p.picture.convert("RGBA").save(kit / f"{kind}{i}.png", optimize=True)
            counts[kind] = len(pieces)
        tables += [[p.row() for p in made], [[*p.row(), round(until, 4)] for p, until in zip(whole, far)]]
    end = copies(petrel(raw), lines.SHIP_LAST, [1], lines.SHOTS["petrel"]["down"])[0]
    end.picture.convert("RGBA").save(kit / "petrelend.png", optimize=True)
    (kit / "poses.json").write_text(json.dumps([*tables, lamps(), [end.row()]], separators=(",", ":")))
    print(counts)
