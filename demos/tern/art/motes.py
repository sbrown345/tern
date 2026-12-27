# /// script
# requires-python = ">=3.11"
# dependencies = ["pillow"]
# ///
"""uv run demos/tern/art/motes.py

Draws the clouds of specks that drift in the air, for Motes.mc: the same cloud for nearby, farther off and far away.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

RESOURCES = Path(__file__).parents[1] / "resources"
# As CLOUD_PIXELS in Motes.mc, and how many specks each has.
SIZES = [(288, 330), (144, 240), (72, 120)]


def cloud(wide, specks, small, rng):
    picture = Image.new("RGB", (wide, wide))
    draw = ImageDraw.Draw(picture)
    for _ in range(specks):
        turn = rng.random() * math.tau
        out = math.sqrt(rng.random()) * (0.5 + 0.5 * rng.random())
        light = int(70 + 185 * rng.random() * rng.random())
        size = 1 if small else 3 if light > 190 else 2
        x, y = int(wide / 2 * (1 + out * math.sin(turn))), int(wide / 2 * (1 + out * math.cos(turn)))
        draw.rectangle((x, y, x + size - 1, y + size - 1), fill=(light, light, light))
    return picture


if __name__ == "__main__":
    rng = random.Random(7)
    lines = []
    for i, (wide, specks) in enumerate(SIZES):
        cloud(wide, specks, i == 2, rng).save(RESOURCES / "kit" / f"motes{i}.png")
        lines.append(f'    <bitmap id="Motes{i}" filename="kit/motes{i}.png" dithering="none" automaticPalette="false"/>\n')
    (RESOURCES / "motes.xml").write_text("<drawables>\n" + "".join(lines) + "</drawables>\n")
