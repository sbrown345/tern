"""Makes the watch's pictures of the finished gun, of its drum lit in white and dark, of the opening, from its renders and Star Deck's, of the name and of steam, and its fonts. `bake.py` runs this first."""
import numpy as np
from PIL import Image, ImageFilter

import letters
import plan as K

STAR = K.OUT.parent / "star" / "raw"
# Of the watch's pixels in one of the render's.
GRAIN = 0.228
# How far a pixel has to change with the drum to be of it, of 255.
CHANGED = 24
SPACE = np.array([4, 5, 10]) / 255
# The opening's picture. Of its side: how wide the planet is, and where that starts.
OUTSIDE, STARS = 466, 260
PLANET_ACROSS, PLANET_LEFT, PLANET_DOWN = 2.1, -0.85, 0.42
LOGO_WIDE = 236
STEAM_WIDE = 40
# How solid the middle of a puff is, from a young one to one that is nearly gone.
STEAM = (0.64, 0.50, 0.34, 0.16)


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
    held, white, spent = (opened(f"gun-{name}") for name in ("held", "white", "spent"))
    size = round(held.shape[1] * GRAIN), round(held.shape[0] * GRAIN)
    drum = np.max([abs(white - held).max(2), abs(spent - held).max(2)], 0) > CHANGED / 255
    held, white, spent = (small(a, size) for a in (held, white, spent))
    drum = np.asarray(Image.fromarray(drum).resize(size, Image.BOX)) & (held[..., 3] > 0)
    left, top, right, foot = box(held[..., 3])
    save(held[top:foot, left:right], K.MADE / "gun.png")
    x0, y0, x1, y1 = box(drum)
    for a, name in ((spent, "launcher0"), (white, "launcher1")):
        save((a * drum[..., None])[y0:y1, x0:x1], K.MADE / f"{name}.png")
    (K.APP / "source" / "Held.mc").write_text(f"""// Written by art/hand.py.
import Toybox.Lang;

// Where the drum's own pictures go in the gun's.
const DRUM_LEFT = {x0 - left};
const DRUM_TOP = {y0 - top};
const DRUM_WIDE = {x1 - x0};
const DRUM_TALL = {y1 - y0};
// The night outside, among the parts of a wall.
const SPACE_PART = {K.NAMES.index('space')};
""")


def outside():
    """Tern over the planet, as the opening shows it."""
    side = OUTSIDE * 2
    planet = Image.open(STAR / "planet.png").convert("RGB").resize((round(side * PLANET_ACROSS),) * 2, Image.LANCZOS)
    sky = Image.new("RGB", (side, side), tuple(int(k * 255) for k in SPACE))
    chance = np.random.default_rng(12)
    for x, y, bright in zip(chance.uniform(0, side, STARS), chance.uniform(0, side, STARS), chance.uniform(0.15, 1, STARS) ** 2):
        sky.paste(tuple(int(k * bright) for k in (235, 240, 255)), (int(x), int(y), int(x) + 1 + round(bright * 2), int(y) + 1 + round(bright * 2)))
    sky = np.asarray(sky).astype(np.float32) / 255
    under = np.zeros_like(sky)
    left, top = round(side * PLANET_LEFT), round(side * PLANET_DOWN)
    seen = np.asarray(planet).astype(np.float32)[max(0, -top):side - top, max(0, -left):side - left] / 255
    under[max(0, top):max(0, top) + seen.shape[0], max(0, left):max(0, left) + seen.shape[1]] = seen
    # The planet's night lies on the left, away from the sun.
    x, y = np.meshgrid(np.linspace(0, 1, side), np.linspace(0, 1, side))
    day = np.clip((1.45 - x - 0.35 * y) / 1.1, 0.10, 1)[..., None]
    back = np.maximum(under * day, sky * (under.max(2, keepdims=True) < 0.05))
    front = np.asarray(Image.open(K.OUT / "raw" / "outside.png").convert("RGBA").resize((side, side), Image.LANCZOS)).astype(np.float32) / 255
    a = back * (1 - front[..., 3:]) + front[..., :3] * front[..., 3:]
    lamps = Image.fromarray((np.clip(front[..., :3] * front[..., 3:] - 0.75, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(side / 90))
    a = Image.fromarray((np.clip(a + np.asarray(lamps) / 255 * 0.9, 0, 1) * 255).astype(np.uint8)).resize((OUTSIDE, OUTSIDE), Image.BOX)
    a.save(K.APP / "resources" / "kit" / "outside.png", optimize=True)


def logo():
    a = Image.open(K.OUT / "raw" / "logo.png").convert("RGBA")
    a = a.crop(a.getbbox())
    a = a.resize((LOGO_WIDE, round(a.height * LOGO_WIDE / a.width)), Image.LANCZOS)
    # The top of each letter catches more of the sun than its foot.
    b = np.asarray(a).astype(np.float32) / 255
    b[..., :3] *= np.linspace(1.12, 0.74, b.shape[0])[:, None, None]
    save(b, K.APP / "resources" / "kit" / "logo.png")


def steam():
    """A ragged puff, its edge soft, as it thins out."""
    chance = np.random.default_rng(7)
    c = (np.arange(STEAM_WIDE) + 0.5) / STEAM_WIDE * 2 - 1
    x, y = np.meshgrid(c, c)
    for n, solid in enumerate(STEAM):
        cloud = sum(np.asarray(Image.fromarray(chance.random((grain, grain)).astype(np.float32)).resize((STEAM_WIDE, STEAM_WIDE), Image.BICUBIC)) * much for grain, much in ((4, 0.5), (7, 0.3), (13, 0.2)))
        far = np.hypot(x, y) + (cloud - 0.5) * 0.9
        level = np.clip((0.85 - far) / 0.7, 0, 1) * np.clip((1 - np.hypot(x, y)) * 5, 0, 1)
        shade = 0.80 + 0.2 * np.clip(cloud + (x - y) * 0.15, 0, 1)
        save(np.dstack([shade * k for k in (0.94, 0.98, 1.0)] + [level * solid]), K.MADE / f"steam{n}.png")


def main():
    K.MADE.mkdir(parents=True, exist_ok=True)
    gun()
    outside()
    logo()
    letters.main(K.APP / "resources" / "fonts")
    steam()
