# /// script
# dependencies = ["numpy", "pillow"]
# ///
"""Shows the sheets as the watch would draw them: turntables, everything at once, beside the reference sheets, and in an amber and a blue room.

uv run demos/tern/art/cast/show.py <folder of reference sheets> <folder for the pictures>
"""
import json
import math
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import roles

REFERENCES, TO = Path(sys.argv[1]), Path(sys.argv[2])
CAST = json.loads((roles.PICTURES / "cast.json").read_text())
SCREEN, FOCAL, EYE = 466, 233, 0.64
HEIGHT = {"keeper": 0.0, "flyer": 0.72, "asleep": 0.80 * 0.333, "down": 0.62 * 0.333}
GREY = (0.40, 0.40, 0.41)
KEEPER = {"bowed": "keeperarm", "up": "keeperarm", "stunned": "keeperarm", "block": "keeperblock", "lever": "keeperlever"}
UNLIT = ("asleep", "down", "stunned")
FLYER = {"idle": "flyer", "attack": "flyer", "asleep": "flyerasleep", "down": "flyerdown"}


def picture(name):
    a = np.asarray(Image.open(roles.PICTURES / f"{name}.png").convert("RGBA")).astype(float) / 255
    a = a.copy()
    a[..., :3] *= a[..., 3:]
    return a


ART = {p.stem: picture(p.stem) for p in roles.PICTURES.glob("*.png")}


def put(screen, art, at, way, tint=(1, 1, 1), add=False):
    """Draws a picture bilinear, its middle at `at`, `way` holding where one of its pixels to the right and one down go."""
    h, w = art.shape[:2]
    m = np.array(way, float).T
    if abs(np.linalg.det(m)) < 1e-6:
        return
    back = np.linalg.inv(m)
    corners = np.array([m @ (sx * w / 2, sy * h / 2) for sx in (-1, 1) for sy in (-1, 1)]) + at
    x0, y0 = np.maximum(np.floor(corners.min(0)).astype(int) - 1, 0)
    x1, y1 = np.minimum(np.ceil(corners.max(0)).astype(int) + 2, screen.shape[1::-1])
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1] + 0.5
    u = back[0, 0] * (xx - at[0]) + back[0, 1] * (yy - at[1]) + w / 2 - 0.5
    v = back[1, 0] * (xx - at[0]) + back[1, 1] * (yy - at[1]) + h / 2 - 0.5
    pad = np.pad(art, ((2, 2), (2, 2), (0, 0)))
    u, v = np.clip(u + 2, 0, w + 2), np.clip(v + 2, 0, h + 2)
    i, j = u.astype(int), v.astype(int)
    f, g = (u - i)[..., None], (v - j)[..., None]
    c = (pad[j, i] * (1 - f) + pad[j, i + 1] * f) * (1 - g) + (pad[j + 1, i] * (1 - f) + pad[j + 1, i + 1] * f) * g
    under = screen[y0:y1, x0:x1]
    under[:] = np.minimum(1, under * (1 if add else 1 - c[..., 3:]) + c[..., :3] * tint)


def view_of(turn, turns, views):
    """The picture for a machine that is turned so far to its left, and whether to mirror it."""
    part = turn % 360 / 360 * turns
    mirror = part > turns / 2
    return min(round(turns - part if mirror else part), views - 1), mirror


def machine(screen, who, pose, x, ahead, turn, tint=(1, 1, 1), lit=True, spin=0.0, horizon=None, roll=0.0, extra=True, ground=True):
    """Draws a machine as far ahead and aside as given, in squares."""
    horizon = screen.shape[0] / 2 if horizon is None else horizon
    middle, scale = screen.shape[1] / 2, FOCAL / ahead
    name = (KEEPER if who == "keeper" else FLYER)[pose]
    info = CAST["sheets"][name]
    column, mirror = view_of(turn, info["turns"], info["views"])
    flip = -1 if mirror else 1
    z = HEIGHT.get(pose, HEIGHT[who])
    px, py = middle + x * scale, horizon + (EYE - z) * scale
    if ground:
        s = CAST["reach"][who] * scale / 24
        a, flat = math.radians(-turn), min(0.6, EYE / ahead)
        c, d = math.cos(a), math.sin(a)
        put(screen, ART[f"{who}shadow"], (px, horizon + EYE * scale), ((s * c, s * d * flat), (-s * d, s * c * flat)))
    c, d = math.cos(roll), math.sin(roll)

    def local(right, up):
        return px + (right * c + up * d) * scale, py + (right * d - up * c) * scale

    key = f"{pose}{column}"
    if name == "flyer":
        hx, hy, rx, ry, fx, fy = CAST["rotor"][key]
        s, q = scale / 32, spin
        r, f = np.array([rx * flip * s, -ry * s]), np.array([-fx * flip * s, fy * s])
        put(screen, ART["rotor"], local(hx * flip, hy), (r * math.cos(q) + f * math.sin(q), f * math.cos(q) - r * math.sin(q)), tint)
    def part(sheet, known, key, tint):
        x, y, w, h, right, up = known["cells"][key]
        s, spot = known["unit"] * scale, local(right * flip, up)
        put(screen, ART[sheet][y:y + h, x:x + w], spot, ((flip * s * c, flip * s * d), (-s * d, s * c)), tint)
        return spot, s

    if who == "keeper":
        part("keeper", CAST["sheets"]["keeper"], f"bowed{column}", tint)
    part(name, info, key, tint)
    lamp = CAST["lamps"][who]
    if lit and key in lamp["cells"]:
        spot, s = part(f"{who}lamp", lamp, key, (1, 1, 1))
        g = s * max(max(q[2:4]) for q in lamp["cells"].values()) / 48 * 1.7
        put(screen, ART["glow"], spot, ((g, 0), (0, g)), (0.5,) * 3, True)
    if extra and name == "flyer":
        first = 0 if pose == "idle" else 3
        for right, up in ((-0.20, -0.42), (0, -0.50), (0.20, -0.42)) if pose == "idle" else ((-0.36, -0.10), (0.36, -0.10)):
            s = 0.0065 * scale
            frame = first + int(spin * 1.7 + right * 9) % 3
            put(screen, ART["drops"][:, frame * 32:(frame + 1) * 32], local(right, up - 0.10), ((s, 0), (0, s)))


def shown(screen):
    """With the watch's 65,536 colours."""
    a = np.clip(screen, 0, 1)
    a = np.stack([np.round(a[..., 0] * 31) / 31, np.round(a[..., 1] * 63) / 63, np.round(a[..., 2] * 31) / 31], 2)
    return Image.fromarray((a * 255).round().astype(np.uint8))


def rounded(picture):
    mask = Image.new("L", (SCREEN * 2, SCREEN * 2))
    ImageDraw.Draw(mask).ellipse((0, 0, SCREEN * 2 - 1, SCREEN * 2 - 1), fill=255)
    out = Image.new("RGB", picture.size)
    out.paste(picture, mask=mask.resize(picture.size, Image.LANCZOS))
    return out


def plain(w=SCREEN, h=SCREEN):
    return np.ones((h, w, 3)) * GREY


def backdrop(name, box, dark):
    a = Image.open(REFERENCES / name).convert("RGB")
    w = a.width
    return np.asarray(a.crop([round(b * w) for b in box]).resize((SCREEN, SCREEN), Image.LANCZOS)).astype(float) / 255 * dark


ROOMS = {
    "amber": ("room-08a-breach-before.png", (0.02, 0.22, 0.60, 0.80), 0.75, (0.92, 0.74, 0.56)),
    "blue": ("room-07-star-deck.png", (0.0, 0.0, 1.0, 1.0), 0.75, (0.52, 0.66, 0.92)),
    "dark": ("room-08a-breach-before.png", (0.02, 0.22, 0.60, 0.80), 0.20, (0.16, 0.15, 0.16)),
}


STEPS = 48


def frame(job):
    who, pose, ahead, i, path = job
    turn = 90 * math.sin(i / STEPS * math.tau) if pose == "lever" else i / STEPS * 360
    screens = []
    for room in ("amber", None):
        s = backdrop(*ROOMS[room][:3]) if room else plain(700)
        machine(s, who, pose, 0, ahead if room else ahead * 0.62, turn, ROOMS[room][3] if room else (1, 1, 1), pose not in UNLIT, i * 1.1, SCREEN * 0.45 if room else SCREEN * (0.42 if who == "keeper" else 0.50))
        screens.append(shown(s))
    out = Image.new("RGB", (SCREEN + 710, SCREEN))
    out.paste(rounded(screens[0]), (0, 0))
    out.paste(screens[1], (SCREEN + 10, 0))
    ImageDraw.Draw(out).text((SCREEN + 24, 12), f"{who}: {pose}", fill=(255, 255, 255))
    out.save(path)


def turntable(pool, who, poses, ahead):
    folder = roles.OUT / f"frames-{who}"
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    list(pool.map(frame, [(who, p, ahead, i, folder / f"{n * STEPS + i:04}.png") for n, p in enumerate(poses) for i in range(STEPS)], chunksize=8))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "16", "-i", str(folder / "%04d.png"), "-pix_fmt", "yuv420p", "-crf", "16", str(TO / f"{who}-turntable.mp4")], check=True)


def everything():
    names = [n for n in ART if n not in ("glow", "rotor", "keepershadow", "flyershadow")]
    order = [n for n in (*CAST["sheets"], "keeperlamp", "flyerlamp", "drops") if n in names]
    wide = max(ART[n].shape[1] for n in order)
    out, y = plain(wide, sum(ART[n].shape[0] + 8 for n in order)), 0
    for n in order:
        a = ART[n]
        h, w = a.shape[:2]
        out[y:y + h, :w] = out[y:y + h, :w] * (1 - a[..., 3:]) + a[..., :3]
        y += h + 8
    shown(out).save(TO / "all-sprites.png")


def beside(who, reference, box, pose, turn):
    a = Image.open(REFERENCES / reference).convert("RGB")
    a = a.crop([round(b * a.width) for b in box])
    a = a.resize((round(a.width * 700 / a.height), 700), Image.LANCZOS)
    s = plain(700, 700)
    machine(s, who, pose, 0, {"keeper": 0.40, "flyer": 0.31}[who], turn, horizon=250 if who == "keeper" else 330, ground=False)
    sizes = plain(360, 700)
    for k, (tall, y) in enumerate(((120, 160), (60, 330), (40, 440))):
        far = FOCAL * {"keeper": 1.08, "flyer": 0.77}[who] / tall
        machine(sizes, who, pose, 0, far, turn, horizon=y, ground=False)
    out = Image.new("RGB", (a.width + 1080, 700))
    out.paste(a, (0, 0))
    out.paste(shown(s), (a.width + 10, 0))
    out.paste(shown(sizes), (a.width + 720, 0))
    out.save(TO / f"{who}-beside-reference.png")


def rooms(who):
    out = Image.new("RGB", (SCREEN * 3 + 20, SCREEN))
    for i, room in enumerate(ROOMS):
        name, box, dark, tint = ROOMS[room]
        s = backdrop(name, box, dark)
        if who == "keeper":
            machine(s, who, ("bowed", "up", "bowed")[i], 0.05, 1.7, (32, 12, 60)[i], tint, horizon=205)
        else:
            for pose, x, far, turn in (("asleep", 1.0, 2.7, -40), ("idle", -0.75, 2.3, 50), (("idle", "attack", "attack")[i], 0.12, 1.25, 12)):
                machine(s, who, pose, x, far, turn, tint, pose != "asleep", 0.4 + x, 205)
        out.paste(rounded(shown(s)), (i * (SCREEN + 10), 0))
    out.save(TO / f"{who}-in-rooms.png")


def poses(who, table, ahead):
    out = plain(300 * len(table), 300)
    for i, pose in enumerate(table):
        s = plain(300, 300)
        machine(s, who, pose, 0.12 if pose in ("block", "lever") else 0, ahead, 38, lit=pose not in UNLIT, horizon=140)
        out[:, i * 300:(i + 1) * 300] = s
    shown(out).save(TO / f"{who}-poses.png")


if __name__ == "__main__":
    TO.mkdir(parents=True, exist_ok=True)
    everything()
    beside("keeper", "sheet-keeper.png", (0.50, 0.47, 0.92, 0.94), "bowed", 32)
    beside("flyer", "sheet-flyer.png", (0.12, 0.0, 0.42, 0.45), "idle", 0)
    for who, table, ahead in (("keeper", KEEPER, 1.3), ("flyer", FLYER, 1.1)):
        rooms(who)
        poses(who, table, ahead)
    with ProcessPoolExecutor(8) as pool:
        turntable(pool, "keeper", [*KEEPER], 1.7)
        turntable(pool, "flyer", [*FLYER], 1.35)
