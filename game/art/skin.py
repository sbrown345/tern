"""What stands on the gantry outside: the station's skin, where the rock went through it, and the masts whose wheels turn the sails."""
import math
import random

import deck as D
import shop as S
from shop import ball, bolt, box, disc, pipe, plate, ring, round_, slab

HIGH = D.HIGH


def skin(windows=True):
    """Ivory plates on dark frames, a rail for hands, and a warm window high up."""
    box(0, 1, 0, HIGH, 0.10, 0.14, "black", 0)
    for z0, z1 in ((0.0, 0.16), (1.40, 1.56), (HIGH - 0.16, HIGH)):
        box(-0.02, 1.02, z0, z1, -0.03, 0.12, "iron", 0.014)
        for i in range(5):
            bolt(0.1 + i * 0.2, (z0 + z1) / 2, 0.016, -0.03)
    for x0, x1 in ((0.01, 0.49), (0.51, 0.99)):
        plate(x0, x1, 0.19, 0.76, 0.0, 0.11, "ivory", 0.05, 0.012)
        plate(x0, x1, 0.79, 1.37, 0.0, 0.11, "ivory", 0.05, 0.012)
        for x in (x0 + 0.06, x1 - 0.06):
            for z in (0.25, 0.70, 0.85, 1.31):
                screw_(x, z)
    if windows:
        pipe([(0.0, -0.07, 1.08), (1.0, -0.07, 1.08)], 0.024, "copper")
        for x in (0.18, 0.82):
            pipe([(x, -0.07, 1.08), (x, 0.02, 1.08)], 0.016, "steel", 0.01)
    plate(0.02, 0.98, 1.60, 3.30, 0.0, 0.11, "ivory", 0.10, 0.014)
    if windows:
        plate(0.20, 0.80, 2.02, 2.86, -0.035, 0.05, "iron", 0.12, 0.016)
        plate(0.27, 0.73, 2.10, 2.78, -0.045, 0.0, "warm", 0.09, 0.006)
        for x in (0.42, 0.58):
            box(x - 0.012, x + 0.012, 2.08, 2.80, -0.055, 0.0, "iron", 0.003)


def screw_(x, z):
    bolt(x, z, 0.012, 0.0, "steel")


def torn():
    """Where the rock went in, as high as a door is and more. Plates stand out round the dark."""
    chance = random.Random(8)
    skin(False)
    middle, wide, tall = (0.5, 0.92), 0.40, 0.86
    points = []
    for i in range(18):
        a = i * math.tau / 18
        k = chance.uniform(0.82, 1.08)
        points.append((middle[0] + wide * k * math.cos(a), middle[1] + tall * k * math.sin(a)))
    slab(points, -0.055, 0.0, "black", 0.0)
    slab([(middle[0] + (x - middle[0]) * 0.86, middle[1] + (z - middle[1]) * 0.90) for x, z in points], -0.060, 0.0, "black", 0.0)
    for i in range(18):
        (x0, z0), (x1, z1) = points[i], points[(i + 1) % 18]
        x, z = (x0 + x1) / 2, (z0 + z1) / 2
        out = chance.uniform(0.10, 0.30)
        far = chance.uniform(0.02, 0.12)
        dx, dz = (x - middle[0]) / wide, (z - middle[1]) / tall
        o = slab([(x0, z0), (x1, z1), (x + dx * out * 0.7, z + dz * out)], -0.075 - far, -0.055, "ivory" if i % 3 else "copper", 0.004)
    for x, z0, z1 in ((0.30, 1.62, 1.30), (0.62, 1.74, 1.34), (0.72, 0.22, 0.52)):
        pipe([(x, -0.05, z0), (x + 0.03, -0.12, (z0 + z1) / 2), (x - 0.02, -0.10, z1)], 0.014, "copper")
    ball((0.52, -0.09, 0.62), (0.03, 0.02, 0.03), "amber" if "amber" in S.MADE else "hot")


def crank(turned):
    """A mast with a wheel for two hands."""
    box(0, 1, 0, HIGH, 0.12, 0.14, "black", 0)
    box(-0.02, 1.02, 0, 0.30, -0.02, 0.13, "iron", 0.016)
    for x in (0.10, 0.90):
        box(x - 0.09, x + 0.09, 0.28, HIGH, 0.0, 0.13, "steel", 0.016)
    for i in range(7):
        z = 0.36 + i * 0.46
        for a, b in (((0.14, z), (0.86, z + 0.40)), ((0.86, z), (0.14, z + 0.40))):
            pipe([(a[0], 0.05, a[1]), (b[0], 0.05, b[1])], 0.022, "iron", 0.01)
    plate(0.14, 0.86, 0.42, 1.36, -0.05, 0.08, "ivory", 0.10, 0.016)
    plate(0.20, 0.80, 0.48, 1.18, -0.064, 0.0, "dark", 0.08, 0.010)
    disc(0.5, 0.83, 0.07, -0.16, 0.0, "brass", 0.008)
    ring(0.5, 0.83, 0.25, 0.030, -0.15, "copper")
    for k in range(3):
        a = k * math.tau / 3 + (0.5 if turned else 0.0)
        pipe([(0.5, -0.15, 0.83), (0.5 + 0.25 * math.cos(a), -0.15, 0.83 + 0.25 * math.sin(a))], 0.018, "steel", 0.01)
    ball((0.5, -0.066, 1.27), (0.055, 0.035, 0.055), "green" if turned else "hot")
    box(0.0, 1.0, HIGH - 0.24, HIGH, -0.02, 0.13, "iron", 0.014)


BUILDS = {"skin": skin, "torn": torn, "crank1": lambda: crank(False), "crank0": lambda: crank(True)}


def model(part):
    S.materials()
    if "warm" not in S.MADE:
        S.light("warm", (1.0, 0.62, 0.24), 1.8)
    if "sun" in __import__("bpy").data.objects:
        D.light()
    if part.endswith("up"):
        D.raised(BUILDS[{"mastup": "crank1"}.get(part, part[:-2])], -D.LOW)
    else:
        BUILDS[part]()
