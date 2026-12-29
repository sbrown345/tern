"""The pictures of the liquid metal that silver.py takes, and what the watch gets of them. Lengths are in squares."""
from pathlib import Path

TALL = 1.24
# From how far and how high it is photographed, how big a frame it needs and where the middle of that is, and pixels a square in the render and on the watch.
AWAY, EYE, FRAME, MIDDLE, TAKEN, GRAIN = 2.6, 0.64, 1.7, 0.62, 260, 96
WIDER = {"strike": 2.6, "tear": 2.3, "pool": 1.1, "drop": 1.1}
# It only strikes at who is near.
NEARER = {"strike": 1.45}
# What lies on the floor is seen from this many degrees above it, and is this wide from its middle.
LOOKS_DOWN, POOL = 24, 0.42
STRIDE = 6
# How much of it is out of the pool, in each picture of its rising.
RISES = (0.16, 0.40, 0.66, 0.88)
# How far apart it is, in each picture of its tearing.
TEARS = (0.25, 0.8)
ROUND = [v * 22.5 for v in range(9)]
POSES = {**{("walk", n): ROUND for n in range(STRIDE)}, **{("rise", n): ROUND[::2] for n in range(len(RISES))}, **{("strike", n): ROUND[:3] for n in range(2)}, **{("tear", n): ROUND[::2] for n in range(len(TEARS))}, **{(kind, n): [0] for kind in ("pool", "drop") for n in range(3)}}


def frame(kind):
    return WIDER.get(kind, FRAME)


def pictures():
    """For `pictures` of a model: a row of views for each pose, then its pools and a drop. Each with where its feet are, or the middle of what lies on the floor."""
    import numpy as np
    from PIL import Image
    taken = {}

    def picture(pose, view):
        key = f"{pose[0]}{pose[1]}-{view:g}"
        if key not in taken:
            a = np.asarray(Image.open(Path(__file__).resolve().parents[3] / "out" / "tern" / "silver" / f"{key}.png")).astype(np.float32) / 255
            a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
            n = round(frame(pose[0]) * GRAIN)
            a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.BOX)) for k in range(4)])
            a[..., :3] /= np.maximum(a[..., 3:], 1e-3)
            low = 0 if pose[0] in ("pool", "drop") else MIDDLE * GRAIN
            taken[key] = a, n / 2, n / 2 + low
        return taken[key]

    out = []
    for pose, views in POSES.items():
        if pose[0] in ("pool", "drop"):
            out.append(picture(pose, 0))
        else:
            # The nearest of those it has.
            out += [picture(pose, min(views, key=lambda v: abs(v - want))) for want in ROUND]
    return out + [(np.zeros((1, 1, 4)), 0, 0)] * (-len(out) % len(ROUND)), 1 / GRAIN
