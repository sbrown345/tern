"""The Garden's sky, which is paint on steel panels, and its floor of grass and stone. Both run on over the squares' edges."""
import functools

import numpy as np
from scipy.ndimage import gaussian_filter

WIDE, HIGH = 18, 14


@functools.cache
def field(p, seed, *grains):
    """Smooth noise over the whole map, from 0 to 1, with its grains in squares."""
    chance = np.random.default_rng(seed)
    out = np.zeros((HIGH * p, WIDE * p))
    for part, grain in enumerate(grains):
        a = gaussian_filter(chance.standard_normal(out.shape), grain * p)
        out += a / a.std() * 0.6 ** part
    return np.clip(0.5 + out / out.std() / 4, 0, 1)


def of(picture, x, y, p):
    return picture[y * p:(y + 1) * p, x * p:(x + 1) * p]


def edges(p):
    yy, xx = np.mgrid[0:p, 0:p] / p
    return xx, yy, np.minimum.reduce([xx, yy, 1 - xx, 1 - yy])


def wild(level):
    return level.get("then") and not level.get("past")


def leaves(p, x, y, much):
    """What has grown over a square: how much of each pixel it hides, and its colour."""
    over = of(field(p, 21, 0.6, 0.2, 0.07), x, y, p)
    clumps, blades = of(field(p, 24, 0.22), x, y, p), of(field(p, 22, 0.05), x, y, p)
    green = (0.40 + 0.30 * (clumps - 0.5) + 0.16 * (blades - 0.5))[..., None] * np.array([0.40, 0.80, 0.46])
    return np.clip((over - (1 - much)) / 0.16, 0, 1)[..., None], np.clip(green, 0, 1)


def sky(level, x, y, p):
    xx, yy, edge = edges(p)
    if (x, y) in level.get("torn", ()) and not level.get("past"):
        bars = (abs(xx * 4 % 1 - 0.5) < 0.12) | (abs(yy * 4 % 1 - 0.5) < 0.12)
        steel = np.where(bars, 0.20, 0.06) + 0.12 * (edge < 0.07)
        return steel[..., None] * np.array([0.95, 1.0, 1.1]), True
    if wild(level):
        n = of(field(p, 5, 0.75, 0.32, 0.14), x, y, p)[..., None]
        paint = np.array([0.16, 0.27, 0.31]) + (n - 0.5) * np.array([0.10, 0.12, 0.10])
        # Whole panels have come off or rusted, and vines hang over the seams.
        odd = (x * 7 + y * 11 + x * y) % 9
        paint = paint * (0.5 if odd == 0 else 1) if odd != 4 else (paint + np.array([0.30, 0.17, 0.09]) * 2) / 3
        over, green = leaves(p, x, y, 0.34)
        return (paint * (1 - 0.5 * (edge < 0.035))[..., None] * (1 - over) + green * 0.8 * over), True
    n = of(field(p, 5, 0.75, 0.32, 0.14), x, y, p)[..., None]
    blue = np.array([0.27, 0.53, 0.80]) + (n - 0.3) * np.array([0.10, 0.09, 0.05])
    cloud = np.clip((n - 0.52) / 0.12, 0, 1)
    shadow = np.clip((n - 0.68) / 0.2, 0, 1)
    picture = blue * (1 - cloud) + (np.array([0.90, 0.92, 0.93]) - shadow * np.array([0.13, 0.10, 0.05])) * cloud
    return picture * (1 - 0.16 * (edge < 0.035))[..., None] / 1.15, True


def floor(level, x, y, p):
    """Grass where the level has it, with a ragged edge, and flat stones between."""
    if not any(x0 - 1 <= x < x1 + 1 and y0 - 1 <= y < y1 + 1 for x0, y0, x1, y1 in level["lawns"]):
        return None
    xx, yy, _ = edges(p)
    wobble = (of(field(p, 9, 0.12), x, y, p) - 0.5) * 0.5
    inside = np.max([np.minimum.reduce([x + xx - x0, x1 - x - xx, y + yy - y0, y1 - y - yy]) for x0, y0, x1, y1 in level["grass"]], 0) + wobble
    blades, patches = of(field(p, 2, 0.02), x, y, p), of(field(p, 3, 0.5, 0.2), x, y, p)
    green = (0.62 + 0.75 * (blades - 0.5) + 0.7 * (patches - 0.5))[..., None] * np.array([0.40, 0.66, 0.24])
    flowers = of(field(p, 14, 0.035), x, y, p) > 0.992
    green[flowers] = [0.86, 0.80, 0.45]
    joint = np.minimum.reduce([xx, 1 - xx, yy, 1 - yy])
    tone = of(field(p, 6, 0.3), x, y, p)
    stone = (0.60 + 0.3 * (tone - 0.5) + 0.22 * (blades - 0.5))[..., None] * np.array([1.0, 0.95, 0.84])
    stone[joint < 0.055] = np.array([0.36, 0.40, 0.26])
    if wild(level):
        over, moss = leaves(p, x, y, 0.55)
        stone, green = stone * np.array([0.52, 0.62, 0.58]) * (1 - over) + moss * over, moss * 1.1
    return np.where((inside > 0)[..., None], green, stone) * np.where(abs(inside) < 0.04, 0.72, 1.0)[..., None], False
