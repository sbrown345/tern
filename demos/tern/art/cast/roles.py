"""What each machine's pictures are. Lengths are in the model's own units, and `scale` makes squares of them."""
from pathlib import Path

APP = Path(__file__).resolve().parents[2]
OUT = APP.parents[1] / "out" / "tern" / "cast"
RAW = OUT / "raw"
PICTURES = APP / "resources" / "cast"

# From how far and how high each is photographed, how big a frame it needs and where the middle of that is, how many pixels make a unit in the render (`taken`) and on the watch (`grain`). `wider` is for a pose that needs a bigger frame, and `nearer` for one that is only seen from near by.
SHOTS = {
    "keeper": dict(away=4.0, eye=0.89, frame=2.7, middle=0.80, taken=300, grain=91, scale=0.72, wider=dict(block=3.3)),
    "flyer": dict(away=5.0, eye=-0.30, frame=3.0, middle=-0.15, taken=138, grain=38, scale=0.333),
    "heavy": dict(away=3.2, eye=0.72, frame=1.75, middle=0.68, taken=300, grain=96, scale=1.0, wider=dict(warn=2.4, strike=3.4), nearer=dict(warn=1.6, strike=1.25)),
}
# Sheets, a row for each pose and a column for each view, from the front on the machine's left to its back. `turns` views make a whole turn.
SHEETS = {
    "keeper": dict(of="keeper", part="body", poses=["bowed"]),
    "keeperarm": dict(of="keeper", part="arm", poses=["bowed", "up", "stunned"]),
    "keeperblock": dict(of="keeper", part="arm", poses=["block"]),
    "keeperlever": dict(of="keeper", part="arm", poses=["lever"], views=5),
    "flyer": dict(of="flyer", part="all", poses=["idle", "attack"]),
    "flyerasleep": dict(of="flyer", part="all", poses=["asleep"], turns=8),
    "flyerdown": dict(of="flyer", part="all", poses=["down"], turns=8),
}


def views(sheet):
    turns = sheet.get("turns", 16)
    return [v * 16 // turns for v in range(sheet.get("views", turns // 2 + 1))]


# The big machine's pieces: how far it is from one joint of each to the other, how wide a frame it needs round the middle of that, how many degrees down the eye looks at it in each row of pictures, how many of those make a whole turn, and pixels a square on the watch.
LIMBS = {
    "shin": dict(long=1.62, frame=2.3, pitches=(0,), round=32, grain=104),
    "thigh": dict(long=1.45, frame=2.1, pitches=(-34,), round=32, grain=88),
    "foot": dict(long=0.24, frame=1.2, pitches=(12, 34), round=16, grain=96),
    "arm": dict(long=1.0, frame=1.3, pitches=(-20,), round=1, grain=96),
    "hull": dict(long=0.0, frame=3.6, pitches=(-20, -34, -50), round=16, grain=48),
}


def limb_views(limb):
    return limb["round"] // 2 + 1
