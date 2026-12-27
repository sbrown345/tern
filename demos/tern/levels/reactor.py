"""Level 12, the Reactor: the Keeper itself, on a neck that hangs from a rail round the core. Its light looks for the player, and what it finds it strikes at. While its eye is shut a breaker holds. After the third it makes way."""
from story import *

ALL = ["west", "north", "east"]


def breaker(prop_, name, bright):
    return when(press(prop_), blinded(), prop(prop_, 1), sound("POWER"), lamps(bright, 900), shake(), mark(name))


LEVEL = dict(
    tag="Reactor", name="12  REACTOR",
    dim=(0.25, 0.28, 0.36), plates=(1, 1, 1), facing=0, pixels=26, ceiling=20, coarse=("deckrib",),
    roof=3.5, low=[(8, 1, 10, 2), (4, 12, 6, 13), (12, 12, 14, 13), (1, 4, 3, 6), (15, 4, 17, 6)],
    loft="deckup", lofts={"deckrib": "deckribup", "core0": "core0up", "corelever0": "core0up"}, tiles="deck",
    parts={"P": "deck", "B": "deckrib", "V": "coolpipe"},
    map="""
PPPPPPPPPPPPPPPPPP
PPPP..PP2PPP..PPPP
PPB............BPP
PPV............VPP
PP1............3PP
PPV............VPP
PPP.....55.....PPP
PPP.....45.....PPP
P................P
P................P
PPB............BPP
PPP............PPP
PPPPVVVV.@VVVPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[(4, 10, "planet"), (13, 10, "planet"), (4, 3, "blue"), (13, 3, "blue"), (9, 10, "blue"), (9, 4, "planet")],
    props={"1": ["deckswitch1", "deckswitch0"], "2": ["deckswitch1", "deckswitch0"], "3": ["deckswitch1", "deckswitch0"], "4": ["corelever0", "corelever1"], "5": ["core0", "core1"], "4up": ["core0up", "core1up"], "5up": ["core0up", "core1up"]},
    models=("greathead", "greatneck"), keeper=(9.0, 7.0),
    gives=dict(cells=60, charges=0),
    light=80, things={f"glow{i}": dict(at=(x, 5.85, z), glow=2.4, shown=False) for i, (x, z) in enumerate(((8.5, 0.5), (9.5, 0.9), (8.5, 2.2), (9.5, 2.5)))}, scripted_end=True,
    scenes=dict(
        # The lamp comes round the core, and stops in front of the player.
        wakes=film(
            6400,
            eyes=[(0, HERE), (700, 9.0, 2.2, 0, 0), (2600, 9.0, 2.2, 0, -0.30), (4000, 9.0, 2.0, 0, -0.10), (5600, 9.0, 2.0, 0, -0.10), (6400, HERE)],
            cues=[(300, keeper("gazes")), (600, sound("SERVO")), (3300, speak("staywhere")), (5800, keeper("seeks"))],
        ),
        yields=film(
            9000,
            eyes=[(0, HERE), (900, 9.0, 3.2, 0, 0), (3600, 9.0, 3.2, 0, 0), (6000, 9.4, 3.2, 12, 0), (8200, 9.4, 3.2, 12, 0), (9000, HERE)],
            cues=[(0, arm(0)), (0, keeper("gazes")), (1000, speak("notbreak")), (3600, keeper("yields")), (3600, sound("SERVO")), (6400, speak("thirteen"))],
        ),
        lit=film(
            9600,
            # From where art/heartbeat.py has its light: the camera only looks up while the core burns.
            eyes=[(0, HERE), (1000, 9.0, 2.4, 0, 0), (3000, 9.0, 2.4, 0, 0), (4600, 9.0, 2.4, 0, -0.24), (9600, 9.0, 2.4, 0, -0.24)],
            cues=[(1200, prop("5", 1)), (1200, prop("4up", 1)), (1200, prop("5up", 1)), (1200, sound("POWER")), (1200, heart()), (1200, shake()), (1200, lamps(40, 500)), *[(1200 + 350 * i, thing(f"glow{i}", 1)) for i in range(4)], (2800, sound("HEART")), (4400, speak("counted")), (6000, sound("HEART")), (6000, lamps(100, 3000)), (7600, sound("HEART")), (9500, leave())],
        ),
    ),
    script=[
        when(start, screen("NO POWER", 2600, "THROW THREE BREAKERS"), speak("reactor")),
        when(enter(3, 2, 14, 11), scene("wakes")),
        when(enter(3, 3, 14, 11), say("STAY OUT OF ITS LIGHT")),
        breaker("1", "west", 86), breaker("2", "north", 86), breaker("3", "east", 86),
        *[when(done(n), scene("yields"), needs=ALL) for n in ALL],
        when(press("4"), mark("lit"), prop("4", 1), scene("lit"), needs=ALL),
        when(press("4"), say("NO POWER YET"), sound("LOCKED"), unless=["lit"]),
    ],
)
