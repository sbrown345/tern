# /// script
# requires-python = ">=3.11"
# dependencies = ["pillow"]
# ///
"""uv run game/art/motes.py

Draws the clouds of specks that drift in the air, for Motes.mc: the same cloud for nearby, farther off and far away.
"""
import math
from pathlib import Path

from PIL import Image

RESOURCES = Path(__file__).parents[1] / "resources"
# As CLOUD_PIXELS in Motes.mc, and how many specks each has.
SIZES = [(144, 44), (88, 28), (52, 16)]


def random_values():
    seed = 7
    while True:
        seed = seed * 16807 % 2147483647
        yield seed / 2147483647


def cloud(wide, specks, rng):
    picture = Image.new("L", (wide, wide))
    pixels = picture.load()
    for _ in range(specks):
        turn = next(rng) * 6.283
        radius = next(rng) ** 0.62 * wide * 0.44
        x = wide / 2 + radius * math.cos(turn)
        y = wide / 2 + radius * math.sin(turn)
        size = 0.39 + next(rng) * 0.56
        light = 85 + next(rng) * 165
        for row in range(max(0, int(y) - 4), min(wide, int(y) + 5)):
            for col in range(max(0, int(x) - 4), min(wide, int(x) + 5)):
                d = ((row - y) ** 2 + 1.45 * (col - x) ** 2) / size ** 2
                glow = math.exp(-0.65 * d) + 0.12 * math.exp(-0.1 * d)
                pixels[col, row] = min(255, int(pixels[col, row] + light * glow))
    return picture


if __name__ == "__main__":
    rng = random_values()
    lines = []
    for i, (wide, specks) in enumerate(SIZES):
        cloud(wide, specks, rng).save(RESOURCES / "kit" / f"motes{i}.png")
        lines.append(f'    <bitmap id="Motes{i}" filename="kit/motes{i}.png" dithering="none" automaticPalette="false"/>\n')
    (RESOURCES / "motes.xml").write_text("<drawables>\n" + "".join(lines) + "</drawables>\n")
