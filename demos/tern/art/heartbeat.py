"""The Reactor's heart as it starts: the light that each of its beats sends through the room, and the fire that climbs in its columns.

uv run demos/tern/art/heartbeat.py [a folder for a preview]
What the room looks like there is heartroom.png: two frames of the film without any of this, one level and one looking up. After a change to the room, take them again.
"""
# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

import dawn as D
import plan as K

LEVEL = next(level for level in K.LEVELS if level["tag"] == "Reactor")
# The film's camera, as in levels/reactor.py, with the eye's height, and what one square is at 1 square off.
AT, EYE, FOCAL, WIDE = (9.0, 2.4), 0.64, 233.0, 466
UP = round(0.24 * FOCAL)
TALL, HORIZON = WIDE + UP, WIDE // 2 + UP
CORE, ROOF = (9.0, 7.0), LEVEL["roof"]
# Its columns: their middles, how near they are and how thick.
COLUMNS, NEAR, THICK = (8.5, 9.5), 6.10, 0.208
# As in source/Heart.mc.
BANDS, LEVELS, BEAT, STRIDE, SLIDES, FIRES = 20, 12, 192, 3, 4, 4
TILE_U, TILE_V = 17, 15
FARTHEST = 8.5


def meets():
    """Where in the room each pixel's line of sight ends, and which way it faces there."""
    rows = LEVEL["map"].split()[::-1]
    solid = lambda x, y: rows[int(y)][int(x)] not in ".@"
    out, face = np.zeros((TALL, WIDE, 3)), np.zeros((TALL, WIDE, 3))
    v = (HORIZON - np.arange(TALL) - 0.5) / FOCAL
    for i in range(WIDE):
        side, ahead, last = (i + 0.5 - WIDE / 2) / FOCAL, 0.0, AT
        while not solid(AT[0] + side * ahead, AT[1] + ahead):
            last = AT[0] + side * ahead, AT[1] + ahead
            ahead += 0.01
        flat = np.array([0, -1, 0]) if solid(last[0], last[1] + 0.02) else np.array([-math.copysign(1, side), 0, 0])
        z = np.full(TALL, ahead)
        z = np.where(v < 0, np.minimum(z, EYE / np.maximum(-v, 1e-6)), np.minimum(z, (ROOF - EYE) / np.maximum(v, 1e-6)))
        out[:, i] = np.stack([AT[0] + side * z, AT[1] + z, EYE + v * z], -1)
        face[:, i] = np.where((z < ahead - 1e-6)[:, None], np.stack([0 * v, 0 * v, -np.sign(v)], -1), flat)
    return out, face


def bake(preview=None):
    room = np.asarray(Image.open(D.APP / "art" / "heartroom.png").convert("RGB")).astype(np.float32) / 255
    seen = room.max(-1) > 0.02
    grey = room.mean(-1)
    soft = gaussian_filter(grey * seen, 9) / (gaussian_filter(seen.astype(float), 9) + 1e-3)
    # How each spot's own drawing stands out from what is round it.
    detail = np.clip(grey / (soft + 0.03), 0.25, 1.9)
    spot, face = meets()
    y, x = np.mgrid[0:TALL, 0:WIDE] + 0.5
    # The Keeper's lamp swings there, so none of what it hides or of itself is known.
    his = np.clip((x - 292) / 25, 0, 1) * np.clip((HORIZON - y + 20) / 20, 0, 1)
    detail = detail * (1 - his) + 0.75 * his
    to = np.stack([CORE[0] - spot[..., 0], CORE[1] - spot[..., 1], np.zeros((TALL, WIDE))], -1)
    # It is as tall as the room, so its light comes level, from the nearest of its sides.
    off = np.maximum(np.hypot(to[..., 0], to[..., 1]) - 1.0, 0.0)
    turned = np.clip((to * face).sum(-1) / (off + 1), 0, 1)
    level_face = np.abs(face[..., 2]) > 0
    light = np.where(level_face, 0.85, 0.30 + 0.70 * turned) / (1 + (off / 2.6) ** 1.6)
    own = (np.abs(spot[..., 0] - CORE[0]) < 1.02) & (np.abs(spot[..., 1] - 6.0) < 0.05)
    light = np.where(own, 0.55, light) * detail
    light *= np.clip((WIDE / 2 + 6 - np.hypot(x - WIDE / 2, y - np.clip(y, WIDE / 2, TALL - WIDE / 2))) / 12, 0, 1)
    noise = D.grain(TALL, WIDE, 1)
    band = np.floor(np.clip(off / FARTHEST, 0, 1) * (BANDS - 1) + D.grain(TALL, WIDE, 2)).clip(0, BANDS - 1)
    level = np.floor(np.clip(light, 0, 1) ** 0.85 * (LEVELS - 1) + noise).clip(0, LEVELS - 1)

    scale = FOCAL / (NEAR - AT[1])
    r = THICK * scale
    middles = [WIDE / 2 + (c - AT[0]) * scale for c in COLUMNS]
    dx = np.where(x < WIDE / 2, x - middles[0], x - middles[1])
    fire = (np.abs(dx) < r) & (room[..., 0] > 0.55) & (room[..., 0] - room[..., 2] > 0.33) & (room[..., 0] - room[..., 1] > 0.16) & (y < HORIZON + 40)
    level[fire] = 0
    D.numbers("heartbeat", band * LEVELS + level)
    u = np.arcsin(np.clip(dx / r, -1, 1)) / math.pi * 11 + (D.grain(TALL, WIDE, 3) - 0.5) * 0.9 + np.where(x < WIDE / 2, 0, 7)
    v = (HORIZON - y) / scale / 0.062 + (D.grain(TALL, WIDE, 4) - 0.5) * 0.9
    u, v = np.floor(u).astype(int) % TILE_U, np.floor(-v).astype(int) % TILE_V
    # Going one cell along both sides of the tile is going one number up.
    number = (u * TILE_V * pow(TILE_V, -1, TILE_U) + v * TILE_U * pow(TILE_U, -1, TILE_V)) % 255
    rows, cols = np.nonzero(fire)
    x0, x1, y0, y1 = cols.min(), cols.max() + 1, rows.min(), rows.max() + 1
    codes = np.where(fire, number, 255)
    D.numbers("heartfire", codes[y0:y1, x0:x1])

    hues = np.array(((1.00, 0.66, 0.30), (0.95, 0.40, 0.09), (0.48, 0.09, 0.02)))
    waves = []
    for i in range(BEAT // STRIDE + BANDS):
        t = (-i * STRIDE) % BEAT
        rise = lambda at: min(max(t - at, 0) / 10, 1) * math.exp(-max(t - at - 10, 0) / 30)
        power = 0.10 + 0.95 * rise(0) + 0.60 * rise(48)
        heat = min(power, 1.0)
        tint = hues[2] + (hues[1] - hues[2]) * min(heat * 2, 1) + (hues[0] - hues[1]) * max(heat * 2 - 1, 0)
        waves += D.packed(tint * min(power, 1.0) * 0.92 * (np.arange(LEVELS)[:, None] / (LEVELS - 1)) ** 1.1)
    chance = np.random.default_rng(12)
    rough = np.tile(chance.random((TILE_U, TILE_V)), (3, 3))
    rough = gaussian_filter(rough, (1.0, 1.9), mode="wrap")[TILE_U:-TILE_U, TILE_V:-TILE_V]
    rough = np.argsort(np.argsort(rough.ravel())).reshape(TILE_U, TILE_V) / 254
    stops = np.array(((0, 0, 0), (0.45, 0.12, 0.0), (0.80, 0.50, 0.12), (1.0, 0.95, 0.70)))
    n, fires = np.arange(255), []
    for g in range(FIRES):
        for s in range(SLIDES):
            q = map_coordinates(rough, [n % TILE_U + s / SLIDES, n % TILE_V + s / SLIDES], order=1, mode="grid-wrap") ** 1.7
            h = np.clip(q * (0.70 + 0.45 * g / (FIRES - 1)) + 0.22 * g / (FIRES - 1), 0, 1) * 3
            k = np.minimum(h.astype(int), 2)
            row = D.packed((stops[k] + (stops[k + 1] - stops[k]) * (h - k)[:, None]) * (0.6 + 0.4 * g / (FIRES - 1)))
            fires.append(row + row)
    D.data("heartWaves", [[int(x0), int(y0 - HORIZON), HORIZON], waves])
    D.data("heartFires", fires)
    if preview:
        look = lambda c, t: (lambda t: np.stack([t >> 16, t >> 8 & 255, t & 255], -1)[c.astype(int)] / 255)(np.array(t + [0] * (256 - len(t))))
        out = []
        for beat in (0, 12, 24, 36, 60, 90):
            at = (BEAT - beat) // STRIDE % (BEAT // STRIDE) * LEVELS
            f = fires[(3 if beat < 40 else 1) * SLIDES][beat:beat + 255] + [0]
            out.append(np.clip(room * 0.55 + look(band * LEVELS + level, waves[at:at + BANDS * LEVELS]) + look(codes, f), 0, 1))
        sheet = np.concatenate([np.concatenate(out[:3], 1), np.concatenate(out[3:], 1)])
        Path(preview).mkdir(parents=True, exist_ok=True)
        Image.fromarray((sheet * 255).astype(np.uint8)).save(Path(preview) / "heart.png")


if __name__ == "__main__":
    bake(*sys.argv[1:2])
