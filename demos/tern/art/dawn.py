"""The sunrise over the planet that Star Deck's shutters open on: what darkens the planet, what glows in its night, and the sun.

uv run demos/tern/art/dawn.py [a folder for a preview]
"""
# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

APP = Path(__file__).resolve().parents[1]
KIT = APP / "resources" / "kit"
# Of the planet's picture in hand.py: how far its middle is in, and how many degrees its rim and one pixel are.
MIDDLE_X, MIDDLE_Y, RIM, DEGREES = 260, 403, 36.0, 43 / 403
# As in source/Dawn.mc.
STEPS, GROUND, AIRS, LEVELS, CELLS, FLASHES, FOLDS, RAYS, SHINES, RINGS, SUN = 36, 200, 24, 6, 10, 3, 16, 4, 8, 64, 200
WAVES = 8
# How many of its rows show over the sill from where the film is seen.
SEEN = 180
# The planet's own light in art/star/planet.py, which the last step has to equal.
NOON = np.array([0.55, 0.42, 0.80]) / math.sqrt(0.55 ** 2 + 0.42 ** 2 + 0.80 ** 2)


def smooth(low, high, a):
    t = np.clip((a - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def grain(tall, wide, seed):
    """Even noise from 0 to 1 with no clumps in it."""
    a = np.random.default_rng(seed).random((64, 64))
    x = np.minimum(np.arange(64), 64 - np.arange(64))
    keeps = 1 - np.exp(-(np.hypot(*np.meshgrid(x, x)) / 18) ** 2)
    for _ in range(12):
        a = np.fft.ifft2(np.fft.fft2(a - a.mean()) * keeps).real
        a = np.argsort(np.argsort(a.ravel())).reshape(64, 64) / 4096
    return np.tile(a, (tall // 64 + 1, wide // 64 + 1))[:tall, :wide]


def packed(rgb):
    v = (np.clip(rgb, 0, 1) * 255 + 0.5).astype(int)
    return (v[..., 0] << 16 | v[..., 1] << 8 | v[..., 2]).ravel().tolist()


def numbers(name, a):
    """A picture of numbers, each as a colour that 16 bits keep apart from the others."""
    assert a.min() >= 0 and a.max() < 256
    a = a.astype(int)
    Image.fromarray(np.stack([(a >> 5) * 32, (a >> 2 & 7) * 32, (a & 3) * 64], -1).astype(np.uint8)).save(KIT / f"{name}.png", optimize=True)


def data(name, a):
    (APP / "resources" / f"{name}.json").write_text(json.dumps(a, separators=(",", ":")) + "\n")


def sun(step):
    """Which way the sun is, z to us, and how many degrees that is from the planet's middle: it waits under the rim, then climbs over us."""
    t = step / (STEPS - 1)
    noon = math.degrees(math.acos(-NOON[2]))
    away = np.interp(t, [0, 0.20, 0.30, 0.62, 1], [20, 33, 37, 53, noon])
    lean = math.radians(31) + (math.atan2(NOON[0], NOON[1]) - math.radians(31)) * smooth(0.4, 1, t)
    a = math.radians(away)
    return np.array([math.sin(a) * math.sin(lean), math.sin(a) * math.cos(lean), -math.cos(a)]), away, lean


def bake(preview=None):
    planet = np.asarray(Image.open(KIT / "planet.png").convert("RGB")).astype(np.float32) / 255
    tall, wide = planet.shape[:2]
    y, x = np.mgrid[0:tall, 0:wide] + 0.5
    dx, dy = x - MIDDLE_X, MIDDLE_Y - y
    far = np.hypot(dx, dy)
    angle, along = far * DEGREES, np.arctan2(dx, dy)
    on = angle < RIM
    # Which way the ground faces that a line of sight meets, as it is seen from near.
    from_us = 1 / math.sin(math.radians(RIM))
    a = np.radians(np.minimum(angle, RIM))
    reach = from_us * np.cos(a) - np.sqrt(np.clip(1 - (from_us * np.sin(a)) ** 2, 0, None))
    out = reach * np.sin(a)
    normal = np.stack([out * np.sin(along), out * np.cos(along), from_us - reach * np.cos(a)], -1)
    chance = np.random.default_rng(4)
    # Patches of ground of one light each, which lie closer together near the rim, where it changes fastest.
    flat = np.stack([dx, dy], -1) / 337
    at = flat[on]
    weight = 1 / (0.10 + 1 - np.hypot(*at.T))
    pick = at[chance.choice(len(at), 6000, replace=False, p=weight / weight.sum())]
    mids = pick[:GROUND].copy()
    nearest = lambda p: ((p[:, None] - mids[None]) ** 2).sum(-1).argmin(1)
    for _ in range(25):
        near = nearest(pick)
        for m in range(GROUND):
            if (near == m).any():
                mids[m] = pick[near == m].mean(0)
    near = nearest(at)
    face = np.array([normal[on][near == m].mean(0) for m in range(GROUND)])
    shaken = flat + np.stack([grain(tall, wide, 5) - 0.5, grain(tall, wide, 6) - 0.5], -1) * np.clip(0.02 + 0.09 * (1 - far / 337), 0.02, 0.08)[..., None]
    shade = np.zeros((tall, wide), int)
    shade[on] = nearest(shaken[on])
    parts = 0.62
    strip = np.clip(np.floor((along / parts + 1) / 2 * AIRS + grain(tall, wide, 8) - 0.5), 0, AIRS - 1).astype(int)
    air_seen = ~on & (planet.max(-1) > 0)
    shade[air_seen] = GROUND + strip[air_seen]
    numbers("dawnshade", shade[:SEEN])

    noise = grain(tall, wide, 7)
    over = far - RIM / DEGREES
    air = np.clip(np.where(over > 0, np.exp(-over / 7), np.exp(over / 20) * 0.7) * 1.08 - 0.08, 0, 1)
    air = air * np.clip(np.minimum(np.minimum(x, wide - x) / 55, y / 20), 0, 1)
    glow = strip * LEVELS + np.floor(air * (LEVELS - 1) + noise).clip(0, LEVELS - 1)
    first = AIRS * LEVELS
    clouds = gaussian_filter(planet.mean(-1), 1.0)
    clouds = np.clip(clouds / (gaussian_filter(clouds, 40) + 0.02), 0, 1.7)
    flash, which = np.zeros((tall, wide)), np.zeros((tall, wide), int)
    for cell in range(CELLS):
        cx, cy = 80 + 90 * (cell % 5) + 45 * (cell // 5), 172 + 62 * (cell // 5) + chance.uniform(-12, 12)
        for _ in range(3):
            fx, fy, size = cx + chance.uniform(-16, 16), cy + chance.uniform(-9, 9), chance.uniform(6, 13)
            shape = np.exp(-(((x - fx) / 1.7) ** 2 + (y - fy) ** 2) / size ** 2) * clouds
            which = np.where(shape > flash, cell, which)
            flash = np.maximum(flash, shape)
    level = np.floor(flash * FLASHES + noise * 0.9).clip(0, FLASHES)
    glow = np.where((level > 0) & (air < 0.15) & on, first + which * FLASHES + level - 1, glow)
    first += CELLS * FLASHES
    best, fold = np.zeros((tall, wide)), np.zeros((tall, wide), int)
    # Curtains of light round the pole, which stand on the ground and end in rays.
    for row, (under, lean, high) in enumerate(((44, 0.10, 46), (78, -0.12, 58))):
        foot = (MIDDLE_Y - RIM / DEGREES) + under + lean * dx + dx ** 2 / 900 + 10 * np.sin(x / 29 + row * 2) + 5 * np.sin(x / 11.5 + row)
        up = foot - y
        rays = 0.60 + 0.40 * np.sin(x / 3.7 + 2 * np.sin(x / 17))
        shape = np.where(up > 0, np.exp(-up / high * 2.2) * rays, np.exp(np.minimum(up, 0) / 5)) * np.clip((x - 45) / 90, 0, 1) * np.clip((390 - x) / 130, 0, 1)
        fold = np.where(shape > best, np.floor(x / 12 + row * 7 + noise * 0.9).astype(int) % FOLDS, fold)
        best = np.maximum(best, shape)
    level = np.floor(best * RAYS + noise * 0.9).clip(0, RAYS)
    glow = np.where((level > 0) & (far < RIM / DEGREES + 14) & (air < 0.22), first + fold * RAYS + level - 1, glow)
    numbers("dawnglow", glow[:SEEN])

    shades, airs, path = [], [], []
    lit = lambda light: np.clip(face @ light + 0.12, 0, None)
    for step in range(STEPS):
        light, away, lean = sun(step)
        done = smooth(0.80, 1, step / (STEPS - 1))
        part = np.clip(lit(light) / np.maximum(lit(NOON), 0.05), 0, 1)
        # Low sun is red, and night isn't quite black.
        low = np.exp(-(np.clip(face @ light, -1, 1) / 0.13) ** 2) * (1 - done)
        colour = part[:, None] ** (np.array([0.75, 1.0, 1.2]) + low[:, None] * np.array([-0.25, 0.05, 0.30])) + np.array([0.020, 0.040, 0.085])
        colour = colour * (1 - done) + done
        toward = np.array([math.cos(((b + 0.5) / AIRS * 2 - 1) * parts - lean) for b in range(AIRS)])
        risen = smooth(RIM - 16, RIM + 26, away)
        thin = np.clip(risen * (0.35 + 0.65 * smooth(0.55, 1, toward)) * (1 - done) + done, 0, 1)
        shades.append(packed(colour ** (1 / 1.6)) + packed(np.repeat(thin[:, None], 3, 1)))
        # The rim takes fire where the sun is about to come up, then goes blue all the way along.
        before = math.exp(-((away - RIM) / (9 if away < RIM else 15)) ** 2)
        spot = np.exp((toward - 1) * (60 if away < RIM else 26))
        fire = (0.25 + 0.75 * spot)[:, None] * spot[:, None] ** 0.35 * before * np.array([1.0, 0.44, 0.10]) * 1.35
        blue = (np.array([0.10, 0.34, 0.80]) * before * (0.8 - 0.7 * spot[:, None]) + np.array([0.02, 0.09, 0.10]) * (1 - risen)) * (0.35 + 0.65 * spot[:, None] ** 0.15)
        rim = (fire + blue) * (1 - done)
        airs.append(packed(rim[:, None] * (np.arange(LEVELS)[:, None] / (LEVELS - 1)) ** 1.2))
        shines = 0 if away < RIM - 1 else smooth(RIM - 1, RIM + 4, away)
        path.append([round(MIDDLE_X + math.sin(lean) * away / DEGREES - SUN / 2, 1), round(MIDDLE_Y - math.cos(lean) * away / DEGREES - SUN / 2, 1), round(float(shines) * (SHINES - 1)), round(float(smooth(RIM - 1, RIM + 40, away)), 3)])
    assert all(c == 0xFFFFFF for c in shades[-1]), "the last step isn't the planet as it is"
    data("dawnShades0", shades[:STEPS // 2])
    data("dawnShades1", shades[STEPS // 2:])
    data("dawnAirs", airs)
    # How each ray is at each strength of its fold: green at its foot, red where it ends.
    hues = np.array([[0.16, 0.10, 0.30], [0.06, 0.42, 0.34], [0.10, 0.78, 0.46], [0.42, 1.0, 0.66]])
    waves = [packed(hues * (w / (WAVES - 1)) ** 1.3) for w in range(WAVES)]
    v, u = np.mgrid[0:SUN, 0:SUN] + 0.5 - SUN / 2
    r, way = np.hypot(u, v), np.arctan2(v, u)
    spikes = np.exp(-np.abs(np.sin(way * 3 + 0.4)) * (3 + r / 5)) * np.exp(-r / 34) * 0.55
    ring = np.clip(np.exp(-(r / 11) ** 4) + 0.62 * np.exp(-r / 15) + 0.25 * np.exp(-r / 38) + spikes, 0, 1) * np.clip((SUN / 2 - r) / 30, 0, 1)
    disc = np.floor(ring ** 0.7 * (RINGS - 1) + grain(SUN, SUN, 9)).clip(0, RINGS - 1)
    numbers("dawnsun", disc)
    heat = (np.arange(RINGS) / (RINGS - 1)) ** (1 / 0.7)
    fires = [packed(np.stack([np.clip(heat * p * g, 0, 1) for g in (1.5, 1.12, 0.80)], -1)) for p in (np.arange(SHINES) / (SHINES - 1)) ** 0.8]
    data("dawnSky", [path, waves, fires])
    if preview:
        look = lambda codes, table: (lambda t: np.stack([t >> 16, t >> 8 & 255, t & 255], -1)[codes.astype(int)] / 255)(np.array(table + [0] * (256 - len(table))))
        rows = []
        for step in (0, 6, 9, 11, 13, 15, 18, 21, 25, 29, 33, 35):
            row = airs[step] + [0] * (CELLS * FLASHES)
            for c in (3,) if step < 11 else ():
                row[AIRS * LEVELS + c * 3:AIRS * LEVELS + c * 3 + 3] = [0x2A3050, 0x7078B0, 0xE0E4FF]
            for f in range(FOLDS):
                row += waves[max(0, round((0.6 + 0.4 * math.sin(f * 1.3 + step)) * 7 * (1 - smooth(8, 15, step))))]
            dark = shades[step] + [0xFFFFFF] * (256 - len(shades[step]))
            b = planet * look(shade, dark) + look(glow, row)
            px, py, shine, _ = path[step]
            if shine:
                s = look(disc, fires[shine])
                big = np.zeros((tall + 400, wide + 400, 3))
                i, j = int(py) + 200, int(px) + 200
                if i >= 0 and i + SUN < tall + 400 and j + SUN < wide + 400:
                    big[i:i + SUN, j:j + SUN] = s
                b += big[200:-200, 200:-200]
            rows.append(np.clip(b, 0, 1))
        sheet = np.concatenate([np.concatenate(rows[i:i + 3], 1) for i in range(0, 12, 3)])
        Path(preview).mkdir(parents=True, exist_ok=True)
        Image.fromarray((sheet * 255).astype(np.uint8)).save(Path(preview) / "dawn.png")


if __name__ == "__main__":
    bake(*sys.argv[1:2])
