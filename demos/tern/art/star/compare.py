"""Puts the target frames, what the engine draws now and what it could draw side by side, round and as big as on the watch.

uv run demos/tern/art/star/compare.py
"""
# /// script
# dependencies = ["numpy", "pillow"]
# ///
import numpy as np
from PIL import Image

import plan as K

SEEN = K.OUT / "seen"
SEEN.mkdir(parents=True, exist_ok=True)
SIDE, GUN_WIDE, GAP = K.SCREEN, 236, 10
y, x = np.mgrid[0:SIDE * 4, 0:SIDE * 4]
MASK = Image.fromarray(((np.hypot(x - SIDE * 2 + 0.5, y - SIDE * 2 + 0.5) < SIDE * 2) * 255).astype(np.uint8)).resize((SIDE, SIDE), Image.BOX)


def round_(a, name):
    out = Image.new("RGB", (SIDE, SIDE))
    out.paste(a.convert("RGB"), (0, 0), MASK)
    out.save(SEEN / f"{name}.png")
    return out


rows = []
for i, (name, *_) in enumerate(K.VIEWS):
    target = Image.open(K.RAW / f"view-{name}.png").convert("RGB").resize((SIDE, SIDE), Image.LANCZOS)
    look = "blue" if name in ("deck", "window", "planet") else "amber"
    gun = Image.open(K.RAW / f"gun-{look}.png")
    gun = gun.crop(gun.getbbox())
    gun = gun.resize((GUN_WIDE, round(GUN_WIDE * gun.height / gun.width)), Image.LANCZOS)
    target.paste(gun, ((SIDE - GUN_WIDE) // 2, SIDE - gun.height), gun)
    row = [round_(target, f"target-{name}")]
    for n, kind in ((i, "engine-now"), (i + len(K.VIEWS), "engine-next")):
        row.append(round_(Image.open(K.OUT / f"limited-{n}.png"), f"{kind}-{name}"))
    rows.append(row)
sheet = Image.new("RGB", (3 * SIDE + 4 * GAP, len(rows) * (SIDE + GAP) + GAP), (24, 24, 26))
for j, row in enumerate(rows):
    for i, a in enumerate(row):
        sheet.paste(a, (GAP + i * (SIDE + GAP), GAP + j * (SIDE + GAP)))
sheet.save(SEEN / "compare.png")
