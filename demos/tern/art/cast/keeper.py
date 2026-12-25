"""The Keeper: a lamp bowed on a copper arch, on tracks, with a stack of patch panels on its back. It stands on z = 0 and faces -y."""
import math

import forge as F
from forge import Vector, at, layer, shift, turn

LONG = 1.36
SHOULDER = Vector((0, 0.375, 0.80))
# Which way the arch leaves the shoulder, from straight up towards the front, how far it bends, how much of it stays straight first, and how far the lamp looks up from the floor. In degrees.
POSES = {
    "bowed": (2, 152, 0.10, 4),
    "up": (-4, 122, 0.36, 62),
    "block": (84, 10, 0.0, 14),
    "stunned": (-6, 200, 0.22, -20),
    "lever": (24, 132, 0.0, -13),
}


def track(s):
    x = s * 0.232
    circles = ((-0.375, 0.150, 0.118), (0.36, 0.163, 0.131), (0.05, 0.215, 0.080))
    points = [(y + r * math.cos(a), z + r * math.sin(a)) for y, z, r in circles for a in (i * math.tau / 90 for i in range(90))]
    points = sorted(points)
    rim = []
    for run in (points, points[::-1]):
        half = []
        for p in run:
            while len(half) > 1 and (half[-1][0] - half[-2][0]) * (p[1] - half[-2][1]) - (half[-1][1] - half[-2][1]) * (p[0] - half[-2][0]) <= 0:
                half.pop()
            half.append(p)
        rim += half[:-1]
    loop = [Vector((0, *p)) for p in [*rim, rim[0]]]
    F.slab([(p.y, p.z) for p in loop[:-1]], x - 0.062, x + 0.062, "steel", 0.004)
    whole = sum((b - a).length for a, b in zip(loop, loop[1:]))
    many = 30
    for i in range(many):
        to = whole * i / many
        for a, b in zip(loop, loop[1:]):
            step = (b - a).length
            if to <= step:
                break
            to -= step
        way = (b - a).normalized()
        with at(shift(x, 0, 0) @ shift(*(a + way * to)) @ turn(math.degrees(math.atan2(way.z, way.y)), "X")):
            for side in (-1, 1):
                F.box((side * 0.0445, 0, -0.012), (0.085, whole / many * 0.93, 0.040), "tread", 0.007)
    out = x + s * 0.064
    for y, z, r in ((-0.375, 0.150, 0.088), (0.36, 0.163, 0.103)):
        F.disc((out, y, z), (s, 0, 0), r, 0.05, "iron")
        F.disc((out + s * 0.024, y, z), (s, 0, 0), r * 0.60, 0.03, "tread")
        F.disc((out + s * 0.038, y, z), (s, 0, 0), r * 0.30, 0.02, "rivet")
    for i in range(4):
        F.disc((out, -0.20 + i * 0.125, 0.092), (s, 0, 0), 0.036, 0.04, "iron")
    F.slab(F.cut(0.37, 0.135, 0.022, (-0.005, 0.165)), *sorted((out + s * 0.012, out + s * 0.040)), "iron", 0.008)
    for y in (-0.165, 0.155):
        for z in (0.122, 0.208):
            F.rivet((out + s * 0.040, y, z), (s, 0, 0), 0.012)


def body():
    for s in (-1, 1):
        track(s)
    F.box((0, 0.02, 0.20), (0.32, 0.86, 0.17), "steel", 0.02)
    F.disc((0, -0.40, 0.165), (1, 0, 0), 0.085, 0.30, "iron", 0.01)
    for x in (-0.10, 0.10):
        F.disc((x, -0.40, 0.165), (1, 0, 0), 0.092, 0.03, "steel", 0.006)
    F.box((0, -0.22, 0.292), (0.37, 0.52, 0.045), "iron", 0.01)
    F.box((0, -0.475, 0.290), (0.33, 0.045, 0.040), "plate", 0.008)
    with at(shift(0, -0.22, 0.318) @ turn(4, "X")):
        for i in range(6):
            with at(shift((-1) ** i * 0.004, (i * 7 % 5 - 2) * 0.003, i * 0.031)):
                F.slab(F.cut(0.325, 0.48, 0.03), 0, 0.0245, "plate", 0.005, "Z")
        for x in (-0.13, 0.13):
            for y in (-0.205, 0.205):
                F.rivet((x, y, 0.180), (0, 0, 1), 0.012)
    F.pipe([(-0.205, -0.40, 0.29), (-0.205, -0.515, 0.29), (-0.205, -0.515, 0.415), (0.205, -0.515, 0.415), (0.205, -0.515, 0.29), (0.205, -0.40, 0.29)], 0.022)
    F.pipe([(-0.222, -0.33, 0.28), (-0.222, -0.33, 0.43), (-0.222, 0.07, 0.43), (-0.222, 0.19, 0.645), (0.222, 0.19, 0.645), (0.222, 0.07, 0.43), (0.222, -0.33, 0.43), (0.222, -0.33, 0.28)], 0.024)
    for s in (-1, 1):
        for a, b in (((-0.33, 0.33), (-0.33, 0.4)), ((-0.24, 0.43), (0, 0.43)), ((0.03, 0.43), (0.1, 0.43))):
            F.collar((s * 0.222, *a), (s * 0.222, *b), 0.033, 0.024, "rivet")
        F.collar((s * 0.13, -0.515, 0.415), (0, -0.515, 0.415), 0.030, 0.022, "rivet")
        F.collar((s * 0.15, 0.19, 0.645), (0, 0.19, 0.645), 0.033, 0.024, "rivet")
        F.pipe([(s * 0.185, 0.20, 0.64), (s * 0.17, 0.33, 0.78)], 0.024)
        F.slab([(0.13, 0.31), (0.35, 0.70), (0.49, 0.775), (0.565, 0.74), (0.565, 0.31)], *sorted((s * 0.155, s * 0.232)), "steel", 0.012)
        side = [(0.215, 0.375), (0.215, 0.41), (0.395, 0.665), (0.500, 0.735), (0.560, 0.705), (0.560, 0.375)]
        F.slab(side, *sorted((s * 0.225, s * 0.256)), "enamel", 0.007)
        for p in ((0.250, 0.402), (0.408, 0.645), (0.535, 0.695), (0.535, 0.402)):
            F.rivet((s * 0.256, *p), (s, 0, 0), 0.013)
        for i in range(4):
            F.box((s * 0.253, 0.452, 0.475 + i * 0.043), (0.012, 0.115, 0.020), "steel", 0.004)
        F.box((s * 0.236, 0.02, 0.325), (0.02, 0.30, 0.05), "steel", 0.006)
        F.rivet((s * 0.246, -0.09, 0.325), (s, 0, 0), 0.011)
        F.rivet((s * 0.246, 0.12, 0.325), (s, 0, 0), 0.011)
        F.pipe([(s * 0.105, 0.60, 0.46), (s * 0.105, 0.635, 0.40), (s * 0.105, 0.60, 0.30), (s * 0.105, 0.50, 0.27)], 0.024, corner=0.04)
    F.box((0, 0.42, 0.50), (0.34, 0.27, 0.40), "steel", 0.02)
    F.box((0, 0.36, 0.31), (0.46, 0.42, 0.07), "iron", 0.012)
    F.slab(F.cut(0.42, 0.36, 0.045, (0, 0.555)), 0.560, 0.582, "enamel", 0.007, "Y")
    F.slab(F.cut(0.31, 0.235, 0.03, (0, 0.555)), 0.580, 0.600, "plate", 0.006, "Y")
    for x in (-0.125, 0.125):
        for z in (0.468, 0.642):
            F.rivet((x, 0.600, z), (0, 1, 0), 0.013)
    F.slab(F.cut(0.20, 0.07, 0.01, (0, 0.215)), 0.44, 0.465, "iron", 0.005, "Y")
    for s in (-1, 1):
        F.rivet((s * 0.08, 0.465, 0.215), (0, 1, 0), 0.010)
        F.disc((s * 0.125, 0.40, 0.795), (s, 0, 0), 0.135, 0.075, "iron", 0.012)
        F.disc((s * 0.166, 0.40, 0.795), (s, 0, 0), 0.098, 0.022, "steel", 0.006)
        F.disc((s * 0.176, 0.40, 0.795), (s, 0, 0), 0.080, 0.024, "iron", 0.008)
        F.disc((s * 0.190, 0.40, 0.795), (s, 0, 0), 0.044, 0.020, "tread", 0.006)


def spine(pose):
    lean, bend, stiff, _ = POSES[pose]
    many, p, out = 60, SHOULDER.copy(), []
    for i in range(many + 1):
        s = i / many
        a = math.radians(lean + bend * max(0, s - stiff) / (1 - stiff))
        way = Vector((0, -math.sin(a), math.cos(a)))
        out.append((p.copy(), way, Vector((1, 0, 0)), Vector((0, -math.cos(a), -math.sin(a)))))
        p += way * LONG / many
    # The second way across points out of the bend.
    return [(p, w, u, -v) for p, w, u, v in out]


def along(line, s):
    p, way, u, v = line[round(s * (len(line) - 1))]
    m = F.Matrix((u, way, v)).transposed().to_4x4()
    m.translation = p
    return m


def thick(s):
    return 0.180 - 0.045 * s


def arch(pose):
    line = spine(pose)
    n = len(line)
    verts, faces = [], []
    for i, (p, _, u, v) in enumerate(line):
        t, c, w = thick(i / (n - 1)) / 2, 0.016, 0.062
        for a, b in ((-w + c, -t), (w - c, -t), (w, -t + c), (w, t - c), (w - c, t), (-w + c, t), (-w, t - c), (-w, -t + c)):
            verts.append(p + u * a + v * b)
    faces = [(i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j) for i in range(n - 1) for j in range(8)]
    F.solid(verts, [*faces, tuple(range(8)), tuple(range(8 * n - 8, 8 * n))], "arch", 0.004)
    for x, off, r, a, b in ((0, 0.044, 0.028, 0.05, 1.0), (-0.068, 0.022, 0.025, 0.10, 1.0), (0.068, 0.022, 0.025, 0.10, 1.0)):
        part = line[round(a * (n - 1)):round(b * (n - 1)) + 1]
        F.sweep([(p + u * x + v * (thick(a + (b - a) * i / (len(part) - 1)) / 2 + off), w, u, v) for i, (p, w, u, v) in enumerate(part)], [(r * math.cos(k * math.tau / 14), r * math.sin(k * math.tau / 14)) for k in range(14)], "copper")
    for s in (0.17, 0.62, 0.82):
        with at(along(line, s)):
            F.box((0, 0, thick(s) / 2 + 0.024), (0.208, 0.032, 0.062), "iron", 0.012)
            F.box((0, 0, thick(s) / 2 + 0.062), (0.094, 0.034, 0.050), "iron", 0.012)
    t = thick(0.4)
    with at(along(line, 0.40)):
        F.box((0, 0, 0.006), (0.158, 0.165, t + 0.05), "iron", 0.012)
        F.box((0, 0, t / 2 + 0.048), (0.205, 0.105, 0.075), "iron", 0.014)
        F.box((0, -0.01, -t / 2 - 0.040), (0.105, 0.10, 0.05), "steel", 0.01)
        for x in (-1, 1):
            for y in (-0.052, 0.052):
                for z in (-0.06, 0.055):
                    F.rivet((x * 0.079, y, z), (x, 0, 0), 0.014)
    top = along(line, 0.40) @ Vector((0, -0.01, -t / 2 - 0.05))
    foot = Vector((0, 0.285, 0.70))
    way = foot - top
    F.pipe([top, top + way * 0.72], 0.047, corner=0, sides=20)
    F.pipe([top + way * 0.6, foot], 0.032, "rivet", corner=0, sides=16)
    for part, r in ((0.06, 0.062), (0.44, 0.058), (0.72, 0.060)):
        F.collar(top + way * part, foot, r, 0.036, "iron")
    end = line[-1]
    t = thick(1)
    with at(along(line, 1.0)):
        F.box((0, -0.035, 0.018), (0.180, 0.085, t + 0.075), "iron", 0.012)
        for x in (-1, 1):
            F.rivet((x * 0.090, -0.035, 0.05), (x, 0, 0), 0.013)
            F.rivet((x * 0.090, -0.035, -0.03), (x, 0, 0), 0.013)
        F.box((0, 0.045, -0.005), (0.075, 0.11, 0.085), "steel", 0.01)
    joint = end[0] + end[1] * 0.105 - end[3] * 0.005
    lean, bend, _, pitch = POSES[pose]
    hang = lean + bend - 180
    for x in (-0.052, 0.052):
        near = along(line, 1.0) @ Vector((x, 0.0, t / 2 + 0.008))
        F.pipe([near, near + end[1] * 0.075, joint + Vector((x * 1.25, 0, 0)) + end[1] * 0.02], 0.022, corner=0.05)
    with at(shift(*joint)):
        for x in (-1, 1):
            F.disc((x * 0.062, 0, 0), (x, 0, 0), 0.062, 0.040, "iron", 0.008)
            F.disc((x * 0.084, 0, 0), (x, 0, 0), 0.034, 0.014, "rivet", 0.005)
        with at(turn(-pitch, "X")):
            head()
    return joint, hang


def head():
    F.box((0, 0, -0.045), (0.082, 0.080, 0.13), "steel", 0.012)
    F.box((0, 0, -0.080), (0.110, 0.108, 0.05), "iron", 0.010)
    F.turned([(0.092, -0.130), (0.098, -0.122), (0.098, -0.100), (0.080, -0.092)], "steel")
    F.turned([(0.118, -0.168), (0.120, -0.160), (0.120, -0.138), (0.104, -0.128)], "iron")
    F.turned([(0.108, -0.186), (0.108, -0.165)], "steel")
    for i in range(4):
        F.lathe([(0.118, -0.176), (0.138, -0.182), (0.204, -0.278), (0.180, -0.278)], "enamel", 0.004, 64, 45 + i * 90 + 1.4, 87.2)
    for i in range(8):
        for across, r, z in ((9, 0.150, -0.203), (7, 0.191, -0.262)):
            a = math.radians(i // 2 * 90 + 45 + (across if i % 2 else -across))
            F.rivet((math.sin(a) * r, -math.cos(a) * r, z), (math.sin(a), -math.cos(a), 0.7), 0.012)
    F.lathe([(0.180, -0.268), (0.208, -0.270), (0.216, -0.280), (0.216, -0.296), (0.232, -0.302), (0.237, -0.311), (0.237, -0.322), (0.258, -0.334), (0.263, -0.346), (0.261, -0.360), (0.248, -0.363), (0.238, -0.352), (0.180, -0.306)], "iron", 0.003, 72)
    with layer("lamp"):
        F.lathe([(0.242, -0.355), (0.180, -0.310), (0.080, -0.280), (0.080, -0.270), (0.180, -0.300), (0.244, -0.349)], "inside", 0, 72)
    with layer("glass"):
        F.ball((0, 0, -0.334), (0.128, 0.128, 0.092), "bulb")
    with layer("dull"):
        F.ball((0, 0, -0.334), (0.128, 0.128, 0.092), "dull")
    with layer("cage"):
        for i in range(5):
            a = i * math.pi / 5
            F.pipe([(math.sin(a) * 0.134 * math.cos(b), -math.cos(a) * 0.134 * math.cos(b), -0.336 - 0.096 * math.sin(b)) for b in (k * math.pi / 14 for k in range(15))], 0.0062, "rivet", 0, 8)
        for b in (0.15, 0.62, 1.1):
            r, z = 0.134 * math.cos(b), -0.336 - 0.096 * math.sin(b)
            F.lathe([(r + 0.006 * math.cos(k), z + 0.006 * math.sin(k)) for k in (j * math.tau / 8 for j in range(8))], "rivet", 0, 48)


def breaker(joint):
    """The lever that it holds down."""
    foot = joint + Vector((0, -0.24, 0))
    foot.z = 0
    F.slab(F.cut(0.34, 0.34, 0.03, (0, foot.y)), 0, 0.035, "iron", 0.006, "Z")
    for x in (-0.13, 0.13):
        for y in (-0.13, 0.13):
            F.rivet((x, foot.y + y, 0.035), (0, 0, 1), 0.018)
    for x in (-0.055, 0.055):
        F.slab([(foot.y - 0.10, 0.03), (foot.y - 0.045, 0.27), (foot.y + 0.045, 0.27), (foot.y + 0.10, 0.03)], x - 0.018, x + 0.018, "steel", 0.008)
    F.disc((0, foot.y, 0.23), (1, 0, 0), 0.058, 0.20, "copper", 0.01)
    F.pipe([(0, foot.y, 0.23), (0, foot.y + 0.52, 0.43)], 0.034, corner=0)


def build(pose):
    with layer("body"):
        body()
    with layer("arm"):
        joint, _ = arch(pose)
        if pose == "lever":
            breaker(joint)
