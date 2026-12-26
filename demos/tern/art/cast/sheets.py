# /// script
# dependencies = ["numpy", "pillow"]
# ///
"""Makes the cast's sheets for the watch from the renders, and says what they take of its graphics memory.

uv run demos/tern/art/cast/sheets.py
"""
import json
import math

import numpy as np
from PIL import Image

import roles

ROW_BYTES = 64
HARD, SOFT = 2, 4
REACH = {"keeper": (0.32, 0.55), "flyer": (0.62, 0.62)}
HUB, ROTOR = (0, 0, 0.80), 0.74
TILTS = {"idle": 0, "aim": -5, "attack": -10}
# Of the flyer in the game, for half a turn round it, and from the last of which it is still seen to aim.
SIDES, AIMS_TO = 16, 4
# Where the game has the middle of a heavy above its floor, as MONSTER_HEIGHT in Tuning.mc.
HEAVY_MIDDLE = 0.77


def small(name, grain=None):
    """A render at the watch's size, or with `grain` pixels to a unit, its colour kept apart from how solid it is so that no rim gets dark."""
    shot = roles.SHOTS[name.split("-")[0]]
    a = np.asarray(Image.open(roles.RAW / f"{name}.png")).astype(np.float32) / 255
    a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
    n = round(a.shape[0] * (grain or shot["grain"]) / shot["taken"])
    a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.BOX)) for k in range(4)])
    a[..., :3] /= np.maximum(a[..., 3:], 1e-3)
    solid = a[..., 3:] > 0.5
    return np.concatenate([a[..., :3] * solid, solid], 2)


def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(roles.PICTURES / f"{name}.png", optimize=True)


def room(a, bytes_a_pixel):
    return math.ceil(a.shape[1] * bytes_a_pixel / ROW_BYTES) * ROW_BYTES * a.shape[0]


def bounds(c):
    y, x = np.nonzero(c[..., 3])
    return x.min(), y.min(), x.max() + 1, y.max() + 1


def packed(name, who, cells):
    """Fits pictures of different sizes into one buffer, tallest first. For each: where it is in there, its size, and where its middle is from the machine's own, right and up in squares."""
    shot = roles.SHOTS[who]
    unit = shot["scale"] / shot["grain"]
    cut = {}
    for key, c in cells.items():
        if c[..., 3].sum() >= 6:
            x0, y0, x1, y1 = map(int, bounds(c))
            n = c.shape[0]
            cut[key] = c[y0:y1, x0:x1], ((x0 + x1 - n) / 2 * unit, (n / 2 + shot["middle"] * shot["grain"] - (y0 + y1) / 2) * unit)
    order = sorted(cut, key=lambda k: -cut[k][0].shape[0])
    best = None
    for wide in range(max(c.shape[1] for c, _ in cut.values()) + 31 & ~31, 513, 32):
        places, x, y, tall = {}, 0, 0, 0
        for key in order:
            h, w = cut[key][0].shape[:2]
            if x + w > wide:
                x, y, tall = 0, y + tall + 1, 0
            places[key] = x, y
            x, tall = x + w + 1, max(tall, h)
        if best is None or wide * (y + tall) < best[0] * best[1]:
            best = wide, y + tall, places
    wide, tall, places = best
    out = np.zeros((tall, wide, 4))
    rows = {}
    for key, (x, y) in places.items():
        c, (right, up) = cut[key]
        h, w = c.shape[:2]
        out[y:y + h, x:x + w] = c
        rows[key] = [x, y, w, h, round(right, 4), round(up, 4)]
    save(out, name)
    return dict(unit=round(unit, 6), cells=rows), room(out, HARD)


def sheet(name, s):
    views = roles.views(s)
    cells = {f"{p}{i}": small(f"{s['of']}-{p}-{s['part']}-{v}") for p in s["poses"] for i, v in enumerate(views)}
    known, used = packed(name, s["of"], cells)
    return dict(known, turns=s.get("turns", 16), views=len(views)), used


def lamps(name, poses, views):
    """The lit lamp of each view that shows any of it."""
    return packed(f"{name}lamp", name, {f"{p}{v}": small(f"{name}-{p}-lamp-{v}") for p in poses for v in range(views.get(p, 9))})


def grid(n):
    c = (np.arange(n) + 0.5) / n * 2 - 1
    return np.meshgrid(c, c)


def soft(name, level, colour):
    a = np.dstack([np.broadcast_to(np.array(colour, float), (*level.shape, 3)), np.clip(level, 0, 1)])
    save(a, name)
    return room(a, SOFT)


def shadow(name):
    """As seen from above, with the front at the top. The watch turns it, then flattens it by how high the eye is over how far."""
    x, y = grid(48)
    across, along = REACH[name]
    edge = 1.35 * max(across, along)
    x, y = x * edge, y * edge
    far = ((abs(x) / across) ** 2.6 + (abs(y) / along) ** 2.6) ** (1 / 2.6)
    return soft(f"{name}shadow", (0.62 if name == "keeper" else 0.42) * np.clip((1.32 - far) / 0.75, 0, 1) ** 1.3, (0, 0, 0))


def blades():
    """Four blades from above, blurred by their turning. The watch turns the picture and flattens it as `rotor` says."""
    x, y = grid(64)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    part = (a / (math.pi / 2)) % 1
    level = 0.18 + 0.62 * np.clip(1 - part / 0.62, 0, 1) ** 1.2
    return soft("rotor", level * (r > 0.14) * np.clip((0.98 - r) * 16, 0, 1), (0.10, 0.09, 0.085))


def rotor():
    """For each view, the hub's place from the flyer's middle, then where the rotor's own right and front point: right and up, in squares."""
    shot, out = roles.SHOTS["flyer"], {}

    def seen(p, tilt, view):
        x, y, z = p
        t, a = math.radians(tilt), -view * math.pi / 8
        y, z = y * math.cos(t) - z * math.sin(t), y * math.sin(t) + z * math.cos(t)
        x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
        k = shot["away"] / (shot["away"] + y)
        return np.array([x * k, shot["eye"] + (z - shot["eye"]) * k]) * shot["scale"]

    for pose, tilt in TILTS.items():
        for v in (k * 8 / SIDES for k in range(SIDES + 1)):
            hub = seen(HUB, tilt, v)
            right = (seen((ROTOR, 0, HUB[2]), tilt, v) - seen((-ROTOR, 0, HUB[2]), tilt, v)) / 2
            front = (seen((0, -ROTOR, HUB[2]), tilt, v) - seen((0, ROTOR, HUB[2]), tilt, v)) / 2
            out[f"{pose}{v:g}"] = [round(float(k), 4) for k in (*hub, *right, *front)]
    return out


def flyer():
    """The flyer's pictures for `pictures` of a model: idle, aiming, attacking and asleep from `SIDES` and one more each, then their lamps. Only one that faces the player aims or attacks, and one asleep has a quarter of the sides."""
    shot = roles.SHOTS["flyer"]
    taken = {}

    def picture(pose, part, view):
        if pose in ("aim", "attack") and view > AIMS_TO:
            pose = "idle"
        if pose == "asleep":
            view = view // 4 * 4
        key = f"flyer-{pose}-{part}-{view * 8 / SIDES:g}"
        if key not in taken:
            taken[key] = small(key) if part != "lamp" or pose != "asleep" else np.zeros((1, 1, 4))
        a = taken[key]
        return a, a.shape[1] / 2, a.shape[0] / 2 + shot["middle"] * shot["grain"]

    return [picture(pose, part, view) for part in ("all", "lamp") for pose in (*TILTS, "asleep") for view in range(SIDES + 1)], shot["scale"] / shot["grain"]


def heavy(grain, sides):
    """The heavy's pictures for `pictures` of a model, from `sides` and one more: rolling, half a link on, about to strike and striking, then their lamps. It only strikes at who it faces."""
    shot = roles.SHOTS["heavy"]
    taken = {}

    def picture(pose, part, view):
        if pose in ("warn", "strike") and view * 4 > sides:
            pose = "roll"
        if pose == "rolled" and part == "lamp":
            pose = "roll"
        key = f"heavy-{pose}-{part}-{view * 8 / sides:g}"
        if key not in taken:
            taken[key] = small(key, grain)
        a = taken[key]
        return a, a.shape[1] / 2, a.shape[0] / 2 + (shot["middle"] - HEAVY_MIDDLE) * grain

    return [picture(pose, part, view) for part in ("all", "lamp") for pose in ("roll", "rolled", "warn", "strike") for view in range(sides + 1)], 1 / grain


def limb(name):
    """Of a piece of the big machine, by the place of its lower joint: how far down the eye looks, then from the front round to the back."""
    shot = roles.LIMBS[name]
    out = []
    for row, pitch in enumerate(shot["pitches"]):
        for view in range(roles.limb_views(shot)):
            image = np.asarray(Image.open(roles.RAW / f"limb-{name}-{row}-{view}.png")).astype(np.float32) / 255
            a = np.dstack([image[..., :3] * image[..., 3:], image[..., 3]])
            n = round(shot["frame"] * shot["grain"])
            a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.BOX)) for k in range(4)])
            a[..., :3] /= np.maximum(a[..., 3:], 1e-3)
            out.append((a, n / 2, n / 2 + joints(name, pitch) / 2))
    return out, 1 / shot["grain"]


def joints(name, pitch):
    """How many pixels its joints are from each other."""
    return roles.LIMBS[name]["long"] * math.cos(math.radians(pitch)) * roles.LIMBS[name]["grain"]


def flyer_blades():
    """`rotor` for the pictures of `flyer` whose blades turn."""
    known = rotor()
    return [k for pose in TILTS for v in range(SIDES + 1) for k in known[f"{'idle' if v > AIMS_TO else pose}{v * 8 / SIDES:g}"]]


def glow():
    x, y = grid(48)
    return soft("glow", np.clip(1 - np.hypot(x, y), 0, 1) ** 2.2 * 0.8, (1.0, 0.62, 0.22))


def drops():
    """Three moments of water, then three of sparks, side by side."""
    chance = np.random.default_rng(4)
    out = np.zeros((48, 32 * 6, 4))
    for i in range(6):
        water = i < 3
        for k in range(26 if water else 30):
            way, start = chance.uniform(-1, 1), chance.uniform(0, 1)
            far = (start + i % 3 / 3) % 1
            y = 1 + far * 45
            x = 16 + way * (3 + 11 * far)
            long = 2 if water else 3
            for j in range(long):
                yy, xx = int(y + j), int(x + way * j * 0.5)
                if 0 <= yy < 48 and 0 <= xx < 32:
                    out[yy, i * 32 + xx] = (0.75, 0.88, 0.95, 1) if water else (1, 0.85 - 0.5 * far, 0.40 - 0.35 * far, 1)
    save(out, "drops")
    return room(out, HARD)


def main():
    roles.PICTURES.mkdir(parents=True, exist_ok=True)
    known, used = {}, {}
    for name, s in roles.SHEETS.items():
        known[name], used[name] = sheet(name, s)
    keeper, used["keeperlamp"] = lamps("keeper", ["bowed", "up", "block", "lever"], {"lever": 5})
    flyer, used["flyerlamp"] = lamps("flyer", ["idle", "attack"], {})
    for name in REACH:
        used[f"{name}shadow"] = shadow(name)
    used["rotor"], used["glow"], used["drops"] = blades(), glow(), drops()
    data = dict(sheets=known, lamps=dict(keeper=keeper, flyer=flyer), rotor=rotor(), reach={n: round(1.35 * max(r) * roles.SHOTS[n]["scale"], 4) for n, r in REACH.items()})
    (roles.PICTURES / "cast.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
    for name, size in used.items():
        print(f"{name:14} {len(known[name]['cells']) if name in known else '':3} {size / 1024:7.0f} KB")
    for who in ("keeper", "flyer"):
        print(who, round(sum(s for n, s in used.items() if n.startswith(who) or who == "flyer" and n == "rotor") / 1024), "KB")


if __name__ == "__main__":
    main()
