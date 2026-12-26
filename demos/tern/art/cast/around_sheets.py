# /// script
# dependencies = ["numpy", "openexr", "pillow", "scikit-learn", "numba"]
# ///
"""Turns the renders of what is seen from all round into pictures of numbers, a palette for each light, and how each picture bends towards the next. After MJ Vitrine II.

uv run demos/tern/art/cast/around_sheets.py
"""
import json
import math
import os
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", NUMBA_NUM_THREADS="1")

import numba
import numpy as np
import OpenEXR
from PIL import Image
from sklearn.cluster import MiniBatchKMeans

import around as O

APP = Path(__file__).resolve().parents[2]
RES = APP / "resources" / "around"
ENTRIES = 255
# How much of the torch is left once its own lamp is on.
TORCH_LEFT = 0.35


def shown(linear):
    """Filmic curve, then sRGB."""
    x = np.maximum(linear, 0) * 0.75
    x = np.clip(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14), 0, 1)
    return np.where(x < 0.0031308, 12.92 * x, 1.055 * x ** (1 / 2.4) - 0.055)


def halved(a):
    h, w = a.shape[0] // O.TAKEN, a.shape[1] // O.TAKEN
    return a.reshape(h, O.TAKEN, w, O.TAKEN, -1).mean((1, 3))


def read(view):
    with OpenEXR.File(str(O.OUT / f"{O.name(*view)}.exr"), separate_channels=True) as exr:
        ch = {name.split(".", 1)[1]: c.pixels.astype(np.float32) for part in exr.parts for name, c in part.channels.items()}
    alpha = halved(ch["Combined.A"][..., None])
    share = np.maximum(alpha, 0.05)
    torch, own = (halved(np.stack([ch[f"Combined_{g}.{c}"] for c in "RGB"], -1)) / share for g in O.LIGHTS)
    place = np.stack([ch[f"Position.{a}"] for a in "XYZ"], -1)
    there = (np.abs(place).sum(-1, keepdims=True) > 0) & (ch["Combined.A"][..., None] > 0.5)
    place = halved(np.where(there, place, 0)) / np.maximum(halved(there.astype(np.float32)), 1e-3)
    looks = np.concatenate([shown(torch), shown(torch * TORCH_LEFT + own)], -1).astype(np.float32)
    return (alpha[..., 0] > 0.5) & halved(there.astype(np.float32))[..., 0].astype(bool), looks, place


def sample(view):
    solid, looks, _ = read(view)
    rng = np.random.default_rng(view[1] * 100 + view[2])
    y, x = np.nonzero(solid)
    return looks[solid][rng.choice(len(y), min(len(y), 1500), replace=False)], (x.min(), y.min(), x.max() + 1, y.max() + 1)


@numba.njit(cache=True)
def dither(want, solid, book):
    high, wide, deep = want.shape
    out = np.zeros((high, wide), np.uint8)
    want = want.copy()
    for y in range(high):
        for x in range(wide):
            if not solid[y, x]:
                continue
            best, at = 1e30, 0
            for e in range(len(book)):
                d = 0.0
                for c in range(deep):
                    v = want[y, x, c] - book[e, c]
                    d += v * v
                    if d >= best:
                        break
                if d < best:
                    best, at = d, e
            out[y, x] = at + 1
            for dy, dx, w in ((0, 1, 7 / 16), (1, -1, 3 / 16), (1, 0, 5 / 16), (1, 1, 1 / 16)):
                if 0 <= x + dx < wide and y + dy < high and solid[y + dy, x + dx]:
                    for c in range(deep):
                        want[y + dy, x + dx, c] += 0.55 * w * (want[y, x, c] - book[at, c])
    return out


def seen(points, yaw, pitch, who):
    away, half, side, _ = O.SHOTS[who]
    eye, right, up = (np.array(v) for v in O.basis(yaw, pitch))
    grow = away / (away - points @ eye) * side / (2 * half)
    return np.stack([side / 2 + points @ right * grow, side / 2 - points @ up * grow], -1)


def fit(view, solid, place):
    """What moves the picture for each radian of yaw, then of pitch, as a transform about its middle, and how far off it is halfway to the next one without and with it."""
    who, row, k = view
    side, pitches = O.SHOTS[who][2:]
    yaw, pitch = k * O.TURN, math.radians(pitches[row])
    y, x = np.nonzero(solid)
    points = place[solid].astype(float)
    a = np.stack([x + 0.5 - side / 2, y + 0.5 - side / 2, np.ones(len(x))], 1)
    here, out, off = seen(points, yaw, pitch, who), [], []
    for dy, dp in ((O.TURN / 2, 0), (0, math.radians(abs(pitches[1] - pitches[0])) / 2)):
        flow = (seen(points, yaw + dy, pitch + dp, who) - seen(points, yaw - dy, pitch - dp, who)) / (2 * (dy + dp))
        pull = np.linalg.lstsq(a, flow, rcond=None)[0]
        true = seen(points, yaw + dy, pitch + dp, who)
        off += [np.linalg.norm(true - here, axis=1).mean(), np.linalg.norm(true - here - a @ pull * (dy + dp), axis=1).mean()]
        out += [*pull[:, 0], *pull[:, 1]]
    return np.round(out, 3).tolist(), off


def index_colour(i):
    return (i >> 5) * 32, ((i >> 2) & 7) * 32, (i & 3) * 64


def tagged(colours):
    """RGB565 drops the low bits of a colour, so they can hold the entry's number and keep every entry different."""
    k = np.arange(1, 256)
    r, g, b = np.rint(np.clip(colours, 0, 1) * 255).astype(int).T
    return [-1] + (((r << 16 | g << 8 | b) & 0xF8FCF8) | ((k & 0xE0) << 11) | ((k & 0x18) << 5) | (k & 7)).tolist()


COLOURS = np.array([index_colour(i) for i in range(256)], np.uint8)
SWATCHES = '<palette disableTransparency="true">' + "".join("<color>%02x%02x%02x</color>" % index_colour(i) for i in range(256)) + "</palette>"


def bake(job):
    view, book = job
    solid, looks, place = read(view)
    numbers = dither(looks, solid, book)
    y, x = np.nonzero(solid)
    x0, y0, x1, y1 = (int(v) for v in (x.min(), y.min(), x.max() + 1, y.max() + 1))
    pull, off = fit(view, solid, place)
    Image.fromarray(COLOURS[numbers[y0:y1, x0:x1]]).save(RES / f"{O.name(*view)}.png")
    return [x0, y0, x1 - x0, y1 - y0, *pull], off


def main():
    RES.mkdir(parents=True, exist_ok=True)
    for old in RES.glob("*.png"):
        old.unlink()
    lines, refs, known = [], [], []
    with ProcessPoolExecutor(6) as pool:
        for who, (away, half, side, pitches) in O.SHOTS.items():
            views = [(who, row, k) for row in range(len(pitches)) for k in range(O.STEPS)]
            picks = np.concatenate([s[0] for s in pool.map(sample, views)])
            means = MiniBatchKMeans(ENTRIES, batch_size=8192, n_init=2, random_state=0).fit(picks)
            book = means.cluster_centers_.astype(np.float32)
            done = list(pool.map(bake, [(v, book) for v in views]))
            data = [side, round(2 * half / side, 6), [round(math.radians(p), 4) for p in pitches], [tagged(book[:, :3]), tagged(book[:, 3:])], [d[0] for d in done]]
            (RES / f"{who}.json").write_text(json.dumps(data, separators=(",", ":")))
            print(f"{who}: {len(views)} pictures, {sum(d[0][2] * d[0][3] for d in done) / 1e6:.2f} MB unpacked; halfway to the next off by", *(f"{v:.2f}" for v in np.mean([d[1] for d in done], 0)), "px (turned, bent, tilted, bent)")
            lines += [f'    <bitmap id="{O.name(*v)}" filename="{O.name(*v)}.png" dithering="none">{SWATCHES}</bitmap>' for v in views]
            refs.append(", ".join(f"Rez.Drawables.{O.name(*v)}" for v in views))
            known.append(f"Rez.JsonData.Around_{who}")
    data = "\n".join(f'    <jsonData id="Around_{who}" filename="{who}.json"/>' for who in O.SHOTS)
    (RES / "around.xml").write_text("<resources>\n<drawables>\n" + "\n".join(lines) + f"\n</drawables>\n{data}\n</resources>\n")
    (APP / "source" / "Around.mc").write_text(f"""// Written by art/cast/around_sheets.py.
import Toybox.Lang;

{chr(10).join(f"const AROUND_{who.upper()} = {n};" for n, who in enumerate(O.SHOTS))}

function aroundData() as Array<ResourceId> {{
    return [{", ".join(known)}] as Array<ResourceId>;
}}

function aroundPictures(which as Number) as Array<ResourceId> {{
    return which == 0 ? [{refs[0]}] as Array<ResourceId>
        : [{refs[1]}] as Array<ResourceId>;
}}
""")


if __name__ == "__main__":
    main()
