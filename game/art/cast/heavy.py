"""The heavy: a gantry that carries crates between its legs, on two short tracks, with a claw on a ram under its beam. It stands on z = 0, faces -y, and is measured in squares."""
import math

import forge as F
from forge import at, layer, shift, turn

LEG = 0.375
HANGS = 1.02
CLAW = 1.22
# How far the claw is swung out to the front, how long its ram is, how wide its jaws are open, and how much of a link its tracks have moved. The first two in degrees and squares.
POSES = {
    "roll": (0, 0.20, 2, 0.0),
    "rolled": (0, 0.20, 2, 0.5),
    "warn": (34, 0.13, 58, 0.0),
    "strike": (64, 0.52, -26, 0.0),
}


def foot(s, on):
    x = s * LEG
    F.belt(x, ((-0.205, 0.095, 0.080), (0.205, 0.095, 0.080)), 0.078, 20, on)
    for out in (-1, 1):
        face = x + out * 0.080
        for i in range(4):
            y = -0.195 + i * 0.130
            F.disc((face, y, 0.095), (out, 0, 0), 0.057, 0.030, "iron", 0.006)
            F.disc((face + out * 0.016, y, 0.095), (out, 0, 0), 0.036, 0.016, "copper", 0.004)
            F.disc((face + out * 0.024, y, 0.095), (out, 0, 0), 0.015, 0.012, "steel", 0.003)
    F.box((x, 0, 0.215), (0.150, 0.30, 0.055), "steel", 0.010)
    for y in (-1, 1):
        F.slab([(y * 0.075, 0.215), (y * 0.075, 0.262), (y * 0.200, 0.262), (y * 0.285, 0.205), (y * 0.285, 0.172), (y * 0.262, 0.172), (y * 0.190, 0.208)], x - 0.088, x + 0.088, "enamel", 0.008)
        for a in (-0.060, 0.060):
            F.rivet((x + a, y * 0.175, 0.262), (0, 0, 1), 0.011)
    F.box((x, 0, 0.275), (0.125, 0.150, 0.090), "iron", 0.012)
    out = x + s * 0.078
    F.pipe([(x, -0.105, 0.255), (out, -0.105, 0.290), (out, 0.105, 0.290), (x, 0.105, 0.255)], 0.017, corner=0.03)
    for y in (-0.05, 0.05):
        F.collar((out, y, 0.290), (out, 1, 0.290), 0.024, 0.018, "rivet")


def leg(s):
    x = s * LEG
    F.box((x, 0, 0.66), (0.100, 0.170, 0.76), "steel", 0.012)
    for y in (-0.078, 0.078):
        F.box((x, y, 0.66), (0.122, 0.030, 0.74), "iron", 0.008)
    side = x + s * 0.050
    for low, high in ((0.335, 0.475), (0.520, 0.850)):
        F.slab(F.cut(0.135, high - low, 0.018, (0, (low + high) / 2)), *sorted((side, side + s * 0.026)), "enamel", 0.006)
        for y in (-0.046, 0.046):
            for z in (low + 0.024, high - 0.024):
                F.rivet((side + s * 0.026, y, z), (s, 0, 0), 0.010)
    for y in (-1, 1):
        F.slab(F.cut(0.112, 0.135, 0.016, (x, 0.405)), *sorted((y * 0.086, y * 0.108)), "enamel", 0.006, "Y")
        for z in (0.360, 0.450):
            F.rivet((x, y * 0.108, z), (0, y, 0), 0.010)
        F.pipe([(x, y * 0.088, 0.530), (x, y * 0.112, 0.545), (x, y * 0.112, 0.820), (x, y * 0.088, 0.835)], 0.016, corner=0.02)
        for z in (0.565, 0.800):
            F.collar((x, y * 0.112, z), (x, y * 0.112, 9), 0.023, 0.018, "rivet")


def beam():
    F.slab([(-0.425, 0.985), (-0.425, 1.055), (-0.315, 1.185), (0.315, 1.185), (0.425, 1.055), (0.425, 0.985), (0.325, 0.985), (0.265, 1.050), (-0.265, 1.050), (-0.325, 0.985)], -0.075, 0.075, "steel", 0.012, "Y")
    for y in (-0.078, 0.078):
        F.box((0, y, 1.172), (0.60, 0.028, 0.030), "iron", 0.006)
        F.box((0, y, 1.062), (0.52, 0.028, 0.026), "iron", 0.006)
    for s in (-1, 1):
        elbow = [(s * a, b) for a, b in ((0.438, 0.895), (0.438, 1.062), (0.322, 1.200), (0.185, 1.200), (0.185, 1.075), (0.268, 1.075), (0.318, 1.020), (0.318, 0.895))]
        for y in (-1, 1):
            F.slab(elbow, *sorted((y * 0.080, y * 0.104)), "enamel", 0.007, "Y")
            for a, b in ((0.410, 0.922), (0.345, 0.922), (0.408, 1.050), (0.312, 1.172), (0.212, 1.172), (0.212, 1.102)):
                F.rivet((s * a, y * 0.104, b), (0, y, 0), 0.011)
        F.slab([(s * a, b) for a, b in ((0.425, 0.900), (0.450, 0.900), (0.450, 1.066), (0.328, 1.212), (0.215, 1.212), (0.215, 1.188), (0.318, 1.188), (0.425, 1.056))], -0.072, 0.072, "plate", 0.007, "Y")
    for y in (-0.040, 0.040):
        F.pipe([(-0.275, y, 1.200), (-0.275, y, 1.272), (0.275, y, 1.272), (0.275, y, 1.200)], 0.022, corner=0.045)
        for x in (-0.185, 0.185):
            F.collar((x, y, 1.272), (9, y, 1.272), 0.030, 0.022, "rivet")
        for x in (-0.275, 0.275):
            F.collar((x, y, 1.212), (x, y, 9), 0.032, 0.022, "iron")
    F.box((0, 0, 1.135), (0.225, 0.250, 0.205), "iron", 0.016)
    for x in (-0.055, 0.055):
        F.box((x, 0, 1.262), (0.045, 0.200, 0.075), "steel", 0.010)
    F.slab(F.cut(0.170, 0.150, 0.020, (0, 1.135)), 0.122, 0.142, "plate", 0.006, "Y")
    for x in (-0.060, 0.060):
        for z in (1.085, 1.185):
            F.rivet((x, 0.142, z), (0, 1, 0), 0.010)
    F.box((0, 0, 1.010), (0.170, 0.170, 0.060), "steel", 0.012)


def lamp():
    with at(shift(0, -0.128, 1.138) @ turn(90, "X")):
        F.lathe([(0.062, -0.01), (0.094, -0.01), (0.096, 0.012), (0.088, 0.026), (0.074, 0.026), (0.062, 0.018)], "rivet", 0.003, 48)
        with layer("glass"):
            F.ball((0, 0, 0.012), (0.074, 0.074, 0.054), "bulb")
        with layer("dull"):
            F.ball((0, 0, 0.012), (0.074, 0.074, 0.054), "dull")
        with layer("cage"):
            for turned in (0, 90):
                with at(turn(turned, "Z")):
                    for x in (-0.034, 0.034):
                        r = math.sqrt(0.079 ** 2 - x * x)
                        F.pipe([(x, r * math.cos(b), 0.012 + 0.75 * r * math.sin(b)) for b in (k * math.pi / 12 for k in range(13))], 0.0055, "rivet", 0, 8)


def jaw(s, wide):
    """Hinged at 0, 0, 0 and hanging down."""
    def side(points):
        return [(s * a, b) for a, b in points]

    with at(turn(-s * wide, "Y")):
        F.slab(side(((-0.030, 0.030), (0.045, 0.036), (0.150, -0.055), (0.158, -0.175), (0.078, -0.285), (0.040, -0.268), (0.046, -0.225), (0.092, -0.165), (0.088, -0.085), (0.020, -0.030), (-0.030, -0.022))), -0.045, 0.045, "steel", 0.008, "Y")
        for y in (-1, 1):
            F.slab(side(((0.030, 0.046), (0.056, 0.046), (0.166, -0.050), (0.174, -0.178), (0.128, -0.235), (0.098, -0.180), (0.104, -0.080), (0.020, -0.012))), *sorted((y * 0.044, y * 0.064)), "enamel", 0.006, "Y")
            F.disc((0, y * 0.058, 0), (0, y, 0), 0.036, 0.034, "copper", 0.006)
            for a, b in ((0.128, -0.066), (0.136, -0.180)):
                F.rivet((s * a, y * 0.064, b), (0, y, 0), 0.011)
        # What it grips with.
        for i in range(3):
            with at(shift(s * (0.086 - i * 0.017), 0, -0.186 - i * 0.030) @ turn(s * 34, "Y")):
                F.box((0, 0, 0), (0.030, 0.100, 0.016), "rivet", 0.004)


def claw(out, long, wide):
    with at(shift(0, 0, HANGS) @ turn(-out, "X")):
        F.disc((0, 0, 0), (1, 0, 0), 0.062, 0.150, "iron", 0.010)
        for s in (-1, 1):
            F.disc((s * 0.082, 0, 0), (s, 0, 0), 0.036, 0.020, "copper", 0.005)
        F.pipe([(0, 0, -0.02), (0, 0, -long * 0.62)], 0.044, "iron", 0, 20)
        F.pipe([(0, 0, -long * 0.55), (0, 0, -long - 0.03)], 0.029, "rivet", 0, 18)
        F.collar((0, 0, -long * 0.62), (0, 0, -9), 0.054, 0.024, "copper")
        for s in (-1, 1):
            F.pipe([(s * 0.066, 0, -0.03), (s * 0.066, 0, -long - 0.03)], 0.013, "copper", 0)
        with at(shift(0, 0, -long - 0.050) @ F.Matrix.Scale(CLAW, 4)):
            F.box((0, 0, 0), (0.165, 0.120, 0.080), "iron", 0.014)
            for y in (-1, 1):
                F.slab(F.cut(0.066, 0.052, 0.012), *sorted((y * 0.056, y * 0.074)), "copper", 0.005, "Y")
            for s in (-1, 1):
                with at(shift(s * 0.082, 0, -0.020)):
                    jaw(s, wide)


def build(pose):
    out, long, wide, on = POSES[pose]
    for s in (-1, 1):
        foot(s, on)
        leg(s)
    beam()
    lamp()
    claw(out, long, wide)
