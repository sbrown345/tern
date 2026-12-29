"""Star Deck's walls. All have the same foot and the same beam and pipes on top, so any two join in a straight line."""
import math

from mathutils import Matrix

import plan as K
from shop import ball, bolt, box, caged_lamp, collar, disc, gather, link, pipe, plate, ramped, ring, screw, slab

LONG = K.LONG


def foot(wide=1.0):
    """A kick plate that leans back, in pieces of one square."""
    box(0, wide, 0, 0.045, 0.0, 0.13, "dark", 0.006)
    many = round(wide)
    for i in range(many):
        x0, x1 = i * wide / many, (i + 1) * wide / many
        ramped(x0 + 0.004, x1 - 0.004, 0.05, 0.34, 0.006, 0.055, 0.13, "iron", 0.008)
        o = plate(x0 + 0.09, x1 - 0.09, 0.10, 0.29, 0.0, 0.03, "dark", 0.035, 0.006)
        o.matrix_world = Matrix.Translation((0, 0.012, 0)) @ Matrix.Shear("XZ", 4, (0, 0)) @ Matrix([[1, 0, 0, 0], [0, 1, 0.17, 0], [0, 0, 1, 0], [0, 0, 0, 1]])
        for x in (x0 + 0.05, x1 - 0.05):
            for z in (0.09, 0.30):
                bolt(x, z, 0.013, 0.004 + z * 0.17)


def crown(wide=1.0):
    """The beam under the ceiling and the two pipes that run round the whole room."""
    box(0, wide, 2.36, 2.5, 0.0, 0.13, "iron", 0.010)
    box(0, wide, 2.33, 2.365, -0.012, 0.13, "dark", 0.006)
    box(0, wide, 2.02, 2.33, 0.095, 0.13, "dark", 0)
    pipe([(-0.02, 0.045, 2.235), (wide + 0.02, 0.045, 2.235)], 0.048)
    pipe([(-0.02, 0.058, 2.125), (wide + 0.02, 0.058, 2.125)], 0.030)
    many = round(wide)
    for i in range(many):
        x = (i + 0.5) * wide / many
        box(x - 0.045, x + 0.045, 2.065, 2.33, 0.0, 0.10, "iron", 0.012)
        for z in (2.09, 2.30):
            bolt(x, z, 0.013, -0.002)
        collar((x + 0.32, 0.045, 2.235), (1, 0, 0), 0.057, 0.05)
        for a in (0.12, 0.38, 0.62, 0.88):
            bolt((i + a) * wide / many, 2.43, 0.014)


def back(wide=1.0, z0=0.0, z1=K.ROOF):
    box(-0.0, wide, z0, z1, 0.125, 0.14, "black", 0)


def panel(x0, x1, z0, z1, cut=0.05, name="ivory", depth=0.030):
    plate(x0 + 0.009, x1 - 0.009, z0 + 0.009, z1 - 0.009, depth, 0.125, name, cut, 0.013)
    inset = 0.055
    for i, (x, z) in enumerate(((x0 + inset + 0.012, z0 + inset), (x1 - inset - 0.012, z0 + inset), (x0 + inset + 0.012, z1 - inset), (x1 - inset - 0.012, z1 - inset))):
        screw(x, z, 0.017, depth, 0.5 + i * 1.1)


def plain():
    back()
    foot()
    box(0, 1, 0.34, 2.03, 0.075, 0.13, "dark", 0)
    panel(0.0, 0.5, 0.36, 1.27)
    panel(0.5, 1.0, 0.36, 1.27)
    panel(0.0, 1.0, 1.27, 2.02)
    crown()


def ribbed():
    """A post with a lamp on it, between dark plates."""
    back()
    foot()
    box(0, 1, 0.34, 2.03, 0.085, 0.13, "dark", 0.004)
    for x0, x1 in ((0.0, 0.25), (0.75, 1.0)):
        panel(x0, x1, 0.36, 1.27, 0.035)
        panel(x0, x1, 1.27, 2.02, 0.035)
    slab([(0.27, 0.0), (0.73, 0.0), (0.70, 0.40), (0.70, 2.03), (0.73, 2.36), (0.27, 2.36), (0.30, 2.03), (0.30, 0.40)], 0.02, 0.13, "iron", 0.016)
    for z0, z1 in ((0.10, 0.62), (0.68, 1.22)):
        plate(0.365, 0.635, z0, z1, 0.004, 0.05, "dark", 0.045, 0.012)
        for z in (z0 + 0.06, z1 - 0.06):
            for x in (0.415, 0.585):
                bolt(x, z, 0.017, 0.004)
    plate(0.335, 0.665, 1.28, 2.0, 0.008, 0.05, "iron", 0.06, 0.014)
    disc(0.5, 1.64, 0.150, -0.004, 0.05, "brass", 0.010)
    lamp = gather("walllamp", caged_lamp, 0.115)
    link(lamp, Matrix.Translation((0.5, 0.012, 1.64)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
    for x in (0.39, 0.61):
        for z in (1.35, 1.93):
            bolt(x, z, 0.015, 0.008)
    pipe([(0.5, 0.0, 1.80), (0.5, 0.0, 2.10)], 0.014)
    crown()


def valve(x, z, depth, r=0.085):
    ring(x, z, r, 0.013, depth, "ivory")
    for i in range(4):
        a = i * math.pi / 2 + 0.4
        pipe([(x, depth, z), (x + math.cos(a) * r, depth, z + math.sin(a) * r)], 0.009, "ivory")
    disc(x, z, 0.022, depth - 0.014, depth + 0.05, "steel", 0.004)


def pipes():
    """Copper in a dark recess, clamped, with a valve and a gauge."""
    back()
    foot()
    for x0, x1 in ((0, 0.055), (0.945, 1)):
        box(x0, x1, 0.34, 2.03, 0.02, 0.13, "iron", 0.010)
    for z in (0.34, 1.13, 1.95):
        box(0.05, 0.95, z, z + 0.075, 0.03, 0.13, "iron", 0.010)
    box(0.05, 0.95, 0.41, 1.95, 0.115, 0.13, "dark", 0)
    for x, r in ((0.17, 0.058), (0.345, 0.058), (0.52, 0.040)):
        pipe([(x, 0.052, 0.30), (x, 0.052, 2.18)], r)
        for z in (0.62, 1.52):
            collar((x, 0.052, z), (0, 0, 1), r + 0.010, 0.06)
    pipe([(0.72, 0.055, 0.30), (0.72, 0.055, 0.86), (0.72, 0.055, 1.50), (0.86, 0.055, 1.50), (0.86, 0.055, 2.18)], 0.040)
    pipe([(0.52, 0.052, 0.92), (0.72, 0.052, 0.92)], 0.026)
    for z in (0.50, 1.30, 1.80):
        box(0.075, 0.60, z, z + 0.05, -0.002, 0.06, "iron", 0.008)
        for x in (0.258, 0.435, 0.585):
            bolt(x, z + 0.025, 0.012, -0.002)
    valve(0.80, 0.76, 0.0)
    disc(0.82, 1.27, 0.085, 0.0, 0.10, "brass", 0.008)
    disc(0.82, 1.27, 0.068, -0.003, 0.02, "ivory", 0)
    for i in range(7):
        a = math.radians(-120 + i * 40)
        o = box(-0.003, 0.003, 0.044, 0.060, -0.005, 0.0, "black", 0)
        o.matrix_world = Matrix.Translation((0.82, 0, 1.27)) @ Matrix.Rotation(a, 4, "Y")
    o = box(-0.004, 0.004, -0.012, 0.055, -0.007, -0.003, "copper", 0)
    o.matrix_world = Matrix.Translation((0.82, 0, 1.27)) @ Matrix.Rotation(0.7, 4, "Y")
    crown()


def door():
    """The hatch of 0-look: eight sides in a heavy frame, with a green lamp over it."""
    back()
    foot()
    top = 1.62
    box(0, 1, 0.34, 2.03, 0.080, 0.13, "dark", 0)
    panel(0.0, 0.40, top + 0.02, 2.02, 0.04)
    panel(0.60, 1.0, top + 0.02, 2.02, 0.04)
    eight = lambda inset, cut: [(inset + cut, 0.03 + inset), (1 - inset - cut, 0.03 + inset), (1 - inset, 0.03 + inset + cut), (1 - inset, top - inset - cut), (1 - inset - cut, top - inset), (inset + cut, top - inset), (inset, top - inset - cut), (inset, 0.03 + inset + cut)]
    slab([(0.0, 0.0), (1.0, 0.0), (1.0, top - 0.17), (0.83, top + 0.01), (0.17, top + 0.01), (0.0, top - 0.17)], 0.0, 0.13, "iron", 0.014)
    slab(eight(0.075, 0.17), -0.010, 0.06, "steel", 0.012)
    slab(eight(0.10, 0.165), -0.0115, 0.02, "black", 0)
    slab(eight(0.115, 0.16), -0.016, 0.05, "dark", 0.014)
    plate(0.35, 0.65, 0.50, 1.20, -0.032, 0.02, "iron", 0.05, 0.012)
    plate(0.40, 0.60, 0.58, 1.12, -0.040, 0.02, "dark", 0.035, 0.010)
    for x0, x1 in ((0.17, 0.325), (0.675, 0.83)):
        plate(x0, x1, 0.62, 1.08, -0.028, 0.02, "iron", 0.035, 0.010)
    for turn, z in ((1, 0.345), (-1, 1.32)):
        slab([(0.24, z - turn * 0.10), (0.76, z - turn * 0.10), (0.66, z + turn * 0.08), (0.34, z + turn * 0.08)], -0.028, 0.02, "iron", 0.010)
        for s in (0, 1):
            m = lambda x: 1 - x if s else x
            slab([(m(0.165), z - turn * 0.03), (m(0.215), z - turn * 0.09), (m(0.33), z + turn * 0.13), (m(0.29), z + turn * 0.17), (m(0.165), z + turn * 0.17)], -0.024, 0.02, "iron", 0.008)
    for z in (0.44, 1.18):
        box(0.035, 0.225, z, z + 0.085, -0.045, 0.02, "steel", 0.012)
        for x in (0.065, 0.19):
            bolt(x, z + 0.042, 0.014, -0.045)
    box(0.735, 0.865, 0.78, 0.93, -0.050, 0.0, "ivory", 0.012)
    box(0.775, 0.825, 0.81, 0.90, -0.066, 0.0, "copper", 0.010)
    for x in (0.035, 0.965):
        for z in (0.12, 0.40, 0.80, 1.20):
            bolt(x, z, 0.016, 0.0)
    plate(0.405, 0.595, top + 0.055, 1.99, 0.0, 0.10, "iron", 0.04, 0.012)
    disc(0.5, 1.835, 0.078, -0.014, 0.05, "steel", 0.008)
    ball((0.5, -0.012, 1.835), (0.056, 0.036, 0.056), "green")
    crown()


def terrace(x0, x1):
    """The steps that people sit on under the window, up to its sill."""
    wide = x1 - x0
    box(x0, x1, 0.44, K.SILL, 0.20, 0.3, "black", 0)
    for z0, z1, near in ((0.0, 0.235, 0.0), (0.235, 0.46, 0.085)):
        box(x0, x1, z0, z1 - 0.032, near + 0.014, 0.3, "dark", 0.004)
        box(x0, x1, z1 - 0.032, z1, near + 0.006, 0.3, "iron", 0.006)
        pipe([(x0 - 0.02, near + 0.014, z1 - 0.013), (x1 + 0.02, near + 0.014, z1 - 0.013)], 0.0145)
        for i in range(2):
            plate(x0 + (i + 0.04) * wide / 2, x0 + (i + 0.96) * wide / 2, z0 + 0.040, z1 - 0.052, near + 0.006, near + 0.05, "iron", 0.02, 0.006)
    for i in range(2):
        a, b = x0 + i * wide / 2, x0 + (i + 1) * wide / 2
        plate(a + 0.008, b - 0.008, 0.468, 0.645, 0.150, 0.3, "ivory", 0.03, 0.010)
        for x in (a + 0.055, b - 0.055):
            screw(x, 0.556, 0.015, 0.150)


def sill():
    terrace(0, LONG)
    box(0, LONG, 0.645, 0.690, 0.135, 0.3, "iron", 0.008)
    box(0, LONG, 0.690, K.SILL, 0.120, 0.3, "steel", 0.007)


def housing(x0, x1):
    """What the shutter rolls up into."""
    box(x0, x1, K.HEAD, K.HEAD + 0.032, 0.110, 0.3, "steel", 0.007)
    for i in range(3):
        z = K.HEAD + 0.036 + i * 0.062
        ramped(x0, x1, z, z + 0.058, 0.085 - i * 0.022, 0.098 - i * 0.022, 0.3, "dark", 0.006)
    box(x0, x1, 2.32, 2.5, 0.0, 0.3, "iron", 0.010)
    pipe([(x0 - 0.02, 0.0, 2.345), (x1 + 0.02, 0.0, 2.345)], 0.030)
    for i in range(4):
        bolt(x0 + (i + 0.5) * (x1 - x0) / 4, 2.44, 0.015)


def head():
    housing(0, LONG)
    x = LONG / 2
    slab([(x - 0.09, 2.5), (x + 0.09, 2.5), (x + 0.09, 2.26), (x + 0.06, 2.12), (x - 0.06, 2.12), (x - 0.09, 2.26)], -0.03, 0.12, "iron", 0.014)
    for z in (2.17, 2.42):
        bolt(x, z, 0.022, -0.03)


def jambl():
    """The window's left end, where its frame leans in and the wall begins."""
    jamb(lambda x: x)


def jambr():
    jamb(lambda x: LONG - x)


def jamb(m):
    span = lambda a, b: sorted((m(a), m(b)))
    hole = [(LONG, K.SILL), (0.70, K.SILL), (0.60, 0.80), (0.36, 1.72), (0.38, 1.86), (0.56, 2.05), (0.66, K.HEAD), (LONG, K.HEAD)]
    grown = [(LONG, K.SILL - 0.03), (0.665, K.SILL - 0.03), (0.545, 0.765), (0.29, 1.72), (0.315, 1.90), (0.525, 2.115), (0.65, K.HEAD + 0.03), (LONG, K.HEAD + 0.03)]
    outer = [(LONG, K.SILL - 0.06), (0.63, K.SILL - 0.06), (0.48, 0.73), (0.20, 1.71), (0.235, 1.95), (0.49, 2.19), (0.63, K.HEAD + 0.06), (LONG, K.HEAD + 0.06)]
    for ring_out, ring_in, near, name in ((grown, hole, 0.12, "steel"), (outer, grown, 0.07, "iron")):
        for i in range(len(hole) - 1):
            slab([(m(x), z) for x, z in (ring_out[i], ring_out[i + 1], ring_in[i + 1], ring_in[i])], near, 0.3, name, 0.004)
    slab([(m(x), z) for x, z in [(0.0, 0.0), (0.63, 0.0), (0.63, K.SILL - 0.05), (0.48, 0.74), (0.20, 1.72), (0.235, 1.96), (0.49, 2.2), (0.63, 2.3), (0.0, 2.3)]], 0.09, 0.3, "dark", 0.004)
    a, b = span(0.0, 0.62)
    box(a, b, 0, 0.045, 0.0, 0.13, "dark", 0.006)
    ramped(a, b, 0.05, 0.34, 0.006, 0.055, 0.13, "iron", 0.008)
    for x in (0.07, 0.52):
        for z in (0.09, 0.30):
            bolt(m(x), z, 0.013, 0.004 + z * 0.17)
    slab([(m(x), z) for x, z in [(0.06, 0.37), (0.55, 0.37), (0.55, 0.63), (0.42, 0.78), (0.31, 1.18), (0.03, 1.18), (0.03, 0.40)]], 0.030, 0.2, "ivory", 0.012)
    slab([(m(x), z) for x, z in [(0.03, 1.21), (0.30, 1.21), (0.17, 1.70), (0.20, 2.0), (0.06, 2.0), (0.03, 1.97)]], 0.030, 0.2, "ivory", 0.012)
    for x, z in ((0.10, 0.43), (0.49, 0.43), (0.10, 1.12), (0.09, 1.27), (0.24, 1.27), (0.09, 1.94)):
        screw(m(x), z, 0.017, 0.030)
    a, b = span(0.0, 0.66)
    pipe([(m(-0.02), 0.045, 2.235), (m(0.16), 0.045, 2.235), (m(0.42), 0.0, 2.345), (m(0.68), 0.0, 2.345)], 0.040, bend=0.12)
    pipe([(m(-0.02), 0.058, 2.125), (m(0.13), 0.058, 2.125), (m(0.13), 0.058, 2.0)], 0.028, bend=0.07)
    a, b = span(0.0, 0.66)
    box(a, b, 2.36, 2.5, 0.0, 0.13, "iron", 0.010)
    slab([(m(x), z) for x, z in [(0.30, 2.0), (0.63, 2.10), (0.90, 2.13), (0.90, 2.4), (0.0, 2.4), (0.0, 2.02)]], 0.13, 0.3, "dark", 0)
    a, b = span(0.66, LONG)
    housing(a, b)
    a, b = span(0.63, LONG)
    terrace(a, b)
    box(a, b, 0.645, 0.69, 0.135, 0.3, "iron", 0.008)


def shutter():
    """The window's shutter, let down."""
    many = 9
    step = (K.HEAD - K.SILL) / many
    for i in range(many):
        z = K.SILL + i * step
        ramped(0, LONG, z + 0.004, z + step - 0.012, 0.085, 0.125, 0.3, "iron", 0.010)
        box(0, LONG, z + step - 0.014, z + step + 0.004, 0.125, 0.3, "black", 0)
    for x in (0.30, LONG - 0.30):
        box(x - 0.035, x + 0.035, K.SILL, K.HEAD, 0.060, 0.2, "dark", 0.010)
        for i in range(5):
            bolt(x, K.SILL + 0.12 + i * 0.285, 0.015, 0.060)
    box(0.55, LONG - 0.55, K.SILL + 0.045, K.SILL + 0.125, 0.045, 0.2, "copper", 0.014)


def ledge():
    """The side of the gallery."""
    box(0, 1, 0, 1, 0.115, 0.14, "black", 0)
    box(0, 1, 0, 0.24, 0.0, 0.13, "dark", 0.010)
    plate(0.05, 0.95, 0.05, 0.195, -0.004, 0.05, "iron", 0.03, 0.008)
    panel(0.0, 0.5, 0.25, 0.86, 0.045)
    panel(0.5, 1.0, 0.25, 0.86, 0.045)
    box(0, 1, 0.865, 1.0, 0.0, 0.13, "iron", 0.010)
    pipe([(-0.02, -0.002, 0.965), (1.02, -0.002, 0.965)], 0.018)
    for i in range(4):
        bolt(0.125 + i * 0.25, 0.905, 0.013)


def railing():
    """Copper on posts, as high as a hand when one stands on the gallery."""
    for z, r in ((0.40, 0.021), (0.21, 0.013)):
        pipe([(-0.0, 0.05, z), (1.0, 0.05, z)], r)
    for x in (0.25, 0.75):
        pipe([(x, 0.05, 0.0), (x, 0.05, 0.40)], 0.016)
        collar((x, 0.05, 0.02), (0, 0, 1), 0.032, 0.03, "iron")
        collar((x, 0.05, 0.21), (0, 0, 1), 0.024, 0.04)


PARTS = {f.__name__: f for f in (plain, ribbed, pipes, door, sill, head, jambl, jambr, shutter, ledge, railing)}
