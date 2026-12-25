"""Renders the kit in a row, to look at it.

blender -b --factory-startup --python demos/tern/art/star/sheet.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mathutils import Matrix, Vector

import kit
import plan as K
import shop as S

scene = S.fresh(64)
x = 0.0
for name in ("plain", "ribbed", "plain", "pipes", "door", "jambl", "sill", "shutter", "jambr", "ledge"):
    wide = K.LONG if name in ("jambl", "jambr", "sill", "shutter") else 1
    for part in {"sill": ("sill", "head"), "shutter": ("sill", "head", "shutter"), "ledge": ("ledge", "railing")}.get(name, (name,)):
        up = 1.0 if part == "railing" else 0
        S.link(S.gather(part, kit.PARTS[part]), Matrix.Translation((x, 0, up)))
    x += wide
S.backdrop((0.55, 0.62, 0.75), 0.35)
S.area((x * 0.3, -5, 5), (x / 2, 0, 1), 3, (1, 0.86, 0.68), 700)
S.area((x * 0.9, -4, 3), (x / 2, 0, 1), 2, (0.75, 0.86, 1), 260)
cam = scene.camera
cam.data.type, cam.data.ortho_scale = "ORTHO", x + 0.2
cam.matrix_world = Matrix.Translation((x / 2, -6, 1.25)) @ Matrix.Rotation(1.5708, 4, "X")
K.OUT.mkdir(parents=True, exist_ok=True)
S.shoot(K.OUT / "sheet.png", 2000, 480)
