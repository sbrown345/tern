"""Paints the planet that turns outside Star Deck's window, and the stars round it.

uv run demos/tern/art/star/planet.py
"""
# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
import math

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

import plan as K

SIDE = 1400
rng = np.random.default_rng(61)
grain = rng.random((64, 64, 64)).astype(np.float32)


def noise(p, scale):
    q = [(c * scale) % 64 for c in p]
    return map_coordinates(grain, q, order=1, mode="grid-wrap")


def clouds(p, scale, octaves=6, gain=0.55):
    total, size, most = 0, 1, 0
    for i in range(octaves):
        total = total + size * noise([c + 7.3 * i for c in p], scale * 2.03 ** i)
        most += size
        size *= gain
    return total / most


def unit(v):
    return np.array(v, float) / np.linalg.norm(v)


def smooth(low, high, a):
    t = np.clip((a - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def turned(p, axis, angle):
    """Points turned about an axis, each by its own angle."""
    dot = sum(a * c for a, c in zip(axis, p))
    cross = [axis[1] * p[2] - axis[2] * p[1], axis[2] * p[0] - axis[0] * p[2], axis[0] * p[1] - axis[1] * p[0]]
    c, s = np.cos(angle), np.sin(angle)
    return [v * c + w * s + a * dot * (1 - c) for v, w, a in zip(p, cross, axis)]


def surface(p):
    """Bands of cloud over deep blue, dragged round by a chain of storms."""
    pole = unit((0.42, 0.80, 0.42))
    storms = [((-0.05, 0.47, 0.88), 0.30, 7.5), ((0.52, -0.02, 0.85), 0.17, -6.5), ((-0.62, -0.10, 0.78), 0.20, 6.0), ((0.08, -0.52, 0.85), 0.22, -6.0),
              ((0.62, 0.52, 0.58), 0.13, 6.0), ((-0.48, 0.66, 0.58), 0.12, -6.0), ((-0.34, -0.72, 0.60), 0.13, 5.0), ((0.70, -0.52, 0.48), 0.14, 6.0)]
    q, eye, wall = p, 0, 0
    for at, wide, turns in storms:
        at = unit(at)
        far = np.sqrt(np.clip(2 - 2 * sum(a * c for a, c in zip(at, p)), 0, None)) / wide
        q = turned(q, at, turns * np.exp(-1.7 * far))
        eye = eye + np.exp(-(far / 0.10) ** 2)
        wall = wall + np.exp(-((far - 0.55) / 0.42) ** 2)
    lat = sum(a * c for a, c in zip(pole, q))
    wind = [clouds([c + k for c in q], 2.2, 4) - 0.5 for k in (0, 11, 23)]
    lat = lat + 0.16 * wind[0]
    along = [c + 0.55 * w - a * lat * 0.86 for c, w, a in zip(q, wind, pole)]
    belts = 0.5 + 0.5 * np.sin(lat * 15.5 + 0.8 * np.sin(lat * 6))
    thick = clouds(along, 5.0, 7, 0.60)
    fine = clouds([c + 0.10 * w for c, w in zip(along, wind)], 19, 5, 0.62)
    cover = 0.62 * belts + 1.75 * (thick - 0.5) + 0.75 * (fine - 0.5) + 0.40 * wall - 0.9 * eye
    return cover, lat, thick, fine


def paint():
    half = K.SKY_REACH
    v, u = np.mgrid[0:SIDE, 0:SIDE].astype(np.float32)
    x, y = (u + 0.5) / SIDE * 2 - 1, 1 - (v + 0.5) / SIDE * 2
    angle = np.hypot(x, y) * half
    # The planet is seen from so near that less than half of it shows.
    r = np.sin(np.radians(np.clip(angle, 0, K.PLANET))) / math.sin(math.radians(K.PLANET))
    way = np.hypot(x, y) + 1e-9
    px, py = x / way * r, y / way * r
    pz = np.sqrt(np.clip(1 - r * r, 0, 1))
    cover, lat, thick, fine = surface([px, py, pz])
    deep, sea, pale, white = (np.array(c) for c in ((0.010, 0.070, 0.250), (0.035, 0.230, 0.560), (0.36, 0.62, 0.86), (0.97, 0.99, 1.0)))
    mix = lambda a, b, t: a + (b - a) * t[..., None]
    colour = mix(np.broadcast_to(deep, (*cover.shape, 3)), sea, smooth(-0.15, 0.32, cover + 0.12 * np.sin(lat * 7)))
    colour = mix(colour, pale, smooth(0.22, 0.62, cover) * 0.85)
    colour = mix(colour, white, smooth(0.46, 0.98, cover))
    rise = gaussian_filter(cover, 2.5)
    slope = np.gradient(rise, axis=1) - np.gradient(rise, axis=0)
    colour = colour * np.clip(1 + slope * 14 * smooth(0.25, 0.6, cover), 0.62, 1.35)[..., None]
    day = np.clip(0.55 * px + 0.42 * py + 0.80 * pz + 0.12, 0, 1.1)
    colour = colour * (0.06 + 0.98 * day)[..., None] ** np.array([1.25, 1.08, 0.92])
    rim = smooth(0.80, 1.0, r) * (0.30 + 0.70 * np.clip(day * 1.4, 0, 1))
    colour = mix(colour, np.array([0.30, 0.62, 1.0]), rim ** 2 * 0.55)
    disc = smooth(K.PLANET + 0.09, K.PLANET - 0.09, angle)[..., None]
    off = np.clip(angle - K.PLANET, 0, None)
    lit = np.clip(0.55 + 0.75 * (0.55 * x + 0.42 * y) / way, 0.12, 1.1)
    air = (np.exp(-off / 0.55)[..., None] * np.array([0.35, 0.72, 1.0]) * 0.95 + np.exp(-off / 2.4)[..., None] * np.array([0.03, 0.12, 0.34])) * lit[..., None] * smooth(half, half - 4, angle)[..., None]
    space = np.zeros_like(colour) 
    return np.clip(colour * disc + (space + air) * (1 - disc), 0, 1)


if __name__ == "__main__":
    K.RAW.mkdir(parents=True, exist_ok=True)
    picture = paint() ** (1 / 2.2)
    Image.fromarray((picture * 255).round().astype(np.uint8)).save(K.RAW / "planet.png")
    round_ = np.zeros((2048, 4096, 3))
    yy, xx = np.mgrid[-4:5, -4:5]
    for heading, up, bright in K.stars():
        i, j = int((90 - up) / 180 * 2048), int((0.5 - (90 - heading) / 360) % 1 * 4096)
        round_[i - 4:i + 5, j - 4:j + 5] += (np.exp(-(xx ** 2 + yy ** 2) / 1.5) * bright)[..., None]
    Image.fromarray((np.clip(round_, 0, 1) * 255).astype(np.uint8)).save(K.RAW / "stars.png")
