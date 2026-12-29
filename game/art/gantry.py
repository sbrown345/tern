"""The gantry outside the hull: where the sun's shadows fall on it, and what its floor looks like in them."""
import math

import numpy as np

import plan as K

# How far north east a shadow goes for each square that it falls. As in afar.py, the sun is south west and 30 degrees up.
FALLS = 1 / math.tan(math.radians(30)) / math.sqrt(2)
SUNLIT, SHADED = np.array([1.0, 0.97, 0.90]), np.array([0.17, 0.21, 0.31])


def boxes(level):
    """What stands on it, each as the corners of its foot. All of it is as high as the level."""
    rows = K.rows(level)
    return [(x, y, x + 1, y + 1) for y, row in enumerate(rows[1:-1], 1) for x, c in enumerate(row[1:-1], 1) if c in K.WALLS]


def floors(level):
    """What can be walked on, in as few boxes as can be."""
    rows = K.rows(level)
    left = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c not in K.WALLS + "*"}
    out = []
    while left:
        best = max(((x0, y0, x1, y1) for x0, y0 in left for x1 in range(x0 + 1, 19) for y1 in range(y0 + 1, 15) if all((x, y) in left for x in range(x0, x1) for y in range(y0, y1))), key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
        out.append(best)
        left -= {(x, y) for x in range(best[0], best[2]) for y in range(best[1], best[3])}
    return out


def merged(some):
    """Boxes beside each other from west to east as one, so that the watch has fewer to look at."""
    out = []
    for b in sorted(some, key=lambda b: (b[1], b[0])):
        if out and out[-1][1] == b[1] and out[-1][2] == b[0]:
            out[-1] = (*out[-1][:2], b[2], b[3])
        else:
            out.append(b)
    return out


def shaded(level, x, y):
    """Whether something between a place and the sun is no lower than the light that comes there."""
    out = np.zeros(np.shape(x), bool)
    for x0, y0, x1, y1 in merged(boxes(level)):
        # Between which heights the light is over that box.
        low = np.maximum((x - x1) / FALLS, (y - y1) / FALLS)
        high = np.minimum((x - x0) / FALLS, (y - y0) / FALLS)
        out |= (np.maximum(low, 0) < np.minimum(high, level["roof"]))
    return out


def floor(level, x, y, p):
    """Plates of the hull, with a stripe along each edge that has nothing beyond it."""
    yy, xx = np.mgrid[0:p, 0:p] / p + 0.5 / p
    chance = np.random.default_rng(x * 31 + y * 7 + 3)
    tone = 0.74 + chance.uniform(-0.05, 0.05) + chance.normal(0, 0.018, (p, p))
    plate = np.minimum.reduce([xx % 0.5, 0.5 - xx % 0.5, yy, 1 - yy])
    tone = np.where(plate < 0.028, tone * 0.45, tone)
    # Holes for a boot's hook.
    tone = np.where(np.hypot(xx % 0.5 - 0.25, yy % 0.5 - 0.25) < 0.05, 0.12, tone)
    base = tone[..., None] * np.array([1.0, 0.98, 0.94])
    rows = K.rows(level)
    off = np.minimum.reduce([d for (dx, dy), d in (((-1, 0), xx), ((1, 0), 1 - xx), ((0, -1), yy), ((0, 1), 1 - yy)) if rows[y + dy][x + dx] == "*"] or [np.ones((p, p))])
    stripe = (xx + yy) * 3 % 1 < 0.5
    base = np.where((off < 0.13)[..., None], np.where(stripe[..., None], [0.95, 0.60, 0.10], [0.10, 0.10, 0.11]), base)
    base = np.where((off < 0.03)[..., None], 0.30, base)
    dark = shaded(level, x + xx, y + yy)
    return base * np.where(dark[..., None], SHADED, SUNLIT), True


def told(level):
    """For the watch: each sail's mast, how wide it is and how high its foot and its head are, and how it starts, then what gives shade and what is walked on."""
    if "sails" not in level:
        return []
    return [[[*map(float, s[:5]), ["shut", "open", "loose"].index(s[5])] for s in level["sails"]], [[*map(float, b)] for b in merged(boxes(level))], [[*map(float, b)] for b in floors(level)], FALLS, float(level["roof"])]
