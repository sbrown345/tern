"""Level 5, The Tram: a yard with one track, a dark shed, and a gap that only the train crosses."""
from story import *

LEVEL = dict(
    tag="Tram", name="5  THE TRAM",
    dim=(0.26, 0.28, 0.34), plates=(1, 1, 1), facing=90, pixels=32, ceiling=24, coarse=("ribs", "door", "cabnose", "cabback", "shelves", "crack"),
    small=("heavy",),
    map="""
PPPPPPPPPPPPPPPPPP
PPP1PPPPPPPPPPPPPP
P.....PPPPPPPPPPPP
P.SS.hPPPPPPPPPPPP
PPPPDPP3PPPBPPBPPP
P...d.....Pvvv...P
P.B...B...Pvvv.d.P
P.........2vvv...P
P.........Kvvv..bP
P.........Pvvv...P
P.B...B...Pvvv.d.P
P..@..a.b.Pvvvr.XP
PPPPPPPPPPPBPPBYPP
PPPPPPPPPPPPPPPPPP
""",
    track=(5, 1, 16), button=(9, 6), ride=(2.4, 3.4),
    lamps=[(3, 7, "amber"), (8, 7, "amber"), (4, 3, "amber"), (8, 3, "amber"), (15, 6, "amber"), (15, 3, "green"), (1, 10, "blue")],
    props={"1": ["lever0", "lever1"], "2": ["button0", "button1"], "3": ["screen"]},
    looks={(4, 8): 90, (8, 2): 270, (15, 7): 270, (15, 3): 0, (16, 5): 270},
    groups={(4, 8): "yard", (8, 2): "yard", (15, 7): "chasers", (15, 3): "chasers", (16, 5): "guard"},
    flight=flight([(0, 1.35, 2.35, 30, 0), (900, 1.35, 2.6, 92, 0)], glide=1200),
    gives=dict(cells=24, charges=2),
    light=62,
    scenes=dict(
        smash=film(
            7600,
            eyes=[(0, HERE), (700, 7.4, 6.45, 262, 0), (1500, 7.4, 6.45, 262, 0), (2900, 7.4, 6.45, 110, 0), (4700, 7.4, 6.45, 98, 0), (5300, 7.5, 7.7, 0, 0), (7600, 7.5, 7.7, 0, 0)],
            cues=[(300, train(5.0)), (5400, screen("LINE\nCLOSED", 2200, "HULL GONE AHEAD."))],
        ),
    ),
    script=[
        when(press("1"), prop("1", 1), prop("2", 1), sound("POWER"), lamps(100, 700), mark("power")),
        when(press("2"), scene("smash"), mark("smashed"), needs=["power"]),
        when(done("smashed"), pace("chasers"), wake("chasers")),
    ],
)
