# /// script
# dependencies = ["numpy", "pillow"]
# ///
"""The mechanic's pictures for the watch, from the folder tern-people, linked as out/tern/people. Its pictures are MOVE-FRAME-VIEW.png. Side 0 is his front, and they go round by his left. The even sides are in renders, the odd ones in renders-between.

uv run demos/tern/art/people.py     writes resources/people and source/People.mc, for a mechanic in a room
bake.py uses `screens` for the cameras' screens.
"""
import math
import shutil
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import plan as K

FOLDERS = [d for d in (K.OUT / "people" / "renders", K.OUT / "people" / "renders-between") if d.is_dir()]
VIEWS, TAKEN = 16 * len(FOLDERS), 1024
# From the notes that came with them: the floor between his feet in every picture, how many of its pixels a centimetre is, and how tall he stands in it.
FLOOR, PIXELS_A_CM, STANDS = (512, 933), 5.03, 0.876 * TAKEN
# As the player's eyes are 0.64 squares up, 164 cm.
CM_A_SQUARE = 164 / K.EYE
SPEED_CM = 112
# In a room, where the first level's opening goes near him as he wakes: how tall he would stand, and the frames of each move, after those that lead into it. The watch gets to show half of the 16 of a stride.
TALL = {"idle": 128, "walk": 128, "fix": 128, "ready": 128, "wake": 170}
# How many frames lie side by side in a file. An app can have 2047 bitmaps, and more at once would hold up the frame that loads them.
TOGETHER = 2
MOVES = {"idle": [("idle", range(1, 13))], "walk": [("walk", range(1, 17, 2))], "fix": [("to-fix", range(1, 4)), ("fix", range(1, 9))], "ready": [("to-ready", range(1, 4)), ("ready", range(1, 2))], "wake": [("wake", range(1, 7))]}
STEP_CM = SPEED_CM / len(MOVES["walk"][0][1])


def shrunk(move, frame, view, tall):
    """One picture with him so many pixels tall, and where the floor point is in it. Colour is weighed by how solid it is, or his edge would get dark."""
    grain = tall / STANDS
    wide = round(TAKEN * grain)
    a = np.asarray(Image.open(FOLDERS[view % len(FOLDERS)] / f"{move}-{frame:02d}-{view // len(FOLDERS):02d}.png").convert("RGBA")).astype(np.float32) / 255
    a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
    a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((wide, wide), Image.LANCZOS)) for k in range(4)]).clip(0, 1)
    a[..., :3] = (a[..., :3] / np.maximum(a[..., 3:], 1e-3)).clip(0, 1)
    a[a[..., 3] < 0.03] = 0
    return a.astype(float), FLOOR[0] * wide / TAKEN, FLOOR[1] * wide / TAKEN


def unit(tall):
    """How many squares one pixel is."""
    return TAKEN / round(TAKEN * tall / STANDS) / PIXELS_A_CM / CM_A_SQUARE


def screens(tall, waits, strides):
    """From 16 sides, as he is small there."""
    return [shrunk(move, frame, v, tall) for move, frames in (("idle", waits), ("walk", strides)) for frame in frames for v in range(0, VIEWS, VIEWS // 16)], unit(tall)


def frames(parts, view, tall):
    """The frames of a move from one side, each cut to what any of them reaches, and how far that is from the picture's left and top."""
    made = [shrunk(move, n, view, tall)[0] for move, which in parts for n in which]
    y, x = np.nonzero(np.max([a[..., 3] for a in made], 0))
    left, top, right, foot = int(x.min()), int(y.min()), x.max() + 1, y.max() + 1
    return [a[top:foot, left:right] for a in made], left, top


def coarse(a):
    """In fewer steps of colour, as the walls are, which halves the files."""
    steps = np.array([31, 63, 31, 15])
    out = (a * steps).round() / steps
    return (out * (out[..., 3:] > 0) * 255).round().astype(np.uint8)


def side(v):
    to = K.APP / "resources" / "people"
    names, cuts = [], []
    for name, parts in MOVES.items():
        made, left, top = frames(parts, v, TALL[name])
        cuts.append(left * 256 + top)
        made += [np.zeros_like(made[0])] * (-len(made) % TOGETHER)
        for n in range(len(made) // TOGETHER):
            Image.fromarray(coarse(np.concatenate(made[n * TOGETHER:][:TOGETHER], 1))).save(to / f"{name}-{v:02d}-{n:02d}.png", optimize=True)
            names.append(f"{name}-{v:02d}-{n:02d}")
    return names, cuts


def main():
    print("his sides:", VIEWS)
    to = K.APP / "resources" / "people"
    shutil.rmtree(to, ignore_errors=True)
    to.mkdir()
    with ProcessPoolExecutor() as pool:
        sides = [*pool.map(side, range(VIEWS))]
    known = lambda name: "man_" + name.replace("-", "_")
    lines = [f'    <bitmap id="{known(n)}" filename="people/{n}.png" dithering="none" automaticPalette="false" packingFormat="png"/>' for names, _ in sides for n in names]
    (K.APP / "resources" / "people.xml").write_text("\n".join(["<resources>", "<drawables>", *lines, "</drawables>", "</resources>"]) + "\n")
    many = [sum(len(which) for _, which in parts) for parts in MOVES.values()]
    lead = [sum(len(which) for _, which in parts[:-1]) for parts in MOVES.values()]
    files = [-(-n // TOGETHER) for n in many]
    ids = "\n".join(f"    if (view == {v}) {{ return [{', '.join(f'Rez.Drawables.{known(n)}' for n in names)}] as Array<ResourceId>; }}" for v, (names, _) in enumerate(sides))
    floors = [shrunk(parts[0][0], 1, 0, TALL[name])[1:] for name, parts in MOVES.items()]
    (K.APP / "source" / "People.mc").write_text(f"""// Written by art/people.py.
import Toybox.Lang;

enum {{ {", ".join(f"MAN_{n.upper()}S" for n in MOVES)} }}
const MAN_VIEWS = {VIEWS};
// In squares: a pixel of each move's pictures, how far he gets with each frame of his walk, and in a second.
const MAN_UNITS = {[round(unit(tall), 6) for tall in TALL.values()]} as Array<Float>;
const MAN_STEP = {STEP_CM / CM_A_SQUARE:.6f};
const MAN_SPEED = {SPEED_CM / CM_A_SQUARE:.6f};
// How many frames lie side by side in a file.
const MAN_TOGETHER = {TOGETHER};
// Of each move, how many frames there are, how many of those only lead into it, and how many files of the other moves come before.
const MAN_FRAMES = {many} as Array<Number>;
const MAN_LEADS = {lead} as Array<Number>;
const MAN_FIRSTS = {[sum(files[:i]) for i in range(len(files))]} as Array<Number>;
const MAN_FILES = {sum(files)};
// Where the floor between his feet is in a whole picture of each move, and for each side and move how far from its left (times 256) and top it is cut.
const MAN_FLOORS = {[[round(x, 2), round(y, 2)] for x, y in floors]} as Array<Array<Float> >;
const MAN_CUTS = {[c for _, cuts in sides for c in cuts]} as Array<Number>;

(:extendedCode)
function manFrames(view as Number) as Array<ResourceId> {{
{ids}
    throw new Lang.InvalidValueException("no side " + view);
}}
""")


if __name__ == "__main__":
    main()
