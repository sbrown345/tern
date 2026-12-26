"""Makes the watch's pictures of the finished gun, of its drum with a charge and without, and of the planet in the opening, from Star Deck's renders. `bake.py` runs this first."""
import numpy as np
from PIL import Image

import plan as K

STAR = K.OUT.parent / "star" / "raw"
# Of the watch's pixels in one of the render's.
GRAIN = 0.228
# How far a pixel has to change with the drum to be of it, of 255.
CHANGED = 24
PLANET_WIDE = 466
# Only the top of the planet ever shows.
PLANET_SHOWN = 0.52
SPACE = np.array([4, 5, 10]) / 255


def small(a, size):
    """Resized with its colour kept apart from how solid it is, so that no rim gets dark."""
    a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]]).astype(np.float32)
    a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize(size, Image.BOX)) for k in range(4)])
    solid = a[..., 3:] > 0.5
    return np.concatenate([a[..., :3] / np.maximum(a[..., 3:], 1e-3) * solid, solid], 2)


def opened(name):
    return np.asarray(Image.open(STAR / f"{name}.png").convert("RGBA")).astype(np.float32) / 255


def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(name, optimize=True)


def box(solid):
    rows, columns = np.nonzero(solid)
    return columns.min(), rows.min(), columns.max() + 1, rows.max() + 1


def gun():
    held, charge, spent = (opened(f"gun-{name}") for name in ("held", "charge", "spent"))
    size = round(held.shape[1] * GRAIN), round(held.shape[0] * GRAIN)
    drum = np.max([abs(charge - held).max(2), abs(spent - held).max(2)], 0) > CHANGED / 255
    held, charge, spent = (small(a, size) for a in (held, charge, spent))
    drum = np.asarray(Image.fromarray(drum).resize(size, Image.BOX)) & (held[..., 3] > 0)
    left, top, right, foot = box(held[..., 3])
    save(held[top:foot, left:right], K.MADE / "gun.png")
    x0, y0, x1, y1 = box(drum)
    for a, name in ((spent, "launcher0"), (charge, "launcher1")):
        save((a * drum[..., None])[y0:y1, x0:x1], K.MADE / f"{name}.png")
    (K.APP / "source" / "Held.mc").write_text(f"""// Written by art/hand.py.
import Toybox.Lang;

// Where the drum's own pictures go in the gun's.
const DRUM_LEFT = {x0 - left};
const DRUM_TOP = {y0 - top};
const DRUM_WIDE = {x1 - x0};
const DRUM_TALL = {y1 - y0};
""")


def planet():
    a = opened("planet")[..., :3]
    a = a[:round(a.shape[0] * PLANET_SHOWN)]
    size = PLANET_WIDE, round(a.shape[0] * PLANET_WIDE / a.shape[1])
    a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize(size, Image.BOX)) for k in range(3)])
    solid = a.max(2, keepdims=True) > SPACE.max()
    save(np.dstack([np.maximum(a, SPACE) * solid, solid]), K.APP / "resources" / "kit" / "planet.png")


def main():
    K.MADE.mkdir(parents=True, exist_ok=True)
    gun()
    planet()
