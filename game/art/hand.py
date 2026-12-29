"""Makes the watch's pictures of the finished gun with each of its heads, of the opening, from its renders and Star Deck's, of the name and of steam, of its end, and its fonts. `bake.py` runs this first."""

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter

import letters
import horizon
import lines
import plan as K
import reel
import slices

# The planet from a window: how many pixels of it, and how many times as wide all of it would be.
PLANET_WIDE, PLANET_TALL, PLANET_PART = 520, 300, 1.55
# Its near side has nothing but these squares.
SHIP_RACKS = (5, 21)
# How long the ship is in squares, as in petrel.py, and how many pixels a square of it gets.
SHIP_LONG, SHIP_PIXELS = 30, 28
STAR = K.OUT.parent / "star" / "raw"
# Of the watch's pixels in one of the render's.
GRAIN = 0.228
# Each of the gun's heads, and where its shots leave it, of the render.
HEADS = {"bolts": (0.41, 0.36), "charges": (0.41, 0.38), "spent": (0.41, 0.38), "arc": (0.404, 0.352), "rivets": (0.419, 0.386), "flares": (0.419, 0.367), "linkblue": (0.40, 0.32), "linkorange": (0.40, 0.32)}
# Where lightning leaves the arc's head, its top first, and each rivet its own barrel, from the left.
ARC_TIPS = (0.406, 0.059), (0.198, 0.270), (0.613, 0.258)
BARRELS = (0.231, 0.396), (0.326, 0.392), (0.418, 0.386), (0.512, 0.385), (0.603, 0.381)
# What the watch puts at the gun's place on its screen, of the render.
MIDDLE = 0.40, 0.42
# The row of the watch's pixels from which every head's gun is the same, and shares one picture.
SAME = 140
# How bright a pixel is without a lamp on the gun, when it shines by itself, and how much stronger its colour gets.
SHINES, STRONGER = 0.40, 1.35
SPACE = np.array([4, 5, 10]) / 255
# The opening's picture. Of its side: how wide the planet is, and where that starts.
OUTSIDE, STARS = 466, 260
PLANET_ACROSS, PLANET_LEFT, PLANET_DOWN = 2.1, -0.85, 0.42
STEAM_WIDE = 40
# How solid the middle of a puff is, from a young one to one that is nearly gone.
STEAM = (0.64, 0.50, 0.34, 0.16)


def small(a, size):
    """Resized with its colour kept apart from how solid it is, so that no rim gets dark."""
    a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]]).astype(np.float32)
    a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize(size, Image.BOX)) for k in range(4)])
    solid = a[..., 3:] > 0.5
    return np.concatenate([a[..., :3] / np.maximum(a[..., 3:], 1e-3) * solid, solid], 2)


def opened(name):
    return np.asarray(Image.open(STAR / f"{name}.png").convert("RGBA")).astype(np.float32) / 255


def save(a, name):
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(name, optimize=True)


def box(solid):
    rows, columns = np.nonzero(solid)
    return columns.min(), rows.min(), columns.max() + 1, rows.max() + 1


def gun():
    out = K.APP / "resources" / "held"
    out.mkdir(exist_ok=True)
    pictures, muzzles = {}, []
    from_middle = lambda at: [round((at[0] - MIDDLE[0]) * wide), round((at[1] - MIDDLE[1]) * tall)]
    for name, muzzle in HEADS.items():
        a, alone = opened(f"gun-{name}"), opened(f"gun-{name}-lit")
        tall, wide = (round(k * GRAIN) for k in a.shape[:2])
        a, alone = small(a, (wide, tall)), small(alone, (wide, tall))
        a[SAME:] = 0
        shines = (alone[..., :3].max(2) > SHINES) & (a[..., 3] > 0)
        grey = alone[..., :3].mean(2, keepdims=True)
        a[shines, :3] = np.clip(grey + (alone[..., :3] - grey) * STRONGER, 0, 1)[shines]
        pictures[name], pictures[f"{name}-lit"] = a, a * shines[..., None]
        muzzles.append(from_middle(muzzle))
    body = small(opened("gun-body"), (wide, tall))
    body[:SAME] = 0
    names = [*HEADS, *(f"{name}-lit" for name in HEADS), "body"]
    places = {name: [0, 0] for name in names}
    pictures = {name: a for name, a in {**pictures, "body": body}.items() if a[..., 3].any()}
    for name, a in pictures.items():
        left, top, right, foot = box(a[..., 3])
        save(a[top:foot, left:right], out / f"{name}.png")
        places[name] = [round(left - MIDDLE[0] * wide), round(top - MIDDLE[1] * tall)]
    ids = {name: "Held" + name.replace("-lit", "Lit") for name in pictures}
    rows = "\n".join(f'    <bitmap id="{id}" filename="{name}.png" dithering="none" automaticPalette="false"/>' for name, id in ids.items())
    (out / "held.xml").write_text(f"<resources>\n<drawables>\n{rows}\n</drawables>\n</resources>\n")
    (K.APP / "source" / "Held.mc").write_text(f"""// Written by art/hand.py.
import Toybox.Lang;

enum {{ {", ".join(f"HEAD_{name.upper()}" for name in HEADS)} }}
// The pictures: each head, what shines on each, and the rest of the gun.
const HELD_LIT = {len(HEADS)};
const HELD_BODY = {2 * len(HEADS)};
// From the gun's place on the screen to the left and top of each picture, and to where each head's shots leave it.
const HELD_AT = {[places[name] for name in names]} as Array<Array<Number> >;
const MUZZLES = {muzzles} as Array<Array<Number> >;
const ARC_TIPS = {[from_middle(at) for at in ARC_TIPS]} as Array<Array<Number> >;
const BARRELS = {[from_middle(at) for at in BARRELS]} as Array<Array<Number> >;
// How far down its picture the planet's edge is at its middle, of 1.
const PLANET_TOP = {round(0.085 * PLANET_WIDE * PLANET_PART / PLANET_TALL, 3)};
// The night outside, among the parts of a wall.
const SPACE_PART = {K.NAMES.index('space')};

function heldPictures() as Array<ResourceId?> {{
    return [{", ".join(f"Rez.Drawables.{ids[name]}" if name in ids else "null" for name in names)}] as Array<ResourceId?>;
}}
""")


def outside():
    """Tern over the planet, as the opening shows it."""
    side = OUTSIDE * 2
    planet = Image.open(STAR / "planet.png").convert("RGB").resize((round(side * PLANET_ACROSS),) * 2, Image.LANCZOS)
    sky = Image.new("RGB", (side, side), tuple(int(k * 255) for k in SPACE))
    chance = np.random.default_rng(12)
    for x, y, bright in zip(chance.uniform(0, side, STARS), chance.uniform(0, side, STARS), chance.uniform(0.15, 1, STARS) ** 2):
        sky.paste(tuple(int(k * bright) for k in (235, 240, 255)), (int(x), int(y), int(x) + 1 + round(bright * 2), int(y) + 1 + round(bright * 2)))
    sky = np.asarray(sky).astype(np.float32) / 255
    under = np.zeros_like(sky)
    left, top = round(side * PLANET_LEFT), round(side * PLANET_DOWN)
    seen = np.asarray(planet).astype(np.float32)[max(0, -top):side - top, max(0, -left):side - left] / 255
    under[max(0, top):max(0, top) + seen.shape[0], max(0, left):max(0, left) + seen.shape[1]] = seen
    # The planet's night lies on the left, away from the sun.
    x, y = np.meshgrid(np.linspace(0, 1, side), np.linspace(0, 1, side))
    day = np.clip((1.45 - x - 0.35 * y) / 1.1, 0.10, 1)[..., None]
    back = np.maximum(under * day, sky * (under.max(2, keepdims=True) < 0.05))
    front = np.asarray(Image.open(K.OUT / "raw" / "outside.png").convert("RGBA").resize((side, side), Image.LANCZOS)).astype(np.float32) / 255
    a = back * (1 - front[..., 3:]) + front[..., :3] * front[..., 3:]
    lamps = Image.fromarray((np.clip(front[..., :3] * front[..., 3:] - 0.75, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(side / 90))
    a = Image.fromarray((np.clip(a + np.asarray(lamps) / 255 * 0.9, 0, 1) * 255).astype(np.uint8)).resize((OUTSIDE, OUTSIDE), Image.BOX)
    a.save(K.APP / "resources" / "kit" / "outside.png", optimize=True)


def wren():
    """Wren asleep, in the capsule's cold light, and the frost on its glass."""
    side = 311
    face = np.asarray(Image.open(K.HERE / "wren.jpg").convert("RGB").crop((36, 14, 476, 454)).resize((side, side), Image.LANCZOS)).astype(np.float32) / 255
    y = np.linspace(0, 1, side)[:, None, None]
    face = face ** 1.08 * (np.array([0.80, 0.95, 1.10]) * (1 - y) + np.array([1.10, 0.94, 0.78]) * y)
    steps = np.array([31, 63, 31])
    save(np.floor(np.clip(face, 0, 1) * steps + np.random.default_rng(3).random((side, side, 1))).clip(0, steps) / steps, K.APP / "resources" / "kit" / "wren.png")
    side = 233
    chance = np.random.default_rng(8)
    ice = np.zeros((side, side))
    for many, much in ((5, 0.34), (13, 0.26), (39, 0.22), (156, 0.18)):
        ice += much * np.asarray(Image.fromarray((chance.random((many, many)) * 255).astype(np.uint8)).resize((side, side), Image.BICUBIC)) / 255
    # Needles of ice grow in from the rim.
    needles = Image.new("L", (side * 2,) * 2, 0)
    pen = ImageDraw.Draw(needles)
    for _ in range(340):
        way, far = chance.uniform(0, 2 * np.pi), chance.uniform(0.62, 1.04)
        x, z = side * (1 + far * np.cos(way)), side * (1 + far * np.sin(way))
        way += np.pi + chance.uniform(-0.7, 0.7)
        long = chance.uniform(18, 96)
        pen.line((x, z, x + long * np.cos(way), z + long * np.sin(way)), int(chance.uniform(90, 230)), 2)
    needles = np.asarray(needles.resize((side, side), Image.LANCZOS)) / 255
    colour = (np.array([0.62, 0.76, 0.88]) + 0.42 * (ice - 0.35)[..., None] + 0.5 * needles[..., None]).clip(0, 1)
    save(np.dstack([colour, (0.80 + 0.36 * ice + 0.3 * needles).clip(0, 0.985)]), K.APP / "resources" / "kit" / "frost.png")


def planet():
    """The planet as the station's windows show it: the upper part of it, with its thin air."""
    side = round(PLANET_WIDE * PLANET_PART)
    a = Image.open(STAR / "planet.png").convert("RGB").resize((side, side), Image.LANCZOS)
    left = (side - PLANET_WIDE) // 2
    a = a.crop((left, 0, left + PLANET_WIDE, PLANET_TALL))
    b = np.asarray(a).astype(np.float32) / 255
    # Night comes up from its left.
    x = np.linspace(0, 1, PLANET_WIDE)[None, :, None]
    b = b * np.clip(0.42 + 0.9 * x, 0, 1.08)
    # The glow must be all gone at the picture's own edges, against the black round it.
    x, y = np.meshgrid(np.linspace(0, 1, PLANET_WIDE), np.linspace(0, 1, PLANET_TALL))
    b = b * np.clip(np.minimum(np.minimum(x, 1 - x) * 9, y * 14), 0, 1)[..., None]
    # Its thin air fades more slowly than 16 bits can show, so each pixel goes to one of the two nearest colours.
    steps = np.array([31, 63, 31])
    half = b.reshape(PLANET_TALL // 2, 2, PLANET_WIDE // 2, 2, 3).mean((1, 3))
    for a, name in ((b, "planet"), (half, "planetfar")):
        a = np.where(a > 0.004, np.floor(np.clip(a, 0, 1) * steps + np.random.default_rng(5).random((*a.shape[:2], 1))).clip(0, steps) / steps, 0)
        save(a, K.APP / "resources" / "kit" / f"{name}.png")


def petrel():
    """The ship that passes the Star Deck, each of its two pictures as wide as she is long."""
    for name in ("petrelfar", "petrelnear"):
        a = np.asarray(Image.open(K.OUT / "raw" / f"{name}.png").convert("RGBA")).astype(np.float32) / 255
        a = small(a, (round(SHIP_LONG * SHIP_PIXELS), round(a.shape[0] / a.shape[1] * SHIP_LONG * SHIP_PIXELS)))
        a[..., 3] = a[..., 3] > 0.5
        if name == "petrelnear":
            first, last = (k * SHIP_PIXELS for k in SHIP_RACKS)
            assert not a[:, :first, 3].any() and not a[:, last:, 3].any()
            a = a[:, first:last]
        save(a * a[..., 3:], K.APP / "resources" / "kit" / f"{name}.png")


def steam():
    """A ragged puff, its edge soft, as it thins out."""
    chance = np.random.default_rng(7)
    c = (np.arange(STEAM_WIDE) + 0.5) / STEAM_WIDE * 2 - 1
    x, y = np.meshgrid(c, c)
    for n, solid in enumerate(STEAM):
        cloud = sum(np.asarray(Image.fromarray(chance.random((grain, grain)).astype(np.float32)).resize((STEAM_WIDE, STEAM_WIDE), Image.BICUBIC)) * much for grain, much in ((4, 0.5), (7, 0.3), (13, 0.2)))
        far = np.hypot(x, y) + (cloud - 0.5) * 0.9
        level = np.clip((0.85 - far) / 0.7, 0, 1) * np.clip((1 - np.hypot(x, y)) * 5, 0, 1)
        shade = 0.80 + 0.2 * np.clip(cloud + (x - y) * 0.15, 0, 1)
        save(np.dstack([shade * k for k in (0.94, 0.98, 1.0)] + [level * solid]), K.MADE / f"steam{n}.png")


def farewell():
    """What the end's film shows: Tern and the Petrel in slices, the window it is seen by, the player's own capsule and the frost that comes last."""
    kit = K.APP / "resources" / "farewell"
    kit.mkdir(exist_ok=True)
    raw = K.OUT / "raw"
    slices.main(raw, kit)
    own = Image.open(raw / "own13.png").convert("RGB").resize((lines.PIXELS, lines.PIXELS), Image.LANCZOS)
    save(np.asarray(own).astype(np.float32) / 255 * np.array([0.92, 0.94, 1.0]), kit / "own.png")
    save(port(), kit / "port.png")
    save(rim(), kit / "rim.png")
    (K.APP / "source" / "Farewell.mc").write_text(f"""// Written by art/hand.py.
import Toybox.Lang;

// How wide the view was that the pictures' places are measured in, in pixels.
const FILMED = {lines.PIXELS}.0;
// How far from Tern's middle the film starts, how much farther each step takes it, and how much nearer than that the Keeper's lamp is.
const TERN_FIRST = {lines.TERN_FIRST};
const TERN_GROWS = {lines.TERN_GROWS};
const TERN_LAMP_NEAR = {lines.TERN_LAMP};
// How far off the ship is first, how many steps she comes, and how much nearer each of them takes her.
const SHIP_FIRST = {lines.SHIP_FIRST:.3f};
const SHIP_STEPS = {lines.SHIP_STEPS};
const SHIP_NEARS = {lines.SHIP_NEARS};
const SHIP_DOWN = {lines.SHIP_DOWN};
""")
    reel.main()


def rim():
    """The window's glass as it freezes over from its edge: long crystals with others at 60 degrees off them."""
    side, fine, many = 233, 4, 26
    chance = np.random.default_rng(9)
    white = Image.new("L", (side * fine,) * 2, 0)
    pen = ImageDraw.Draw(white)

    def crystal(x, y, way, long, wide, depth):
        step, gone, gap, turn = 0.012, 0.0, chance.uniform(0.03, 0.09), 1
        bend = chance.uniform(-0.010, 0.010)
        while gone < long:
            left = 1 - gone / long
            u, v = x + np.cos(way) * step, y + np.sin(way) * step
            pen.line([(k + 1) / 2 * side * fine for k in (x, y, u, v)], int(120 + 135 * left), max(2, round(wide * (0.25 + 0.75 * left) * side * fine / 2)))
            x, y, way, gone, gap = u, v, way + bend, gone + step, gap - step
            if depth and gap <= 0:
                gap, turn = chance.uniform(0.035, 0.10), -turn
                crystal(x, y, way + turn * np.pi / 3, (long - gone) * chance.uniform(0.25, 0.6), wide * 0.62, depth - 1)

    for i in range(many):
        way = (i + chance.uniform(-0.4, 0.4)) / many * 2 * np.pi
        crystal(1.05 * np.cos(way), 1.05 * np.sin(way), way + np.pi + chance.uniform(-0.55, 0.55), chance.uniform(0.28, 0.80), chance.uniform(0.014, 0.026), 2)
    sharp = white.resize((side, side), Image.BOX)
    ice = np.asarray(sharp).astype(np.float32) / 255
    halo = np.asarray(sharp.filter(ImageFilter.GaussianBlur(4))).astype(np.float32) / 255
    cloud = sum(much * np.asarray(Image.fromarray((chance.random((grain, grain)) * 255).astype(np.uint8)).resize((side, side), Image.BICUBIC)) / 255 for grain, much in ((7, 0.4), (19, 0.35), (60, 0.25)))
    c = np.linspace(-1, 1, side)
    far = np.hypot(*np.meshgrid(c, c)) + (cloud - 0.5) * 0.25
    sheet = np.clip((far - 0.50) / 0.42, 0, 1) ** 1.2 * 0.80 + 0.55 * halo
    # The middle stays clear for the words.
    solid = (1 - (1 - np.clip(sheet, 0, 0.92)) * (1 - ice)) * np.clip((far - 0.27) / 0.16, 0, 1)
    pale = np.clip(ice + 0.45 * np.clip((far - 0.75) / 0.25, 0, 1) + 0.35 * (cloud - 0.5), 0, 1)[..., None]
    return np.dstack([np.array([0.46, 0.68, 0.90]) * (1 - pale) + np.array([0.96, 0.99, 1.0]) * pale, solid.clip(0, 0.985)])


def port():
    """A capsule's window from inside: a padded rim round eight sides of glass."""
    side = lines.PIXELS * 2
    x, y = np.meshgrid(*[(np.arange(side) + 0.5) / side * 2 - 1] * 2)

    def off(wide, tall, cut):
        """How far out of the eight sides a place is."""
        a, b = abs(x) - wide, abs(y) - tall
        return np.maximum(np.maximum(a, b), (abs(x) + abs(y) - wide - tall + cut) / np.sqrt(2))

    glass = off(0.76, 0.80, 0.36)
    # The pads swell between their seams.
    way = np.arctan2(y, x) / np.pi * 8
    seam = abs((way + 0.5) % 1 - 0.5) * 2
    swell = np.clip(1 - ((glass - 0.19) / 0.15) ** 2, 0, 1) ** 0.5 * np.clip(seam * 5, 0, 1) ** 0.4
    high = np.where(glass < 0.045, np.clip(1 - ((glass - 0.022) / 0.024) ** 2, 0, 1) ** 0.5 * 0.35, swell * 0.9)
    high = gaussian_filter(high, 3)
    dy, dx = np.gradient(high, 2 / side)
    long = np.sqrt(1 + (dx * 0.16) ** 2 + (dy * 0.16) ** 2)
    # Cold light comes in by the glass, and a little warm light from behind the head.
    from_glass = np.clip((-(x * dx + y * dy) * -0.16 / np.maximum(np.hypot(x, y), 0.1)) / long + 0.18, 0, 1)
    from_above = np.clip((0.55 + dy * 0.10) / long, 0, 1)
    pad, rim = np.array([0.34, 0.30, 0.26]), np.array([0.26, 0.30, 0.36])
    skin = np.where((glass < 0.045)[..., None], rim, pad * (0.35 + 0.65 * np.clip(high * 1.4, 0, 1))[..., None])
    a = skin * (from_above[..., None] * np.array([0.75, 0.62, 0.50]) + from_glass[..., None] * np.array([0.35, 0.55, 0.85]))
    a *= np.clip(1.25 - 0.9 * np.clip(glass, 0, 1), 0, 1)[..., None]
    a += np.random.default_rng(2).normal(0, 0.006, (side, side, 1))
    solid = np.clip(glass * side / 4 + 0.5, 0, 1)
    whole = np.dstack([np.clip(a, 0, 1), solid]).reshape(lines.PIXELS, 2, lines.PIXELS, 2, 4).mean((1, 3))
    return whole


def main():
    K.MADE.mkdir(parents=True, exist_ok=True)
    gun()
    outside()
    planet()
    horizon.main()
    wren()
    farewell()
    letters.main(K.APP / "resources")
    steam()
