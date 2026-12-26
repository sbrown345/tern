"""The machine in The Drain's shaft: real geometry, nine times as tall as the eye, that stands over the pool with a leg at each corner.

Its middle is on the ground at 0, 0, and it looks west.
"""
import math

import numpy as np

from mesh import Mesh, normal

AT = (9.5, 8.5)
BODY_FOOT, BODY_TOP = 3.0, 3.95
HEAD, CLAW = (-1.62, 0, 2.12), (-0.25, 0, 1.30)
LEGS = [(sx, sy) for sx in (-1, 1) for sy in (-1, 1)]


class Builder:
    def __init__(self):
        self.mesh = Mesh((0, 0, 0))

    def face(self, points, paint, inside, bolted=None):
        """`inside` is any place behind it. Its corners go round from the bottom left as it is seen, if its first two are low."""
        points = [(x + AT[0], y + AT[1], z) for x, y, z in points]
        out = np.mean(points, 0) - np.array([inside[0] + AT[0], inside[1] + AT[1], inside[2]])
        n = self.mesh.face(points if normal(points) @ out > 0 else [points[k] for k in (1, 0, 3, 2)] if len(points) == 4 else points[::-1], paint)
        self.mesh.faces[n]["bolted"] = bolted
        return n

    def hull(self, rings, paint, foot=None, top=None, bolted=None):
        """Rings of as many corners each, from low to high, with flat sides between them. A paint for an end closes it."""
        inside = np.mean([np.mean(r, 0) for r in rings], 0)
        for low, high in zip(rings, rings[1:]):
            middle = np.mean([*low, *high], 0)
            for i in range(len(low)):
                j = (i + 1) % len(low)
                self.face([low[i], low[j], high[j], high[i]], paint, middle, bolted)
        for ring, end in ((rings[0], foot), (rings[-1], top)):
            if end:
                self.face(ring, end, inside)

    def limb(self, stops, paint, bolted, foot=None, top=None):
        """Square across, through x, y, z and half its width at each stop, with a picture from art/cast/limbs.py on each side."""
        self.hull([[(x + a * w, y + b * w, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x, y, z, w in stops], paint, foot, top, bolted)

    def along(self, a, b, wa, wb, paint, end=None, sides=4):
        """A bar from one place to another, whichever way that is."""
        a, b = np.array(a, float), np.array(b, float)
        way = (b - a) / np.linalg.norm(b - a)
        side = np.cross(way, (0, 0, 1) if abs(way[2]) < 0.9 else (0, 1, 0))
        side /= np.linalg.norm(side)
        up = np.cross(side, way)
        ring = lambda at, w: [tuple(at + w * math.sqrt(2) * (math.cos(t) * side + math.sin(t) * up)) for t in (math.tau * (i + 0.5) / sides for i in range(sides))]
        self.hull([ring(a, wa), ring(b, wb)], paint, None, end)


def giant():
    b = Builder()
    for sx, sy in LEGS:
        # Its parts share their upright lines, as turning those is most of what a leg costs.
        foot, hip = (sx * 1.24, sy * 1.24), (sx * 0.98, sy * 0.92)
        b.limb([(*foot, 0.0, 0.25), (*foot, 0.22, 0.25)], "dark", "foot", top="dark")
        b.limb([(*foot, 0.22, 0.15), (*foot, 1.50, 0.15)], "iron", "shin")
        b.limb([(*foot, 1.50, 0.25), (*foot, 1.95, 0.25)], "gunmetal", "knee", top="dark")
        b.limb([(*foot, 1.95, 0.15), (*hip, BODY_FOOT + 0.1, 0.24)], "iron", "thigh")
        b.mesh.part += 1
    deck = lambda x, y, z: [(-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    b.hull([deck(1.05, 0.95, BODY_FOOT), deck(1.38, 1.2, BODY_FOOT + 0.3), deck(1.38, 1.2, BODY_TOP - 0.2), deck(1.1, 1.0, BODY_TOP)], "enamel", foot="gunmetal")
    b.mesh.part += 1
    b.along((-1.1, 0, BODY_FOOT + 0.1), (HEAD[0], 0, HEAD[2] + 0.45), 0.14, 0.11, "gunmetal")
    b.mesh.part += 1
    b.along((0, 0, BODY_FOOT + 0.05), (CLAW[0], 0, CLAW[2] + 0.44), 0.15, 0.13, "gunmetal")
    b.mesh.plain = {*range(len(b.mesh.faces))}
    # Where the pictures of the head and the claw are, for what covers what.
    for n, ((x, y, z), r, low, high) in enumerate(((HEAD, 0.36, -0.33, 0.45), (CLAW, 0.45, -0.5, 0.45))):
        b.mesh.part += 1
        first = len(b.mesh.faces)
        b.hull([[(x + r * k * math.cos(t), y + r * k * math.sin(t), z + h) for t in (math.tau * i / 8 for i in range(8))] for h, k in ((low, 0.45), (0, 1), (high, 0.5))], "steel", "steel", "steel")
        b.mesh.pictured[first] = n
        b.mesh.plain.add(first)
    return b.mesh
