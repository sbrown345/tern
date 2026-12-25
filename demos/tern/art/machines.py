"""Tern's machines as squat stand-ins. Each is built at 0, 0, 0 with its front towards -y, in the pose it is asked for. What `MODELS` in plan.py says of it has to fit."""
import look as L
import parts as P
import things as T


def socket(y, z, r):
    """Where a machine's lamp goes, which the watch draws by itself so that it stays bright in the dark."""
    T.ball((0, y, z), (r * 1.3, r * 0.7, r * 1.3), "gunmetal")
    T.ball((0, y - r * 0.5, z), (r, r * 0.6, r), "black")


def flyer(pose):
    L.plate(-0.42, 0.42, -0.26, 0.32, -0.4, 0.4, "enamel", 0.16, 0.03)
    P.box(-0.44, 0.44, -0.04, 0.05, -0.42, 0.42, "gunmetal", 0.02)
    P.box(-0.26, 0.26, 0.3, 0.4, -0.25, 0.25, "copper", 0.03)
    socket(-0.42, 0.02, 0.15)
    for s in (-1, 1):
        P.box(s * 0.56 - 0.13, s * 0.56 + 0.13, 0.08, 0.16, -0.1, 0.1, "steel", 0.02)
        P.rod(s * 0.72, -0.16, 0.24, 0.21, 0.0, "gunmetal")
        P.rod(s * 0.72, -0.2, -0.15, 0.17, 0.0, "bluelamp")
        P.rod(s * 0.2, -0.38, -0.2, 0.05, -0.2, "steel")


def heavy(pose):
    """On two tracks, low and wide."""
    lift = {0: 0.05, 1: -0.05, 2: 0.0}[pose]
    for s in (-1, 1):
        L.plate(s * 0.42 - 0.17, s * 0.42 + 0.17, -0.82, -0.36, -0.5, 0.5, "gunmetal", 0.12, 0.02)
        for i in range(4):
            P.box(s * 0.42 - 0.18, s * 0.42 + 0.18, -0.8 + i * 0.13 + lift * s, -0.75 + i * 0.13 + lift * s, -0.52, -0.4, "steel", 0.01)
    L.plate(-0.48, 0.48, -0.4, 0.34, -0.38, 0.4, "enamel", 0.17, 0.03)
    P.box(-0.5, 0.5, -0.2, -0.1, -0.4, 0.42, "copper", 0.02)
    L.plate(-0.24, 0.24, 0.3, 0.6, -0.3, 0.2, "gunmetal", 0.1, 0.02)
    socket(-0.32, 0.44, 0.13)
    L.plate(-0.3, 0.3, -0.34, 0.24, 0.38, 0.46, "steel", 0.1, 0.01)
    for s in (-1, 1):
        up = 0.34 if pose == 2 else 0.0
        P.box(s * 0.62 - 0.1, s * 0.62 + 0.1, -0.12 + up, 0.24 + up, -0.45, 0.1, "steel", 0.04)
        P.box(s * 0.62 - 0.13, s * 0.62 + 0.13, -0.4 + up * 2.2, -0.1 + up * 1.4, -0.62, -0.3, "gunmetal", 0.04)


def mechanic(pose):
    """The player, who is only ever seen from behind. Their eyes are at 0, 0, 0."""
    for s in (-1, 1):
        P.box(s * 0.13 - 0.09, s * 0.13 + 0.09, -0.98, -0.6, -0.1, 0.1, "gunmetal", 0.04)
        L.plate(s * 0.13 - 0.1, s * 0.13 + 0.1, -1.07, -0.93, -0.17, 0.12, "copper", 0.03, 0.02)
        L.plate(s * 0.34 - 0.075, s * 0.34 + 0.075, -0.66, -0.2, -0.12, 0.1, "enamel", 0.05, 0.03)
        P.box(s * 0.34 - 0.07, s * 0.34 + 0.07, -0.76, -0.62, -0.12, 0.08, "gunmetal", 0.03)
        T.ball((s * 0.31, 0, -0.22), (0.12, 0.13, 0.11), "enamel")
    L.plate(-0.26, 0.26, -0.68, -0.14, -0.13, 0.13, "enamel", 0.07, 0.03)
    P.box(-0.27, 0.27, -0.66, -0.58, -0.14, 0.14, "copper", 0.02)
    # What they carry on their back, with its lamp.
    L.plate(-0.17, 0.17, -0.55, -0.18, 0.1, 0.26, "gunmetal", 0.05, 0.02)
    P.box(-0.12, 0.12, -0.5, -0.42, 0.25, 0.275, "copper", 0.01)
    T.ball((0, 0.26, -0.29), (0.045, 0.03, 0.045), "amberlamp")
    P.rod(0, -0.2, -0.05, 0.09, 0, "gunmetal")
    T.ball((0, 0.02, 0.04), (0.2, 0.22, 0.21), "enamel")
    P.box(-0.205, 0.205, 0.0, 0.05, -0.12, 0.2, "copper", 0.02)
    for s in (-1, 1):
        T.ball((s * 0.2, 0, 0.02), (0.04, 0.08, 0.08), "gunmetal")


BUILDS = {"flyer": flyer, "heavy": heavy, "mechanic": mechanic}
