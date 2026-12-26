"""Things that are real geometry: flat faces the watch projects itself, with their light baked in.

A mesh costs no picture memory. For every half square it can be seen from, what the watch needs is worked out here: which faces show, and in which order to paint them. So the watch never sorts or tests one.
"""
import json
import math
from multiprocessing import Pool

import numpy as np

import plan as K

EYE = K.EYE
FOCAL = 233
# A face that covers fewer pixels of the watch than this is left out, and one that is far off needs more.
LEAST = 48
LEAST_TALL = 260
RASTER = 220
WIDE = 18
METAL = {"steel": (.50, .53, .58), "dark": (.17, .18, .21), "gunmetal": (.29, .31, .36), "iron": (.33, .31, .29), "copper": (.80, .44, .22), "enamel": (.84, .81, .72), "board": (.24, .29, .33), "red": (.74, .20, .14), "amber": (.95, .70, .28), "blue": (.30, .45, .62), "rubber": (.10, .10, .12), "pale": (.93, .92, .86), "green": (.30, .62, .45)}
GLOWS = {"lens": (1.0, .87, .50)}


class Mesh:
    def __init__(self, lamp):
        self.faces = []
        self.lamp = np.array(lamp, float)
        self.solids = []
        # The faces that are left of it in its stand-in.
        self.plain = set()
        # What the next faces belong to, which the watch skips as a whole if it is out of view, and those of a part that is drawn as a picture instead: which one, by the first of its faces.
        self.part = 0
        self.pictured = {}

    def face(self, points, paint, over=None, shade=1.0):
        """Seen from the side its corners run anticlockwise on. `over` is the face it is painted on."""
        self.faces.append(dict(part=self.part, points=[tuple(round(float(v), 4) for v in p) for p in points], paint=paint, over=over, shade=shade))
        return len(self.faces) - 1

    def box(self, x0, x1, y0, y1, z0, z1, paint, top=None, front=None, skip=""):
        """Returns its faces by name. None shows its underside, as the eye is above."""
        self.solids.append((x0, x1, y0, y1, z0, z1))
        sides = dict(
            back=[(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], front=[(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)],
            west=[(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], east=[(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)],
            top=[(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)])
        return {n: self.face(p, {"top": top, "front": front}.get(n) or paint) for n, p in sides.items() if n not in skip.split()}

    def round_(self, x, y, r, z0, z1, paint, top=None, sides=8, r1=None):
        r1 = r if r1 is None else r1
        self.solids.append((x - r * .8, x + r * .8, y - r * .8, y + r * .8, z0, z1))
        ring = lambda rr, z: [(x + rr * math.cos(math.tau * (i + .5) / sides), y + rr * math.sin(math.tau * (i + .5) / sides), z) for i in range(sides)]
        low, high = ring(r, z0), ring(r1, z1)
        for i in range(sides):
            j = (i + 1) % sides
            self.face([low[i], low[j], high[j], high[i]], paint)
        return self.face(high, top or paint)

    def picture(self, over, y, x0, x1, z0, z1, name):
        """One of `pictures` on a face that looks north, from its bottom left corner as it is seen."""
        return self.face([(x1, y, z0), (x0, y, z0), (x0, y, z1), (x1, y, z1)], name, over)


def slab(x0, x1, z0, z1):
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def bar(x0, z0, x1, z1, wide):
    """A thick line."""
    long = math.hypot(x1 - x0, z1 - z0)
    nx, nz = -(z1 - z0) / long * wide / 2, (x1 - x0) / long * wide / 2
    return [(x0 + nx, z0 + nz), (x1 + nx, z1 + nz), (x1 - nx, z1 - nz), (x0 - nx, z0 - nz)]


def bench():
    """The night mechanic's workbench, against the south wall of square 2, 1, with their tools on the wall."""
    m = Mesh((2.5, 2.3, 1.4))
    board = m.box(2.28, 2.97, 1.0, 1.03, .54, 1.10, "copper", skip="back")["front"]
    for i in (0, 1):
        m.picture(board, 1.03, 2.30 + .325 * i, 2.625 + .325 * i, .56, 1.08, f"tools{1 - i}")
    box = m.box(2.06, 2.20, 1.0, 1.05, .62, .82, "enamel", skip="back")["front"]
    m.picture(box, 1.05, 2.06, 2.20, .62, .82, "switch")
    m.box(2.115, 2.145, 1.0, 1.03, .82, 1.5, "copper", skip="back top")

    drawers = m.box(2.05, 2.35, 1.02, 1.38, 0, .37, "gunmetal", skip="back top")["front"]
    m.picture(drawers, 1.38, 2.05, 2.35, 0, .37, "drawers")
    m.box(2.90, 2.95, 1.02, 1.38, 0, .37, "gunmetal", skip="back top")
    m.box(2.35, 2.90, 1.01, 1.02, .10, .37, "gunmetal", skip="back top west east")
    loose = [len(m.faces)]
    chest = m.box(2.42, 2.64, 1.13, 1.33, 0, .16, "copper", skip="back")["front"]
    m.picture(chest, 1.33, 2.42, 2.64, 0, .16, "chest")
    m.box(2.72, 2.83, 1.13, 1.33, 0, .22, "enamel", top="copper", skip="back")
    loose.append(len(m.faces))
    m.solids.append((2.03, 2.97, 1.02, 1.41, .37, .41))
    # Its top is in two, so that the desk lamp's light is only on one side.
    for x0, x1 in ((2.03, 2.45), (2.45, 2.97)):
        m.face([(x0, 1.02, .41), (x1, 1.02, .41), (x1, 1.41, .41), (x0, 1.41, .41)], "steel")
    m.face([(2.97, 1.41, .37), (2.03, 1.41, .37), (2.03, 1.41, .41), (2.97, 1.41, .41)], "copper", shade=1.1)
    m.face([(2.03, 1.41, .37), (2.03, 1.02, .37), (2.03, 1.02, .41), (2.03, 1.41, .41)], "copper")
    m.face([(2.97, 1.02, .37), (2.97, 1.41, .37), (2.97, 1.41, .41), (2.97, 1.02, .41)], "copper")
    m.face([(2.45, 1.17, .411), (2.70, 1.17, .411), (2.70, 1.385, .411), (2.45, 1.385, .411)], "rubber", over="top")
    loose.append(len(m.faces))
    vice(m, 2.80, 2.90)
    m.box(2.10, 2.18, 1.09, 1.17, .41, .43, "dark", skip="back")
    m.box(2.133, 2.147, 1.123, 1.137, .43, .60, "copper", skip="back top")
    shade(m, (2.155, 1.19, .60))
    small = {"rubber", "blue", "dark", "lens"}
    m.plain = {i for i, f in enumerate(m.faces) if i < loose[0] or loose[1] <= i < loose[2] and f["paint"] not in small}
    return m


def vice(m, x0, x1):
    """One outline between its two sides: the slide, and the jaw at the bench's edge."""
    outline = [(1.22, .41), (1.22, .455), (1.31, .455), (1.31, .53), (1.39, .53), (1.39, .41)]
    m.solids.append((x0, x1, 1.23, 1.39, .41, .455))
    m.face([(x0, y, z) for y, z in outline][::-1], "blue")
    m.face([(x1, y, z) for y, z in outline], "blue")
    for (ya, za), (yb, zb) in zip(outline[1:-1], outline[2:]):
        m.face([(x1, ya, za), (x0, ya, za), (x0, yb, zb), (x1, yb, zb)], "blue")


# How many of a picture's pixels are a square long.
FINE = 160


def pictures():
    """What is flat on a face, seen from the front, by name. Drawn large and then made small."""
    from PIL import Image, ImageDraw
    big = 6
    colour = lambda name, k=1.0: tuple(min(255, round(255 * min(1, v * k) ** .85)) for v in METAL[name])

    def sheet(wide, high, ground):
        image = Image.new("RGB", (round(wide * FINE * big), round(high * FINE * big)), ground)
        draw = ImageDraw.Draw(image)
        at = lambda x, z: (x * FINE * big, (high - z) * FINE * big)
        poly = lambda points, c: draw.polygon([at(*q) for q in points], c)
        rect = lambda x0, x1, z0, z1, c: draw.rectangle([*at(x0, z1), *at(x1, z0)], c)
        disc = lambda x, z, r, c: draw.ellipse([*at(x - r, z + r), *at(x + r, z - r)], c)
        done = lambda: image.resize((round(wide * FINE), round(high * FINE)), Image.LANCZOS)
        return poly, rect, disc, done

    # Everything has its shadow down to the right.
    poly, rect, disc, done = sheet(.65, .52, colour("board", .62))
    for x in range(1, 22):
        for z in range(1, 18):
            disc(x * .03, z * .03, .0035, colour("board", .36))
    rect(0, .65, .505, .52, colour("board", .35))
    for dx, dz, dark in ((.008, -.010, True), (0, 0, False)):
        def on(points, name, k=.9):
            poly([(x + dx, z + dz) for x, z in points], colour("board", .30) if dark else colour(name, k))
        # A pair of cutters, a driver, a hammer and a spanner.
        on(bar(.045, .10, .072, .30, .024), "amber")
        on(bar(.103, .10, .076, .30, .024), "amber", .75)
        on([(.054, .29), (.058, .37), (.074, .41), (.090, .37), (.094, .29)], "steel")
        on([(.073, .29), (.073, .40), (.076, .40), (.076, .29)], "dark")
        on(bar(.165, .24, .165, .42, .012), "steel", 1.2)
        on(slab(.147, .183, .10, .25), "red")
        on(slab(.154, .160, .11, .24), "red", 1.4)
        on(bar(.262, .07, .262, .36, .024), "copper")
        on(slab(.256, .260, .08, .34), "copper", 1.3)
        on([(.205, .345), (.205, .40), (.235, .412), (.292, .412), (.312, .395), (.312, .36), (.292, .345)], "steel")
        on([(.205, .39), (.235, .412), (.292, .412), (.312, .395), (.292, .398), (.235, .398)], "steel", 1.35)
        on(bar(.372, .10, .372, .36, .028), "steel", .85)
        on([(.338, .36), (.334, .43), (.356, .45), (.356, .40), (.388, .40), (.388, .45), (.410, .43), (.406, .36), (.386, .335), (.358, .335)], "steel", 1.1)
        # A picture of the two mechanics, night and day, pinned up.
        on(slab(.455, .615, .27, .44), "pale", .95)
        on(slab(.445, .625, .08, .22), "amber", .65)
    rect(.467, .603, .295, .428, colour("blue", .55))
    for x, suit in ((.508, "enamel"), (.560, "copper")):
        rect(x - .024, x + .024, .295, .350, colour(suit, .8))
        disc(x, .372, .025, colour("pale"))
        rect(x - .017, x + .017, .364, .380, colour("dark"))
    disc(.535, .438, .007, colour("red", 1.2))
    # The nights so far, in fives.
    for k in range(3):
        for j in range(4):
            rect(.463 + k * .054 + j * .009, .467 + k * .054 + j * .009, .12, .18, colour("dark"))
        poly(bar(.458 + k * .054, .125, .496 + k * .054, .175, .005), colour("dark"))
    out = {f"tools{i}": done().crop((52 * i, 0, 52 * i + 52, 83)) for i in (0, 1)}

    poly, rect, disc, done = sheet(.30, .36, colour("gunmetal", .42))
    for z0, z1 in ((.012, .135), (.147, .245), (.257, .345)):
        rect(.018, .282, z0, z1, colour("enamel", .62))
        rect(.018, .282, z1 - .008, z1, colour("enamel", .85))
        rect(.018, .282, z0, z0 + .006, colour("enamel", .35))
        rect(.09, .21, z1 - .052, z1 - .026, colour("dark", .5))
        rect(.09, .21, z1 - .042, z1 - .024, colour("copper", .9))
        rect(.09, .21, z1 - .029, z1 - .024, colour("copper", 1.3))
        for x in (.032, .268):
            disc(x, (z0 + z1) / 2, .006, colour("gunmetal", .7))
    rect(.125, .175, .035, .062, colour("pale", .8))
    out["drawers"] = done()

    poly, rect, disc, done = sheet(.22, .16, colour("copper", .52))
    rect(0, .22, .104, .112, colour("dark", .5))
    rect(0, .22, .15, .16, colour("copper", .85))
    for x in (.03, .19):
        rect(x - .012, x + .012, 0, .16, colour("copper", .36))
        for z in (.02, .08, .135):
            disc(x, z, .005, colour("copper", 1.0))
    rect(.088, .132, .082, .13, colour("steel", .75))
    rect(.102, .118, .09, .106, colour("dark"))
    out["chest"] = done()

    poly, rect, disc, done = sheet(.14, .20, colour("enamel", .8))
    rect(.018, .122, .075, .182, colour("enamel", .5))
    rect(.028, .112, .085, .172, colour("dark"))
    rect(.056, .084, .095, .162, colour("red", 1.2))
    rect(.056, .084, .14, .162, colour("red", 1.7))
    for i in range(6):
        poly([(.02 + i * .018, .03), (.029 + i * .018, .03), (.038 + i * .018, .055), (.029 + i * .018, .055)], colour("amber" if i % 2 else "dark"))
    out["switch"] = done()
    return out


# How many pixels wide a side has to be on the watch before what is bolted to it shows: what is dark on dark only close up.
SHOWS_FROM = {"shin": 14, "thigh": 14, "knee": 20, "foot": 90}


def limbs():
    """What is bolted to the machine's legs, as art/cast/limbs.py renders it at twice the size."""
    from PIL import Image
    out = {}
    for path in sorted((K.APP / "art" / "cast" / "limbs").glob("*.png")):
        image = Image.open(path)
        out[path.stem] = image.resize((image.width // 2, image.height // 2), Image.LANCZOS)
    return out


def shade(m, at):
    """The lamp's head, whose open end looks down to the front and a little to the right."""
    way = np.array([.30, .62, -.42])
    way /= np.linalg.norm(way)
    side = np.cross(way, (0, 0, 1))
    side /= np.linalg.norm(side)
    up = np.cross(side, way)
    ring = lambda r, d, n=6: [tuple(np.array(at) + way * d + r * (math.cos(math.tau * i / n) * side + math.sin(math.tau * i / n) * up)) for i in range(n)]
    tip, rim = tuple(np.array(at) - way * .06), ring(.066, .05)
    facing = lambda pts, out: pts if np.dot(np.cross(np.subtract(pts[1], pts[0]), np.subtract(pts[2], pts[1])), out) > 0 else pts[::-1]
    for i in range(6):
        a, b = rim[i], rim[(i + 1) % 6]
        m.face(facing([tip, a, b], np.mean([a, b], axis=0) - np.array(at)), "copper")
    m.face(facing(rim, way), "lens")


def giant():
    import giant
    return giant.giant()


# What builds it, its level, the square it is in, the place that a viewer's heading is taken to, how far to each side of that shows in halves of a view, and whether the player's torch lights it, face by face as the watch draws it.
MESHES = {"bench": (bench, "Stores", (2, 1), (2.5, 1.2), None, False), "giant": (giant, "Drain", (9, 8), (9.5, 8.5), 2.2, True)}


def normal(points):
    p = np.array(points)
    n = sum(np.cross(p[i] - p[0], p[i + 1] - p[0]) for i in range(1, len(p) - 1))
    return n / np.linalg.norm(n)


def shadowed(at, lamp, solids):
    """How much of the way to the lamp is open, over a few places in it."""
    open_ = 0
    for dx, dy in ((0, 0), (.25, 0), (-.25, 0), (0, .25), (0, -.25)):
        way = lamp + (dx, dy, 0) - at
        for x0, x1, y0, y1, z0, z1 in solids:
            near, far = 0.0, 1.0
            for a, d, lo, hi in zip(at, way, (x0, y0, z0), (x1, y1, z1)):
                if abs(d) < 1e-9:
                    if not lo < a < hi:
                        near, far = 1.0, 0.0
                    continue
                t0, t1 = sorted(((lo - a) / d, (hi - a) / d))
                near, far = max(near, t0), min(far, t1)
            if far - near > 1e-4:
                break
        else:
            open_ += .2
    return open_


def light(m):
    """A colour for each face: the room's lamp with its shadows, some light from all round that is less low down, and the desk lamp's pool."""
    out = []
    for f in m.faces:
        if f["paint"] in GLOWS:
            out.append([round(255 * v) for v in GLOWS[f["paint"]]])
            continue
        if f["paint"] not in METAL:
            out.append([255, 255, 255])
            continue
        p, n = np.array(f["points"]), normal(f["points"])
        spots = [p.mean(0) * .4 + q * .6 + n * .004 for q in p] + [p.mean(0) + n * .004]
        lit = 0
        for at in spots:
            way = m.lamp - at
            lit += max(0, n @ way) / np.linalg.norm(way) * shadowed(at, m.lamp, m.solids) / len(spots)
        at = p.mean(0)
        room = .40 + .10 * n[2] + .10 * min(1, at[2] / .5)
        under = .8 if at[2] < .36 and at[1] < 1.34 and n[2] > -.5 else 1
        desk = np.array([2.22, 1.32, .55]) - at
        pool = 0 if at[2] > .56 else .75 * max(0, n @ desk) / np.linalg.norm(desk) * min(1, .035 / (desk @ desk))
        k = (room * under + .78 * lit) * f["shade"]
        out.append([min(255, round(255 * min(1, c * (k + pool * w)) ** .85)) for c, w in zip(METAL[f["paint"]], (1.0, .85, .55))])
    return out


def seen_from(job):
    """The faces that show from anywhere in a half square, far to near."""
    m, order_of, (hx, hy), aim, tall = job
    faces, before, area = m.faces, {}, {}
    for ox, oy in ((.06, .06), (.44, .06), (.06, .44), (.44, .44), (.25, .25)):
        ex, ey = hx / 2 + ox, hy / 2 + oy
        far = math.hypot(aim[0] - ex, aim[1] - ey)
        heading = math.atan2(aim[0] - ex, aim[1] - ey)
        # Close by, it is wider than one view.
        for turn in ((-1.6, -.8, 0, .8, 1.6) if tall and far < 2.2 else (-.9, 0, .9) if far < 1.4 else (0,)):
            s, c = math.sin(heading + turn), math.cos(heading + turn)
            reach = min(tall, 4.2 / far) if tall else 1.05 if far < 1.4 else min(1.0, .8 / far)
            layers = []
            for f in faces:
                depth = np.full((RASTER, RASTER), np.inf)
                p, n = np.array(f["points"]), normal(f["points"])
                if (np.array([ex, ey, EYE]) - p[0]) @ n > 1e-6:
                    cam = [((x - ex) * c - (y - ey) * s, (x - ex) * s + (y - ey) * c, z - EYE) for x, y, z in p]
                    cut = clip(cam, .05)
                    if len(cut) > 2:
                        fill(depth, [(x / z / reach, h / z / reach) for x, z, h in cut], (p[0] - (ex, ey, EYE)) @ n, n, s, c, reach)
                layers.append(depth)
            stack = np.array(layers)
            for first, _ in m.pictured.items():
                own = [i for i, f in enumerate(faces) if f["part"] == faces[first]["part"]]
                stack[first] = stack[own].min(0)
                stack[[i for i in own if i != first]] = np.inf
            # What is painted on a face lies over it at the same depth.
            for i, f in enumerate(faces):
                stack[i] -= order_of[i] * 2e-4
            top = stack.argmin(0)
            top[np.isinf(stack.min(0))] = -1
            scale = (2 * reach * FOCAL / RASTER) ** 2
            ids, many = np.unique(top[top >= 0], return_counts=True)
            for i, n in zip(ids, many):
                area[i] = max(area.get(i, 0), n * scale)
            ranked = np.argsort(-stack, axis=0, kind="stable")
            deep = np.take_along_axis(stack, ranked, 0)
            for k in range(len(faces) - 1):
                ok = np.isfinite(deep[k])
                if not ok.any():
                    continue
                a, b = ranked[k][ok], ranked[k + 1][ok]
                for q, count in zip(*np.unique(a * 1000 + b, return_counts=True)):
                    before[divmod(int(q), 1000)] = before.get(divmod(int(q), 1000), 0) + int(count)
    far = max(0, math.hypot(aim[0] - hx / 2 - .25, aim[1] - hy / 2 - .25) - 1.5)
    return (hx, hy), [sort({i for i, a in area.items() if i in only and a >= (LEAST_TALL if tall else LEAST) * (1 + far)}, before) for only in (range(len(faces)), m.plain)]


def sort(keep, before):
    """Far to near. Where the pictures disagree, the most pixels win."""
    wants = {}
    for (a, b), n in before.items():
        if a in keep and b in keep:
            wants[a, b] = wants.get((a, b), 0) + n
    edges = {(a, b): n - wants.get((b, a), 0) for (a, b), n in wants.items() if n > wants.get((b, a), 0)}
    left, out = set(keep), []
    while left:
        after = {i: sum(n for (a, b), n in edges.items() if b == i and a in left) for i in left}
        best = min(sorted(left), key=lambda i: after[i])
        out.append(int(best))
        left.remove(best)
    return out


def clip(cam, near):
    out = []
    for i, a in enumerate(cam):
        b = cam[(i + 1) % len(cam)]
        if a[1] >= near:
            out.append(a)
        if (a[1] >= near) != (b[1] >= near):
            t = (near - a[1]) / (b[1] - a[1])
            out.append(tuple(p + (q - p) * t for p, q in zip(a, b)))
    return out


def fill(depth, points, off, n, s, c, reach):
    q = [((x + 1) * RASTER / 2, (1 - y) * RASTER / 2) for x, y in points]
    x0, x1 = max(0, math.floor(min(p[0] for p in q))), min(RASTER, math.ceil(max(p[0] for p in q)))
    y0, y1 = max(0, math.floor(min(p[1] for p in q))), min(RASTER, math.ceil(max(p[1] for p in q)))
    if x0 >= x1 or y0 >= y1:
        return
    xx, yy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
    inside = np.zeros(xx.shape, bool)
    for (ax, ay), (bx, by) in zip(q, q[1:] + q[:1]):
        crosses = (ay > yy) != (by > yy)
        with np.errstate(divide="ignore", invalid="ignore"):
            inside ^= crosses & (xx < (bx - ax) * (yy - ay) / (by - ay) + ax)
    u, v = (xx / RASTER * 2 - 1) * reach, (1 - yy / RASTER * 2) * reach
    # How far ahead the face is along the line through each pixel.
    along = n[0] * (u * c + s) + n[1] * (c - u * s) + n[2] * v
    with np.errstate(divide="ignore", invalid="ignore"):
        z = np.where(inside, off / along, np.inf)
    depth[y0:y1, x0:x1] = np.where(z > 0, z, np.inf)


def bake(name):
    build, level, (cx, cy), aim, tall, torch = MESHES[name]
    m = build()
    sees = json.loads((K.APP / "resources" / f"level{level}.json").read_text())[4]
    cell = cy * WIDE + cx
    eyes = [(i % WIDE, i // WIDE) for i, s in enumerate(sees) if s and s[cell // 32] >> (cell % 32) & 1 and i != cell]
    top = [i for i, f in enumerate(m.faces) if f["over"] is None and f["paint"] == "steel" and normal(f["points"])[2] > .9]
    over = []
    for f in m.faces:
        over.append(0 if f["over"] is None else 1 + (over[f["over"]] if f["over"] != "top" else 0))
    # Later ones on the same face go over earlier ones.
    over = [o * 3 + (i * .01 if o else 0) for i, o in enumerate(over)]
    halves = [(2 * x + i, 2 * y + j) for x, y in eyes for i in (0, 1) for j in (0, 1)]
    with Pool() as pool:
        lists = dict(pool.map(seen_from, [(m, over, h, aim, tall) for h in halves], chunksize=2))
    # Corners one over the other share their place on the ground, which is what takes time to turn.
    used = sorted({i for both in lists.values() for faces in both for i in faces})
    renumber = {i: k for k, i in enumerate(used)}
    posts, corners, faces, post_parts = {}, {}, [], {}
    for i in used:
        one = []
        for x, y, z in () if i in m.pictured else m.faces[i]["points"]:
            post = posts.setdefault((round(x, 3), round(y, 3)), len(posts))
            post_parts[post] = m.faces[i]["part"]
            one.append(corners.setdefault((post, round(z, 3)), len(corners)))
        faces.append(one)
    colours = [[round(255 * v) for v in {**METAL, **GLOWS}[f["paint"]]] for f in m.faces] if torch else light(m)
    rows, books, where = {}, [], {}
    post_of = {k: post for (post, _), k in corners.items()}

    def book(order):
        order = tuple(renumber[i] for i in order)
        if order not in rows:
            rows[order] = len(books)
            stood = sorted({post_of[q] for f in order for q in faces[f]})
            books.append([order, *([part, [q for q in stood if post_parts[q] == part]] for part in sorted({post_parts[q] for q in stood}))])
        return rows[order]

    for (hx, hy), both in sorted(lists.items()):
        where[hy * WIDE * 2 + hx] = [book(order) for order in both]
    stacks = [[float(x), float(y)] for x, y in posts]
    for (post, z), k in corners.items():
        stacks[post] += [k, float(z)]
    drawn = {**pictures(), **limbs()}
    names = [n for n in drawn if any(n in (m.faces[i]["paint"], m.faces[i].get("bolted")) for i in used)]
    wide, high = max(2, sum(drawn[n].width + 2 for n in names)), max([0, *(drawn[n].height for n in names)]) + 2
    from PIL import Image
    sheet, x, places = Image.new("RGBA" if torch else "RGB", (wide, high)), 0, {}
    for n in names:
        # Its edge is there twice, as the watch blends in what is beside it.
        sheet.paste(drawn[n].resize((drawn[n].width + 2, drawn[n].height + 2), Image.NEAREST), (x, 0))
        sheet.paste(drawn[n], (x + 1, 1))
        places[n] = [x + 1, 1, *drawn[n].size, SHOWS_FROM.get(n, 0)]
        x += drawn[n].width + 2
    sheet.save(K.APP / "resources" / "kit" / f"mesh-{name}.png")
    out = [stacks, faces, [r << 16 | g << 8 | b for r, g, b in (colours[i] for i in used)], [int(m.faces[i]["paint"] in GLOWS) for i in used], [places.get(m.faces[i]["paint"]) for i in used], [v for k, b in where.items() for v in (k, *b)], books, len(corners)]
    if torch:
        for i, which in m.pictured.items():
            out[2][used.index(i)] = -2 - which
        # The box round each part, and which part each face is of.
        points = {k: np.concatenate([f["points"] for f in m.faces if f["part"] == k]) for k in range(m.part + 1)}
        middles = {k: (p.min(0) + p.max(0)) / 2 for k, p in points.items()}
        bounds = [[*map(float, np.round(middles[k][:2], 3)), round(float(np.hypot(*(p - middles[k])[:, :2].T).max()), 3), round(float(p[:, 2].min()), 3)] for k, p in points.items()]
        parts = [bounds, [m.faces[i]["part"] for i in used]]
        out.append([[round(float(v), 3) for v in (*normal(m.faces[i]["points"]), *np.mean(m.faces[i]["points"], 0))] for i in used])
        out.append(parts)
        out.append([places.get(m.faces[i].get("bolted")) for i in used])
    (K.APP / "resources" / f"mesh{name.capitalize()}.json").write_text(json.dumps(out, separators=(",", ":")))
    sizes = [len(b[0]) for b in books]
    print(f"{name}: {len(m.faces)} faces, {len(used)} ever seen, {len(corners)} corners on {len(posts)} posts, {len(books)} lists of {min(sizes)} to {max(sizes)}", flush=True)
    return m, lists, colours


def main():
    for one in K.MESHES:
        bake(one)


if __name__ == "__main__":
    main()
