"""Star Deck's one room: its squares, its parts and where the pictures of it are taken from. Lengths are in squares, x to the east and y to the north."""
import math
import random
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "out" / "star"
RAW = OUT / "raw"

SCREEN, FOCAL, EYE = 466, 233.0, 0.64
ROOF, RAISED = 2.5, 1.0
SILL, HEAD = 0.72, 2.10
STEPS = 6
# Blender takes no lens under 1 mm, and one as long as the sensor is wide sees only 53 degrees across.
SENSOR = 10.0
EXPOSURE = 0.55

# What a letter of the map stands for is in PARTS. ◥ is a square cut in half, with a piece of the window across it.
MAP = """
PRPPP#######
P....◥######
R.....◥#####
P......◥####
V.......◥###
P........◥##
R.........◥#
P..........P
V..........R
P..........D
R..........P
PPRPDPRPVPPP
""".split()[::-1]
PARTS = {"P": "plain", "R": "ribbed", "V": "pipes", "D": "door"}
GALLERY = (1, 8, 4, 11)
STAIRS = (1, 5, 3, 8)
# Both ends of the window's foot.
WINDOW = ((5, 11), (11, 5))
BAYS = 6
LONG = math.sqrt(2)

HEIGHTS = {"plain": ROOF, "ribbed": ROOF, "pipes": ROOF, "door": ROOF, "jambl": ROOF, "jambr": ROOF, "sill": SILL, "head": ROOF - HEAD, "shutter": HEAD - SILL, "ledge": RAISED, "railing": 0.42, "flight": 1.45}
FOOT = {"head": HEAD, "shutter": SILL}
WIDTHS = {"jambl": LONG, "jambr": LONG, "sill": LONG, "head": LONG, "shutter": LONG, "flight": 3.0}
# The height that lies level in a part's pictures. Others are the eye's.
LEVEL = {"head": 2.3, "railing": 0.21}
OPEN = ("jambl", "jambr", "railing", "flight")
# What stands on either side of a part when its picture is taken.
BESIDE = {"jambl": ("plain", "sill+head"), "jambr": ("sill+head", "plain"), "sill": ("sill", "sill"), "flight": (None, None)}

STEP, MOST = 0.14, 10
SLANTS = [math.exp(k * STEP) for k in range(-MOST, MOST + 1)]
OVER = 4
# How wide each part's three pictures are. They are as high as keeps 1.6 pixels to 1 along the wall.
SIZES = (64, 48, 24)
ROWS_PER_SQUARE = (64, 40, 20)

# Where the planet's middle is, by its heading and how high it is, how far its rim is from that, and how far the picture reaches, in degrees.
PLANET_AT, PLANET, SKY_REACH = (27.0, -12.0), 36.0, 43.0

LAMPS = [(2.0, 9.4, ROOF), (5.5, 6.5, ROOF), (2.5, 2.5, ROOF), (6.5, 2.5, ROOF), (9.5, 4.5, ROOF)]
PEDESTALS = [(7.05, 7.95), (8.35, 6.65)]
BENCHES = [(4.75, 4.05), (6.85, 1.95)]
TELESCOPE = (3.35, 9.75)
# One mug, afloat once the ring has stopped.
MUG = (7.25, 5.0, 0.62)

# How each thing is photographed: where it is, how high its feet are, from how far, facing which ways, and how much of it the picture holds, up and across. The telescope is seen from the gallery and from the deck by turns.
SHOTS = {
    "pedestal0": (PEDESTALS[0], 0.0, 2.6, [-45, -15, 15, 45, 75, 105, 135], 0.72, 0.62),
    "pedestal1": (PEDESTALS[1], 0.0, 2.6, [-45, -15, 15, 45, 75, 105, 135], 0.72, 0.62),
    "bench": (BENCHES[0], 0.0, 2.6, [i * 22.5 for i in range(16)], 0.36, 1.62),
    "telescope": (TELESCOPE, RAISED, 3.0, [i * 22.5 for i in range(16)], 0.80, 0.88),
    "lamp": (LAMPS[1], ROOF, 2.6, [45], 0.40, 0.60),
    "mug": (MUG, MUG[2], 2.6, [i * 45 for i in range(8)], 0.26, 0.34),
}
LOW = {"lamp": -0.36, "mug": -0.05, "pedestal0": -0.03, "pedestal1": -0.03, "bench": -0.05, "telescope": -0.03}

# Its name, x, y, heading from north to the east, and how high the feet are.
VIEWS = [("deck", 8.4, 1.9, -7, 0.0), ("window", 5.1, 4.4, 45, 0.0), ("gallery", 2.1, 8.7, 97, RAISED), ("back", 7.9, 6.6, 226, 0.0), ("planet", 6.7, 6.6, 40, 0.0)]


def stars():
    """Each star's heading, how high it is, both in degrees, and how bright."""
    chance = random.Random(61)
    out = []
    while len(out) < 150:
        heading, up = chance.uniform(-60, 150), chance.uniform(-20, 60)
        away = math.degrees(math.acos(min(1, math.sin(math.radians(up)) * math.sin(math.radians(PLANET_AT[1])) + math.cos(math.radians(up)) * math.cos(math.radians(PLANET_AT[1])) * math.cos(math.radians(heading - PLANET_AT[0])))))
        if away > PLANET + 3:
            out.append((heading, up, 0.25 + 0.75 * chance.random() ** 2.5))
    return out


def faces():
    """Each piece of wall: its part, its left end as the viewer sees it, which way it runs, and how long it is."""
    out = []
    solid = lambda x, y: MAP[y][x] not in ".◥"
    for y, row in enumerate(MAP):
        for x, c in enumerate(row):
            if solid(x, y):
                continue
            for (dx, dy), left, way in (((0, 1), (0, 1), (1, 0)), ((0, -1), (1, 0), (-1, 0)), ((1, 0), (1, 1), (0, -1)), ((-1, 0), (0, 0), (0, 1))):
                there = MAP[y + dy][x + dx]
                if there in PARTS:
                    out.append((PARTS[there], (x + left[0], y + left[1]), way, 1.0))
            if c == "◥":
                bay = x - WINDOW[0][0]
                parts = ["jambl"] if bay == 0 else ["jambr"] if bay == BAYS - 1 else ["sill", "head"]
                out += [(p, (x, y + 1), (1 / LONG, -1 / LONG), LONG) for p in parts]
    return out


def runs():
    """Everything that stands upright: its part, its left end, which way it runs, how long it is and how high its foot is."""
    out = [(name, at, way, long, 0.0) for name, at, way, long in faces()]
    for at, way in ledges():
        out += [("ledge", at, way, 1.0, 0.0), ("railing", at, way, 1.0, RAISED)]
    return out + [("flight", (STAIRS[2], STAIRS[1]), (0, 1), 3.0, 0.0)]


def ledges():
    """The sides of the gallery that show, with their rails."""
    left, foot, right, top = GALLERY
    out = [((right, y), (0, 1)) for y in range(foot, top)]
    return out + [((x, foot), (1, 0)) for x in range(STAIRS[2], right)]


def framing(part, slant):
    """How a part is photographed so that its right edge is `slant` times farther than its left one: from how far, how much that turns the camera, and what the picture spans, all one square ahead."""
    wide, foot = WIDTHS.get(part, 1.0), FOOT.get(part, 0)
    top = foot + HEIGHTS[part]
    ratio = max(slant, 1 / slant)
    depth = 2.0 * max(1, wide * 0.75)
    turn = 2 * depth * (ratio - 1) / (ratio + 1) / wide
    if turn > 0.96:
        turn = 0.96
        depth = turn * wide / 2 * (ratio + 1) / (ratio - 1)
    if slant < 1:
        turn = -turn
    across = math.sqrt(1 - turn * turn)
    z0, z1 = depth - turn * wide / 2, depth + turn * wide / 2
    return dict(depth=depth, turn=turn, across=across, near=min(z0, z1), left=-across * wide / 2 / z0, right=across * wide / 2 / z1, high=max((top - EYE) / z for z in (z0, z1)), low=min((foot - EYE) / z for z in (z0, z1)))
