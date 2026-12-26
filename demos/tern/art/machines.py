"""The mechanic as a squat stand-in, built at 0, 0, 0 with its front towards -y. What `MODELS` in plan.py says of it has to fit."""
import look as L
import parts as P
import things as T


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


BUILDS = {"mechanic": mechanic}
