"""The pictures of the Keeper in the Reactor that great.py takes, and what the watch gets of them. Lengths are in squares.

Its head and the pieces of its neck are the same from every side about their own axis. So one row of pictures is enough, by the angle between that axis and the way to the eye. The watch turns them on the screen."""
from pathlib import Path

import numpy as np

# How wide a picture is, pixels a square in the render and on the watch, and from how far it is taken.
SHOTS = {"greathead": dict(frame=2.3, taken=170, grain=80, away=4.2), "greatneck": dict(frame=0.8, taken=300, grain=84, away=5.0)}
OPEN = [0, 6, 12, 18, 24, 31, 39, 47, 56, 66, 78, 90, 104, 120, 140, 160, 180]
PART = [0, 12, 24, 39, 56, 74]
# How wide the hole between the shutter's blades is.
POSES = {"greathead": {"open": OPEN, "half": PART, "shut": PART}, "greatneck": {"whole": [0, 22, 42, 58, 74, 90]}}
APERTURES = {"open": 0.70, "half": 0.26, "shut": 0.012}


def views(name):
    return [(pose, a) for pose, angles in POSES[name].items() for a in angles]


def pictures(name):
    """For `pictures` of a model, each with its middle."""
    from PIL import Image
    shot, out = SHOTS[name], []
    for pose, angle in views(name):
        a = np.asarray(Image.open(Path(__file__).resolve().parents[3] / "out" / "tern" / "great" / f"{name}-{pose}-{angle}.png")).astype(np.float32) / 255
        a = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
        n = round(shot["frame"] * shot["grain"])
        a = np.dstack([np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.BOX)) for k in range(4)])
        a[..., :3] /= np.maximum(a[..., 3:], 1e-3)
        out.append((a, n / 2, n / 2))
    return out, 1 / shot["grain"]
