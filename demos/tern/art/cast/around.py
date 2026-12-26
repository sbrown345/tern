"""What Blender and the baker share about what is seen from below and from all round: how it is photographed. After MJ Vitrine II."""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[4] / "out" / "tern" / "around"
# Half a turn, as the other half is the same mirrored.
STEPS = 13
TURN = math.pi / (STEPS - 1)
LIGHTS = ("torch", "own")
TAKEN = 2
# How far away it is photographed from, half the width of its picture there, pixels a side, and how many degrees the eye looks up at it.
SHOTS = {
    "head": (2.2, 0.55, 128, (-20, -34, -48, -62)),
    "claw": (2.2, 0.64, 144, (-8, -20, -32)),
}


def name(who, row, k):
    return f"{who}{row}_{k:02d}"


def basis(yaw, pitch):
    """Which way the eye is from the middle, right and up. Yaw 0 looks at the front, which faces -y."""
    cy, sy, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch)
    return (sy * cp, -cy * cp, sp), (cy, sy, 0.0), (-sy * sp, cy * sp, cp)
