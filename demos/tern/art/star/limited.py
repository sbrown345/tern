"""Star Deck as the engine can draw it: makes the pictures it would load, and lists every draw of five frames for the app in replay/, which shows them as the watch would and times them.

uv run demos/tern/art/star/limited.py
"""
# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
import json
import math
import shutil
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

import plan as K

APP = K.OUT / "replay"
PICTURES = K.OUT / "pictures"
DRAW, PLAIN, GLOW, STAR, TURN = range(5)
WHITE = 0xFFFFFF
FLOOR_PIXELS, RAISED_PIXELS, CEILING_PIXELS = 56, 48, 40
PLAN = (240, 96, 90)
BREAK_NEAR, SPARE = 1.9, 0.04
MIDDLE_FROM, FAR_FROM, WRONG_ROWS, MOST_SLICES = 1.7, 4.0, 3.0, 14
FADE_PIXELS, FADE_STEP = 58, 0.07
SLIVER = 0.5
PLANET_PIXELS = 400
SKY_SLICE = 60
THING_WIDE = {"pedestal0": 80, "pedestal1": 80, "bench": 128, "telescope": 88, "lamp": 96, "mug": 48}
GUN_WIDE = 236


def load(name):
    return np.asarray(Image.open(K.RAW / f"{name}.png").convert("RGBA")).astype(np.float32) / 255


def shrink(a, wide, high):
    """Averages, weighed by how solid each pixel is."""
    solid = a[..., 3:]
    many = lambda b: np.stack([np.asarray(Image.fromarray(b[..., i]).resize((wide, high), Image.BOX)) for i in range(b.shape[-1])], -1)
    left = many(solid)
    return np.dstack([many(a[..., :3] * solid) / np.maximum(left, 1e-4), left])


def sharpened(a, much=0.55):
    """A small picture loses the light on thin edges. This gives back some of it."""
    soft = np.dstack([gaussian_filter(a[..., i], 0.9) for i in range(3)])
    return np.clip(a[..., :3] + much * (a[..., :3] - soft), 0, 1)


DITHER = np.array([[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26], [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22], [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25], [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]]) / 64 - 0.49


def to_565(a, much=1.0):
    """The colours that a 16-bit buffer keeps, with a pattern that hides their steps."""
    h, w = a.shape[:2]
    pattern = np.tile(DITHER, (h // 8 + 1, w // 8 + 1))[:h, :w, None] * much
    steps = np.array([31, 63, 31])
    out = np.clip(np.round(np.clip(a[..., :3], 0, 1) * steps + pattern), 0, steps) / steps
    return np.dstack([out, a[..., 3]]) if a.shape[2] == 4 else out


def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(PICTURES / f"{name}.png")
    return name


# Light on the walls

RUNS = K.runs()


def tints():
    """How the light of the room changes each part's even one: a colour for every quarter square along each piece of wall, and what all pieces of a part have in common over and above that."""
    even = {part: load(f"even-{part}") for part in K.HEIGHTS}
    colours, left = [], {}
    for i, (part, _, _, long, _) in enumerate(RUNS):
        lit, flat = load(f"lit-{i:02d}"), even[part]
        many = round(long * 4)
        seen = (lit[..., 3] > 0.9) & (flat[..., 3] > 0.9) & (lit[..., :3].max(-1) > 0.035)
        edges = np.linspace(0, lit.shape[1], many + 1).round().astype(int)
        line = []
        for a, b in zip(edges, edges[1:]):
            here = seen[:, a:b, None]
            line.append((lit[:, a:b, :3] * flat[:, a:b, :3] * here).sum((0, 1)) / np.maximum((flat[:, a:b, :3] ** 2 * here).sum((0, 1)), 1e-3))
        line = np.array(line)
        line = np.stack([gaussian_filter(line[:, c], 0.8, mode="nearest") for c in range(3)], -1)
        colours.append(line)
        along = np.stack([np.interp((np.arange(lit.shape[1]) + 0.5) / lit.shape[1] * many - 0.5, np.arange(many), line[:, c]) for c in range(3)], -1)
        if seen.mean() > 0.5:
            left.setdefault(part, []).append(np.where(seen[..., None], lit[..., :3] / np.maximum(flat[..., :3] * along, 0.02), 1.0))
    gains = {}
    for part, some in left.items():
        gain = np.nanmedian(np.stack(some), 0).mean(-1)
        gain = np.where(np.isfinite(gain), gain, 1).clip(0.35, 1.9)
        gains[part] = gaussian_filter(gain, (4, 6), mode="nearest")
    return colours, gains


COLOURS, GAINS = tints()


def tint_at(run, along):
    line = COLOURS[run]
    x = along * len(line) - 0.5
    return np.array([np.interp(x, np.arange(len(line)), line[:, c]) for c in range(3)])


def number(colour):
    r, g, b = (int(round(255 * min(1, max(0, c)))) for c in colour)
    return r << 16 | g << 8 | b


# The walls' pictures

def level(part):
    return K.LEVEL.get(part, K.EYE)


def picture_size(part, size):
    return K.SIZES[size], math.ceil(K.HEIGHTS[part] * K.ROWS_PER_SQUARE[size])


def wall_picture(part, size, k):
    slant, f, over = K.SLANTS[k], K.framing(part, K.SLANTS[k]), 4
    wide, high = picture_size(part, size)
    foot = K.FOOT.get(part, 0)
    top, unit = foot + K.HEIGHTS[part], K.ROWS_PER_SQUARE[size]
    s = (np.arange(wide * over) + 0.5) / (wide * over)
    row = (np.arange(high * over) + 0.5)[:, None] / over
    near = min(1, slant) * (1 + (1 / slant - 1) * s)
    level_ = level(part)
    height = level_ + ((top - level_) - row / unit) / near
    photo = load(f"part-{part}-{k:02d}")
    t = ((top - level_) - row / unit + (level_ - K.EYE) * near) / f["near"]
    y = (f["high"] - t) / (f["high"] - f["low"]) * photo.shape[0] - 0.5
    x = np.broadcast_to(s * photo.shape[1] - 0.5, y.shape)
    solid = photo[..., 3] > 0.5
    away = distance_transform_edt(~solid, return_distances=False, return_indices=True)
    filled = photo[away[0], away[1], :3]
    out = np.stack([map_coordinates(filled[..., c], [y, x], order=1, mode="nearest") for c in range(3)], -1)
    along = s if abs(slant - 1) < 1e-6 else (1 / (1 + (1 / slant - 1) * s) - 1) / (slant - 1)
    if part in GAINS:
        g = GAINS[part]
        rows = np.clip((top - height) / K.HEIGHTS[part] * g.shape[0] - 0.5, 0, g.shape[0] - 1)
        out = out * map_coordinates(g, [rows, np.broadcast_to(along * g.shape[1] - 0.5, rows.shape)], order=1, mode="nearest")[..., None]
    inside = (height > foot - 0.6 / unit / near) & (height < top + 0.6 / unit / near)
    if part in K.OPEN:
        inside = inside & (map_coordinates(photo[..., 3], [y, x], order=1, mode="nearest") > 0.45)
    small = shrink(np.dstack([np.clip(out, 0, 1), inside]).astype(np.float32), wide, high)
    there = small[..., 3] > (0.30 if part in ("railing", "flight") else 0.5)
    return np.dstack([to_565(sharpened(small)) * there[..., None], there])


# What a frame draws

class Frame:
    def __init__(self, view, ahead):
        self.name, self.x, self.y, heading, up = view
        self.z = up + K.EYE
        self.up = up
        self.heading = heading
        a = math.radians(heading)
        self.sin, self.cos = math.sin(a), math.cos(a)
        self.next = ahead
        self.draws, self.names, self.soft = [], [], []
        self.count = {}

    def use(self, name, soft=False):
        if name not in self.names:
            self.names.append(name)
            self.soft.append(int(soft))
        return self.names.index(name)

    def note(self, what):
        self.count[what] = self.count.get(what, 0) + 1

    def seen(self, x, y):
        """How far to the right and how far ahead a place is."""
        dx, dy = x - self.x, y - self.y
        return dx * self.cos - dy * self.sin, dx * self.sin + dy * self.cos

    def draw(self, what, name, box, matrix, tint=WHITE, smooth=True, clip=None, soft=False):
        self.note(what)
        which = name if isinstance(name, int) else self.use(name, soft)
        self.draws.append([DRAW, which, *box, *(round(float(m), 5) for m in matrix), tint, int(smooth), *(clip or [])])


def sky(f):
    """Slices of the planet's picture, each laid as it looks at that slice's middle, then the stars."""
    corners = [f.seen(*p) for p in K.WINDOW]
    line = np.linspace(0, 1, 400)
    x = corners[0][0] + (corners[1][0] - corners[0][0]) * line
    z = corners[0][1] + (corners[1][1] - corners[0][1]) * line
    ok = z > 0.05
    if not ok.any():
        return
    at = 233 + 233 * x[ok] / z[ok]
    inside = (at > -40) & (at < 506)
    if not inside.any():
        return
    left, right = max(0, int(at[inside].min())), min(466, int(at[inside].max()) + 1)
    z = z[ok][inside]
    top = max(0, math.floor(233 - 233 * (K.HEAD - f.z) / z.min())) if f.z < K.HEAD else 0
    foot = min(466, math.ceil(233 - 233 * (K.SILL - f.z) / (z.max() if f.z < K.SILL else z.min())) + 1)
    heading, up = (math.radians(a) for a in K.PLANET_AT)
    ahead = np.array([math.sin(heading) * math.cos(up), math.cos(heading) * math.cos(up), math.sin(up)])
    east = np.array([math.cos(heading), -math.sin(heading), 0])
    north = np.cross(east, ahead)
    half = PLANET_PIXELS / 2

    def spot(px, py):
        a, b = (px - 233) / 233, (233 - py) / 233
        way = np.array([f.sin + a * f.cos, f.cos - a * f.sin, b])
        way = way / np.linalg.norm(way)
        off = math.degrees(math.acos(min(1, way @ ahead)))
        r, t = way @ east, way @ north
        side = math.hypot(r, t) + 1e-9
        return half + half * r / side * off / K.SKY_REACH, half - half * t / side * off / K.SKY_REACH, off

    many = max(1, math.ceil((right - left) / SKY_SLICE))
    for i in range(many):
        a, b = round(left + (right - left) * i / many), round(left + (right - left) * (i + 1) / many)
        points = [(px, py) for px in (a, (a + b) / 2, b) for py in (top, (top + foot) / 2, foot)]
        spots = [spot(*p) for p in points]
        if min(s[2] for s in spots) > K.SKY_REACH:
            continue
        m = np.linalg.lstsq(np.array([[u, v, 1] for u, v, _ in spots]), np.array(points), rcond=None)[0].T
        u, v = [s[0] for s in spots], [s[1] for s in spots]
        x0, y0, x1, y1 = max(0, int(min(u)) - 4), max(0, int(min(v)) - 4), min(PLANET_PIXELS, int(max(u)) + 5), min(PLANET_PIXELS, int(max(v)) + 5)
        if x1 > x0 and y1 > y0:
            f.draw("planet", "planet", (x0, y0, x1 - x0, y1 - y0), m.ravel(), clip=[a, top, b - a, foot - top])
    for heading, up, bright in K.stars():
        turn = math.radians(heading - f.heading)
        if math.cos(turn) < 0.6:
            continue
        px, py = 233 + 233 * math.tan(turn), 233 - 233 * math.tan(math.radians(up)) / math.cos(turn)
        if left < px < right and top < py < foot and math.hypot(px - 233, py - 233) < 233:
            f.note("stars")
            grey = 0.45 + 0.55 * bright
            f.draws.append([STAR, int(px), int(py), 2 if bright > 0.45 else 1, number((grey, grey, grey))])


def edges(farthest, nearest, step):
    out = [farthest]
    while out[-1] > nearest:
        out.append(out[-1] / (1 + step))
    return out[:-1] + [nearest] if out[-2] > nearest * 1.03 else out[:-2] + [nearest]


def span(f, box, side):
    """The nearest and the farthest that a rectangle of floor shows, by trying many places in it."""
    x, y = np.meshgrid(np.linspace(box[0], box[2], 80), np.linspace(box[1], box[3], 80))
    if box[2] > 10 and box[3] > 10:
        keep = x + y < 16.1
        x, y = x[keep], y[keep]
    dx, dy = x - f.x, y - f.y
    across, z = dx * f.cos - dy * f.sin, dx * f.sin + dy * f.cos
    ok = (z > 0) & (abs(across) <= z + 0.1) & (side / np.maximum(z, 1e-3) <= 1.05)
    return (z[ok].min(), z[ok].max()) if ok.any() else None


def laid(f, what, name, box, pixels, drop, step, plan, wipe):
    """A floor, or a ceiling if `drop` is below 0, in strips. Now each comes from a plan that the watch turns once a frame. The other way draws it straight from the picture, turned."""
    side = abs(drop)
    depths = span(f, box, side)
    if not depths:
        return
    far, near = min(14.5, depths[1] + 0.1), max(side, depths[0] - 0.1)
    lines = edges(far, near, step)
    down = 1 if drop > 0 else -1
    s, c = f.sin, f.cos
    left, top = box[0] - RIM, box[3] + RIM
    x, y = (f.x - left) * c + (top - f.y) * s, (top - f.y) * c - (f.x - left) * s
    if f.next:
        size = SIZES_OF[name]
        for far, near in zip(lines, lines[1:]):
            rows = sorted((233 + down * 233 * side / far, 233 + down * 233 * side / near))
            y0, y1 = max(0, math.floor(rows[0] + 0.5)), min(466, math.floor(rows[1] + 0.5))
            if y1 <= y0:
                continue
            middle = 2 * far * near / (far + near)
            across = 233 / middle
            tall = (233 * side / near - 233 * side / far) / (far - near)
            shift = 233 + down * 233 * side / far
            m = [c * across / pixels, s * across / pixels, 233 - x * across, -down * s * tall / pixels, down * c * tall / pixels, shift + down * (far - y) * tall]
            reach = max(abs(233 - math.sqrt(max(0, 233 ** 2 - (r - 233) ** 2))) for r in [min((y0, y1), key=lambda r: abs(r - 233))])
            half = 233 - reach
            clip = [math.floor(233 - half), y0, math.ceil(2 * half), y1 - y0]
            inverse = np.linalg.inv(np.array([[m[0], m[1]], [m[3], m[4]]]))
            u, v = zip(*(inverse @ (np.array([px - m[2], py - m[5]])) for px in (clip[0], clip[0] + clip[2]) for py in (y0, y1)))
            x0, y0_, x1, y1_ = max(0, int(min(u)) - 2), max(0, int(min(v)) - 2), min(size[0], int(max(u)) + 3), min(size[1], int(max(v)) + 3)
            if x1 > x0 and y1_ > y0_:
                f.draw(what, name, (x0, y0_, x1 - x0, y1_ - y0_), m, clip=clip)
        return
    wide, near_rows, far_rows = PLAN
    farthest = lines[0]
    first_near = next((i for i, e in enumerate(lines[:-1]) if e < BREAK_NEAR), len(lines) - 1)
    split = max(0, first_near - 1)
    middle_ = lines[split]
    halves = []
    if split:
        halves.append((farthest, middle_, 0, far_rows))
    halves.append((middle_, lines[-1] - SPARE, far_rows, near_rows))
    for a, b, row, many in halves:
        across, along = wide / (2 * a), many / (a - b)
        m = [c * across / pixels, s * across / pixels, wide / 2 - x * across, -s * along / pixels, c * along / pixels, row + a * along - y * along]
        size = SIZES_OF[name]
        f.note("turns")
        f.draws.append([TURN, f.use(name), 0, 0, *size, *(round(float(v), 5) for v in m), WHITE, 1, plan, row, many, int(wipe)])
    for i, (far, near) in enumerate(zip(lines, lines[1:])):
        a, b, row, many = halves[0] if i < split else halves[-1]
        across, along = wide / (2 * a), many / (a - b)
        r0, r1 = row + (a - far) * along, row + (a - near) * along
        p0, p1 = 233 * side / far, 233 * side / near
        tall = (p1 - p0) / (r1 - r0)
        middle = 2 * far * near / (far + near)
        out = 233 / middle / across
        y0, y1 = max(row, math.floor(r0)), min(row + many, math.ceil(r1) + 1)
        f.draw(what, -1 - plan, (0, y0, wide, y1 - y0), [out, 0, 233 - out * wide / 2, 0, down * tall, 233 + down * (p0 - r0 * tall)])


def shine(f):
    """The window and the lamps in the polished floor: soft pictures that fade out."""
    if not f.next or f.up:
        return
    f.use("shine", True)
    ends = [f.seen(*p) for p in K.WINDOW]
    line = np.linspace(0.04, 0.96, 300)
    x, z = ends[0][0] + (ends[1][0] - ends[0][0]) * line, ends[0][1] + (ends[1][1] - ends[0][1]) * line
    ok = (z > 0.4) & (abs(x) < z * 1.05)
    if ok.any():
        a, b = line[ok].min(), line[ok].max()
        many = 4
        for i in range(many):
            s0, s1 = a + (b - a) * i / many, a + (b - a) * (i + 1) / many
            c0, c1 = round(s0 * 64), max(round(s0 * 64) + 1, round(s1 * 64))
            place = lambda c: (ends[0][0] + (ends[1][0] - ends[0][0]) * c / 64, ends[0][1] + (ends[1][1] - ends[0][1]) * c / 64)
            (xa, za), (xb, zb) = place(c0), place(c1)
            pa, pb = 233 + 233 * xa / za, 233 + 233 * xb / zb
            ta, tb = 233 * (f.z + 0.15) / za, 233 * (f.z + 0.15) / zb
            ha, hb = 233 * 3.1 / za, 233 * 3.1 / zb
            tall = (ha + hb) / 2 / 64
            across, lean = (pb - pa) / (c1 - c0), (tb - ta) / (c1 - c0)
            f.draw("shine", "shine", (c0, 0, c1 - c0, 64), [across, 0, pa - across * c0, lean, tall, 233 + ta - lean * c0], number((0.80, 0.92, 1.0)), soft=True)
    for x, y, z in K.LAMPS:
        across, ahead = f.seen(x, y)
        if ahead < 0.9 or abs(across) > ahead:
            continue
        px, wide = 233 + 233 * across / ahead, 233 * 0.42 / ahead
        top, foot = 233 + 233 * (f.z + 0.75) / ahead, 233 + 233 * (f.z + 3.4) / ahead
        if top < 440:
            f.draw("shine", "streak", (0, 0, 32, 64), [wide / 32, 0, px - wide / 2, 0, (foot - top) / 64, top], soft=True)


def piece(f, run):
    """One wall: how many slices it needs, and each as the nearest slant's picture, scaled and leaned."""
    part, (x, y), (wx, wy), long, foot = RUNS[run]
    x0, z0 = f.seen(x, y)
    x1, z1 = f.seen(x + wx * long, y + wy * long)
    ax, az = x1 - x0, z1 - z0
    if x0 * z1 >= x1 * z0:
        return
    a, b = 0.0, 1.0
    for e0, e1 in ((x0 + z0, x1 + z1), (z0 - x0, z1 - x1), (z0 - 0.05, z1 - 0.05)):
        if e0 <= 0 and e1 <= 0:
            return
        if e0 < 0:
            a = max(a, e0 / (e0 - e1))
        if e1 < 0:
            b = min(b, e0 / (e0 - e1))
    if b - a < 0.004:
        return
    za, zb = z0 + az * a, z0 + az * b
    k = max(-K.MOST, min(K.MOST, round(math.log(max(z1, 0.05) / max(z0, 0.05)) / K.STEP))) if min(z0, z1) > 0.05 else (K.MOST if z0 <= 0.05 else -K.MOST)
    slant = K.SLANTS[k + K.MOST]
    nearest = min(za, zb)
    size = 2 if nearest > FAR_FROM else 1 if nearest > MIDDLE_FROM else 0
    if part in ("head", "railing", "flight", "shutter") and size == 0:
        size = 1
    if long > 1.5 and size == 2:
        size = 1
    wide, high = picture_size(part, size)
    unit, level_ = K.ROWS_PER_SQUARE[size], level(part)
    base = foot + K.FOOT.get(part, 0)
    top = base + K.HEIGHTS[part]
    middle = (base + top) / 2 if part not in ("plain", "ribbed", "pipes", "door", "jambl", "jambr") else 1.35
    to_s = lambda p: p if k == 0 else (1 - 1 / (1 + p * (slant - 1))) / (1 - 1 / slant)
    to_p = lambda s: s if k == 0 else (1 / (1 - s * (1 - 1 / slant)) - 1) / (slant - 1)
    near = lambda s: min(1, slant) * (1 + (1 / slant - 1) * s)
    s0, s1 = to_s(a), to_s(b)
    off = abs(math.log(zb / za) - math.log(near(s0) / near(s1)))
    reach = min(466, 233 * K.HEIGHTS[part] / nearest)
    many = int(off * reach / (4 * WRONG_ROWS)) + 1
    screen = 233 * abs((x0 + ax * b) / zb - (x0 + ax * a) / za)
    ends = [tint_at(run, p) for p in np.linspace(a, b, 9)]
    change = sum(np.abs(p - q).max() for p, q in zip(ends, ends[1:]))
    many = max(many, min(int(change / FADE_STEP) + 1, int(screen / FADE_PIXELS) + 1))
    first, last = int(s0 * wide), min(wide, math.ceil(s1 * wide))
    many = max(1, min(many, MOST_SLICES, last - first))
    lines = [round(first + (last - first) * i / many) for i in range(many + 1)]
    if many > 1:
        lines = [round(to_s(a + (b - a) * i / many) * wide) if 0 < i < many else line for i, line in enumerate(lines)]
        lines = sorted(set(lines))
    name = f"{part}-{size}-{k + K.MOST:02d}"
    f.note("walls")
    for c0, c1 in zip(lines, lines[1:]):
        p0, p1 = to_p(c0 / wide), to_p(c1 / wide)
        d0, d1 = max(0.03, z0 + az * p0), max(0.03, z0 + az * p1)
        q0, q1 = 233 + 233 * (x0 + ax * p0) / d0, 233 + 233 * (x0 + ax * p1) / d1
        across = (q1 - q0 + SLIVER) / (c1 - c0)
        t0, t1 = 233 / d0 / unit / near(c0 / wide), 233 / d1 / unit / near(c1 / wide)
        tall = (t0 + t1) / 2
        level_row = lambda s: unit * (top - foot - level_) - unit * (middle - foot - level_) * near(s)
        o0 = 233 - 233 * (middle - f.z) / d0 - tall * level_row(c0 / wide)
        o1 = 233 - 233 * (middle - f.z) / d1 - tall * level_row(c1 / wide)
        lean = (o1 - o0) / (c1 - c0)
        f.draw("wall slices", name, (c0, 0, c1 - c0, high), [across, 0, q0 - across * c0, lean, tall, o0 - lean * c0], number(tint_at(run, (max(a, p0) + min(b, p1)) / 2)))


def thing(f, name, at, up):
    x, z = f.seen(*at)
    if z < 0.35 or abs(x) > z + 0.6:
        return
    _, _, _, turns, tall, wide = K.SHOTS[name]
    looking = math.degrees(math.atan2(at[0] - f.x, at[1] - f.y))
    apart = lambda t: abs((t - looking + 180) % 360 - 180)
    i = min(range(len(turns)), key=lambda i: apart(turns[i]))
    w, h = THING_WIDE[name], round(THING_WIDE[name] * tall / wide)
    scale = 233 * wide / z / w
    foot = 233 - 233 * (up + K.LOW[name] - f.z) / z
    f.draw("things", f"{name}-{i}", (0, 0, w, h), [scale, 0, 233 + 233 * x / z - scale * w / 2, 0, scale, foot - scale * h])
    if name == "lamp" and f.next:
        size = 2 if z < 2.6 else 1 if z < 5 else 0
        r = GLOWS[size] // 2
        px, py = round(233 + 233 * x / z), round(233 - 233 * (up - 0.2 - f.z) / z)
        f.note("glows")
        f.draws.append([GLOW, f.use(f"glow{size}"), px - r, py - r])


GLOWS = (48, 96, 176)


def wall_glow(f, run):
    part, (x, y), (wx, wy), long, foot = RUNS[run]
    if part not in ("ribbed", "door") or not f.next:
        return
    x, z = f.seen(x + wx / 2, y + wy / 2)
    if z < 0.8 or abs(x) > z:
        return
    size = 1 if z < 3.4 else 0
    r = GLOWS[size] // 2
    up = 1.64 if part == "ribbed" else 1.835
    f.note("glows")
    f.draws.append([GLOW, f.use(f"glow{size}" if part == "ribbed" else f"green{size}"), round(233 + 233 * x / z) - r, round(233 - 233 * (up - f.z) / z) - r])


def shows(f):
    """Which pieces of wall anything shows of."""
    depth, who = np.full((233, 233), 99.0), np.full((233, 233), -1)
    px, py = np.meshgrid((np.arange(233) + 0.5) * 2, (np.arange(233) + 0.5) * 2)
    a, b = (px - 233) / 233, (233 - py) / 233
    order = [i for i, r in enumerate(RUNS) if r[0] not in K.OPEN] + [i for i, r in enumerate(RUNS) if r[0] in K.OPEN]
    seen = set()
    for i in order:
        part, (x, y), (wx, wy), long, foot = RUNS[i]
        x0, z0 = f.seen(x, y)
        x1, z1 = f.seen(x + wx * long, y + wy * long)
        if x0 * z1 >= x1 * z0:
            continue
        ax, az = x1 - x0, z1 - z0
        p = (a * z0 - x0) / (ax - a * az + 1e-12)
        z = z0 + az * p
        h = f.z + b * z - foot - K.FOOT.get(part, 0)
        hit = (p >= 0) & (p <= 1) & (z > 0.03) & (h >= 0) & (h <= K.HEIGHTS[part]) & (z < depth) & (a * a + b * b < 1)
        if part in K.OPEN:
            if hit.sum() > 6:
                seen.add(i)
        else:
            depth[hit], who[hit] = z[hit], i
    left, foot, right, top = K.GALLERY
    x, y = f.x + (a * f.cos + f.sin) * 1, f.y + (f.cos - a * f.sin) * 1
    if f.z > K.RAISED:
        t = np.where(b < 0, (K.RAISED - f.z) / np.minimum(b, -1e-6), 99)
        gx, gy = f.x + (a * f.cos + f.sin) * t, f.y + (f.cos - a * f.sin) * t
        who[(gx > left) & (gx < right) & (gy > foot) & (gy < top) & (t < depth)] = -1
    seen |= {i for i in np.unique(who) if i >= 0 and (who == i).sum() > 6}
    return seen


FLOOR, RAISED, CEILING = (1, 1, 11, 11), K.GALLERY, (1, 1, 11, 11)
RIM = 0.25
SIZES_OF = {}


def compose(view, ahead):
    f = Frame(view, ahead)
    sky(f)
    steps = (0.12, 0.12) if not ahead else (0.10, 0.10)
    laid(f, "ceiling", "ceiling", CEILING, CEILING_PIXELS, f.z - K.ROOF, steps[1], 1, True)
    laid(f, "floor", "floor", FLOOR, FLOOR_PIXELS, f.z, steps[0], 0, True)
    shine(f)
    upright = []
    for i in shows(f):
        part, (x, y), (wx, wy), long, foot = RUNS[i]
        x0, z0 = f.seen(x, y)
        x1, z1 = f.seen(x + wx * long, y + wy * long)
        upright.append(((z0 + z1) / 2 + (0.05 if part in ("sill", "head") else 0) - (0.02 if part == "railing" else 0) + (6 if f.up and foot == 0 and part == "ledge" else 0), "wall", i))
    for name, (at, up, *_) in K.SHOTS.items():
        spots = K.BENCHES if name == "bench" else K.LAMPS if name == "lamp" else [at]
        for spot in spots:
            if name == "mug" and f.name not in ("deck", "back"):
                continue
            upright.append((f.seen(*spot[:2])[1], "thing", (name, spot[:2], up)))
    raised = f.up == 0
    for z, kind, what in sorted(upright, key=lambda u: -u[0]):
        if not raised and z < 3.2:
            raised = True
            laid(f, "raised", "raised", RAISED, RAISED_PIXELS, f.z - K.RAISED, 0.13, 2, True)
        if kind == "wall":
            piece(f, what)
            wall_glow(f, what)
        else:
            thing(f, *what)
    look = {"deck": "blue", "window": "blue", "planet": "blue"}.get(f.name, "amber")
    wide, high = Image.open(PICTURES / f"gun-{look}.png").size
    f.note("gun")
    f.draws.append([PLAIN, f.use(f"gun-{look}", True), 233 - wide // 2, 466 - high])
    return f


def ground(name, box, pixels):
    """Cuts a floor's picture out of the render, and drops what lies past the window."""
    a = load(f"plane-{name}")
    if name == "ceiling":
        a = a[::-1]
    each = a.shape[0] / 12
    x0, y0, x1, y1 = (round(v * each) for v in (box[0] - RIM, 12 - box[3] - RIM, box[2] + RIM, 12 - box[1] + RIM))
    solid = a[..., 3] > 0.5
    near = distance_transform_edt(~solid, return_distances=False, return_indices=True)
    colour = a[near[0], near[1], :3]
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    keep = (xx + (a.shape[0] - yy)) / each < 16.12
    if name == "floor":
        colour = np.clip(colour * 1.10, 0, 1)
    wide = round((box[2] - box[0] + 2 * RIM) * pixels)
    out = shrink(np.dstack([colour, keep])[y0:y1, x0:x1].astype(np.float32), wide, wide * (y1 - y0) // (x1 - x0))
    there = out[..., 3] > 0.5
    save(np.dstack([to_565(sharpened(out, 0.7)) * there[..., None], there]), name)
    SIZES_OF[name] = out.shape[1::-1]


def soft_pictures():
    y, x = np.mgrid[0:64, 0:64] / 63.0
    fade = lambda low, high, v: np.clip((v - low) / (high - low), 0, 1) ** 2 * (3 - 2 * np.clip((v - low) / (high - low), 0, 1))
    body = fade(0.0, 0.34, y) * (1 - fade(0.46, 1.0, y)) * fade(0.0, 0.14, x) * (1 - fade(0.86, 1.0, x))
    blotch = gaussian_filter(np.random.default_rng(3).standard_normal((64, 64)), (2.2, 1.2))
    save(np.dstack([np.full((64, 64), 0.40), np.full((64, 64), 0.64), np.full((64, 64), 1.0), body * 0.44 * np.clip(1 + blotch / blotch.std() * 0.13, 0.5, 1.4)]), "shine")
    y, x = np.mgrid[0:64, 0:32]
    r = abs(x - 15.5) / 15.5
    body = np.exp(-(r / 0.42) ** 2) * fade(0, 14, y) * (1 - fade(22, 63, y)) * (1 - fade(0.75, 1, r))
    save(np.dstack([np.full(y.shape, 1.0), np.full(y.shape, 0.66), np.full(y.shape, 0.30), body * 0.50]), "streak")
    for i, size in enumerate(GLOWS):
        v, u = (np.mgrid[0:size, 0:size] + 0.5) / size * 2 - 1
        r = np.hypot(u, v)
        halo = np.clip(1 - r, 0, 1) ** 2.4 * 0.42 + np.exp(-(r / 0.16) ** 2) * 0.34
        for name, colour in (("glow", (1.0, 0.56, 0.20)), ("green", (0.12, 0.75, 0.22))):
            save(to_565(halo[..., None] * np.array(colour) * (r < 1)[..., None], 0.9), f"{name}{i}")


def gun_pictures():
    looks = ("amber", "blue", "dark")
    raw = [load(f"gun-{look}") for look in looks]
    ys, xs = np.nonzero(raw[0][..., 3] > 0.02)
    box = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    high = round(GUN_WIDE * (box[3] - box[1]) / (box[2] - box[0]))
    for look, a in zip(looks, raw):
        small = shrink(a[box[1]:box[3], box[0]:box[2]], GUN_WIDE, high)
        save(np.dstack([sharpened(small, 0.5), small[..., 3]]), f"gun-{look}")


def main():
    for folder in (APP, PICTURES):
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
    ground("floor", FLOOR, FLOOR_PIXELS)
    ground("ceiling", CEILING, CEILING_PIXELS)
    ground("raised", RAISED, RAISED_PIXELS)
    sky_ = shrink(load("planet"), PLANET_PIXELS, PLANET_PIXELS)
    save(to_565(sharpened(sky_, 0.4) * 0.90), "planet")
    gun_pictures()
    soft_pictures()
    for name, (_, _, _, turns, tall, wide) in K.SHOTS.items():
        for i in range(len(turns)):
            a = shrink(load(f"prop-{name}-{i:02d}"), THING_WIDE[name], round(THING_WIDE[name] * tall / wide))
            there = a[..., 3] > 0.42
            save(np.dstack([to_565(sharpened(a)) * there[..., None], there]), f"{name}-{i}")
    frames = [compose(view, ahead) for ahead in (False, True) for view in K.VIEWS]
    wanted = sorted({n for f in frames for n in f.names if n.count("-") == 2})
    with ThreadPoolExecutor(12) as pool:
        for name, a in zip(wanted, pool.map(lambda n: wall_picture(n.split("-")[0], int(n.split("-")[1]), int(n.split("-")[2])), wanted)):
            save(a, name)
    used = sorted({n for f in frames for n in f.names})
    ident = lambda n: n.replace("-", "_")
    Image.new("RGB", (60, 60), (30, 60, 110)).save(APP / "icon.png")
    for n in used:
        shutil.copy(PICTURES / f"{n}.png", APP / f"{n}.png")
    drawables = "".join(f'    <bitmap id="{ident(n)}" filename="{n}.png" dithering="none" automaticPalette="false" packingFormat="png"/>\n' for n in used)
    for i, f in enumerate(frames):
        (APP / f"frame{i}.json").write_text(json.dumps(f.draws))
        (APP / f"soft{i}.json").write_text(json.dumps(f.soft))
    data = "".join(f'    <jsonData id="{kind}{i}" filename="{kind}{i}.json"/>\n' for i in range(len(frames)) for kind in ("frame", "soft"))
    (APP / "all.xml").write_text(f'<resources>\n<strings><string id="AppName">Star replay</string></strings>\n<drawables>\n    <bitmap id="icon" filename="icon.png"/>\n{drawables}</drawables>\n<jsonDataResources>\n{data}</jsonDataResources>\n</resources>\n')
    lists = ",\n        ".join("[" + ", ".join(f"Rez.Drawables.{ident(n)}" for n in f.names) + "]" for f in frames)
    one = lambda kind: ", ".join(f"Rez.JsonData.{kind}{i}" for i in range(len(frames)))
    (APP / "source").mkdir()
    (APP / "source" / "Lists.mc").write_text(f"import Toybox.Lang;\n\nfunction pictureOf() as Array<Array<ResourceId> > {{\n    return [\n        {lists}] as Array<Array<ResourceId> >;\n}}\n\nfunction frameOf() as Array<ResourceId> {{ return [{one('frame')}] as Array<ResourceId>; }}\n\nfunction softOf() as Array<ResourceId> {{ return [{one('soft')}] as Array<ResourceId>; }}\n")
    for f in frames:
        print("next" if f.next else "now ", f.name, len(f.draws), f.count)


if __name__ == "__main__":
    main()
