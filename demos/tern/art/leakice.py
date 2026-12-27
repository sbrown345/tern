"""Frost that grows out of the burst main: every pixel holds when it freezes and which way its crystal leans.

uv run --with numpy --with pillow demos/tern/art/leakice.py
"""

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "resources" / "kit" / "leakice.png"
WIDE, HIGH = 208, 144
# As source/Frost.mc has them.
STEPS, LEANS = 31, 8
FROM = (WIDE / 2, HIGH * 0.60)
FERNS, REACH = 23, 112


def main():
    chance = random.Random(11)
    when = np.full((HIGH, WIDE), np.inf)
    lean = np.zeros((HIGH, WIDE), int)

    def needle(x, y, way, long, begun, thick, depth):
        """A straight crystal with others at 60 degrees off it, each shorter towards its tip."""
        which = int((way / math.pi * LEANS) % LEANS)
        side, gap = 1, 0.0
        bend = chance.uniform(-0.004, 0.004)
        for i in range(int(long * 2)):
            along = i / 2
            x, y, way = x + math.cos(way) / 2, y + math.sin(way) / 2 * 0.92, way + bend
            at = begun + along
            r = thick * (1 - along / long) + 0.35
            for v in range(int(y - r), int(y + r) + 2):
                for u in range(int(x - r), int(x + r) + 2):
                    if 0 <= u < WIDE and 0 <= v < HIGH and (u - x) ** 2 + (v - y) ** 2 <= r * r and at < when[v, u]:
                        when[v, u] = at
                        lean[v, u] = (which + (chance.random() < 0.25) * chance.randrange(LEANS)) % LEANS
            gap -= 0.5
            if depth and gap <= 0 and along > 2:
                gap, side = chance.uniform(2.8, 5.6) * (1.5 if depth == 2 else 1), -side
                needle(x, y, way + side * math.pi / 3, (long - along) * chance.uniform(0.22, 0.42) + 1.5, at + 1, thick * 0.55, depth - 1)

    for i in range(FERNS):
        way = i / FERNS * math.tau + chance.uniform(-0.12, 0.12)
        reach = REACH * (0.36 + 0.64 * math.cos(way) ** 2) * chance.uniform(0.45, 1.0)
        needle(*FROM, way, reach, chance.uniform(0, 7), 1.3, 2)
    some = np.isfinite(when)
    step = np.minimum((np.where(some, when, 0) / when[some].max()) ** 0.85 * STEPS, STEPS - 1).astype(int)
    number = np.where(some, 1 + step * LEANS + lean, 0)
    keeps = np.stack([(number >> 5) * 32, (number >> 2 & 7) * 32, (number & 3) * 64], -1).astype(np.uint8)
    Image.fromarray(keeps).save(OUT, optimize=True)
    print(f"{some.mean():.0%} covered, {OUT.stat().st_size} bytes")


main()
