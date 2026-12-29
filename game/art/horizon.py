"""Puts the planet and the stars behind the station, all the way round, for the level outside its hull. `hand.py` runs this."""
import importlib.util
import math

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

import plan as K

# How many pixels go all the way round, how far over the horizon the picture goes and how far under it, for each square ahead.
WIDE, UP, DOWN = 1200, 0.30, 1.45
TILES = 24
GLARE = 210
# How far under the horizon the planet begins, and which way the sun is.
DIP = 17
SUN = 225
SEED = 5


def surface(p):
    """The clouds of Star Deck's planet."""
    at = K.HERE / "star" / "planet.py"
    spec = importlib.util.spec_from_file_location("starplanet", at)
    import sys
    kept = {n: sys.modules.pop(n) for n in ("plan",)}
    sys.path.insert(0, str(at.parent))
    planet = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(planet)
    sys.path.remove(str(at.parent))
    sys.modules.update(kept)
    return planet, planet.surface(p)


def behind(fine):
    """The planet and the sky as the eye sees them, `fine` pixels to one of the watch's."""
    wide, tall = WIDE * fine, round(WIDE * fine / math.tau * (UP + DOWN))
    a = (np.arange(wide) + 0.5) / wide * math.tau
    t = UP - (np.arange(tall) + 0.5) / tall * (UP + DOWN)
    a, t = np.meshgrid(a, t)
    long = np.sqrt(1 + t * t)
    d = np.stack([np.sin(a) / long, np.cos(a) / long, t / long])
    # The planet's middle is straight down, its radius 1.
    far = 1 / math.cos(math.radians(DIP))
    along = -d[2] * far
    miss = far * far - along ** 2
    hits = (miss < 1) & (along > 0)
    near = along - np.sqrt(np.clip(1 - miss, 0, None))
    p = d * near - np.array([0, 0, -far])[:, None, None]
    p = np.where(hits, p, 0)
    # What is in sight is a small cap of it. Star Deck's whole planet is spread over that, or its clouds would be too large.
    x, y = p[0] / math.sin(math.radians(DIP)) * 0.93, p[1] / math.sin(math.radians(DIP)) * 0.93
    q = np.stack([y, -x, np.sqrt(np.clip(1 - x * x - y * y, 0, 1))])
    planet, (cover, lat, thick, small) = surface([k.astype(np.float32) for k in q])
    deep, sea, pale, white = (np.array(k) for k in ((0.008, 0.050, 0.190), (0.025, 0.180, 0.470), (0.36, 0.62, 0.86), (0.97, 0.99, 1.0)))
    mix = lambda x, y, m: x + (y - x) * m[..., None]
    smooth = planet.smooth
    colour = mix(np.broadcast_to(deep, (*cover.shape, 3)), sea, smooth(-0.15, 0.32, cover + 0.12 * np.sin(lat * 7)))
    colour = mix(colour, pale, smooth(0.22, 0.62, cover) * 0.85)
    colour = mix(colour, white, smooth(0.46, 0.98, cover))
    rise = gaussian_filter(cover, 1.5)
    slope = np.gradient(rise, axis=1) + np.gradient(rise, axis=0)
    colour = colour * np.clip(1 + slope * 6 * smooth(0.25, 0.6, cover), 0.6, 1.35)[..., None]
    # Night lies to the north east, away from the sun, with the line between them in sight.
    day = 0.42 + 0.62 * (x * math.sin(math.radians(SUN)) + y * math.cos(math.radians(SUN)))
    lit = np.clip(day * 1.5, 0, 1)
    red = np.exp(-((day - 0.10) / 0.08) ** 2)[..., None] * np.array([0.30, 0.02, -0.10])
    colour = colour * (0.025 + 0.80 * lit)[..., None] * (1 + red * 2)
    edge = np.clip((miss - 0.90) / 0.10, 0, 1) * hits
    colour = mix(colour, np.array([0.30, 0.62, 1.0]) * 1.0, edge ** 2 * 0.65 * np.clip(day * 4 + 0.1, 0.05, 1))
    # The thin air over its edge.
    off = np.clip(np.arctan(t / np.ones_like(a)) + math.radians(DIP), 0, None)
    air = np.exp(-off / 0.010)[..., None] * np.array([0.35, 0.72, 1.0]) + np.exp(-off / 0.045)[..., None] * np.array([0.03, 0.13, 0.38])
    where = np.clip(0.55 + 0.55 * np.cos(a - math.radians(SUN)), 0.10, 1.1)
    sky = air * where[..., None]
    chance = np.random.default_rng(SEED)
    for x, y, bright in zip(chance.integers(0, wide - fine, 220), chance.integers(0, tall, 220), chance.uniform(0.2, 1, 220) ** 2):
        sky[y:y + fine, x:x + fine] = np.maximum(sky[y:y + fine, x:x + fine], bright * np.array([0.92, 0.95, 1.0]))
    return np.clip(np.where(hits[..., None], colour, sky), 0, 1) ** (1 / 2.2), a, t


def station(a, t):
    """What Blender saw, for the same pixels."""
    seen = np.asarray(Image.open(K.OUT / "raw" / "afar.png").convert("RGBA")).astype(np.float32) / 255
    seen[..., :3] *= seen[..., 3:]
    h, w = seen.shape[:2]
    # Its middle column looks north.
    x = (a / math.tau * w + w / 2) % w
    y = (0.5 - np.arctan(t) / math.pi) * h
    return np.stack([map_coordinates(seen[..., k], [y, x], order=1, mode="grid-wrap") for k in range(4)], -1)


def main():
    fine = 2
    back, a, t = behind(fine)
    front = station(a, t)
    b = back * (1 - front[..., 3:]) + front[..., :3]
    glow = gaussian_filter(np.clip(front[..., :3] - 0.80, 0, 1) * (front[..., :1] > front[..., 2:3] * 1.25), (5, 5, 0))
    b = np.clip(b + glow * 1.6, 0, 1)
    tall = b.shape[0] // fine
    b = b[:tall * fine].reshape(tall, fine, WIDE, fine, 3).mean((1, 3))
    steps = np.array([31, 63, 31])
    b = np.where(b > 0.012, np.floor(b * steps + np.random.default_rng(5).random((*b.shape[:2], 1)) * 0.9 + 0.05).clip(0, steps) / steps, 0)
    Image.fromarray((b * 255).round().astype(np.uint8)).save(K.APP / "resources" / "kit" / "round.png", optimize=True)


    glare()
    (K.APP / "source" / "Round.mc").write_text(f"""// Written by art/horizon.py.
// How far over the horizon the picture of all that is outside goes, and how far under it, for each square ahead, and in how many tiles it is drawn.
const ROUND_UP = {UP};
const ROUND_DOWN = {DOWN};
const ROUND_TILES = {TILES};
""")


def glare():
    """The sun with no air before it: a small hard disc, its glow, and the six rays of a lens."""
    c = (np.arange(GLARE) + 0.5) / GLARE * 2 - 1
    x, y = np.meshgrid(c, c)
    far, way = np.hypot(x, y), np.arctan2(y, x)
    rays = sum(np.exp(-(np.abs(np.sin(way - k * math.pi / 3 - 0.3)) * far / 0.012) ** 1.1) for k in range(3)) * np.exp(-far * 3.2) * 0.8
    solid = np.clip((far < 0.15) + np.exp(-np.clip(far - 0.15, 0, None) * 9) * 0.75 + rays, 0, 1) * np.clip((1 - far) * 3, 0, 1)
    warm = np.clip(1.15 - far * 1.4, 0, 1)
    a = np.dstack([np.ones_like(far), 0.80 + 0.20 * warm, 0.52 + 0.48 * warm, solid])
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(K.APP / "resources" / "kit" / "glare.png", optimize=True)


if __name__ == "__main__":
    main()
