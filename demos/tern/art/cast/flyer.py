"""The flyer: a watering bell under one big rotor, with three hoses. Its middle is at 0, 0, 0 and its front towards -y."""
import math

import forge as F
from forge import Vector, at, layer, shift, turn
from mathutils import noise

HUB = Vector((0, 0, 0.80))
RIM = 0.80
FLOOR = {"asleep": -0.800, "down": -0.66}


def about(a, r, z=0.0):
    a = math.radians(a)
    return Vector((math.sin(a) * r, -math.cos(a) * r, z))


def crumple(o, much, grain):
    """Knocks a piece out of shape, alike on its left and right."""
    b = F.bmesh.new()
    b.from_mesh(o.data)
    F.bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > 0.09], cuts=2, use_grid_fill=True)
    b.to_mesh(o.data)
    b.free()
    for v in o.data.vertices:
        p = Vector((abs(v.co.x), v.co.y, v.co.z)) * grain
        d = noise.noise_vector(p) * much
        v.co += Vector((math.copysign(d.x, v.co.x) * min(1, abs(v.co.x) * 6), d.y, d.z))


def rotor(broken, still):
    pieces = []
    for i in range(8):
        dark = i in (0, 6)
        pieces.append(F.lathe([(RIM - 0.028, -0.072), (RIM + 0.03, -0.072), (RIM + 0.036, 0), (RIM + 0.03, 0.072), (RIM - 0.028, 0.072)], "iron" if dark else "enamel", 0.010, 96, i * 45 + 0.8 + 22.5, 43.4))
        for a in (4, 41):
            for z in (-0.036, 0.036):
                if not broken:
                    F.rivet(about(i * 45 + 22.5 + a, RIM + 0.034, z), about(i * 45 + 22.5 + a, 1), 0.014)
    pieces.append(F.lathe([(RIM - 0.050, -0.060), (RIM - 0.022, -0.060), (RIM - 0.022, 0.060), (RIM - 0.050, 0.060)], "steel", 0.006, 96))
    for z in (-0.062, 0.062):
        pieces.append(F.lathe([(RIM - 0.036 + 0.021 * math.cos(k), z + 0.021 * math.sin(k)) for k in (j * math.tau / 10 for j in range(10))], "copper", 0, 96))
    if broken:
        for o in pieces:
            crumple(o, 0.13, 2.6)
    if still:
        for i in range(4):
            with at(turn(45 + i * 90 + (i * 13 if broken else 0), "Z") @ turn(14, "X")):
                F.slab([(0.10, -0.03), (0.30, -0.085), (0.62, -0.065), (0.715, 0.0), (0.62, 0.06), (0.30, 0.05), (0.10, 0.03)], -0.009, 0.009, "steel", 0.006, "Z")


def bell(broken):
    F.turned([(0.485, -0.47), (0.485, -0.34), (0.45, -0.18), (0.29, 0.34)], "steel")
    skins = []
    for i in range(8):
        a = i * 45 + 22.5
        skins.append(F.lathe([(0.42, -0.165), (0.462, -0.165), (0.385, 0.085), (0.35, 0.085)], "enamel", 0.010, 64, a + 0.9, 43.2))
        skins.append(F.lathe([(0.34, 0.100), (0.381, 0.100), (0.305, 0.355), (0.26, 0.355)], "enamel", 0.010, 64, a + 1.1, 42.8))
        skins.append(F.lathe([(0.45, -0.335), (0.522, -0.335), (0.476, -0.185), (0.42, -0.180)], "plate", 0.012, 64, a + 0.8, 43.4))
        F.lathe([(0.48, -0.500), (0.532, -0.500), (0.545, -0.480), (0.545, -0.370), (0.530, -0.350), (0.48, -0.350)], "iron", 0.010, 64, a + 0.7, 43.6)
        F.lathe([(0.50, -0.455), (0.549, -0.455), (0.549, -0.395), (0.50, -0.395)], "steel", 0.006, 64, a + 13, 19)
        if not broken:
            for b in (4.5, 40.5):
                for r, z in ((0.452, -0.125), (0.401, 0.045), (0.371, 0.140), (0.322, 0.315), (0.512, -0.290), (0.492, -0.225)):
                    F.rivet(about(a + b, r, z), about(a + b, 1, 0.3), 0.015)
    if broken:
        for o in skins:
            crumple(o, 0.085, 4.0)
    F.turned([(0.535, -0.505), (0.535, -0.49), (0.40, -0.48)], "steel")
    F.turned([(0.315, 0.350), (0.350, 0.362), (0.350, 0.420), (0.325, 0.440), (0.24, 0.444)], "iron", 0.004)
    for i in range(6):
        F.rivet(about(i * 60 + 30, 0.348, 0.392), about(i * 60 + 30, 1), 0.016)
    F.turned([(0.240, 0.440), (0.246, 0.452), (0.246, 0.498), (0.225, 0.512)], "copper", 0.003)
    F.turned([(0.165, 0.510), (0.165, 0.548), (0.120, 0.556), (0.120, 0.600), (0.092, 0.606), (0.092, 0.74)], "steel")


def hub():
    F.turned([(0.086, 0.715), (0.120, 0.725), (0.125, 0.740), (0.125, 0.765), (0.095, 0.775), (0.095, 0.840), (0.130, 0.850), (0.130, 0.885), (0.105, 0.900), (0.04, 0.905)], "copper", 0.003)


def fittings():
    for s in (-1, 1):
        F.sweep(F.frames([(s * 0.345, 0.0, 0.395), (s * 0.435, 0.0, 0.470), (s * 0.545, 0.0, 0.655), (s * 0.600, 0, 0.690)], (0, 1, 0)), [(-0.034, -0.026), (0.034, -0.026), (0.034, 0.026), (-0.034, 0.026)], "iron", 0.007)
        F.sweep(F.frames([(s * 0.555, 0.0, 0.650), (s * 0.640, 0.0, 0.752), (s * 0.752, 0.0, 0.775)], (0, 1, 0)), [(-0.044, -0.020), (0.044, -0.020), (0.044, 0.020), (-0.044, 0.020)], "steel", 0.007)
        F.disc((s * 0.355, 0, 0.300), (s, 0, 0.3), 0.066, 0.05, "steel")
        F.pipe([(s * 0.33, 0, 0.300), (s * 0.455, 0, 0.300), (s * 0.470, 0, 0.0), (s * 0.600, 0, -0.17), (s * 0.600, 0, -0.42)], 0.033, corner=0.075)
        F.collar((s * 0.460, 0, 0.19), (s * 0.463, 0, 0.1), 0.045, 0.03)
        F.collar((s * 0.600, 0, -0.24), (s * 0.600, 0, -0.4), 0.045, 0.03)
        F.box((s * 0.585, 0, -0.425), (0.105, 0.095, 0.085), "iron", 0.014)
        F.rivet((s * 0.638, 0, -0.425), (s, 0, 0), 0.018)
    with at(shift(0, 0.395, 0.055) @ turn(-16.5, "X")):
        F.slab(F.cut(0.315, 0.315, 0.035), -0.005, 0.030, "steel", 0.008, "Y")
        F.slab(F.cut(0.270, 0.270, 0.030), 0.028, 0.046, "plate", 0.007, "Y")
        F.slab(F.cut(0.075, 0.040, 0.008), 0.044, 0.070, "iron", 0.006, "Y")
        for x in (-0.108, 0.108):
            for z in (-0.108, 0.108):
                F.rivet((x, 0.046, z), (0, 1, 0), 0.014)


def lamp():
    with at(shift(0, -0.352, 0.105) @ turn(90 - 16.5, "X") @ F.Matrix.Scale(0.92, 4)):
        F.lathe([(0.115, -0.03), (0.178, -0.03), (0.184, 0.0), (0.184, 0.045), (0.170, 0.062), (0.140, 0.062), (0.115, 0.045)], "rivet", 0.004, 48)
        with layer("glass"):
            F.ball((0, 0, 0.045), (0.140, 0.140, 0.090), "bulb")
        with layer("dull"):
            F.ball((0, 0, 0.045), (0.140, 0.140, 0.090), "dull")
        with layer("cage"):
            for turned in (0, 90):
                with at(turn(turned, "Z")):
                    for x in (-0.072, 0, 0.072):
                        r = math.sqrt(0.148 ** 2 - x * x)
                        F.pipe([(x, r * math.cos(b), 0.045 + 0.097 / 0.148 * r * math.sin(b)) for b in (k * math.pi / 12 for k in range(13))], 0.0075, "rivet", 0, 8)


def rose(where, way):
    with at(shift(*where) @ Vector(way).to_track_quat("Z", "Y").to_matrix().to_4x4()):
        F.turned([(0.052, -0.02), (0.064, -0.01), (0.064, 0.025), (0.050, 0.035)], "steel")
        F.turned([(0.046, 0.03), (0.058, 0.040), (0.058, 0.060), (0.044, 0.070), (0.075, 0.085), (0.112, 0.120), (0.138, 0.155), (0.140, 0.172), (0.130, 0.180), (0.05, 0.182)], "copper")
        for r, many in ((0.035, 5), (0.085, 11)):
            for i in range(many):
                F.disc((r * math.cos(i * math.tau / many), r * math.sin(i * math.tau / many), 0.181), (0, 0, 1), 0.014, 0.006, "steel", 0, 8)


# For each hose, the points it swings through beyond its socket, then the way its rose looks: (out, aside, up) from its own side.
HOSES = {
    "idle": {0: [(0.275, 0, -0.78), (0.33, 0, -0.90), (0.38, 0, -1.02), (0.38, 0, -1.14), (0.05, 0, -1)], 1: [(0.345, 0, -0.77), (0.43, 0, -0.85), (0.54, 0, -0.90), (0.60, 0, -0.98), (0.10, 0, -1)]},
    "aim": {0: [(0.32, 0, -0.79), (0.50, 0, -0.90), (0.62, 0, -0.86), (0.65, 0, -0.35)], 1: [(0.40, 0, -0.78), (0.64, -0.03, -0.80), (0.76, -0.07, -0.66), (0.35, -0.5, -0.25)]},
    "attack": {0: [(0.36, 0, -0.76), (0.58, 0, -0.80), (0.74, 0, -0.68), (0.9, 0, 0.25)], 1: [(0.46, 0, -0.76), (0.80, -0.05, -0.66), (0.90, -0.14, -0.32), (0.45, -1, 0.35)]},
    "asleep": {0: [(0.42, 0, -0.72), (0.55, 0.0, -0.72), (0.60, 0, -0.68), (0.55, 0, -0.35)], 1: [(0.52, 0.10, -0.75), (0.75, 0.0, -0.62), (0.66, -0.20, -0.62), (-0.25, -0.9, -0.38)]},
    "down": {0: [(0.30, 0, -0.80), (0.46, 0, -0.95), (0.47, 0, -1.10), (0.35, 0, -1)], 1: [(0.42, 0.0, -0.76), (0.52, 0.18, -0.96), (0.66, 0.22, -1.06), (0.9, 0.1, -0.8)]},
}


def hoses(pose):
    for a in (0, 118, -118):
        spots = HOSES[pose][0 if a == 0 else 1]
        flip = -1 if a < 0 else 1

        def put(p):
            return about(a, p[0], p[2]) + about(a + 90, p[1] * flip)

        r = 0.33 if a else 0.27
        with at(shift(*about(a, r))):
            F.turned([(0.115, -0.55), (0.115, -0.50)], "steel", 0.004, 32)
            F.turned([(0.085, -0.615), (0.105, -0.605), (0.105, -0.555), (0.08, -0.545)], "copper", 0.003, 32)
            F.turned([(0.062, -0.655), (0.066, -0.650), (0.066, -0.61)], "rivet", 0.003, 32)
        way = put(spots[-1]).normalized()
        last = put(spots[-2])
        F.pipe(F.curve([about(a, r, -0.60), about(a, r, -0.68), *map(put, spots[:-1]), last + way * 0.04]), 0.036, corner=0)
        rose(last + way * 0.03, way)


TILTS = {"idle": 0, "aim": -5, "attack": -10, "asleep": 0, "down": -68}


def build(pose):
    with at(turn(TILTS[pose], "X")):
        broken, still = pose == "down", pose in ("asleep", "down")
        with at(shift(*HUB) @ (turn(9, "X") if broken else F.Matrix())):
            rotor(broken, still)
        bell(broken)
        hub()
        fittings()
        lamp()
        hoses(pose)
