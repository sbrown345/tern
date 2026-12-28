"""Tern's parts, and its levels in their order. The levels are one file each in ../levels. demos/kitbash/art/kit.py has what the letters of their maps mean."""
import importlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
APP = HERE.parent
OUT = APP.parents[1] / "out" / "tern"
sys.path += [str(p) for p in (HERE.parents[1] / "kitbash" / "art", APP / "levels", HERE / "cast") if str(p) not in sys.path]

import numpy as np

import roles
from kit import *

# Letters that put a part on the sides of a solid square. A level can give one of them another part, and each digit is a prop of the level's own.
# P panel  B rib  V pipes  S shelves  J Wren's arrow  Y the way on  O the night outside  Z a hole that is mended  A the panel for a wall across a square  c crate
# W panel with a lit window over it, in a hall
# D door  G door that a script opens  K cracked wall  H hull with a blue stripe
PARTS = {"P": "panel", "B": "ribs", "V": "pipes", "S": "shelves", "J": "arrow", "Y": "way", "O": "space", "Z": "mended", "c": "crate", "D": "door", "G": "door", "K": "crack", "H": "hull", "W": "panel", "A": "cut"}
WALLS = "PBVSJYOZAW0123456789"
PROPS = ["fuse1", "fuse0", "screen", "air1", "air0", "valve1", "valve0", "button1", "button0", "lever1", "lever0"]
# What a difference of heights puts up, and two panels as one from afar.
HIGH = ["upper", "footing", "flight", "rail", "panels"]
# What goes on over a wall in a hall that is 3.5 squares high, where some rooms have a low ceiling.
LOFTS = ["loft", "lofts", "loftribs", "loftwin", "racks", "hallwalls", "hallracks"]
STACKS = {"panel": ("hallwalls", "loft"), "shelves": ("hallracks", "racks"), "green": ("hallgreen", "mural"), "wild": ("hallwild", "gloom"), "deck": ("halldeck", "deckup"), "cold": ("hallcold", "coldup"), "capsule": ("hallcapsule", "capsuleup"), "coolpipe": ("hallcool", "deckup")}
TRAIN = ["cabside", "cabnose", "cabback"]
# The Garden's: plants and painted sky.
GARDEN = ["green", "greens", "mural", "murals", "hallgreen", "planter", "vines1", "vines0", "sunlamp", "wild", "wilds", "gloom", "glooms", "hallwild", "wildbed", "ivylamp"]
# The Loop's: crew rooms, and a room of screens.
WATCH = ["watcha", "watchb", "live1", "live0", "watchup", "watchclue", "bunk", "locker", "table"]
# The Star Deck's: finished walls, and a window that takes up one side of the room. Its squares go by turns, as a post stands between every two.
STARDECK = ["deck", "deckup", "halldeck", "deckrib", "deckribup", "deckpipe", "deckpipeup", "glassl", "glasslup", "glassr", "glassrup", "deckswitch1", "deckswitch0"]
# Of the hall with the coolant main: that, and the states of the place where it burst.
COOLANT = ["coolpipe", "leak", "leakfull", "leakcold"]
# The Reactor's core.
HEART = ["core0", "core0up", "core1", "core1up", "corelever0", "corelever1"]
# Outside: the skin of the station, the hole that the rock made in it, and masts with a wheel.
SKIN = ["skin", "skinup", "torn", "tornup", "crank1", "crank0", "mastup"]
# The Cold Store: white shells, the sleepers' capsules, one under frost, one that is empty, and the screen that is whole.
WHITE = ["cold", "coldup", "hallcold", "hallcapsule", "coldrib", "coldribup", "capsule", "capsuleup", "frozen1", "frozen0", "own", "ownup", "told1", "told0", "told1up", "told0up"]
# Two squares of a wall as one, from afar. Last, so that the levels that were baked before them still know the others by their numbers.
TWOS = ["decks", "deckups", "hallcool"]
# What the torch lights, and nothing else can.
CELLAR, HALL = ["drain", "drainpipe", "draingate", "drains", "drainpatch", "drainway", "wheel1", "wheel0"], []
DERIVED = {"chasm": "footing"}
NAMES = [*dict.fromkeys(PARTS.values())] + PROPS + HIGH + TRAIN + CELLAR + LOFTS + GARDEN + WATCH + STARDECK + COOLANT + HEART + SKIN + WHITE + [*DERIVED] + TWOS
SLIGHT = (*TWOS, "panels", "upper", "chasm", "arrow", "way", "space", "mended", "drains", "drainpatch", "drainway", "wheel1", "wheel0", *PROPS, *LOFTS, *(p for p in GARDEN if p != "planter"), *(p for p in WATCH if p not in ("bunk", "locker", "table")), *(p for p in STARDECK if p not in ("deck", "deckrib", "glassl", "glassr")), *COOLANT, *HEART, *SKIN, *WHITE)
PAIRS = {"panel": ("panels", 2), "loft": ("lofts", 2), "green": ("greens", 2), "mural": ("murals", 2), "wild": ("wilds", 2), "gloom": ("glooms", 2), "drain": ("drains", 2), "deck": ("decks", 2), "deckup": ("deckups", 2)}
# What a part was, in a level that also shows another time.
THEN = {"wild": "green", "wilds": "greens", "gloom": "mural", "glooms": "murals", "hallwild": "hallgreen", "wildbed": "planter", "ivylamp": "sunlamp", "vines1": "vines0"}
CLIFFS = {}
LONG = ()
DRAWN = ("rail",)
OPEN = ("rail", "flight", "glassl", "glasslup", "glassr", "glassrup")
PANES = ("vines1", "vines0")
WAGON = TRAIN
ICON = "door"
HEIGHTS.update({"crate": EYE, "planter": EYE, "wildbed": EYE, "table": EYE, "watchup": 2.0, "watchclue": 2.0, "mural": 2.0, "murals": 2.0, "gloom": 2.0, "glooms": 2.0, "hallgreen": 3.5, "hallwild": 3.5, "halldeck": 3.5, "hallcold": 3.5, "hallcapsule": 3.5, **{p: 2.0 for p in STARDECK + HEART + SKIN + WHITE if p.endswith("up")}, "deckups": 2.0, "hallcool": 3.5, "upper": 1.0, **{p: 3.5 if "hall" in p else 2.0 for p in LOFTS}, "footing": 1.0, "flight": 1.0, "rail": 1.45, "chasm": 1.0, **{p: 1.36 for p in TRAIN}})

# The fireball, from blast.py.
BLAST_PICTURES, BLAST_PIXELS = 9, 60
BLAST = tuple(f"boom{n}" for n in range(BLAST_PICTURES))

# The names that the engine draws come first, then Tern's own, then those that only some levels load. What has a model needs no picture here, and gets a tiny one.
SPRITES = [(["drone0", "drone1"], 8), (["brute0", "brute1", "brute2"], 8), (["warden0", "warden1"], 8), (["health"], 8), (["ammo"], 8), (["key"], 8), (["barrel"], 8), (["gun"], 8), (["rockets"], 8), (["launcher0", "launcher1"], 8),
           (["rocket0", "rocket1"], 64), (["turned0", "turned1"], 64), *(([n], 0) for n in BLAST), (["puff"], 32),
           (["steam0"], 0), (["steam1"], 0), (["steam2"], 0), (["steam3"], 0), (["grip0", "grip1"], 60), (["hand"], 40), (["spark0", "spark1"], 32), (["eye0", "eye1"], 20), (["blades"], 0), (["shade"], 0),
           ([f"brazier{n}" for n in range(3)], 8), (["lamp"], 56)]

# Made by hand.py from the finished art, apart from what cast/sheets.py makes.
MADE = OUT / "ready"
STEAM = tuple(f"steam{n}" for n in range(4))
READY = {**{n: MADE / f"{n}.png" for n in (*STEAM, *BLAST)}, "blades": APP / "resources" / "cast" / "rotor.png", "shade": APP / "resources" / "cast" / "flyershadow.png"}
SOFT = ("blades", "shade", *STEAM, *BLAST)
SHADE_REACH = 0.28


def sheets():
    """The finished machines. Blender's own Python, which reads this file too, can't load it."""
    import sheets
    return sheets


def people():
    """The mechanic."""
    import people
    return people


def BLADES():
    return sheets().flyer_blades()


MODELS = {
    "flyer": dict(scale=0.333, poses=4, round=32, pictures=lambda: sheets().flyer()),
    "heavy": dict(scale=1.0, poses=4, round=32, pictures=lambda: sheets().heavy(96, 16)),
    "heavysmall": dict(scale=1.0, poses=4, pictures=lambda: sheets().heavy(47, 8)),
    "canister": dict(wide=40, scale=0.55, rise=1.1),
    "medkit": dict(wide=36, scale=0.36, rise=1.8, fold=2, round=32),
    "cells": dict(wide=36, scale=0.36, rise=1.8, fold=2, round=32),
    "charges": dict(wide=40, scale=0.3, rise=1.8, fold=2, round=32),
    "cup": dict(wide=64, scale=0.2, rise=1.4),
    "gunlying": dict(wide=72, scale=0.3, rise=1.4),
    "bush": dict(wide=80, scale=0.5, rise=0.6, round=32, fold=32),
    "tree": dict(wide=96, scale=0.62, rise=0.4, round=32, fold=32),
    "helmet": dict(wide=56, scale=0.17, rise=1.4),
    "chair": dict(wide=60, scale=0.26, rise=1.8, round=48),
    "chairdown": dict(wide=64, scale=0.26, rise=1.8, round=48),
    # The player, on the screens of a level's cameras.
    "you": dict(scale=1.0, views=16, round=16, poses=9, pictures=lambda: people().screens(46, range(1, 2), range(1, 17, 2))),
}
# What the big machine is made of, for a level's `models`.
def liquid():
    import silver_sheets
    return silver_sheets.pictures()


MODELS["silver"] = dict(scale=1.0, poses=15, round=16, pictures=liquid)
def great(name):
    import great_sheets
    return great_sheets.pictures(name)


MODELS.update({n: dict(scale=1.0, poses=1, round=16, pictures=lambda n=n: great(n)) for n in ("greathead", "greatneck")})
LIMBS = ("shin", "thigh", "foot", "arm", "hull")
MODELS.update({n: dict(scale=1.0, poses=len(roles.LIMBS[n]["pitches"]), round=roles.LIMBS[n]["round"], pictures=lambda n=n: sheets().limb(n)) for n in LIMBS})
# For a level that has it in its `small`, what a model is drawn with there, to save memory.
SMALLER = {"heavy": "heavysmall"}
# Real geometry, from mesh.py.
MESHES = ["bench"]
MODEL_OF = {"d": "flyer", "b": "heavy", "o": "canister", "h": "medkit", "a": "cells", "r": "charges"}
EYES = "eye0"
UNLIT = 0xE0D2BE

LAMP = {"dusk": ([0.30, 0.52, 0.50], [0.45, 0.72, 0.62]), "sun": ([0.60, 0.55, 0.42], [1.0, 0.97, 0.82]), "amber": ([0.95, 0.66, 0.34], [1.0, 0.80, 0.42]), "green": ([0.30, 0.85, 0.42], [0.45, 1.0, 0.55]), "red": ([1.0, 0.30, 0.16], [1.0, 0.42, 0.28]), "alarm": ([1.05, 0.19, 0.07], [1.0, 0.42, 0.28]), "blue": ([0.30, 0.45, 0.75], [0.6, 0.8, 1.0]), "white": ([0.92, 0.98, 1.05], [0.92, 0.97, 1.0]), "planet": ([0.62, 0.80, 1.04], [0.7, 0.85, 1.0])}
ROUND_LAMPS = True
RAILED = [p for p in NAMES if p not in ("shelves", "space", "crate", "door", "crack", "flight", "rail", "footing", "chasm", "upper", *TRAIN, *CELLAR, *LOFTS, *GARDEN, *WATCH, *STARDECK, *COOLANT, *HEART, *SKIN, *WHITE, *TWOS)]
STICKS_OUT = [*(p for p in PROPS if p != "screen"), "wheel1", "wheel0", "deckswitch1", "deckswitch0", "corelever0", "corelever1", "crank1", "crank0"]
RAIL_COLOUR = 0x40444C
SELF_LIT = {**{p: (1.0, 0.98, 0.94) for p in ("own", "ownup", "told0", "told0up")}, "told1": (0.8, 0.86, 0.92), "told1up": (0.8, 0.86, 0.92), "watcha": (0.86, 0.90, 0.92), "watchb": (0.86, 0.90, 0.92), "watchup": (0.80, 0.84, 0.88), "watchclue": (0.95, 0.90, 0.85), "live1": (0.80, 0.80, 0.80), "live0": (0.62, 0.62, 0.62), **{p: (0.70, 0.62, 0.52) for p in ("core0", "core0up", "corelever0")}}
STRIPES, RIM_STRIPE = ([0.55, 0.32, 0.18], [0.8, 0.08, 0.06]), [0.85, 0.48, 0.24]
EXIT_RINGS = [0.05, 0.14, 0.08], [0.35, 1.0, 0.45]
WOODEN_HATCH = False
TELLS = True
PACKED = True

LEVELS = [importlib.import_module(name).LEVEL for name in ("stores", "garden", "drain", "waterworks", "tram", "loop", "stardeck", "breach", "hullwalk", "coldstore", "coolant", "reactor", "workshop", "trial")]


def tag(n):
    return LEVELS[n]["tag"]


def paving(kind, p, xx, yy, noise):
    """Checker plate on the floors, panels with cut-off corners on the ceilings. Those of The Drain are renders."""
    renders = {"flags": "drainfloor", "vaulting": "drainceiling", "deckfloor": "deckfloor", "deckceiling": "deckceiling"}.get(kind)
    if renders:
        from PIL import Image
        out = [np.asarray(Image.open(OUT / "raw" / f"{renders}-{i}.png").convert("RGB").resize((p, p), Image.LANCZOS)) / 255 * 1.25 for i in range(3)]
        # What is finer than these few pixels turns to specks from afar.
        return [a + (a.mean((0, 1)) - a) * 0.5 for a in out] if kind.startswith("deck") else out
    kind = kind.removeprefix("deck")
    out = []
    edge = np.minimum.reduce([xx, yy, 1 - xx, 1 - yy])
    for _ in range(3):
        n = noise(p, 0.7, 0.03) + noise(p, 5, 0.03)
        if kind == "ceiling":
            corner = np.minimum(xx, 1 - xx) + np.minimum(yy, 1 - yy)
            shade = 0.52 + n - 0.24 * ((edge < 0.04) | (corner < 0.2)) + 0.05 * ((edge > 0.04) & (edge < 0.08))
            shade = shade[..., None] * np.array([1.0, 0.98, 0.93])
        elif kind == "grating":
            bars = abs((xx * 6) % 1 - 0.5) < 0.17
            shade = (0.44 + n - 0.2 * bars - 0.12 * (edge < 0.04))[..., None] * np.array([1.0, 0.92, 0.85])
        else:
            u, v = (xx + yy) * 3 % 1, (xx - yy) * 3 % 1
            one = (abs(u - 0.5) < 0.12) & (abs(v - 0.5) < 0.34)
            two = (abs(u) < 0.12) & (abs(v) < 0.34) | (abs(u - 1) < 0.12) & (abs(v - 1) < 0.34)
            shade = (0.33 + n + 0.12 * (one | two) - 0.14 * (edge < 0.03))[..., None] * np.array([0.92, 0.98, 1.08])
        out.append(shade)
    return out


def part_of_ice(level, x, y):
    x0, y0, x1, y1 = level["polished"]
    return x0 <= x < x1 and y0 <= y < y1


def painted(level, plane, x, y, p):
    """What a level has painted over a square's paving: a picture and whether it is as bright without a lamp, or None."""
    if plane == "floor" and "polished" in level and part_of_ice(level, x, y):
        return np.ones((p, p, 3)) * np.array([0.74, 0.84, 0.94]), False
    if plane == "roof" and "polished" in level:
        u = np.linspace(0, 1, p)
        rim = np.minimum(*np.meshgrid(np.minimum(u, 1 - u), np.minimum(u, 1 - u)))
        return np.where(rim[..., None] < 0.05, 0.56, 0.76) * np.array([0.95, 0.99, 1.04]), False
    if "sails" in level:
        import gantry
        return gantry.floor(level, x, y, p)
    if "grass" not in level or plane == "low":
        return None
    import lawn
    return lawn.sky(level, x, y, p) if plane == "roof" else lawn.floor(level, x, y, p)


def veil(p, x, y, xx, yy):
    """How much of a mirroring floor's own colour covers what it shows: little on the ice, all of it along the joints and where frost has gathered."""
    chance = np.random.default_rng(x * 31 + y)
    joint = np.minimum(xx, yy) < 0.034
    frost = np.zeros((p, p))
    for _ in range(3):
        i, j, r = chance.uniform(0, 1), chance.uniform(0, 1), chance.uniform(0.10, 0.28)
        frost += 0.22 * np.exp(-((xx - i) ** 2 + (yy - j) ** 2) / r ** 2)
    return np.clip(np.where(joint, 0.34, 0.15) + frost, 0, 0.55)


def things(level):
    import story
    return story.things(level)


def story(level, props, doors):
    import story
    return story.story(level, props, doors)
