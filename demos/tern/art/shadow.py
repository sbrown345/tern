"""What a machine throws on the floor, in the four strengths that source/engine/Shadows.mc picks from, side by side.

uv run --with numpy --with pillow demos/tern/art/shadow.py
"""

from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "resources" / "cast" / "flyershadow.png"
SIZE, STRENGTHS, DARKEST = 32, 4, 0.95

across = np.abs((np.arange(SIZE) + 0.5) / SIZE * 2 - 1)
far = np.hypot(across, across[:, None])
dark = np.clip((1 - far) / 0.62, 0, 1) ** 1.2 * DARKEST
alpha = np.concatenate([dark * n / STRENGTHS for n in range(1, STRENGTHS + 1)], 1)
Image.fromarray(np.dstack([np.zeros((*alpha.shape, 3)), alpha * 255]).round().astype(np.uint8), "RGBA").save(OUT, optimize=True)
