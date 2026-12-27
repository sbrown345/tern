"""Level 9, Outside: a gantry on the hull, with no walls, no weight to anything and no sound but breath. The sun burns, so the player goes from shade to shade, and turns the sails that throw it."""
from story import *

LIT, DARK = (1.0, 0.97, 0.90), (0.44, 0.52, 0.68)

LEVEL = dict(
    tag="Outside", name="9  OUTSIDE",
    dim=(0.5, 0.5, 0.5), plates=(1, 1, 1), facing=0, pixels=30, ceiling=4, coarse=("torn",), haze=0.02, roofhaze=0.03,
    # Nothing is overhead, and what stands here is all as high.
    roof=3.5, shaft=(0, 0, 18, 14), loft="skinup", lofts={"torn": "tornup", "crank1": "mastup"},
    # By which way a wall lies from the viewer: north, south, east, west and across. The sun is south west, and the planet lights the rest.
    sides=(LIT, DARK, LIT, DARK, LIT, DARK, LIT, DARK),
    parts={"P": "skin", "Y": "torn"},
    map="""
PPPPPPPPPPPPPPPPPP
P*****2***3******P
P**............**P
P**............**P
P**..********..**P
P************..**P
P************..**P
P************..**P
P**..********..**P
P**..1*******..**P
P*P..*******PYPP*P
P*P.@P******PPPP*P
P*PPPP***********P
PPPPPPPPPPPPPPPPPP
""",
    lamps=[], armed=False, outlook=0,
    # Where each mast stands, how wide its sail is, where that begins and ends, and whether it gives shade.
    sails=[(2.2, 8.2, 3.4, 0.5, 3.3, "shut"), (6.3, 8.1, 3.4, 0.5, 3.3, "shut"), (10.8, 8.1, 3.4, 0.5, 3.3, "shut"), (10.4, 3.9, 3.4, 0.4, 3.3, "loose")],
    props={"1": ["crank1", "crank0"], "2": ["crank1", "crank0"], "3": ["crank1", "crank0"]},
    # Where nobody can walk, but the jump goes.
    flown=[(x, y) for x in (3, 4) for y in (6, 7, 8)],
    tips=[(3, 5, 5, 6, 0.30, 1800)], scripted_end=True,
    light=100,
    scenes=dict(
        # Off the end of the gantry, over the planet, with the whole ring in sight.
        jump=film(
            8200,
            eyes=[(0, HERE), (700, 4.0, 5.3, 0, 0.10), (1700, 4.0, 5.9, 8, 0.36), (3600, 4.0, 7.1, 48, 0.24), (5600, 4.0, 8.2, 50, 0.16), (7200, 4.0, 9.4, 6, 0.12), (8200, 4.0, 9.7, 0, 0)],
            cues=[(2300, speak("patched")), (7300, shake()), (7400, stay(4.0, 9.7, 20))],
        ),
        inside=film(
            5200,
            eyes=[(0, HERE), (1200, 13.5, 5.2, 180, 0), (3400, 13.5, 4.9, 180, -0.05), (4900, 13.5, 4.35, 180, 0), (5200, 13.5, 4.3, 180, 0)],
            cues=[(500, speak("rockhole")), (4500, blink(400, 900, 300)), (5150, leave())],
        ),
    ),
    script=[
        when(start, screen("STAY IN\nTHE SHADE", 3200, "THE SUN BURNS OUT HERE"), speak("outside")),
        when(press("1"), prop("1", 1), sail(0, 1), shake(), mark("first")),
        when(enter(3, 5, 4, 5), scene("jump"), needs=["first"]),
        when(enter(3, 5, 4, 5), say("NO SHADE OVER THERE"), unless=["first"]),
        when(press("2"), prop("2", 1), sail(1, 1), shake()),
        # The two share a motor.
        when(press("3"), prop("3", 1), prop("2", 0), sail(2, 1), sail(1, 0), shake(), say("THE OTHER ONE SHUTS")),
        when(enter(13, 8, 14, 9), say("THAT SAIL IS LOOSE. WAIT FOR IT")),
        when(enter(13, 4, 14, 4), scene("inside")),
    ],
)
