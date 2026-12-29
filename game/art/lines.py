"""The two shots of the end's film in which the camera moves in a straight line, away from Tern and towards the Petrel. Seen from such a line a thing only changes by how far off each part of it is, so each is cut into slices across the line, and the watch draws each slice as large as its own distance makes it. Farther off all the slices are one picture, in smaller and smaller copies."""
import math

PIXELS = 466
# How many pixels wide a thing as wide as its distance is.
FOCAL = 466
# How far from Tern's middle the camera starts, and how much farther each step takes it. Then the same of the Petrel, whom it nears.
TERN_FIRST, TERN_GROWS, TERN_LAMP = 3.95, 1.085, 0.70
SHIP_STEPS, SHIP_NEARS = 23, 1.098
# How much lower than the view's middle she is, of the view.
SHIP_DOWN = 0.05
SHIP_WAY = (0.8 * math.sin(math.radians(-138)), 0.8 * math.cos(math.radians(-138)), -0.12)
SHIP_FIRST = 270 * math.hypot(*SHIP_WAY)
SHIP_LAST = SHIP_FIRST / SHIP_NEARS ** SHIP_STEPS


# On the Petrel: her floodlights, then her beacons.
FLOODS = [(0.6, -1.5, -1.0), (0.6, 1.5, -1.0), (1.2, 0, 2.0)]
BEACONS = [(5.5, -1.0, 3.3), (20.2, -1.0, 3.3), (26.6, -1.8, 1.9)]


def tern():
    up = math.radians(14)
    # Of the line: the point it goes through, and the way from there to the camera.
    axis = (0, -TERN_LAMP, 0.02), (0, -math.cos(up), math.sin(up)), 0
    # By how much of a slice's near end the next one has too, so that no gap opens between them.
    cuts, laps = [-4.4, -3.0, -2.1, -1.42, 0.03, 0.42, 0.8, 1.2, 1.65, 2.8], [0, 0.15, 0.15, 0.02, 0, 0.35, 0.5, 0.65, 0.6]
    # It is one picture just before the line that is said then, as words take the watch long to draw.
    back, one, slices = TERN_FIRST * TERN_GROWS ** 9 - TERN_LAMP, TERN_FIRST * TERN_GROWS ** 7.7 - TERN_LAMP, []
    for k, (far, near) in enumerate(zip(cuts, cuts[1:])):
        middle = -0.72 if k == 3 else (near + far) / 2
        dots = min(230, PIXELS / (TERN_FIRST - TERN_LAMP - (-0.75 if k == 3 else middle)))
        slices.append(dict(name=f"tern{k}", near=near, far=far - laps[k], at=middle, half=3.6 if middle < 1.8 else 3.0, dots=min(dots, 130) if middle < 0 else dots))
    return dict(axis=axis, back=back, one=one, slices=slices, copies=[1, 0.8, 0.64, 0.51, 0.41, 0.37, 0.33, 0.295, 0.26, 0.235, 0.21], down=0)


def petrel():
    # Alongside, as she ends: her middle, and the way from there to the camera.
    long = math.hypot(*SHIP_WAY)
    # Between where she ends and where she is still one picture, so that a slice is never far from right.
    back, one, slices = 32.0, 45.0, []
    cuts = [-14.5, -11, -8, -5, -2, 1, 4, 6.5, 9.6]
    for k, (far, near) in enumerate(zip(cuts, cuts[1:])):
        middle = (near + far) / 2
        slices.append(dict(name=f"petrel{k}", near=near, far=far - (0.25 if k else 0), at=middle, half=(back - middle) * 0.62, dots=FOCAL / (SHIP_LAST - middle)))
    return dict(axis=((11, 0, 0), tuple(v / long for v in SHIP_WAY), -7), back=back, one=one, slices=slices, copies=[1, 0.9, 0.81, 0.73, 0.66, 0.59, 0.53, 0.48, 0.43, 0.38, 0.34, 0.3, 0.26, 0.23, 0.2], down=SHIP_DOWN * PIXELS % 1)


SHOTS = {"tern": tern(), "petrel": petrel()}
