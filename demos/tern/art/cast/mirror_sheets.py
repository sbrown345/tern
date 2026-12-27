"""What the watch gets of the liquid metal that mirrors its room: the sheet of model-silver.png as numbers of directions, and for each way you can look at it the colour of all of them.

It needs the photographs of mirror.py and hall.ts, and goes after bake.py, which writes that sheet in plain colours.

uv run demos/tern/art/cast/mirror_sheets.py
"""
# /// script
# dependencies = ["numpy", "pillow", "scipy", "openexr"]
# ///
import importlib
import json
import math
import sys
from pathlib import Path

import numpy as np
import OpenEXR
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

import silver_sheets as S

TERN = Path(__file__).resolve().parents[2]
ROOT = TERN.parents[1]
KIT = TERN / "resources" / "kit"
sys.path += [str(TERN / "levels"), str(TERN / "art"), str(ROOT / "demos" / "kitbash" / "art")]
# Half of the numbers are the other half mirrored, in reverse, so that a mirrored picture needs its list backwards.
HALF, HEADINGS, NEAR = 127, 32, 14
# How much of the room's height a polished surface blurs.
SOFT = 0.022
# Its number in MODELS.
MODEL = 15
WIDE, HIGH = 23 * HEADINGS, 360
# Rays to a pixel's side, in mirror.py's photographs.
FINER = 4
LAMPS = dict(amber=(1.0, 0.56, 0.20), blue=(0.45, 0.72, 1.0))
LAMP_UP, EYE = 1.5, 0.64


def around(x, y, shots, lamps):
    """The room from a place in it, by bearing and height, from pictures that the game itself took. What only some of them show, such as the gun, goes."""
    up, turn = np.meshgrid((0.5 - (np.arange(HIGH) + 0.5) / HIGH) * math.pi, (np.arange(WIDE) + 0.5) / WIDE * math.tau, indexing="ij")
    layers = []
    for h in range(0, 360, 15):
        a = np.asarray(Image.open(shots / f"h-{h}.png").convert("RGB")).astype(float) / 255
        side = a.shape[0]
        off = (turn - math.radians(h) + math.pi) % math.tau - math.pi
        ahead = np.cos(off)
        u, v = 233 + 233 * np.tan(np.clip(off, -1.2, 1.2)), 233 - 233 * np.tan(up) / np.maximum(ahead, 0.05)
        good = (ahead > 0.35) & (np.hypot(u - 233, v - 233) < 226)
        one = np.stack([map_coordinates(a[..., k], [np.clip(v, 0, side - 1), np.clip(u, 0, side - 1)], order=1) for k in range(3)], -1)
        one[~good] = np.nan
        layers.append(one)
    with np.errstate(all="ignore"):
        import warnings
        warnings.simplefilter("ignore")
        room = np.nanmedian(np.array(layers), 0)
    # Straight up and down it saw nothing: the nearest rows go on.
    known = ~np.isnan(room[..., 0]).any(1)
    rows = np.nonzero(known)[0]
    room[:rows[0]], room[rows[-1] + 1:] = room[rows[0]], room[rows[-1]]
    room = np.nan_to_num(room) ** 2.2
    for lx, ly, colour in lamps:
        dx, dy = lx + 0.5 - x, ly + 0.5 - y
        far = math.hypot(dx, dy)
        off = (turn - math.atan2(dx, dy) + math.pi) % math.tau - math.pi
        size = 0.10 + 0.22 / max(far, 1)
        spot = np.exp(-((off * np.cos(up)) ** 2 + (up - math.atan2(LAMP_UP - EYE, far)) ** 2) / size ** 2)
        room += spot[..., None] * np.array(LAMPS[colour]) * 2.2 / (0.6 + far * 0.25)
    return room


def photograph(pose, view):
    r = OpenEXR.File(str(ROOT / "out" / "tern" / "mirror" / f"{pose[0]}{pose[1]}-{view:g}.exr")).channels()["RGBA"].pixels
    return np.stack([r[..., 0], -r[..., 2], r[..., 1]], -1), r[..., 3] > 0.5


def every():
    """In the order of the sheet's cells."""
    for pose, views in S.POSES.items():
        yield from ((pose, 0),) if pose[0] in ("pool", "drop") else ((pose, min(views, key=lambda v: abs(v - want))) for want in S.ROUND)


def views(room, d, on):
    """What pixels show from every way to look at them, as they are and then mirrored: the average of their rays."""
    n = d.shape[0] // FINER
    rays = lambda a: a.reshape(n, FINER, n, FINER, -1).transpose(0, 2, 1, 3, 4).reshape(n, n, FINER * FINER, -1)
    d, on = rays(d), rays(on)[..., 0]
    solid = on.mean(-1) > 0.5
    d, on = d[solid], on[solid]
    row = np.clip(((0.5 - np.arcsin(np.clip(d[..., 2], -1, 1)) / math.pi) * HIGH).astype(int), 0, HIGH - 1)
    turn = np.arctan2(d[..., 0], d[..., 1]) / math.tau * WIDE
    out = []
    for side in (1, -1):
        for h in range(HEADINGS):
            c = room[row, (side * turn + h * WIDE / HEADINGS).astype(int) % WIDE]
            out.append((c * on[..., None]).sum(1) / on.sum(1)[:, None])
    way = (d * on[..., None]).sum(1)
    return solid, np.concatenate(out, 1).astype(np.float32), way / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)


def nearest(some, mid):
    out = np.empty(len(some), int)
    size = (mid ** 2).sum(1)
    for k in range(0, len(some), 20000):
        out[k:k + 20000] = (size - 2 * some[k:k + 20000] @ mid.T).argmin(1)
    return out


def mirrored(a):
    half = a.shape[1] // 2
    return np.concatenate([a[:, half:], a[:, :half]], 1)


def numbers(some):
    """Colours for each number from every way to look, such that the last is the first one mirrored, and so on."""
    chance = np.random.default_rng(1)
    some = some[chance.choice(len(some), min(len(some), 24000), replace=False)]
    mid = some[chance.choice(len(some), HALF, replace=False)]
    for _ in range(24):
        near = nearest(some, np.concatenate([mid, mirrored(mid)]))
        other = mirrored(some)
        for k in range(HALF):
            mine = np.concatenate([some[near == k], other[near == k + HALF]])
            if len(mine):
                mid[k] = mine.mean(0)
    return np.concatenate([mid, mirrored(mid)[::-1]])


def screen(light):
    light = np.clip(light * 2.6, 0, None)
    return np.clip(light * (2.51 * light + 0.03) / (light * (2.43 * light + 0.59) + 0.14), 0, 1) ** (1 / 2.2)


def packed(rgb):
    v = (np.clip(rgb, 0, 1) * 255 + 0.5).astype(int)
    return v[..., 0] << 16 | v[..., 1] << 8 | v[..., 2]


def main():
    import plan
    level = next(m for m in plan.LEVELS if m["tag"] == "Coolant")
    room = around(9.5, 7.5, ROOT / "out" / "hall", level["lamps"])
    Image.fromarray((screen(room) * 255).astype(np.uint8)).save(ROOT / "out" / "hall" / "room.png")
    room = screen(gaussian_filter(room, (HIGH * SOFT, WIDE * SOFT / 2, 0), mode=("nearest", "wrap", "nearest"))).astype(np.float32)
    poses = list(every())
    shots = {p: views(room, *photograph(*p)) for p in dict.fromkeys(poses)}
    colours = numbers(np.concatenate([a for _, a, _ in shots.values()]))
    cells = json.loads((TERN / "resources" / f"cells{MODEL}.json").read_text())
    wide, high = Image.open(KIT / "model-silver.png").size
    sheet = np.zeros((high, wide), int)
    ways, error, many = np.zeros((2 * HALF, 3)), 0, 0
    for k, (pose, view) in enumerate(poses):
        column, row, w, h, footX, footY = cells[6 * k:6 * k + 6]
        solid, some, way = shots[(pose, view)]
        n = solid.shape[0]
        code = nearest(some, colours)
        np.add.at(ways, code, way)
        np.add.at(ways, 2 * HALF - 1 - code, way * np.array([-1, 1, 1]))
        error, many = error + ((some - colours[code]) ** 2).sum(), many + some.size
        whole = np.zeros((n, n), int)
        whole[solid] = code + 1
        # Where the cell was cut out of its photograph.
        left = round(n / 2 - (footX - column))
        top = round(n / 2 + (0 if pose[0] in ("pool", "drop") else S.MIDDLE * S.GRAIN) - (footY - row))
        sheet[row:row + h, column:column + w] = whole[top:top + h, left:left + w]
    print(f"254 numbers against every pixel's own colour: {10 * math.log10(many / error):.1f} dB")
    way = ways / np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-6)
    number = np.arange(256)
    keeps = np.stack([(number >> 5) * 32, (number >> 2 & 7) * 32, (number & 3) * 64], -1).astype(np.uint8)
    Image.fromarray(keeps[sheet]).save(KIT / "model-silver.png", optimize=True)
    made = [[int(c) for c in packed(colours[:, 3 * h:3 * h + 3])] for h in range(HEADINGS)]
    parts = [made[k:k + HEADINGS // 4] for k in range(0, HEADINGS, HEADINGS // 4)]
    up, along = np.meshgrid((np.arange(8) + 0.5) / 8 * math.pi - math.pi / 2, (np.arange(16) + 0.5) / 16 * math.tau, indexing="ij")
    grid = np.stack([np.cos(up) * np.cos(along), np.cos(up) * np.sin(along), np.sin(up)], -1).reshape(-1, 3)
    files = {**{f"Mirror{k}": part for k, part in enumerate(parts)}, "MirrorNearest": [int(k) for k in (grid @ way.T).argmax(1)], "MirrorRound": [int(k) + 1 for row in np.argsort(-(way @ way.T), 1)[:, :NEAR] for k in row]}
    for name, value in files.items():
        (TERN / "resources" / f"{name[0].lower()}{name[1:]}.json").write_text(json.dumps(value, separators=(",", ":")))
    lines = [f'    <jsonData id="{name}" filename="{name[0].lower()}{name[1:]}.json"/>' for name in files]
    (TERN / "resources" / "mirror.xml").write_text("<resources>\n" + "\n".join(lines) + "\n</resources>\n")
    np.savez(ROOT / "out" / "hall" / "made.npz", sheet=sheet, colours=colours)


if __name__ == "__main__":
    main()
