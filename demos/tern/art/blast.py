# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""The fireball: a ball of billows that swells, with its fire showing in the cracks between them as their outsides cool to soot. Then the smoke that is left thins out.

uv run demos/tern/art/blast.py
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

from plan import BLAST_PICTURES, BLAST_PIXELS, MADE

N = 144
SPAN = 1.5
# Of each picture: how wide the ball is, how hot, how much of it is soot, how far its billows stand out, how torn it is, how far it has risen and how solid it is.
LOOKS = [
    (0.44, 1.60, 0.00, 0.16, 0.00, 0.00, 1.00),
    (0.70, 1.45, 0.06, 0.24, 0.00, 0.01, 1.00),
    (0.86, 1.28, 0.20, 0.31, 0.03, 0.03, 1.00),
    (0.95, 1.14, 0.38, 0.36, 0.08, 0.06, 1.00),
    (1.01, 1.00, 0.56, 0.40, 0.16, 0.10, 0.98),
    (1.05, 0.84, 0.74, 0.43, 0.26, 0.15, 0.92),
    (1.08, 0.64, 0.90, 0.46, 0.38, 0.20, 0.80),
    (1.10, 0.38, 1.00, 0.48, 0.50, 0.26, 0.60),
    (1.12, 0.14, 1.00, 0.50, 0.62, 0.32, 0.36),
]


def noise(seed, at):
    """Smooth, of about -1 to 1, the same again every 32."""
    grid = np.random.default_rng(seed).standard_normal((32,) * 3).astype(np.float32)
    return map_coordinates(grid, at, order=3, mode="grid-wrap", prefilter=True) * 0.95


def picture(n):
    wide, hot, sooty, stands, torn, up, solid = LOOKS[n]
    c = (np.arange(N, dtype=np.float32) + 0.5) / N * 2 * SPAN - SPAN
    x, y, z = np.meshgrid(c, c, c, indexing="ij")
    z = z - up
    far = np.sqrt(x * x + y * y + z * z) + 1e-4
    # The billows swell with the ball, and roll over slowly.
    p = np.stack([x, y, z]) / wide
    roll = 0.10 * n
    p = p + 0.10 * np.stack([noise(k, p * 1.7 + 5 + roll) for k in (1, 2, 3)])
    big, mid, small = (np.abs(noise(k, p * f + 9 + roll * m)) for k, f, m in ((4, 2.9, 1), (5, 6.0, 1.6), (6, 12.5, 2.4)))
    bumps = 0.62 * big + 0.30 * mid + 0.13 * small
    lobes = noise(7, np.stack([x, y, z]) / far * 1.5 + 3)
    deep = 1 - far / wide + stands * (bumps - 0.42) + 0.13 * lobes
    # It comes apart from the inside as well.
    deep = deep - torn * (0.35 + 1.15 * np.clip(noise(8, p * 2.6 + 2 + roll) + 0.25, 0, 2))
    gas = np.clip(deep * 9, 0, 1)
    crack = np.exp(-((0.62 * big + 0.34 * mid) / 0.17) ** 2)
    heat = hot * (0.40 + 0.85 * np.clip(deep * 2.2, 0, 1) + 0.75 * crack - sooty * (0.55 * np.clip(bumps * 1.7, 0, 1.2) + 0.10))
    # Hotter below, where it is fed.
    heat = np.clip(heat - 0.16 * sooty * np.clip(z / wide, -1, 1), 0, 1.6)
    step = 2 * SPAN / N
    thick = gas * step * (26 - 14 * torn)
    share = np.exp(-(np.cumsum(thick, 1) - thick)) * (1 - np.exp(-thick))
    glow = gaussian_filter(heat * gas, N * 0.035)
    lit = np.exp(-2.6 * step * np.cumsum(gas[:, :, ::-1], 2)[:, :, ::-1])
    # Lit from above and in front, by how the gas falls away that way.
    slope = np.stack(np.gradient(gaussian_filter(gas, 1.6)))
    slope /= np.sqrt((slope ** 2).sum(0)) + 0.02
    faces = np.clip(0.45 * slope[1] - 0.75 * slope[2] - 0.35 * slope[0], 0, 1)
    fire = np.stack([np.clip(2.6 * heat - 0.40, 0, 1.3), np.clip(1.75 * heat - 0.62, 0, 1.08), np.clip(1.5 * heat - 1.05, 0, 0.85)])
    smoke = np.array([0.30, 0.27, 0.255])[:, None, None, None] * (0.22 + 0.5 * lit + 0.75 * faces) + np.array([0.85, 0.25, 0.05])[:, None, None, None] * glow * 0.8
    part = np.clip(heat * 2.6 - 0.55, 0, 1)
    colour = fire * part + smoke * (1 - part)
    alpha = share.sum(1)
    a = (colour * share).sum(2)
    a = np.concatenate([a, alpha[None]]) * solid
    return a.transpose(2, 1, 0)[::-1].astype(np.float32)


def main():
    assert len(LOOKS) == BLAST_PICTURES
    MADE.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        for n, a in enumerate(pool.map(picture, range(BLAST_PICTURES))):
            small = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((BLAST_PIXELS,) * 2, Image.LANCZOS)) for k in range(4)])
            alpha = np.clip(small[..., 3:], 0, 1)
            colour = np.clip(small[..., :3] / np.maximum(alpha, 0.02), 0, 1)
            Image.fromarray((np.dstack([colour, np.where(alpha < 0.03, 0, alpha)]) * 255).round().astype(np.uint8)).save(MADE / f"boom{n}.png", optimize=True)


if __name__ == "__main__":
    main()
